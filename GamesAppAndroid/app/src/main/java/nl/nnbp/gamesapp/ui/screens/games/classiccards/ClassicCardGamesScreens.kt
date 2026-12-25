package nl.nnbp.gamesapp.ui.screens.games.classiccards

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.GameLogoImage
import nl.nnbp.gamesapp.ui.components.LiveGameLeadCard
import nl.nnbp.gamesapp.ui.components.PuntenWijzigenDialog
import nl.nnbp.gamesapp.ui.components.SavedPlayersQuickChips
import nl.nnbp.gamesapp.ui.screens.games.SnelleEindscoreScreen
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

private val JokerenGreen = Color(0xFF1B8A5A)
private val AmerikaansIndigo = Color(0xFF3F51B5)
private val SchoppenPurple = Color(0xFF7B1FA2)

// ============================================================================
// 1. JOKEREN (Klassiek Nederlands Jokeren / Rummy)
// ============================================================================

private data class JokerenRoundLog(
    val roundNumber: Int,
    val roundScores: List<Int>,
    val outIdx: Int?,
    val doubled: Boolean
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun JokerenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Jokeren", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(2, 6) else 4) }
    var endMode by remember { mutableStateOf(if (isResume && session != null) session.stateData["endMode"] ?: "limiet" else "limiet") }
    var penaltyLimit by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["strafLimiet"]?.toIntOrNull() ?: 100 else 100) }
    var targetRounds by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelRondes"]?.toIntOrNull() ?: 7 else 7) }
    var aceValue by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["aasWaarde"]?.toIntOrNull() ?: 15 else 15) }
    var jokerValue by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["jokerWaarde"]?.toIntOrNull() ?: 25 else 25) }

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 6) {
                add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
            }
        }
    }
    val totalScores = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) {
                session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() }
            } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val roundPoints = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    val cardLogs = remember { mutableStateListOf<String>().apply { repeat(6) { add("") } } }

    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var selectedPlayerIdx by remember { mutableIntStateOf(0) }
    var outPlayerIdx by remember { mutableStateOf<Int?>(null) }
    var doubledHandOut by remember { mutableStateOf(false) }
    var useDirectInput by remember { mutableStateOf(false) }
    val roundHistory = remember { mutableStateListOf<JokerenRoundLog>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> = (0 until playerCount).map { i ->
        playerNames[i].trim().ifEmpty { "Speler ${i + 1}" }
    }

    fun effectiveRoundScore(idx: Int): Int {
        if (outPlayerIdx == idx) return 0
        val base = roundPoints[idx].coerceAtLeast(0)
        return if (doubledHandOut) base * 2 else base
    }

    fun saveSession() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val bestIdx = scoresNow.indices.minByOrNull { scoresNow[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Jokeren",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • Leider: ${names.getOrElse(bestIdx) { "-" }} (${scoresNow.getOrElse(bestIdx) { 0 }} pt)",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "endMode" to endMode,
                "strafLimiet" to "$penaltyLimit",
                "doelRondes" to "$targetRounds",
                "aasWaarde" to "$aceValue",
                "jokerWaarde" to "$jokerValue",
                "totaalScores" to scoresNow.joinToString(",")
            )
        )
    }

    fun finishGameNow() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val minScore = scoresNow.minOrNull() ?: 0
        val winIdx = scoresNow.indexOfFirst { it == minScore }.coerceAtLeast(0)
        val winnerName = names[winIdx]
        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = scoresNow[i], isWinner = i == winIdx)
        }.sortedBy { it.score }

        scoreManager.saveGame("Jokeren", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Jokeren",
            playerNames = activeNames(),
            isLowestScoreWins = true,
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Jokeren",
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1",
            scores = scores,
            onFinish = { winnerScores = null; onNavigateBack() }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GameLogoImage(gameType = GameType.JOKEREN, size = 32.dp, cornerRadius = 8.dp)
                        Text("Jokeren", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showRules = true }) {
                        Icon(Icons.Default.Info, contentDescription = "Spelregels")
                    }
                    if (isStarted) {
                        IconButton(onClick = { showHistory = true }) {
                            Icon(Icons.Default.History, contentDescription = "Historie")
                        }
                        IconButton(onClick = { showEditScores = true }) {
                            Icon(Icons.Default.Edit, contentDescription = "Stand wijzigen")
                        }
                    }
                }
            )
        }
    ) { padding ->
        if (!isStarted) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(
                        selected = !isQuickScoreMode,
                        onClick = { isQuickScoreMode = false },
                        label = { Text("Per Ronde") },
                        modifier = Modifier.weight(1f)
                    )
                    FilterChip(
                        selected = isQuickScoreMode,
                        onClick = { isQuickScoreMode = true },
                        label = { Text("Snelle Eindscore") },
                        modifier = Modifier.weight(1f)
                    )
                }

                if (!isQuickScoreMode) {
                    Card(shape = RoundedCornerShape(14.dp)) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Text("Einde van het spel", fontWeight = FontWeight.Bold)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                listOf("limiet" to "Limiet", "rondes" to "Rondes", "vrij" to "Vrij").forEach { (k, label) ->
                                    FilterChip(
                                        selected = endMode == k,
                                        onClick = { endMode = k },
                                        label = { Text(label, fontSize = 12.sp) },
                                        modifier = Modifier.weight(1f)
                                    )
                                }
                            }
                            if (endMode == "limiet") {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(100, 150, 200, 250).forEach { opt ->
                                        FilterChip(
                                            selected = penaltyLimit == opt,
                                            onClick = { penaltyLimit = opt },
                                            label = { Text("$opt pt", fontSize = 12.sp) },
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            } else if (endMode == "rondes") {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(5, 7, 10).forEach { opt ->
                                        FilterChip(
                                            selected = targetRounds == opt,
                                            onClick = { targetRounds = opt },
                                            label = { Text("$opt rondes", fontSize = 12.sp) },
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            }

                            HorizontalDivider()
                            Text("Kaartwaarden (huisregels)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                Text("Aas:", fontSize = 13.sp)
                                listOf(10, 11, 15).forEach { v ->
                                    FilterChip(selected = aceValue == v, onClick = { aceValue = v }, label = { Text("$v pt") })
                                }
                            }
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                Text("Joker:", fontSize = 13.sp)
                                listOf(25, 50).forEach { v ->
                                    FilterChip(selected = jokerValue == v, onClick = { jokerValue = v }, label = { Text("$v pt") })
                                }
                            }
                        }
                    }
                }

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    for (n in 2..6) {
                        FilterChip(
                            selected = playerCount == n,
                            onClick = { playerCount = n },
                            label = { Text("$n") },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                SavedPlayersQuickChips(
                    selectedPlayers = (0 until playerCount).map { playerNames[it] }.filter { it.isNotBlank() },
                    onTogglePlayer = { chosen ->
                        val existingIdx = (0 until playerCount).firstOrNull { playerNames[it].equals(chosen, ignoreCase = true) }
                        if (existingIdx != null) {
                            playerNames[existingIdx] = ""
                        } else {
                            val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                            if (emptyIdx != null) playerNames[emptyIdx] = chosen
                        }
                    }
                )

                for (i in 0 until playerCount) {
                    OutlinedTextField(
                        value = playerNames[i],
                        onValueChange = { playerNames[i] = it },
                        label = { Text("Speler ${i + 1}") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                Button(
                    onClick = {
                        if (isQuickScoreMode) {
                            startQuickScore = true
                        } else {
                            for (i in 0 until 6) {
                                totalScores[i] = 0
                                roundPoints[i] = 0
                                cardLogs[i] = ""
                            }
                            currentRound = 1
                            selectedPlayerIdx = 0
                            outPlayerIdx = null
                            doubledHandOut = false
                            roundHistory.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = JokerenGreen)
                ) {
                    Icon(Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(if (isQuickScoreMode) "Start Snelle Eindscore" else "Start Jokeren", fontWeight = FontWeight.Bold)
                }
            }
        } else {
            val names = activeNames()
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text("Ronde $currentRound", fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        val sub = when (endMode) {
                            "limiet" -> "Limiet: $penaltyLimit pt • Laagste wint"
                            "rondes" -> "Ronde $currentRound van $targetRounds • Laagste wint"
                            else -> "Vrij spelen • Laagste wint"
                        }
                        Text(sub, fontSize = 12.sp, color = Color.Gray)
                    }
                    OutlinedButton(onClick = { finishGameNow() }) {
                        Text("Beëindig", color = Color(0xFFD32F2F))
                    }
                }

                LiveGameLeadCard(
                    playerScores = names.mapIndexed { i, n -> n to totalScores[i] },
                    isLowestScoreWins = true
                )

                // In 1x uit toggle
                Card(shape = RoundedCornerShape(12.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("In één keer uit (×2 strafpunten)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                            Text("Strafpunten van overige spelers tellen dubbel", fontSize = 11.sp, color = Color.Gray)
                        }
                        Switch(checked = doubledHandOut, onCheckedChange = { doubledHandOut = it })
                    }
                }

                // Spelersstrip
                Row(
                    modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    names.forEachIndexed { idx, name ->
                        val selected = selectedPlayerIdx == idx
                        val eff = effectiveRoundScore(idx)
                        val isOut = outPlayerIdx == idx
                        Card(
                            modifier = Modifier.widthIn(min = 104.dp).clickable { selectedPlayerIdx = idx },
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(
                                containerColor = if (selected) JokerenGreen else MaterialTheme.colorScheme.surfaceVariant
                            ),
                            border = if (selected) BorderStroke(2.dp, JokerenGreen) else null
                        ) {
                            Column(
                                modifier = Modifier.padding(10.dp),
                                horizontalAlignment = Alignment.CenterHorizontally
                            ) {
                                Text(
                                    if (isOut) "$name ✓" else name,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 13.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                                Text(
                                    "${totalScores[idx]} pt",
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 18.sp,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                                Text(
                                    if (isOut) "UIT (0 pt)" else "+$eff pt",
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = if (selected) Color.White.copy(alpha = 0.9f) else if (isOut) SuccessGreen else AccentOrange
                                )
                            }
                        }
                    }
                }

                // Kaarten vs Direct
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !useDirectInput, onClick = { useDirectInput = false }, label = { Text("Kaarten-teller") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = useDirectInput, onClick = { useDirectInput = true }, label = { Text("Directe punten") }, modifier = Modifier.weight(1f))
                }

                // Invoerkaart voor geselecteerde speler
                val idx = selectedPlayerIdx.coerceIn(0, playerCount - 1)
                val isOut = outPlayerIdx == idx
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 18.sp)
                                Text(
                                    if (isOut) "Uitgegaan deze ronde! (0 pt)" else "Strafpunten: +${effectiveRoundScore(idx)} pt${if (doubledHandOut) " (×2)" else ""}",
                                    fontSize = 12.sp,
                                    color = if (isOut) SuccessGreen else Color.Gray
                                )
                            }
                            Button(
                                onClick = {
                                    if (isOut) {
                                        outPlayerIdx = null
                                    } else {
                                        outPlayerIdx = idx
                                        roundPoints[idx] = 0
                                        cardLogs[idx] = ""
                                    }
                                },
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = if (isOut) SuccessGreen else SuccessGreen.copy(alpha = 0.16f),
                                    contentColor = if (isOut) Color.White else SuccessGreen
                                )
                            ) {
                                Text(if (isOut) "Uit! ✓" else "Uit (0 pt)", fontWeight = FontWeight.Bold)
                            }
                        }

                        if (!isOut) {
                            if (!useDirectInput) {
                                val rows = listOf(
                                    listOf("2" to 2, "3" to 3, "4" to 4, "5" to 5),
                                    listOf("6" to 6, "7" to 7, "8" to 8, "9" to 9),
                                    listOf("10" to 10, "B/V/H (+10)" to 10),
                                    listOf("Aas (+$aceValue)" to aceValue, "🃏 Joker (+$jokerValue)" to jokerValue)
                                )
                                rows.forEach { row ->
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        row.forEach { (label, pts) ->
                                            FilledTonalButton(
                                                onClick = {
                                                    roundPoints[idx] += pts
                                                    val tag = label.substringBefore(" ")
                                                    cardLogs[idx] = if (cardLogs[idx].isEmpty()) tag else "${cardLogs[idx]}, $tag"
                                                },
                                                modifier = Modifier.weight(1f),
                                                contentPadding = PaddingValues(vertical = 10.dp, horizontal = 4.dp)
                                            ) {
                                                Text(label, fontSize = 12.sp, fontWeight = FontWeight.Bold, maxLines = 1)
                                            }
                                        }
                                    }
                                }
                                if (cardLogs[idx].isNotEmpty()) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Text("Geteld: ${cardLogs[idx]}", fontSize = 11.sp, color = Color.Gray, modifier = Modifier.weight(1f))
                                        TextButton(onClick = { roundPoints[idx] = 0; cardLogs[idx] = "" }) {
                                            Text("Wis", color = Color(0xFFD32F2F))
                                        }
                                    }
                                }
                            } else {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(-10, -5, -1, 1, 5, 10, 25).forEach { delta ->
                                        FilledTonalButton(
                                            onClick = { roundPoints[idx] = (roundPoints[idx] + delta).coerceAtLeast(0) },
                                            modifier = Modifier.weight(1f),
                                            contentPadding = PaddingValues(vertical = 10.dp, horizontal = 2.dp)
                                        ) {
                                            Text(if (delta > 0) "+$delta" else "$delta", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }
                            }
                        }

                        if (playerCount > 1) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
                                TextButton(onClick = { selectedPlayerIdx = (idx + 1) % playerCount }) {
                                    Text("Volgende speler (${names[(idx + 1) % playerCount]}) →")
                                }
                            }
                        }
                    }
                }

                Button(
                    onClick = {
                        val thisRound = (0 until playerCount).map { effectiveRoundScore(it) }
                        for (i in 0 until playerCount) totalScores[i] += thisRound[i]
                        roundHistory.add(JokerenRoundLog(currentRound, thisRound, outPlayerIdx, doubledHandOut))

                        val hitLimit = endMode == "limiet" && (0 until playerCount).maxOf { totalScores[it] } >= penaltyLimit
                        val hitRounds = endMode == "rondes" && currentRound >= targetRounds
                        if (hitLimit || hitRounds) {
                            finishGameNow()
                        } else {
                            currentRound++
                            for (i in 0 until 6) { roundPoints[i] = 0; cardLogs[i] = "" }
                            outPlayerIdx = null
                            doubledHandOut = false
                            selectedPlayerIdx = 0
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(52.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = JokerenGreen)
                ) {
                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Ronde $currentRound opslaan", fontWeight = FontWeight.Bold)
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Jokeren", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Speel al je kaarten weg met setjes (3/4 dezelfde) of straatjes (3+ op volgorde in dezelfde kleur). Wie als eerste uit is krijgt 0 strafpunten.\n\n" +
                    "• 2 t/m 10 = eigen kaartwaarde\n" +
                    "• Boer / Vrouw / Heer = 10 pt\n" +
                    "• Aas = 15 pt (of 10/11 pt)\n" +
                    "• Joker = 25 pt (of 50 pt)\n" +
                    "• In één keer uit = strafpunten ×2!\n\n" +
                    "Laagste totaalscore wint."
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }

    if (showHistory) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showHistory = false },
            title = { Text("Rondehistorie Jokeren", fontWeight = FontWeight.Bold) },
            text = {
                if (roundHistory.isEmpty()) {
                    Text("Nog geen afgeronde rondes.")
                } else {
                    Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        roundHistory.reversed().forEach { rec ->
                            Text("Ronde ${rec.roundNumber}${if (rec.doubled) " (×2)" else ""}", fontWeight = FontWeight.Bold)
                            names.forEachIndexed { i, n ->
                                Text("• $n${if (rec.outIdx == i) " (Uit!)" else ""}: +${rec.roundScores.getOrElse(i) { 0 }} pt", fontSize = 13.sp)
                            }
                            HorizontalDivider()
                        }
                    }
                }
            },
            dismissButton = {
                if (roundHistory.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = roundHistory.removeAt(roundHistory.lastIndex)
                        for (i in 0 until playerCount) {
                            totalScores[i] = (totalScores[i] - last.roundScores.getOrElse(i) { 0 }).coerceAtLeast(0)
                        }
                        currentRound = (currentRound - 1).coerceAtLeast(1)
                        saveSession()
                        showHistory = false
                    }) { Text("Laatste ongedaan", color = Color(0xFFD32F2F)) }
                }
            },
            confirmButton = { TextButton(onClick = { showHistory = false }) { Text("Sluiten") } }
        )
    }

    if (showEditScores) {
        PuntenWijzigenDialog(
            playerNames = activeNames(),
            currentScores = (0 until playerCount).map { totalScores[it] },
            isLowestScoreWins = true,
            title = "Jokeren Stand Wijzigen",
            subtitle = "Pas de totaalscores direct aan.",
            onDismiss = { showEditScores = false },
            onSave = { newScores ->
                newScores.forEachIndexed { i, s -> if (i < 6) totalScores[i] = s }
                saveSession()
            }
        )
    }
}

