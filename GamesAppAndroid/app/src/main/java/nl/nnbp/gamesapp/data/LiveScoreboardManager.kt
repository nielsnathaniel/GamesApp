package nl.nnbp.gamesapp.data

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import kotlinx.coroutines.*
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import nl.nnbp.gamesapp.data.model.ActiveGameSession
import java.io.BufferedReader
import java.io.InputStreamReader
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.security.SecureRandom
import java.util.Locale

@Serializable
data class LiveScoreboardPlayer(
    val name: String,
    val score: Int = 0,
    val subtitle: String? = null
)

@Serializable
data class LiveScoreboardPayload(
    val appVersion: String = "2.0",
    val lastUpdated: Long = System.currentTimeMillis(),
    val roomCode: String = "",
    val hostDeviceName: String = "",
    val isActive: Boolean = true,
    val gameName: String = "",
    val currentRound: Int = 1,
    val summary: String = "",
    val isLowestScoreWins: Boolean = false,
    val players: List<LiveScoreboardPlayer> = emptyList(),
    val dealerIndex: Int = 0,
    val starterIndex: Int = 1,
    val turnDirectionClockwise: Boolean = true,
    val isGameFinished: Boolean = false,
    val winnerName: String? = null
) {
    val safeDealerName: String?
        get() {
            if (players.isEmpty()) return null
            val idx = ((dealerIndex % players.size) + players.size) % players.size
            return players[idx].name
        }

    val safeStarterName: String?
        get() {
            if (players.isEmpty()) return null
            val idx = ((starterIndex % players.size) + players.size) % players.size
            return players[idx].name
        }

    val safeNextAfterStarterName: String?
        get() {
            if (players.size < 2) return null
            val step = if (turnDirectionClockwise) 1 else -1
            val idx = (((starterIndex + step) % players.size) + players.size) % players.size
            return players[idx].name
        }

    val sortedRanking: List<LiveScoreboardPlayer>
        get() = if (isLowestScoreWins) {
            players.sortedWith(compareBy<LiveScoreboardPlayer> { it.score }.thenBy { it.name.lowercase(Locale.getDefault()) })
        } else {
            players.sortedWith(compareByDescending<LiveScoreboardPlayer> { it.score }.thenBy { it.name.lowercase(Locale.getDefault()) })
        }
}

class LiveScoreboardManager private constructor(private val context: Context) {

