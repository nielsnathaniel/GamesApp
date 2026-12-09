package nl.nnbp.gamesapp.data

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.json.*
import nl.nnbp.gamesapp.data.model.PlayedGame
import nl.nnbp.gamesapp.data.model.Score
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.security.SecureRandom
import java.text.SimpleDateFormat
import java.util.*

class CloudSyncManager private constructor(private val context: Context) {

    companion object {
        // Onze standaard database-URL blijft privé en wordt NOOIT in de UI getoond.
        private const val INTERNAL_DEFAULT_DATABASE_URL = "https://gamesapp-858bc-default-rtdb.europe-west1.firebasedatabase.app"

        private const val PREFS_NAME = "cloud_sync_prefs_v1"
        private const val KEY_SYNC_CODE = "sync_vault_code"
        private const val KEY_CUSTOM_DATABASE_URL = "sync_custom_database_url_v2"
        private const val KEY_AUTO_SYNC = "sync_auto_enabled"
        private const val KEY_LAST_TIMESTAMP = "sync_last_timestamp"
        private const val KEY_LAST_SUMMARY = "sync_last_summary"
        private const val KEY_DELETED_IDS = "sync_deleted_game_ids"
        private const val KEY_EXCLUDED_PLAYERS = "sync_excluded_players_v1"

        private val SYNC_CODE_REGEX = Regex("^[A-Z0-9][A-Z0-9-]{3,31}$")
        private val secureRandom = SecureRandom()

        fun isValidSyncCode(rawCode: String): Boolean {
            val clean = rawCode.trim().uppercase(Locale.getDefault())
            if (!SYNC_CODE_REGEX.matches(clean)) return false
            return !clean.endsWith("-") && !clean.contains("--")
        }

        fun validatedHttpsUrl(rawUrl: String): String? {
            var url = rawUrl.trim()
            if (url.isEmpty()) return null
            if (url.startsWith("http://", ignoreCase = true)) {
                return null // Onversleuteld HTTP is niet toegestaan
            }
            if (!url.startsWith("https://", ignoreCase = true)) {
                url = "https://$url"
            }
            while (url.endsWith("/")) {
                url = url.substring(0, url.length - 1)
            }
            return try {
                val parsed = URL(url)
                if (parsed.protocol.equals("https", ignoreCase = true) && parsed.host.contains(".")) {
                    url
                } else {
                    null
                }
            } catch (_: Exception) {
                null
            }
        }

        @Volatile
        private var INSTANCE: CloudSyncManager? = null

        fun getInstance(context: Context): CloudSyncManager {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: CloudSyncManager(context.applicationContext).also { INSTANCE = it }
            }
        }
    }

    private val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private var autoSyncJob: Job? = null

    private val isoFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
    }

    // State Flows voor UI reactiviteit
    private val _syncCode = MutableStateFlow(prefs.getString(KEY_SYNC_CODE, "") ?: "")
    val syncCode: StateFlow<String> = _syncCode.asStateFlow()

    // Bevat UITSLUITEND een eigen ingevulde URL van de gebruiker (nooit onze default!)
    private val initialCustomUrl = run {
        val stored = prefs.getString(KEY_CUSTOM_DATABASE_URL, "") ?: ""
        if (stored.contains("gamesapp-858bc") || stored.contains("gamesapp-sync-default-rtdb")) {
            prefs.edit().remove(KEY_CUSTOM_DATABASE_URL).apply()
            ""
        } else {
            stored
        }
    }
    private val _customDatabaseUrl = MutableStateFlow(initialCustomUrl)
    val customDatabaseUrl: StateFlow<String> = _customDatabaseUrl.asStateFlow()

    private val _isAutoSyncEnabled = MutableStateFlow(prefs.getBoolean(KEY_AUTO_SYNC, true))
    val isAutoSyncEnabled: StateFlow<Boolean> = _isAutoSyncEnabled.asStateFlow()

    private val _isSyncing = MutableStateFlow(false)
    val isSyncing: StateFlow<Boolean> = _isSyncing.asStateFlow()

    private val _lastSyncDate = MutableStateFlow<Long?>(
        if (prefs.contains(KEY_LAST_TIMESTAMP)) prefs.getLong(KEY_LAST_TIMESTAMP, 0L) else null
    )
    val lastSyncDate: StateFlow<Long?> = _lastSyncDate.asStateFlow()

    private val _lastSyncSummary = MutableStateFlow(prefs.getString(KEY_LAST_SUMMARY, "") ?: "")
    val lastSyncSummary: StateFlow<String> = _lastSyncSummary.asStateFlow()

    private val _lastErrorMessage = MutableStateFlow<String?>(null)
    val lastErrorMessage: StateFlow<String?> = _lastErrorMessage.asStateFlow()

    // Spelers die de gebruiker NIET wil synchroniseren
    private val _excludedPlayerNames = MutableStateFlow(
        prefs.getStringSet(KEY_EXCLUDED_PLAYERS, emptySet())?.map { it.lowercase().trim() }?.toSet() ?: emptySet()
    )
    val excludedPlayerNames: StateFlow<Set<String>> = _excludedPlayerNames.asStateFlow()

    val isConnected: Boolean
        get() = _syncCode.value.trim().isNotEmpty()

    val cleanSyncCode: String
        get() = _syncCode.value.trim().uppercase(Locale.getDefault())

    val isLegacyShortCode: Boolean
        get() = cleanSyncCode.isNotEmpty() && cleanSyncCode.length < 14

    val isUsingCustomDatabaseUrl: Boolean
        get() = _customDatabaseUrl.value.trim().isNotEmpty()

    val cleanDatabaseUrl: String
        get() {
            if (isUsingCustomDatabaseUrl) {
                validatedHttpsUrl(_customDatabaseUrl.value)?.let { return it }
            }
            return INTERNAL_DEFAULT_DATABASE_URL
        }

    init {
        // Initiële automatische synchronisatie bij starten
        if (isConnected && _isAutoSyncEnabled.value) {
            scope.launch {
                delay(2000)
                syncNow()
            }
        }
    }

    // MARK: - Configuratie & Eigen Database URL

    fun updateCustomDatabaseUrl(newUrl: String): Boolean {
        val trimmed = newUrl.trim()
        if (trimmed.isEmpty() || trimmed.contains("gamesapp-858bc")) {
            _customDatabaseUrl.value = ""
            prefs.edit().remove(KEY_CUSTOM_DATABASE_URL).apply()
            return true
        }
        val validUrl = validatedHttpsUrl(trimmed)
        if (validUrl == null) {
            _lastErrorMessage.value = "Alleen beveiligde HTTPS-URL's (https://...) zijn toegestaan."
            return false
        }
        _customDatabaseUrl.value = validUrl
        _lastErrorMessage.value = null
        prefs.edit().putString(KEY_CUSTOM_DATABASE_URL, validUrl).apply()
        return true
    }

    fun resetDatabaseUrlToDefault() {
        _customDatabaseUrl.value = ""
        prefs.edit().remove(KEY_CUSTOM_DATABASE_URL).apply()
    }

    fun setAutoSyncEnabled(enabled: Boolean) {
        _isAutoSyncEnabled.value = enabled
        prefs.edit().putBoolean(KEY_AUTO_SYNC, enabled).apply()
    }

    // MARK: - Speler-selectie voor Synchronisatie

    fun isPlayerSyncEnabled(name: String): Boolean {
        val key = name.trim().lowercase(Locale.getDefault())
        return !_excludedPlayerNames.value.contains(key)
    }

    fun togglePlayerSync(name: String) {
        val key = name.trim().lowercase(Locale.getDefault())
        if (key.isEmpty()) return
        val current = _excludedPlayerNames.value.toMutableSet()
        if (current.contains(key)) {
            current.remove(key)
        } else {
            current.add(key)
        }
        _excludedPlayerNames.value = current
        prefs.edit().putStringSet(KEY_EXCLUDED_PLAYERS, current).apply()
        scheduleAutoSync()
    }

    fun setPlayerSyncEnabled(name: String, enabled: Boolean) {
        val key = name.trim().lowercase(Locale.getDefault())
        if (key.isEmpty()) return
        val current = _excludedPlayerNames.value.toMutableSet()
        if (enabled) {
            current.remove(key)
        } else {
            current.add(key)
        }
        _excludedPlayerNames.value = current
        prefs.edit().putStringSet(KEY_EXCLUDED_PLAYERS, current).apply()
        scheduleAutoSync()
    }

    fun selectAllPlayers() {
        _excludedPlayerNames.value = emptySet()
        prefs.edit().remove(KEY_EXCLUDED_PLAYERS).apply()
        scheduleAutoSync()
    }

    fun deselectAllPlayers(allPlayers: List<String>) {
        val set = allPlayers.map { it.trim().lowercase(Locale.getDefault()) }.toSet()
        _excludedPlayerNames.value = set
        prefs.edit().putStringSet(KEY_EXCLUDED_PLAYERS, set).apply()
        scheduleAutoSync()
    }

    // MARK: - Koppelcode Beheer

    fun generateNewCode(onComplete: (Result<String>) -> Unit) {
        val alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789" // 32 tekens (60-bit entropie bij 12 tekens)
        val groups = (1..3).map {
            (1..4).map { alphabet[secureRandom.nextInt(alphabet.length)] }.joinToString("")
        }
        val newCode = "SPEL-${groups.joinToString("-")}"

        _syncCode.value = newCode
        prefs.edit().putString(KEY_SYNC_CODE, newCode).apply()

        // Upload huidige lokale gegevens naar de kluis
        scope.launch {
            val result = performUpload(newCode)
            withContext(Dispatchers.Main) {
                if (result.isSuccess) {
                    onComplete(Result.success(newCode))
                } else {
                    onComplete(Result.failure(result.exceptionOrNull() ?: Exception("Upload mislukt")))
                }
            }
        }
    }

    fun connectWithCode(code: String, onComplete: (Result<String>) -> Unit) {
        val clean = code.trim().uppercase(Locale.getDefault())
        if (!isValidSyncCode(clean)) {
            onComplete(Result.failure(Exception("Ongeldige koppelcode. Gebruik alleen letters, cijfers en streepjes (bijv. SPEL-XXXX-XXXX-XXXX).")))
            return
        }

        _syncCode.value = clean
        prefs.edit().putString(KEY_SYNC_CODE, clean).apply()

        scope.launch {
            val result = executeFullSync(clean)
            withContext(Dispatchers.Main) {
                onComplete(result)
            }
        }
    }

    fun disconnect() {
        _syncCode.value = ""
        prefs.edit().remove(KEY_SYNC_CODE).apply()
        _lastSyncSummary.value = "Niet gekoppeld"
        prefs.edit().putString(KEY_LAST_SUMMARY, "Niet gekoppeld").apply()
    }

    fun deleteCloudVault(onComplete: (Result<String>) -> Unit) {
        val code = cleanSyncCode
        if (!isValidSyncCode(code)) {
            onComplete(Result.failure(Exception("Geen geldige gekoppelde kluis gevonden.")))
            return
        }
        val targetUrl = "$cleanDatabaseUrl/vaults/$code.json"
        if (!targetUrl.startsWith("https://", ignoreCase = true)) {
            onComplete(Result.failure(Exception("Onveilige database-URL.")))
            return
        }

        _isSyncing.value = true
        _lastErrorMessage.value = null
        scope.launch {
            val result = try {
                val responseCode = httpDelete(targetUrl)
                if (responseCode in 200..299 || responseCode == 404) {
                    _syncCode.value = ""
                    _lastSyncDate.value = null
                    _lastSyncSummary.value = "Cloud-kluis definitief verwijderd"
                    prefs.edit()
                        .remove(KEY_SYNC_CODE)
                        .remove(KEY_LAST_TIMESTAMP)
                        .putString(KEY_LAST_SUMMARY, "Cloud-kluis definitief verwijderd")
                        .apply()
                    Result.success("Cloud-kluis $code is definitief van de server verwijderd.")
                } else {
                    val err = "Verwijderen mislukt met HTTP code $responseCode."
                    _lastErrorMessage.value = err
                    Result.failure(Exception(err))
                }
            } catch (e: Exception) {
                _lastErrorMessage.value = e.localizedMessage
                Result.failure(e)
            } finally {
                _isSyncing.value = false
            }

            withContext(Dispatchers.Main) {
                onComplete(result)
            }
        }
    }

    // MARK: - Automatische Debounced Sync

    fun recordDeletedGameId(gameId: String) {
        val existing = prefs.getStringSet(KEY_DELETED_IDS, emptySet())?.toMutableSet() ?: mutableSetOf()
        existing.add(gameId)
        prefs.edit().putStringSet(KEY_DELETED_IDS, existing).apply()
        scheduleAutoSync()
    }

    fun scheduleAutoSync() {
        if (!isConnected || !_isAutoSyncEnabled.value) return

        autoSyncJob?.cancel()
        autoSyncJob = scope.launch {
            delay(1500)
            syncNow()
        }
    }

    fun syncNowIfNeeded() {
        if (isConnected && _isAutoSyncEnabled.value) {
            syncNow()
        }
    }

    fun syncNow(onComplete: ((Result<String>) -> Unit)? = null) {
        if (!isConnected) {
            onComplete?.invoke(Result.failure(Exception("Geen koppelcode ingesteld.")))
            return
        }

        val code = cleanSyncCode
        scope.launch {
            val result = executeFullSync(code)
            withContext(Dispatchers.Main) {
                onComplete?.invoke(result)
            }
        }
    }

    // MARK: - Volledige Tweewegs-synchronisatie

    private suspend fun executeFullSync(code: String): Result<String> {
        if (_isSyncing.value) {
            return Result.success("Synchronisatie al bezig...")
        }

        _isSyncing.value = true
        _lastErrorMessage.value = null

        return try {
            if (!isValidSyncCode(code)) {
                return Result.failure(Exception("Ongeldige koppelcode."))
            }
            val targetUrl = "$cleanDatabaseUrl/vaults/$code.json"
            if (!targetUrl.startsWith("https://", ignoreCase = true)) {
                return Result.failure(Exception("Alleen HTTPS-verbindingen zijn toegestaan."))
            }
            val remoteJson = httpGet(targetUrl)

            if (remoteJson == null || remoteJson == "null" || remoteJson.trim().isEmpty()) {
                // Online kluis bestaat nog niet: upload huidige lokale data
                performUpload(code)
            } else {
                // Parseer remote JSON en voeg samen
                val parsed = DataBackupManager.parseBackupJson(remoteJson)
                mergeWithLocalData(parsed, remoteJson)

                // Upload het samengevoegde resultaat terug
                performUpload(code)
            }
        } catch (e: Exception) {
            _lastErrorMessage.value = e.localizedMessage
            Result.failure(e)
        } finally {
            _isSyncing.value = false
        }
    }

    private fun mergeWithLocalData(cloudData: BackupParsedData, rawCloudJson: String) {
        val scoreManager = ScoreManager.getInstance(context)

        // 1. Tombstones (verwijderde game IDs)
        val localDeletedIds = prefs.getStringSet(KEY_DELETED_IDS, emptySet())?.toMutableSet() ?: mutableSetOf()
        try {
            val root = Json.parseToJsonElement(rawCloudJson).jsonObject
            root["deletedGameIds"]?.jsonArray?.forEach {
                it.jsonPrimitive.contentOrNull?.let { id -> localDeletedIds.add(id) }
            }
            prefs.edit().putStringSet(KEY_DELETED_IDS, localDeletedIds).apply()
        } catch (_: Exception) {}

        // 2. Spelersnamen samenvoegen
        val currentPlayers = scoreManager.fetchPlayerNames().toMutableSet()
        cloudData.playerNames.forEach { name ->
            val trimmed = name.trim()
            if (trimmed.isNotEmpty()) currentPlayers.add(trimmed)
        }

        // 3. Spellen samenvoegen
        val localGames = scoreManager.playedGames.value.filter { !localDeletedIds.contains(it.id) }
        val gamesMap = mutableMapOf<String, PlayedGame>()
        localGames.forEach { gamesMap[it.id] = it }

        cloudData.playedGames.forEach { cg ->
            if (!localDeletedIds.contains(cg.id) && !gamesMap.containsKey(cg.id)) {
                gamesMap[cg.id] = cg
            }
        }

        val mergedGames = gamesMap.values.sortedByDescending { it.timestamp }

        // 4. Scores samenvoegen
        val localScores = scoreManager.scores.value.filter { !localDeletedIds.contains(it.id) }
        val scoresMap = mutableMapOf<String, Score>()
        localScores.forEach { scoresMap[it.id] = it }

        cloudData.scores.forEach { cs ->
            if (!localDeletedIds.contains(cs.id) && !scoresMap.containsKey(cs.id)) {
                scoresMap[cs.id] = cs
            }
        }

        val mergedScores = scoresMap.values.sortedByDescending { it.timestamp }

        // 5. Tafelschikking bijwerken
        if (cloudData.tafelschikking.isNotEmpty() && scoreManager.getSavedTafelschikking().isEmpty()) {
            scoreManager.saveTafelschikking(cloudData.tafelschikking)
        }

        // 6. Opslaan in ScoreManager
        scoreManager.saveAllPlayerNames(currentPlayers.sorted())
        scoreManager.saveAllGames(mergedGames)
        scoreManager.saveAllScores(mergedScores)
        scoreManager.refresh()
    }

    private suspend fun performUpload(code: String): Result<String> {
        return try {
            val scoreManager = ScoreManager.getInstance(context)

            // Alleen spelers die actief zijn goedgekeurd voor synchronisatie
            val allPlayers = scoreManager.fetchPlayerNames()
            val playersToSync = allPlayers.filter { isPlayerSyncEnabled(it) }
            val syncedPlayerSet = playersToSync.map { it.lowercase(Locale.getDefault()) }.toSet()

            // Alleen potjes synchroniseren waarvan alle deelnemers geselecteerd zijn
            val gamesToSync = scoreManager.playedGames.value.filter { game ->
                val participants = game.playerNamesList.map { it.lowercase(Locale.getDefault()) }
                participants.isNotEmpty() && participants.all { syncedPlayerSet.contains(it) }
            }

            // Alleen scores van gesynchroniseerde spelers
            val scoresToSync = scoreManager.scores.value.filter { sc ->
                syncedPlayerSet.contains(sc.playerName.lowercase(Locale.getDefault()))
            }

            val tafelschikking = scoreManager.getSavedTafelschikking().filter { isPlayerSyncEnabled(it) }
            val localDeletedIds = prefs.getStringSet(KEY_DELETED_IDS, emptySet())?.toList() ?: emptyList()

            val now = System.currentTimeMillis()
            val appVersion = try {
                context.packageManager.getPackageInfo(context.packageName, 0).versionName ?: "1.3.9"
            } catch (_: Exception) {
                "1.3.9"
            }
            val payload = buildJsonObject {
                put("appVersion", appVersion)
                put("exportDate", isoFormat.format(Date(now)))
                put("lastUpdated", now)
                put("lastUpdatedDevice", "Android")

                put("playerNames", buildJsonArray {
                    playersToSync.forEach { add(JsonPrimitive(it)) }
                })
                put("tafelschikking", buildJsonArray {
                    tafelschikking.forEach { add(JsonPrimitive(it)) }
                })
                put("deletedGameIds", buildJsonArray {
                    localDeletedIds.forEach { add(JsonPrimitive(it)) }
                })

                // Volledige games
                put("playedGames", buildJsonArray {
                    gamesToSync.forEach { g ->
                        add(buildJsonObject {
                            put("id", g.id)
                            put("timestamp", g.timestamp)
                            put("date", isoFormat.format(Date(g.timestamp)))
                            put("gameName", g.gameName)
                            put("winner", g.winner)
                            put("scores", buildJsonArray {
                                g.scores.forEach { s ->
                                    add(buildJsonObject {
                                        put("playerName", s.playerName)
                                        put("score", s.score)
                                        put("isWinner", s.isWinner)
                                        put("juisteBalzakken", s.juisteBalzakken)
                                        put("fouteBalzakken", s.fouteBalzakken)
                                    })
                                }
                            })
                            g.teams?.let { teams ->
                                put("teams", buildJsonArray {
                                    teams.forEach { t ->
                                        add(buildJsonObject {
                                            put("teamName", t.teamName)
                                            put("score", t.score)
                                            put("isWinner", t.isWinner)
                                            put("playerNames", buildJsonArray {
                                                t.playerNames.forEach { add(JsonPrimitive(it)) }
                                            })
                                        })
                                    }
                                })
                            }
                            g.scoreProgression?.let { prog ->
                                put("scoreProgression", buildJsonArray {
                                    prog.forEach { p ->
                                        add(buildJsonObject {
                                            put("round", p.round)
                                            put("playerName", p.playerName)
                                            put("cumulativeScore", p.cumulativeScore)
                                        })
                                    }
                                })
                            }
                        })
                    }
                })

                // Scores
                put("scores", buildJsonArray {
                    scoresToSync.forEach { sc ->
                        add(buildJsonObject {
                            put("id", sc.id)
                            put("timestamp", sc.timestamp)
                            put("date", isoFormat.format(Date(sc.timestamp)))
                            put("gameName", sc.gameName)
                            put("playerName", sc.playerName)
                            put("score", sc.score)
                            put("isWinner", sc.isWinner)
                        })
                    }
                })
            }

            val jsonString = Json.encodeToString(JsonObject.serializer(), payload)
            val targetUrl = "$cleanDatabaseUrl/vaults/$code.json"
            val responseCode = httpPut(targetUrl, jsonString)

            if (responseCode in 200..299) {
                val summary = "Gesynchroniseerd: ${gamesToSync.size} potjes en ${playersToSync.size} spelers up-to-date."
                _lastSyncDate.value = now
                _lastSyncSummary.value = summary
                prefs.edit().putLong(KEY_LAST_TIMESTAMP, now).putString(KEY_LAST_SUMMARY, summary).apply()
                Result.success(summary)
            } else {
                val err = "Upload mislukt met HTTP code $responseCode. Controleer database-regels."
                _lastErrorMessage.value = err
                Result.failure(Exception(err))
            }
        } catch (e: Exception) {
            _lastErrorMessage.value = e.localizedMessage
            Result.failure(e)
        }
    }

    // MARK: - Eenvoudige HTTP Client

    private fun httpGet(urlString: String): String? {
        val url = URL(urlString)
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "GET"
            connectTimeout = 12000
            readTimeout = 12000
        }

        val code = conn.responseCode
        if (code in 200..299) {
            return conn.inputStream.bufferedReader().use(BufferedReader::readText)
        } else if (code == 404) {
            return null
        } else {
            throw Exception("Server gaf HTTP statuscode $code terug.")
        }
    }

    private fun httpPut(urlString: String, jsonBody: String): Int {
        val url = URL(urlString)
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "PUT"
            doOutput = true
            connectTimeout = 12000
            readTimeout = 12000
            setRequestProperty("Content-Type", "application/json; charset=UTF-8")
        }

        OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { writer ->
            writer.write(jsonBody)
            writer.flush()
        }

        return conn.responseCode
    }

    private fun httpDelete(urlString: String): Int {
        val url = URL(urlString)
        val conn = (url.openConnection() as HttpURLConnection).apply {
            requestMethod = "DELETE"
            connectTimeout = 12000
            readTimeout = 12000
        }
        return conn.responseCode
    }

    // MARK: - Testen van Database Verbinding (Veilig via /vaults/_ping.json)

    fun testConnection(onResult: (Boolean, String) -> Unit) {
        scope.launch {
            try {
                val testUrl = "$cleanDatabaseUrl/vaults/_ping.json"
                val url = URL(testUrl)
                val conn = (url.openConnection() as HttpURLConnection).apply {
                    requestMethod = "GET"
                    connectTimeout = 8000
                    readTimeout = 8000
                }

                val code = conn.responseCode
                withContext(Dispatchers.Main) {
                    when (code) {
                        200 -> onResult(true, "Verbinding met Firebase Realtime Database is geslaagd! (HTTP 200)")
                        401, 403 -> onResult(false, "Toegang geweigerd (HTTP $code). Controleer de Firebase Security Rules.")
                        else -> onResult(false, "Server gaf HTTP statuscode $code terug.")
                    }
                }
            } catch (e: Exception) {
                withContext(Dispatchers.Main) {
                    onResult(false, "Verbindingsfout: ${e.localizedMessage ?: "Onbekende fout"}")
                }
            }
        }
    }
}