// ============================================================================
// 2. AMERIKAANS JOKEREN (Contract Jokeren — 7 of 10 Rondes)
// ============================================================================

private val AMERIKAANS_7_CONTRACTS = listOf(
    "2× drietal",
    "1× drietal + 1× straat van 4",
    "2× straat van 4",
    "3× drietal",
    "2× drietal + 1× straat van 4",
    "1× drietal + 2× straat van 4",
    "3× straat van 4 (of straat van 7)"
)

private val AMERIKAANS_10_CONTRACTS = listOf(
    "2× drietal",
    "1× drietal + 1× straat van 4",
    "2× straat van 4",
    "3× drietal",
    "2× drietal + 1× straat van 4",
    "1× drietal + 2× straat van 4",
    "3× straat van 4",
    "1× viertal + 1× straat van 4",
    "2× viertal",
    "1× straat van 7 (in één keer uit)"
)

private data class AmerikaansRoundLog(
    val roundNumber: Int,
    val contract: String,
    val roundScores: List<Int>,
    val outIdx: Int?
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AmerikaansJokerenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Amerikaans Jokeren", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(2, 8) else 4) }
    var variant by remember { mutableStateOf(if (isResume && session != null) session.stateData["variant"] ?: "7" else "7") }
    var jokerValue by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["jokerWaarde"]?.toIntOrNull() ?: 25 else 25) }

    val contracts = when (variant) {
        "7" -> AMERIKAANS_7_CONTRACTS
        "10" -> AMERIKAANS_10_CONTRACTS
        else -> emptyList()
    }

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 8) {
                add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
            }
        }
    }
    val totalScores = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) {
                session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() }
            } else null
            for (i in 0 until 8) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val roundPoints = remember { mutableStateListOf<Int>().apply { repeat(8) { add(0) } } }
    val cardLogs = remember { mutableStateListOf<String>().apply { repeat(8) { add("") } } }

    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var selectedPlayerIdx by remember { mutableIntStateOf(0) }
    var outPlayerIdx by remember { mutableStateOf<Int?>(null) }
    var useDirectInput by remember { mutableStateOf(false) }
    val roundHistory = remember { mutableStateListOf<AmerikaansRoundLog>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> = (0 until playerCount).map { i ->
        playerNames[i].trim().ifEmpty { "Speler ${i + 1}" }
    }

    fun currentContract(): String {
        if (contracts.isEmpty()) return "Vrije ronde"
        return contracts[(currentRound - 1).coerceIn(0, contracts.lastIndex)]
    }

    fun saveSession() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val bestIdx = scoresNow.indices.minByOrNull { scoresNow[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Amerikaans Jokeren",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • ${currentContract()} • Leider: ${names.getOrElse(bestIdx) { "-" }} (${scoresNow.getOrElse(bestIdx) { 0 }} pt)",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "variant" to variant,
                "jokerWaarde" to "$jokerValue",
                "totaalScores" to scoresNow.joinToString(",")
            )
        )
    }

    fun finishGameNow() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val minScore = scoresNow.minOrNull() ?: 0
        val winIdx = scoresNow.indexOfFirst { it == minScore }.coerceAtLeast(0)
        val winnerName = names[winIdx]
        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = scoresNow[i], isWinner = i == winIdx)
        }.sortedBy { it.score }

        scoreManager.saveGame("Amerikaans Jokeren", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Amerikaans Jokeren",
            playerNames = activeNames(),
            isLowestScoreWins = true,
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Amerikaans Jokeren",
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1",
            scores = scores,
            onFinish = { winnerScores = null; onNavigateBack() }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GameLogoImage(gameType = GameType.AMERIKAANS_JOKEREN, size = 32.dp, cornerRadius = 8.dp)
                        Text("Amerikaans Jokeren", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showRules = true }) { Icon(Icons.Default.Info, contentDescription = "Spelregels") }
                    if (isStarted) {
                        IconButton(onClick = { showHistory = true }) { Icon(Icons.Default.History, contentDescription = "Historie") }
                        IconButton(onClick = { showEditScores = true }) { Icon(Icons.Default.Edit, contentDescription = "Stand wijzigen") }
                    }
                }
            )
        }
    ) { padding ->
        if (!isStarted) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !isQuickScoreMode, onClick = { isQuickScoreMode = false }, label = { Text("Per Ronde") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = isQuickScoreMode, onClick = { isQuickScoreMode = true }, label = { Text("Snelle Eindscore") }, modifier = Modifier.weight(1f))
                }

                if (!isQuickScoreMode) {
                    Card(shape = RoundedCornerShape(14.dp)) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Text("Ronde-opdrachten (Contracten)", fontWeight = FontWeight.Bold)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                listOf("7" to "7 Rondes", "10" to "10 Rondes", "vrij" to "Vrij").forEach { (k, label) ->
                                    FilterChip(
                                        selected = variant == k,
                                        onClick = { variant = k },
                                        label = { Text(label, fontSize = 12.sp) },
                                        modifier = Modifier.weight(1f)
                                    )
                                }
                            }
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Text("Joker waarde:", fontSize = 13.sp)
                                listOf(25, 50).forEach { v ->
                                    FilterChip(selected = jokerValue == v, onClick = { jokerValue = v }, label = { Text("$v pt") })
                                }
                            }
                            Text("3–9 = 5 pt • 10/B/V/H = 10 pt • Aas = 15 pt • 2 (wild) = 20 pt", fontSize = 11.sp, color = Color.Gray)
                        }
                    }
                }

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                    for (n in 2..8) {
                        FilterChip(
                            selected = playerCount == n,
                            onClick = { playerCount = n },
                            label = { Text("$n", fontSize = 12.sp) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                SavedPlayersQuickChips(
                    selectedPlayers = (0 until playerCount).map { playerNames[it] }.filter { it.isNotBlank() },
                    onTogglePlayer = { chosen ->
                        val existingIdx = (0 until playerCount).firstOrNull { playerNames[it].equals(chosen, ignoreCase = true) }
                        if (existingIdx != null) {
                            playerNames[existingIdx] = ""
                        } else {
                            val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                            if (emptyIdx != null) playerNames[emptyIdx] = chosen
                        }
                    }
                )

                for (i in 0 until playerCount) {
                    OutlinedTextField(
                        value = playerNames[i],
                        onValueChange = { playerNames[i] = it },
                        label = { Text("Speler ${i + 1}") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                Button(
                    onClick = {
                        if (isQuickScoreMode) {
                            startQuickScore = true
                        } else {
                            for (i in 0 until 8) { totalScores[i] = 0; roundPoints[i] = 0; cardLogs[i] = "" }
                            currentRound = 1
                            selectedPlayerIdx = 0
                            outPlayerIdx = null
                            roundHistory.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = AmerikaansIndigo)
                ) {
                    Icon(Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(if (isQuickScoreMode) "Start Snelle Eindscore" else "Start Amerikaans Jokeren", fontWeight = FontWeight.Bold)
                }
            }
        } else {
            val names = activeNames()
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            if (contracts.isEmpty()) "Ronde $currentRound" else "Ronde $currentRound van ${contracts.size}",
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Text("Laagste totaalscore wint", fontSize = 12.sp, color = Color.Gray)
                    }
                    OutlinedButton(onClick = { finishGameNow() }) {
                        Text("Beëindig", color = Color(0xFFD32F2F))
                    }
                }

                // Contract Banner
                if (contracts.isNotEmpty()) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .background(
                                Brush.horizontalGradient(listOf(AmerikaansIndigo, RoyalPurple)),
                                shape = RoundedCornerShape(14.dp)
                            )
                            .padding(14.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            Icon(Icons.Default.Star, contentDescription = null, tint = Color(0xFFFFD54F))
                            Column(modifier = Modifier.weight(1f)) {
                                Text("Opdracht deze ronde:", fontSize = 11.sp, color = Color.White.copy(alpha = 0.85f))
                                Text(currentContract(), fontSize = 16.sp, fontWeight = FontWeight.Bold, color = Color.White)
                            }
                            TextButton(onClick = { showRules = true }) {
                                Text("Lijst", color = Color.White, fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                LiveGameLeadCard(
                    playerScores = names.mapIndexed { i, n -> n to totalScores[i] },
                    isLowestScoreWins = true
                )

                // Spelersstrip
                Row(
                    modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    names.forEachIndexed { idx, name ->
                        val selected = selectedPlayerIdx == idx
                        val isOut = outPlayerIdx == idx
                        val eff = if (isOut) 0 else roundPoints[idx]
                        Card(
                            modifier = Modifier.widthIn(min = 104.dp).clickable { selectedPlayerIdx = idx },
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(
                                containerColor = if (selected) AmerikaansIndigo else MaterialTheme.colorScheme.surfaceVariant
                            )
                        ) {
                            Column(modifier = Modifier.padding(10.dp), horizontalAlignment = Alignment.CenterHorizontally) {
                                Text(
                                    if (isOut) "$name ✓" else name,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 13.sp,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                                Text(
                                    "${totalScores[idx]} pt",
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 18.sp,
                                    color = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                                Text(
                                    if (isOut) "UIT (0 pt)" else (if (eff >= 0) "+$eff pt" else "$eff pt"),
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = if (selected) Color.White.copy(alpha = 0.9f) else if (isOut) SuccessGreen else AccentOrange
                                )
                            }
                        }
                    }
                }

                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !useDirectInput, onClick = { useDirectInput = false }, label = { Text("Kaarten-teller") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = useDirectInput, onClick = { useDirectInput = true }, label = { Text("Directe punten") }, modifier = Modifier.weight(1f))
                }

                val idx = selectedPlayerIdx.coerceIn(0, playerCount - 1)
                val isOut = outPlayerIdx == idx
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 18.sp)
                                Text(
                                    if (isOut) "Uitgegaan! (0 pt)" else "Rondescore: ${if (roundPoints[idx] >= 0) "+${roundPoints[idx]}" else "${roundPoints[idx]}"} pt",
                                    fontSize = 12.sp,
                                    color = if (isOut) SuccessGreen else Color.Gray
                                )
                            }
                            Button(
                                onClick = {
                                    if (isOut) {
                                        outPlayerIdx = null
                                    } else {
                                        outPlayerIdx = idx
                                        roundPoints[idx] = 0
                                        cardLogs[idx] = ""
                                    }
                                },
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = if (isOut) SuccessGreen else SuccessGreen.copy(alpha = 0.16f),
                                    contentColor = if (isOut) Color.White else SuccessGreen
                                )
                            ) {
                                Text(if (isOut) "Uit! ✓" else "Uit (0 pt)", fontWeight = FontWeight.Bold)
                            }
                        }

                        if (!isOut) {
                            if (!useDirectInput) {
                                val grid = listOf(
                                    listOf("3–9 (+5)" to 5, "10/B/V/H (+10)" to 10),
                                    listOf("Aas (+15)" to 15, "2 Wild (+20)" to 20),
                                    listOf("🃏 Joker (+$jokerValue)" to jokerValue, "Niet uitgelegd (+50)" to 50)
                                )
                                grid.forEach { row ->
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        row.forEach { (label, pts) ->
                                            FilledTonalButton(
                                                onClick = {
                                                    roundPoints[idx] += pts
                                                    cardLogs[idx] = if (cardLogs[idx].isEmpty()) label else "${cardLogs[idx]}, $label"
                                                },
                                                modifier = Modifier.weight(1f),
                                                contentPadding = PaddingValues(vertical = 12.dp, horizontal = 6.dp)
                                            ) {
                                                Text(label, fontSize = 12.sp, fontWeight = FontWeight.Bold, maxLines = 1)
                                            }
                                        }
                                    }
                                }
                                if (cardLogs[idx].isNotEmpty()) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Text("Geteld: ${cardLogs[idx]}", fontSize = 11.sp, color = Color.Gray, modifier = Modifier.weight(1f), maxLines = 2)
                                        TextButton(onClick = { roundPoints[idx] = 0; cardLogs[idx] = "" }) {
                                            Text("Wis", color = Color(0xFFD32F2F))
                                        }
                                    }
                                }
                            } else {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                    listOf(-25, -10, -5, 5, 10, 25, 50).forEach { delta ->
                                        FilledTonalButton(
                                            onClick = { roundPoints[idx] += delta },
                                            modifier = Modifier.weight(1f),
                                            contentPadding = PaddingValues(vertical = 10.dp, horizontal = 2.dp)
                                        ) {
                                            Text(if (delta > 0) "+$delta" else "$delta", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }
                            }
                        }

                        if (playerCount > 1) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.End) {
                                TextButton(onClick = { selectedPlayerIdx = (idx + 1) % playerCount }) {
                                    Text("Volgende speler (${names[(idx + 1) % playerCount]}) →")
                                }
                            }
                        }
                    }
                }

                Button(
                    onClick = {
                        val thisRound = (0 until playerCount).map { if (outPlayerIdx == it) 0 else roundPoints[it] }
                        for (i in 0 until playerCount) totalScores[i] += thisRound[i]
                        roundHistory.add(AmerikaansRoundLog(currentRound, currentContract(), thisRound, outPlayerIdx))

                        if (contracts.isNotEmpty() && currentRound >= contracts.size) {
                            finishGameNow()
                        } else {
                            currentRound++
                            for (i in 0 until 8) { roundPoints[i] = 0; cardLogs[i] = "" }
                            outPlayerIdx = null
                            selectedPlayerIdx = 0
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(52.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = AmerikaansIndigo)
                ) {
                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        if (contracts.isNotEmpty() && currentRound == contracts.size) "Laatste ronde opslaan & Winnaar" else "Ronde $currentRound opslaan",
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        }
    }

    if (showRules) {
        val contractText = if (contracts.isNotEmpty()) {
            "\n\nRonde-opdrachten:\n" + contracts.mapIndexed { i, c -> "${i + 1}. $c" }.joinToString("\n")
        } else ""
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Amerikaans Jokeren", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Leg elke ronde eerst het verplichte contract op tafel. Wie als eerste uit is scoort 0; overige spelers tellen hun handkaarten als strafpunten:\n" +
                    "• 3–9 = 5 pt • 10/B/V/H = 10 pt • Aas = 15 pt • 2 (wild) = 20 pt • Joker = $jokerValue pt.$contractText",
                    modifier = Modifier.verticalScroll(rememberScrollState())
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }

    if (showHistory) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showHistory = false },
            title = { Text("Rondehistorie", fontWeight = FontWeight.Bold) },
            text = {
                if (roundHistory.isEmpty()) {
                    Text("Nog geen afgeronde rondes.")
                } else {
                    Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        roundHistory.reversed().forEach { rec ->
                            Text("Ronde ${rec.roundNumber} — ${rec.contract}", fontWeight = FontWeight.Bold)
                            names.forEachIndexed { i, n ->
                                val v = rec.roundScores.getOrElse(i) { 0 }
                                Text("• $n${if (rec.outIdx == i) " (Uit!)" else ""}: ${if (v >= 0) "+$v" else "$v"} pt", fontSize = 13.sp)
                            }
                            HorizontalDivider()
                        }
                    }
                }
            },
            dismissButton = {
                if (roundHistory.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = roundHistory.removeAt(roundHistory.lastIndex)
                        for (i in 0 until playerCount) totalScores[i] -= last.roundScores.getOrElse(i) { 0 }
                        currentRound = (currentRound - 1).coerceAtLeast(1)
                        saveSession()
                        showHistory = false
                    }) { Text("Laatste ongedaan", color = Color(0xFFD32F2F)) }
                }
            },
            confirmButton = { TextButton(onClick = { showHistory = false }) { Text("Sluiten") } }
        )
    }

    if (showEditScores) {
        PuntenWijzigenDialog(
            playerNames = activeNames(),
            currentScores = (0 until playerCount).map { totalScores[it] },
            isLowestScoreWins = true,
            title = "Amerikaans Jokeren Stand",
            subtitle = "Pas de totaalscores direct aan.",
            onDismiss = { showEditScores = false },
            onSave = { newScores ->
                newScores.forEachIndexed { i, s -> if (i < 8) totalScores[i] = s }
                saveSession()
            }
        )
    }
}