    companion object {
        private const val DATABASE_URL = "https://gamesapp-858bc-default-rtdb.europe-west1.firebasedatabase.app"
        private const val PREFS_NAME = "live_scoreboard_prefs_v1"
        private const val KEY_LAST_VIEWER_CODE = "last_viewer_code"
        private val ROOM_CODE_REGEX = Regex("^LIVE-[A-Z0-9][A-Z0-9-]{2,25}$")
        private val secureRandom = SecureRandom()

        fun normalizeRoomCode(raw: String): String {
            val cleaned = raw.trim().uppercase(Locale.getDefault())
                .replace(" ", "")
                .replace("_", "-")
            if (cleaned.isEmpty()) return ""
            if (cleaned.startsWith("LIVE-")) return cleaned
            return "LIVE-${cleaned.replace("-", "")}"
        }

        fun shortDisplayCode(fullCode: String): String {
            return if (fullCode.startsWith("LIVE-")) fullCode.removePrefix("LIVE-") else fullCode
        }

        fun isValidRoomCode(fullCode: String): Boolean {
            if (!ROOM_CODE_REGEX.matches(fullCode)) return false
            return !fullCode.endsWith("-") && !fullCode.contains("--")
        }

        private fun generateRoomCode(): String {
            val alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
            val sb = StringBuilder("LIVE-")
            repeat(4) {
                sb.append(alphabet[secureRandom.nextInt(alphabet.length)])
            }
            return sb.toString()
        }

        fun isLowestScoreWins(gameName: String): Boolean {
            val lower = gameName.lowercase(Locale.getDefault())
            val lowestGames = listOf(
                "beverbende", "take 5", "l.a.m.a", "valse motten",
                "lama cadabra", "balzakken", "pig hole", "bokken schieten",
                "jokeren", "schoppenvrouwen", "schoppen vrouwen", "janken"
            )
            return lowestGames.any { lower.contains(it) }
        }

        fun extractScores(
            playerNames: List<String>,
            gameName: String,
            stateData: Map<String, String>
        ): List<Int> {
            val count = playerNames.size
            if (count == 0) return emptyList()

            if (gameName.lowercase(Locale.getDefault()).contains("crok") && count == 2) {
                val sw = stateData["setPointsWit"]?.toIntOrNull()
                val sz = stateData["setPointsZwart"]?.toIntOrNull()
                if (sw != null && sz != null) return listOf(sw, sz)
                val wSets = stateData["setsWonWit"]?.toIntOrNull()
                val zSets = stateData["setsWonZwart"]?.toIntOrNull()
                if (wSets != null && zSets != null) return listOf(wSets, zSets)
            }

            val candidateKeys = listOf(
                "totaalScores", "totaleScores", "scores", "punten",
                "munten", "gewonnenPotjes", "totaal", "eindscore",
                "strafpunten", "rondeScores", "score"
            )
            for (key in candidateKeys) {
                val raw = stateData[key]
                if (!raw.isNullOrBlank()) {
                    val parsed = parseCommaInts(raw)
                    if (parsed.size == count) return parsed
                }
            }

            val indexed = mutableListOf<Int>()
            for (i in 0 until count) {
                val v = stateData["score_$i"]?.toIntOrNull()
                    ?: stateData["p$i"]?.toIntOrNull()
                    ?: stateData["speler_$i"]?.toIntOrNull()
                if (v != null) indexed.add(v)
            }
            if (indexed.size == count) return indexed

            for ((key, value) in stateData) {
                val lk = key.lowercase(Locale.getDefault())
                if (lk.contains("ronde") || lk.contains("index") || lk.contains("limiet") || lk.contains("doel")) continue
                val parsed = parseCommaInts(value)
                if (parsed.size == count) return parsed
            }

            return List(count) { 0 }
        }

        private fun parseCommaInts(raw: String): List<Int> {
            val cleaned = raw.replace("[", "").replace("]", "").trim()
            if (cleaned.isEmpty()) return emptyList()
            val parts = cleaned.split(",").map { it.trim() }.filter { it.isNotEmpty() }
            val ints = parts.mapNotNull { it.toIntOrNull() }
            return if (ints.size == parts.size) ints else emptyList()
        }

        @Volatile
        private var INSTANCE: LiveScoreboardManager? = null

        fun initialize(context: Context): LiveScoreboardManager {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: LiveScoreboardManager(context.applicationContext).also { INSTANCE = it }
            }
        }

        fun getInstance(context: Context? = null): LiveScoreboardManager {
            return INSTANCE ?: synchronized(this) {
                if (INSTANCE == null && context != null) {
                    INSTANCE = LiveScoreboardManager(context.applicationContext)
                }
                INSTANCE ?: throw IllegalStateException("LiveScoreboardManager must be initialized")
            }
        }
    }

    private val prefs: SharedPreferences = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    private val json = Json { ignoreUnknownKeys = true; isLenient = true; encodeDefaults = true }
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    // Host status
    private val _isHosting = MutableStateFlow(false)
    val isHosting: StateFlow<Boolean> = _isHosting.asStateFlow()

    private val _hostRoomCode = MutableStateFlow("")
    val hostRoomCode: StateFlow<String> = _hostRoomCode.asStateFlow()

    private val _currentHostPayload = MutableStateFlow<LiveScoreboardPayload?>(null)
    val currentHostPayload: StateFlow<LiveScoreboardPayload?> = _currentHostPayload.asStateFlow()

    private val _hostError = MutableStateFlow<String?>(null)
    val hostError: StateFlow<String?> = _hostError.asStateFlow()

    private val _lastHostPushTime = MutableStateFlow<Long?>(null)
    val lastHostPushTime: StateFlow<Long?> = _lastHostPushTime.asStateFlow()

    private val _dealerIndex = MutableStateFlow(0)
    val dealerIndex: StateFlow<Int> = _dealerIndex.asStateFlow()

    private val _starterIndex = MutableStateFlow(1)
    val starterIndex: StateFlow<Int> = _starterIndex.asStateFlow()

    private val _turnDirectionClockwise = MutableStateFlow(true)
    val turnDirectionClockwise: StateFlow<Boolean> = _turnDirectionClockwise.asStateFlow()

    private val _autoRotateOnNextRound = MutableStateFlow(true)
    val autoRotateOnNextRound: StateFlow<Boolean> = _autoRotateOnNextRound.asStateFlow()

    private val _manualLobbyPlayers = MutableStateFlow<List<String>>(emptyList())
    val manualLobbyPlayers: StateFlow<List<String>> = _manualLobbyPlayers.asStateFlow()

    // Viewer status (2e scherm)
    private val _isViewing = MutableStateFlow(false)
    val isViewing: StateFlow<Boolean> = _isViewing.asStateFlow()

    private val _isConnectingViewer = MutableStateFlow(false)
    val isConnectingViewer: StateFlow<Boolean> = _isConnectingViewer.asStateFlow()

    private val _viewerRoomCode = MutableStateFlow(prefs.getString(KEY_LAST_VIEWER_CODE, "") ?: "")
    val viewerRoomCode: StateFlow<String> = _viewerRoomCode.asStateFlow()

    private val _remotePayload = MutableStateFlow<LiveScoreboardPayload?>(null)
    val remotePayload: StateFlow<LiveScoreboardPayload?> = _remotePayload.asStateFlow()

    private val _viewerError = MutableStateFlow<String?>(null)
    val viewerError: StateFlow<String?> = _viewerError.asStateFlow()

    private var lastBroadcastGameName: String = ""
    private var lastBroadcastRound: Int = 0
    private var hostPushJob: Job? = null
    private var viewerPollJob: Job? = null

    init {
        try {
            _manualLobbyPlayers.value = ScoreManager.getInstance(context).getSavedTafelschikking()
        } catch (_: Exception) {
        }
    }

    // MARK: - Host Modus

    fun startHosting() {
        val code = generateRoomCode()
        _hostRoomCode.value = code
        _isHosting.value = true
        _hostError.value = null
        lastBroadcastGameName = ""
        lastBroadcastRound = 0

        val active = try {
            ActiveGameManager.getInstance(context).activeSession.value
        } catch (_: Exception) {
            null
        }

        if (active != null) {
            publishFromActiveSession(active, immediate = true)
        } else {
            val seating = try {
                ScoreManager.getInstance(context).getSavedTafelschikking()
            } catch (_: Exception) {
                emptyList()
            }
            val players = _manualLobbyPlayers.value.ifEmpty { seating }
            _manualLobbyPlayers.value = players
            ensureValidTurnIndices(players.size)

            val payload = LiveScoreboardPayload(
                appVersion = "2.0",
                lastUpdated = System.currentTimeMillis(),
                roomCode = code,
                hostDeviceName = "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
                isActive = true,
                gameName = if (players.isEmpty()) "Wachten op spel..." else "Klaar om te starten",
                currentRound = 1,
                summary = if (players.isEmpty()) {
                    "Start een spel op telefoon 1 om de live stand te tonen"
                } else {
                    "Volgorde geladen • Start een spel om scores live te volgen"
                },
                isLowestScoreWins = false,
                players = players.map { LiveScoreboardPlayer(name = it, score = 0) },
                dealerIndex = _dealerIndex.value,
                starterIndex = _starterIndex.value,
                turnDirectionClockwise = _turnDirectionClockwise.value,
                isGameFinished = false,
                winnerName = null
            )
            _currentHostPayload.value = payload
            pushHostPayload(payload, immediate = true)
        }
    }

    fun stopHosting() {
        val codeToDelete = _hostRoomCode.value
        hostPushJob?.cancel()
        _isHosting.value = false
        _hostRoomCode.value = ""
        _currentHostPayload.value = null
        _hostError.value = null

        if (isValidRoomCode(codeToDelete)) {
            scope.launch {
                try {
                    val conn = (URL("$DATABASE_URL/vaults/$codeToDelete.json").openConnection() as HttpURLConnection).apply {
                        requestMethod = "DELETE"
                        connectTimeout = 8000
                        readTimeout = 8000
                    }
                    conn.responseCode
                    conn.disconnect()
                } catch (_: Exception) {
                }
            }
        }
    }

    fun setAutoRotateOnNextRound(enabled: Boolean) {
        _autoRotateOnNextRound.value = enabled
    }

    fun updateLobbyPlayers(names: List<String>) {
        val cleaned = names.map { it.trim() }.filter { it.isNotEmpty() }
        _manualLobbyPlayers.value = cleaned
        ensureValidTurnIndices(cleaned.size)
        if (!_isHosting.value) return

        val hasActive = try {
            ActiveGameManager.getInstance(context).activeSession.value != null
        } catch (_: Exception) {
            false
        }
        val current = _currentHostPayload.value
        if (current != null && !hasActive) {
            val updated = current.copy(
                players = cleaned.map { LiveScoreboardPlayer(name = it, score = 0) },
                gameName = if (cleaned.isEmpty()) "Wachten op spel..." else "Klaar om te starten",
                summary = if (cleaned.isEmpty()) {
                    "Start een spel op telefoon 1 om de live stand te tonen"
                } else {
                    "${cleaned.size} spelers aan tafel"
                },
                dealerIndex = _dealerIndex.value,
                starterIndex = _starterIndex.value,
                turnDirectionClockwise = _turnDirectionClockwise.value,
                lastUpdated = System.currentTimeMillis()
            )
            _currentHostPayload.value = updated
            pushHostPayload(updated, immediate = true)
        }
    }

    // MARK: - Deler & Starter

    private val currentPlayerCount: Int
        get() {
            val p = _currentHostPayload.value?.players
            return if (!p.isNullOrEmpty()) p.size else _manualLobbyPlayers.value.size
        }

    fun setDealer(index: Int) {
        val count = currentPlayerCount
        if (count <= 0) return
        val safe = ((index % count) + count) % count
        _dealerIndex.value = safe
        if (count >= 2) {
            val step = if (_turnDirectionClockwise.value) 1 else -1
            _starterIndex.value = (((safe + step) % count) + count) % count
        } else {
            _starterIndex.value = 0
        }
        republishTurnState()
    }

    fun setStarter(index: Int) {
        val count = currentPlayerCount
        if (count <= 0) return
        _starterIndex.value = ((index % count) + count) % count
        republishTurnState()
    }

    fun rotateDealerAndStarter() {
        val count = currentPlayerCount
        if (count <= 0) return
        val step = if (_turnDirectionClockwise.value) 1 else -1
        val nextDealer = (((_dealerIndex.value + step) % count) + count) % count
        var nextStarter = (((_starterIndex.value + step) % count) + count) % count
        if (count >= 2 && nextDealer == nextStarter) {
            nextStarter = (((nextDealer + step) % count) + count) % count
        }
        _dealerIndex.value = nextDealer
        _starterIndex.value = nextStarter
        republishTurnState()
    }

    fun randomizeStarterAndDealer() {
        val count = currentPlayerCount
        if (count <= 0) return
        val randomStarter = secureRandom.nextInt(count)
        _starterIndex.value = randomStarter
        if (count >= 2) {
            val backStep = if (_turnDirectionClockwise.value) -1 else 1
            _dealerIndex.value = (((randomStarter + backStep) % count) + count) % count
        } else {
            _dealerIndex.value = 0
        }
        republishTurnState()
    }

    fun toggleTurnDirection() {
        val newDir = !_turnDirectionClockwise.value
        _turnDirectionClockwise.value = newDir
        val count = currentPlayerCount
        if (count >= 2) {
            val step = if (newDir) 1 else -1
            _starterIndex.value = (((_dealerIndex.value + step) % count) + count) % count
        }
        republishTurnState()
    }

    private fun ensureValidTurnIndices(playerCount: Int) {
        if (playerCount <= 0) {
            _dealerIndex.value = 0
            _starterIndex.value = 0
            return
        }
        val d = ((_dealerIndex.value % playerCount) + playerCount) % playerCount
        _dealerIndex.value = d
        if (playerCount >= 2) {
            var s = ((_starterIndex.value % playerCount) + playerCount) % playerCount
            if (s == d) {
                val step = if (_turnDirectionClockwise.value) 1 else -1
                s = (((d + step) % playerCount) + playerCount) % playerCount
            }
            _starterIndex.value = s
        } else {
            _starterIndex.value = 0
        }
    }

    private fun republishTurnState() {
        val current = _currentHostPayload.value ?: return
        if (!_isHosting.value) return
        val updated = current.copy(
            dealerIndex = _dealerIndex.value,
            starterIndex = _starterIndex.value,
            turnDirectionClockwise = _turnDirectionClockwise.value,
            lastUpdated = System.currentTimeMillis()
        )
        _currentHostPayload.value = updated
        pushHostPayload(updated, immediate = true)
    }

    // MARK: - Automatische Hook vanuit ActiveGameManager & ScoreManager

    fun publishFromActiveSession(session: ActiveGameSession, immediate: Boolean = false) {
        if (!_isHosting.value || _hostRoomCode.value.isEmpty()) return

        val orderedNames = orderPlayersBySeatingIfMatching(session.playerNames)
        val extracted = extractScores(session.playerNames, session.gameName, session.stateData)
        val scoreByName = session.playerNames.zip(extracted).toMap()

        val players = orderedNames.map { name ->
            LiveScoreboardPlayer(name = name, score = scoreByName[name] ?: 0)
        }

        if (session.gameName != lastBroadcastGameName) {
            lastBroadcastGameName = session.gameName
            lastBroadcastRound = session.currentRound
            ensureValidTurnIndices(players.size)
        } else if (session.currentRound > lastBroadcastRound && _autoRotateOnNextRound.value && players.size >= 2) {
            val diff = session.currentRound - lastBroadcastRound
            val step = (if (_turnDirectionClockwise.value) 1 else -1) * diff
            _dealerIndex.value = (((_dealerIndex.value + step) % players.size) + players.size) % players.size
            _starterIndex.value = (((_starterIndex.value + step) % players.size) + players.size) % players.size
            lastBroadcastRound = session.currentRound
        } else {
            lastBroadcastRound = session.currentRound
            ensureValidTurnIndices(players.size)
        }

        val payload = LiveScoreboardPayload(
            appVersion = "2.0",
            lastUpdated = System.currentTimeMillis(),
            roomCode = _hostRoomCode.value,
            hostDeviceName = "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
            isActive = true,
            gameName = session.gameName,
            currentRound = maxOf(1, session.currentRound),
            summary = session.summary,
            isLowestScoreWins = isLowestScoreWins(session.gameName),
            players = players,
            dealerIndex = _dealerIndex.value,
            starterIndex = _starterIndex.value,
            turnDirectionClockwise = _turnDirectionClockwise.value,
            isGameFinished = false,
            winnerName = null
        )

        _currentHostPayload.value = payload
        pushHostPayload(payload, immediate = immediate)
    }

    fun publishFinishedGame(
        gameName: String,
        playerScores: List<Pair<String, Int>>,
        winnerName: String,
        isLowestScoreWins: Boolean
    ) {
        if (!_isHosting.value || _hostRoomCode.value.isEmpty()) return
        val players = playerScores.map { LiveScoreboardPlayer(name = it.first, score = it.second) }
        ensureValidTurnIndices(players.size)

        val payload = LiveScoreboardPayload(
            appVersion = "2.0",
            lastUpdated = System.currentTimeMillis(),
            roomCode = _hostRoomCode.value,
            hostDeviceName = "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
            isActive = true,
            gameName = gameName,
            currentRound = maxOf(1, lastBroadcastRound),
            summary = "Afgelopen! Winnaar: $winnerName",
            isLowestScoreWins = isLowestScoreWins,
            players = players,
            dealerIndex = _dealerIndex.value,
            starterIndex = _starterIndex.value,
            turnDirectionClockwise = _turnDirectionClockwise.value,
            isGameFinished = true,
            winnerName = winnerName
        )
        _currentHostPayload.value = payload
        pushHostPayload(payload, immediate = true)
    }

    private fun orderPlayersBySeatingIfMatching(names: List<String>): List<String> {
        val seating = try {
            ScoreManager.getInstance(context).getSavedTafelschikking()
        } catch (_: Exception) {
            emptyList()
        }
        if (seating.isEmpty() || seating.size < names.size) return names
        val lowerSet = names.map { it.lowercase(Locale.getDefault()) }.toSet()
        val filtered = seating.filter { lowerSet.contains(it.lowercase(Locale.getDefault())) }
        return if (filtered.size == names.size) filtered else names
    }

    private fun pushHostPayload(payload: LiveScoreboardPayload, immediate: Boolean) {
        hostPushJob?.cancel()
        hostPushJob = scope.launch {
            if (!immediate) delay(350L)
            if (!isValidRoomCode(payload.roomCode)) return@launch
            try {
                val body = json.encodeToString(payload)
                val conn = (URL("$DATABASE_URL/vaults/${payload.roomCode}.json").openConnection() as HttpURLConnection).apply {
                    requestMethod = "PUT"
                    doOutput = true
                    connectTimeout = 10000
                    readTimeout = 10000
                    setRequestProperty("Content-Type", "application/json; charset=UTF-8")
                }
                OutputStreamWriter(conn.outputStream, Charsets.UTF_8).use { it.write(body) }
                val code = conn.responseCode
                conn.disconnect()
                if (code in 200..299) {
                    _hostError.value = null
                    _lastHostPushTime.value = System.currentTimeMillis()
                } else {
                    _hostError.value = "Serverfout (HTTP $code)"
                }
            } catch (e: Exception) {
                _hostError.value = "Verbindingsfout: ${e.localizedMessage ?: "onbekend"}"
            }
        }
    }

    // MARK: - Kijker Modus (2e Scherm)

    fun startViewing(rawCode: String) {
        val normalized = normalizeRoomCode(rawCode)
        if (!isValidRoomCode(normalized)) {
            _viewerError.value = "Ongeldige code. Vul de 4 tekens van telefoon 1 in (bijv. 7K4M)."
            return
        }

        stopViewing(clearCode = false)
        _viewerRoomCode.value = normalized
        _viewerError.value = null
        _isViewing.value = true
        _isConnectingViewer.value = true
        prefs.edit().putString(KEY_LAST_VIEWER_CODE, normalized).apply()

        viewerPollJob = scope.launch {
            while (isActive && _isViewing.value) {
                fetchViewerPayloadSuspend(normalized)
                delay(1500L)
            }
        }
    }

    fun refreshViewerNow() {
        val code = _viewerRoomCode.value
        if (!_isViewing.value || !isValidRoomCode(code)) return
        scope.launch {
            fetchViewerPayloadSuspend(code)
        }
    }

    fun stopViewing(clearCode: Boolean = false) {
        viewerPollJob?.cancel()
        viewerPollJob = null
        _isViewing.value = false
        _isConnectingViewer.value = false
        _remotePayload.value = null
        _viewerError.value = null
        if (clearCode) {
            _viewerRoomCode.value = ""
        }
    }

    private fun fetchViewerPayloadSuspend(code: String) {
        try {
            val conn = (URL("$DATABASE_URL/vaults/$code.json").openConnection() as HttpURLConnection).apply {
                requestMethod = "GET"
                connectTimeout = 8000
                readTimeout = 8000
                useCaches = false
            }
            val status = conn.responseCode
            val raw = if (status in 200..299) {
                BufferedReader(InputStreamReader(conn.inputStream, Charsets.UTF_8)).use { it.readText() }
            } else {
                ""
            }
            conn.disconnect()

            _isConnectingViewer.value = false
            if (!_isViewing.value) return

            if (status >= 400) {
                _viewerError.value = "Serverfout (HTTP $status)"
                return
            }

            val trimmed = raw.trim()
            if (trimmed.isEmpty() || trimmed == "null") {
                _viewerError.value = "Geen actieve uitzending voor code ${shortDisplayCode(code)} (of uitzending gestopt)."
                _remotePayload.value = null
                return
            }

            val decoded = json.decodeFromString<LiveScoreboardPayload>(trimmed)
            if (_remotePayload.value?.lastUpdated != decoded.lastUpdated) {
                _remotePayload.value = decoded
            }
            _viewerError.value = null
        } catch (e: Exception) {
            _isConnectingViewer.value = false
            _viewerError.value = "Geen verbinding: ${e.localizedMessage ?: "controleer internet"}"
        }
    }
}