// ============================================================================
// 3. SCHOPPENVROUWEN (Hartenjagen / Schoppenvrouw — Anders dan Duizenden!)
// ============================================================================

private data class SchoppenRoundLog(
    val roundNumber: Int,
    val roundScores: List<Int>,
    val marsPlayerIdx: Int?
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SchoppenvrouwenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Schoppenvrouwen", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(3, 6) else 4) }
    var isDutch15 by remember { mutableStateOf(if (isResume && session != null) (session.stateData["variant"] ?: "nl15") == "nl15" else true) }
    var useLimit by remember { mutableStateOf(if (isResume && session != null) session.stateData["gebruikLimiet"] != "0" else true) }
    var penaltyLimit by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["strafLimiet"]?.toIntOrNull() ?: 50 else 50) }

    val maxHearts = if (isDutch15) 8 else 13
    val queenPoints = if (isDutch15) 5 else 13
    val jackPoints = if (isDutch15) 2 else 0
    val roundTotal = if (isDutch15) 15 else 26

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 6) {
                add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
            }
        }
    }
    val totalScores = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) {
                session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() }
            } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val heartsCount = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    val directRoundPoints = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }

    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var queenHolder by remember { mutableStateOf<Int?>(null) }
    var jackHolder by remember { mutableStateOf<Int?>(null) }
    var marsHolder by remember { mutableStateOf<Int?>(null) }
    var directMode by remember { mutableStateOf(false) }
    val roundHistory = remember { mutableStateListOf<SchoppenRoundLog>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> = (0 until playerCount).map { i ->
        playerNames[i].trim().ifEmpty { "Speler ${i + 1}" }
    }

    fun roundScoreFor(idx: Int): Int {
        marsHolder?.let { m -> return if (idx == m) 0 else roundTotal }
        if (directMode) return directRoundPoints[idx].coerceAtLeast(0)
        var pts = heartsCount[idx]
        if (queenHolder == idx) pts += queenPoints
        if (isDutch15 && jackHolder == idx) pts += jackPoints
        return pts
    }

    val totalHeartsAssigned = (0 until playerCount).sumOf { heartsCount[it] }
    val totalAssignedPoints = if (marsHolder != null) roundTotal else if (directMode) {
        (0 until playerCount).sumOf { directRoundPoints[it] }
    } else {
        totalHeartsAssigned + (if (queenHolder != null) queenPoints else 0) + (if (isDutch15 && jackHolder != null) jackPoints else 0)
    }

    val passDirection = when ((currentRound - 1) % 4) {
        0 -> "⬅️ Doorgeven: naar links"
        1 -> "➡️ Doorgeven: naar rechts"
        2 -> "↕️ Doorgeven: naar overkant"
        else -> "✋ Deze ronde: niet doorgeven"
    }

    fun saveSession() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val bestIdx = scoresNow.indices.minByOrNull { scoresNow[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Schoppenvrouwen",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • Leider: ${names.getOrElse(bestIdx) { "-" }} (${scoresNow.getOrElse(bestIdx) { 0 }} pt)",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "variant" to (if (isDutch15) "nl15" else "hearts26"),
                "gebruikLimiet" to (if (useLimit) "1" else "0"),
                "strafLimiet" to "$penaltyLimit",
                "totaalScores" to scoresNow.joinToString(",")
            )
        )
    }

    fun finishGameNow() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val minScore = scoresNow.minOrNull() ?: 0
        val winIdx = scoresNow.indexOfFirst { it == minScore }.coerceAtLeast(0)
        val winnerName = names[winIdx]
        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = scoresNow[i], isWinner = i == winIdx)
        }.sortedBy { it.score }

        scoreManager.saveGame("Schoppenvrouwen", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Schoppenvrouwen",
            playerNames = activeNames(),
            isLowestScoreWins = true,
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Schoppenvrouwen",
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1",
            scores = scores,
            onFinish = { winnerScores = null; onNavigateBack() }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GameLogoImage(gameType = GameType.SCHOPPENVROUWEN, size = 32.dp, cornerRadius = 8.dp)
                        Text("Schoppenvrouwen", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showRules = true }) { Icon(Icons.Default.Info, contentDescription = "Spelregels") }
                    if (isStarted) {
                        IconButton(onClick = { showHistory = true }) { Icon(Icons.Default.History, contentDescription = "Historie") }
                        IconButton(onClick = { showEditScores = true }) { Icon(Icons.Default.Edit, contentDescription = "Stand wijzigen") }
                    }
                }
            )
        }
    ) { padding ->
        if (!isStarted) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !isQuickScoreMode, onClick = { isQuickScoreMode = false }, label = { Text("Per Ronde") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = isQuickScoreMode, onClick = { isQuickScoreMode = true }, label = { Text("Snelle Eindscore") }, modifier = Modifier.weight(1f))
                }

                if (!isQuickScoreMode) {
                    Card(shape = RoundedCornerShape(14.dp)) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Text("Variant & Puntentelling", fontWeight = FontWeight.Bold)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                FilterChip(
                                    selected = isDutch15,
                                    onClick = { isDutch15 = true; penaltyLimit = 50 },
                                    label = { Text("NL (15 pt)", fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                                FilterChip(
                                    selected = !isDutch15,
                                    onClick = { isDutch15 = false; penaltyLimit = 100 },
                                    label = { Text("Hearts (26 pt)", fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                            Text(
                                if (isDutch15) "32 kaarten: 8× ♥ (1 pt) + ♠V (5 pt) + ♣B (2 pt) = 15 pt/ronde"
                                else "52 kaarten: 13× ♥ (1 pt) + ♠V (13 pt) = 26 pt/ronde",
                                fontSize = 12.sp,
                                color = Color.Gray
                            )

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("Eindig bij strafpuntenlimiet", fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                                Switch(checked = useLimit, onCheckedChange = { useLimit = it })
                            }
                            if (useLimit) {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(50, 75, 100, 150).forEach { opt ->
                                        FilterChip(
                                            selected = penaltyLimit == opt,
                                            onClick = { penaltyLimit = opt },
                                            label = { Text("$opt pt", fontSize = 12.sp) },
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    for (n in 3..6) {
                        FilterChip(
                            selected = playerCount == n,
                            onClick = { playerCount = n },
                            label = { Text("$n") },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                SavedPlayersQuickChips(
                    selectedPlayers = (0 until playerCount).map { playerNames[it] }.filter { it.isNotBlank() },
                    onTogglePlayer = { chosen ->
                        val existingIdx = (0 until playerCount).firstOrNull { playerNames[it].equals(chosen, ignoreCase = true) }
                        if (existingIdx != null) {
                            playerNames[existingIdx] = ""
                        } else {
                            val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                            if (emptyIdx != null) playerNames[emptyIdx] = chosen
                        }
                    }
                )

                for (i in 0 until playerCount) {
                    OutlinedTextField(
                        value = playerNames[i],
                        onValueChange = { playerNames[i] = it },
                        label = { Text("Speler ${i + 1}") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                Button(
                    onClick = {
                        if (isQuickScoreMode) {
                            startQuickScore = true
                        } else {
                            for (i in 0 until 6) {
                                totalScores[i] = 0
                                heartsCount[i] = 0
                                directRoundPoints[i] = 0
                            }
                            currentRound = 1
                            queenHolder = null
                            jackHolder = null
                            marsHolder = null
                            roundHistory.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = SchoppenPurple)
                ) {
                    Icon(Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(if (isQuickScoreMode) "Start Snelle Eindscore" else "Start Schoppenvrouwen", fontWeight = FontWeight.Bold)
                }
            }
        } else {
            val names = activeNames()
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .verticalScroll(rememberScrollState())
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text("Ronde $currentRound", fontSize = 20.sp, fontWeight = FontWeight.Bold)
                        Text(
                            if (useLimit) "Limiet: $penaltyLimit pt • Laagste score wint" else "Vrij spelen • Laagste score wint",
                            fontSize = 12.sp,
                            color = Color.Gray
                        )
                    }
                    OutlinedButton(onClick = { finishGameNow() }) {
                        Text("Beëindig", color = Color(0xFFD32F2F))
                    }
                }

                // Doorgeefrichting + Puntenverdeling check
                Card(shape = RoundedCornerShape(12.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(12.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(passDirection, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = SchoppenPurple)
                        val exact = totalAssignedPoints == roundTotal
                        Surface(
                            shape = RoundedCornerShape(8.dp),
                            color = if (exact || marsHolder != null) SuccessGreen.copy(alpha = 0.16f) else AccentOrange.copy(alpha = 0.16f)
                        ) {
                            Text(
                                if (marsHolder != null) "🌙 Mars!" else "$totalAssignedPoints / $roundTotal pt${if (exact) " ✓" else ""}",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (exact || marsHolder != null) SuccessGreen else AccentOrange,
                                modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                            )
                        }
                    }
                }

                LiveGameLeadCard(
                    playerScores = names.mapIndexed { i, n -> n to totalScores[i] },
                    isLowestScoreWins = true
                )

                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !directMode, onClick = { directMode = false }, label = { Text("Kaarten (♠V / ♥)") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = directMode, onClick = { directMode = true }, label = { Text("Directe punten") }, modifier = Modifier.weight(1f))
                }

                names.forEachIndexed { idx, name ->
                    val rScore = roundScoreFor(idx)
                    val isMars = marsHolder == idx
                    val hasQueen = queenHolder == idx
                    val hasJack = jackHolder == idx

                    Card(shape = RoundedCornerShape(14.dp)) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(name, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    Text("Totaal: ${totalScores[idx]} pt → ${totalScores[idx] + rScore} pt", fontSize = 12.sp, color = Color.Gray)
                                }
                                Text(
                                    if (isMars) "🌙 MARS (0 pt)" else "+$rScore pt",
                                    fontWeight = FontWeight.ExtraBold,
                                    fontSize = 16.sp,
                                    color = if (isMars) SuccessGreen else if (rScore > 0) Color(0xFFD32F2F) else Color.Gray
                                )
                            }

                            if (!directMode) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    FilterChip(
                                        selected = hasQueen,
                                        onClick = {
                                            marsHolder = null
                                            queenHolder = if (hasQueen) null else idx
                                        },
                                        label = { Text("♠V +$queenPoints", fontSize = 11.sp, fontWeight = FontWeight.Bold) }
                                    )
                                    if (isDutch15) {
                                        FilterChip(
                                            selected = hasJack,
                                            onClick = {
                                                marsHolder = null
                                                jackHolder = if (hasJack) null else idx
                                            },
                                            label = { Text("♣B +2", fontSize = 11.sp, fontWeight = FontWeight.Bold) }
                                        )
                                    }
                                    Spacer(modifier = Modifier.weight(1f))
                                    FilterChip(
                                        selected = isMars,
                                        onClick = {
                                            if (isMars) {
                                                marsHolder = null
                                            } else {
                                                marsHolder = idx
                                                queenHolder = null
                                                jackHolder = null
                                                for (i in 0 until 6) heartsCount[i] = 0
                                            }
                                        },
                                        label = { Text("🌙 Mars", fontSize = 11.sp, fontWeight = FontWeight.Bold) }
                                    )
                                }
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text("Hartenkaarten (♥ = 1 pt):", fontSize = 13.sp, color = Color(0xFFC62828), fontWeight = FontWeight.SemiBold)
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        IconButton(
                                            onClick = {
                                                marsHolder = null
                                                if (heartsCount[idx] > 0) heartsCount[idx]--
                                            },
                                            modifier = Modifier.size(34.dp)
                                        ) {
                                            Icon(Icons.Default.RemoveCircle, contentDescription = "Min", tint = Color(0xFFC62828))
                                        }
                                        Text("♥ ${heartsCount[idx]}", fontWeight = FontWeight.Bold, fontSize = 15.sp, textAlign = TextAlign.Center, modifier = Modifier.width(42.dp))
                                        IconButton(
                                            onClick = {
                                                marsHolder = null
                                                if (totalHeartsAssigned < maxHearts) heartsCount[idx]++
                                            },
                                            modifier = Modifier.size(34.dp)
                                        ) {
                                            Icon(
                                                Icons.Default.AddCircle,
                                                contentDescription = "Plus",
                                                tint = if (totalHeartsAssigned < maxHearts) Color(0xFFC62828) else Color.Gray
                                            )
                                        }
                                    }
                                }
                            } else {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(-5, -1, 1, 2, 5).forEach { delta ->
                                        FilledTonalButton(
                                            onClick = {
                                                marsHolder = null
                                                directRoundPoints[idx] = (directRoundPoints[idx] + delta).coerceAtLeast(0)
                                            },
                                            modifier = Modifier.weight(1f),
                                            contentPadding = PaddingValues(vertical = 8.dp, horizontal = 2.dp)
                                        ) {
                                            Text(if (delta > 0) "+$delta" else "$delta", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Button(
                    onClick = {
                        val thisRound = (0 until playerCount).map { roundScoreFor(it) }
                        for (i in 0 until playerCount) totalScores[i] += thisRound[i]
                        roundHistory.add(SchoppenRoundLog(currentRound, thisRound, marsHolder))

                        if (useLimit && (0 until playerCount).maxOf { totalScores[it] } >= penaltyLimit) {
                            finishGameNow()
                        } else {
                            currentRound++
                            for (i in 0 until 6) { heartsCount[i] = 0; directRoundPoints[i] = 0 }
                            queenHolder = null
                            jackHolder = null
                            marsHolder = null
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(52.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = SchoppenPurple)
                ) {
                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Ronde $currentRound opslaan", fontWeight = FontWeight.Bold)
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Schoppenvrouwen", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Schoppenvrouwen (ook bekend als Hartenjagen / Hearts) is een slagenspel waarbij je strafpunten ontwijkt — anders dan Duizenden wint hier de LAAGSTE score!\n\n" +
                    "• Nederlandse variant (32 kaarten, 15 pt/ronde): elke ♥ = 1 pt (8×), ♠V = 5 pt, ♣B = 2 pt. Einde meestal bij 50 pt.\n" +
                    "• 52-kaarten / Hearts (26 pt/ronde): elke ♥ = 1 pt (13×), ♠V = 13 pt. Einde bij 100 pt.\n" +
                    "• 🌙 Mars: haalt 1 speler alle strafkaarten in een ronde? Dan krijgt die speler 0 pt en iedereen anders +15 (of +26) pt!"
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }

    if (showHistory) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showHistory = false },
            title = { Text("Rondehistorie Schoppenvrouwen", fontWeight = FontWeight.Bold) },
            text = {
                if (roundHistory.isEmpty()) {
                    Text("Nog geen afgeronde rondes.")
                } else {
                    Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        roundHistory.reversed().forEach { rec ->
                            val marsTag = rec.marsPlayerIdx?.let { m -> " — 🌙 Mars (${names.getOrElse(m) { "" }})" } ?: ""
                            Text("Ronde ${rec.roundNumber}$marsTag", fontWeight = FontWeight.Bold)
                            names.forEachIndexed { i, n ->
                                Text("• $n: +${rec.roundScores.getOrElse(i) { 0 }} pt", fontSize = 13.sp)
                            }
                            HorizontalDivider()
                        }
                    }
                }
            },
            dismissButton = {
                if (roundHistory.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = roundHistory.removeAt(roundHistory.lastIndex)
                        for (i in 0 until playerCount) {
                            totalScores[i] = (totalScores[i] - last.roundScores.getOrElse(i) { 0 }).coerceAtLeast(0)
                        }
                        currentRound = (currentRound - 1).coerceAtLeast(1)
                        saveSession()
                        showHistory = false
                    }) { Text("Laatste ongedaan", color = Color(0xFFD32F2F)) }
                }
            },
            confirmButton = { TextButton(onClick = { showHistory = false }) { Text("Sluiten") } }
        )
    }

    if (showEditScores) {
        PuntenWijzigenDialog(
            playerNames = activeNames(),
            currentScores = (0 until playerCount).map { totalScores[it] },
            isLowestScoreWins = true,
            title = "Schoppenvrouwen Stand",
            subtitle = "Pas de totaalscores direct aan.",
            onDismiss = { showEditScores = false },
            onSave = { newScores ->
                newScores.forEachIndexed { i, s -> if (i < 6) totalScores[i] = s }
                saveSession()
            }
        )
    }
}
