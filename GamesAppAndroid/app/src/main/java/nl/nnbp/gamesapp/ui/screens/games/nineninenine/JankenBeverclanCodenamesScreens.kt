package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.TeamGameInput
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.GameLogoImage
import nl.nnbp.gamesapp.ui.components.LiveGameLeadCard
import nl.nnbp.gamesapp.ui.components.PuntenWijzigenDialog
import nl.nnbp.gamesapp.ui.components.SavedPlayersQuickChips
import nl.nnbp.gamesapp.ui.screens.games.SnelleEindscoreScreen
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

// ============================================================================
// 1. JANKEN (999 Games — 2–6 spelers, laagste score wint!)
// ============================================================================

private data class JankenRoundLog(
    val roundNumber: Int,
    val deltas: List<Int>,
    val loserIndex: Int?
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun JankenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Janken", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var scoreMode by remember { mutableStateOf(if (isResume && session?.stateData?.get("isCardValueMode") == "1") "kaart" else "jank") } // "jank", "kaart", "snel"
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(2, 6) else 4) }
    var strafLimiet by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["strafLimiet"]?.toIntOrNull() ?: 3 else 3) }
    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 6) add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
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
    // 0=Hand, 1=3 Open, 2=3 Gedekt, 3=Veilig
    val playerPhases = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    val roundInputs = remember { mutableStateListOf<String>().apply { repeat(6) { add("") } } }
    val history = remember { mutableStateListOf<JankenRoundLog>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val jankenPink = Color(0xFFD81B60)
    val phaseLabels = listOf("Hand", "3 Open", "3 Gedekt", "Veilig ✓")
    val phaseColors = listOf(PrimaryBlue, Color(0xFFEF6C00), Color(0xFF7B1FA2), SuccessGreen)

    fun activeNames(): List<String> = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }

    fun saveSession() {
        val names = activeNames()
        val sc = (0 until playerCount).map { totalScores[it] }
        val bestIdx = sc.indices.minByOrNull { sc[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Janken",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • Leider (laagste): ${names.getOrElse(bestIdx) { "-" }} (${sc.getOrElse(bestIdx) { 0 }})",
            state = mapOf(
                "huidigeRonde" to currentRound.toString(),
                "isCardValueMode" to if (scoreMode == "kaart") "1" else "0",
                "strafLimiet" to strafLimiet.toString(),
                "totaalScores" to sc.joinToString(",")
            )
        )
    }

    fun finishNow() {
        val names = activeNames()
        val sc = (0 until playerCount).map { totalScores[it] }
        val minVal = sc.minOrNull() ?: 0
        val winIdx = sc.indexOfFirst { it == minVal }.coerceAtLeast(0)
        val result = names.indices.map { i ->
            PlayerScore(playerName = names[i], score = sc[i], isWinner = i == winIdx)
        }
        scoreManager.saveGame("Janken", names[winIdx], result)
        activeGameManager.clearActiveGame()
        soundManager.playBalzakSuccess()
        winnerScores = result
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Janken",
            playerNames = activeNames(),
            isLowestScoreWins = true,
            scoreUnit = "strafpunten",
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Janken",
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
                        GameLogoImage(gameType = GameType.JANKEN, size = 32.dp, cornerRadius = 8.dp)
                        Text("Janken", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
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
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Text("Scoremodus", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf("jank" to "Jank-punten", "kaart" to "Kaartwaarden", "snel" to "Snel").forEach { (id, label) ->
                        FilterChip(
                            selected = scoreMode == id,
                            onClick = { scoreMode = id },
                            label = { Text(label, maxLines = 1, fontSize = 12.sp) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }
                Text(
                    when (scoreMode) {
                        "jank" -> "Officiële regel: alleen de laatste speler per ronde ('jankt') krijgt +1 strafpunt. Minste jank-punten wint!"
                        "kaart" -> "Tel de overgebleven kaartwaarden per ronde op. Laagste totaal wint."
                        else -> "Vul direct aan het eind de eindstand in (laagste score wint)."
                    },
                    fontSize = 12.sp,
                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                )

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    (2..6).forEach { n ->
                        FilterChip(
                            selected = playerCount == n,
                            onClick = { playerCount = n },
                            label = { Text("$n", textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth()) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                if (scoreMode == "jank") {
                    Text("Eindlimiet", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(3 to "3×", 5 to "5×", 7 to "7×", 0 to "Vrij").forEach { (valLim, lbl) ->
                            FilterChip(
                                selected = strafLimiet == valLim,
                                onClick = { strafLimiet = valLim },
                                label = { Text(lbl, textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth()) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                }

                Text("Spelers", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                SavedPlayersQuickChips(
                    selectedPlayers = (0 until playerCount).map { playerNames[it] }.filter { it.isNotBlank() },
                    onTogglePlayer = { name ->
                        val existing = (0 until playerCount).indexOfFirst { playerNames[it].equals(name, ignoreCase = true) }
                        if (existing >= 0) {
                            playerNames[existing] = ""
                        } else {
                            val emptyIdx = (0 until playerCount).indexOfFirst { playerNames[it].isBlank() }
                            if (emptyIdx >= 0) playerNames[emptyIdx] = name
                        }
                    },
                    onApplyTafelschikking = { seated ->
                        playerCount = seated.size.coerceIn(2, 6)
                        for (i in 0 until 6) playerNames[i] = seated.getOrElse(i) { "" }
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
                        if (scoreMode == "snel") {
                            startQuickScore = true
                        } else {
                            for (i in 0 until 6) { totalScores[i] = 0; playerPhases[i] = 0; roundInputs[i] = "" }
                            currentRound = 1
                            history.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = jankenPink),
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Text(
                        if (scoreMode == "snel") "Start Snelle Eindscore" else "Start Janken! 😭",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                }
            }
        } else {
            val names = activeNames()
            val pairs = names.indices.map { names[it] to totalScores[it] }
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text("Ronde $currentRound", fontWeight = FontWeight.Bold, fontSize = 20.sp)
                        Text(
                            if (strafLimiet > 0 && scoreMode == "jank") "Limiet: $strafLimiet× janken • Laagste wint" else "Minste strafpunten wint",
                            fontSize = 12.sp,
                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                        )
                    }
                    FilledTonalButton(onClick = { finishNow() }) {
                        Icon(Icons.Default.Flag, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Afronden", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                }

                if (pairs.any { it.second > 0 }) {
                    LiveGameLeadCard(playerScores = pairs, isLowestScoreWins = true, themeColor = jankenPink)
                }

                Text("Spelers & Kaartfase (tik op fase)", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                names.forEachIndexed { idx, name ->
                    val phase = playerPhases[idx]
                    val pCol = phaseColors[phase % 4]
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(name, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    Text(
                                        if (scoreMode == "kaart") "${totalScores[idx]} strafpunten"
                                        else if (totalScores[idx] == 1) "1× gejankt 😭" else "${totalScores[idx]}× gejankt",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        color = if (totalScores[idx] == 0) SuccessGreen else jankenPink
                                    )
                                }
                                Surface(
                                    shape = RoundedCornerShape(20.dp),
                                    color = pCol.copy(alpha = 0.16f),
                                    modifier = Modifier.clickable { playerPhases[idx] = (phase + 1) % 4 }
                                ) {
                                    Text(
                                        phaseLabels[phase % 4],
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = pCol,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                    )
                                }
                                if (scoreMode == "jank") {
                                    Spacer(Modifier.width(8.dp))
                                    Button(
                                        onClick = {
                                            val deltas = MutableList(playerCount) { 0 }
                                            deltas[idx] = 1
                                            totalScores[idx] += 1
                                            history.add(JankenRoundLog(currentRound, deltas, idx))
                                            for (i in 0 until playerCount) playerPhases[i] = 0
                                            if (strafLimiet > 0 && totalScores[idx] >= strafLimiet) {
                                                finishNow()
                                            } else {
                                                currentRound++
                                                saveSession()
                                            }
                                        },
                                        colors = ButtonDefaults.buttonColors(containerColor = jankenPink),
                                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 6.dp),
                                        shape = RoundedCornerShape(10.dp)
                                    ) {
                                        Text("😭 +1", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                    }
                                }
                            }

                            if (scoreMode == "kaart") {
                                OutlinedTextField(
                                    value = roundInputs[idx],
                                    onValueChange = { s -> roundInputs[idx] = s.filter { it.isDigit() } },
                                    label = { Text("Strafpunten deze ronde") },
                                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                                    singleLine = true,
                                    modifier = Modifier.fillMaxWidth()
                                )
                            }
                        }
                    }
                }

                if (scoreMode == "kaart") {
                    Button(
                        onClick = {
                            val deltas = (0 until playerCount).map { roundInputs[it].toIntOrNull() ?: 0 }
                            for (i in 0 until playerCount) {
                                totalScores[i] += deltas[i]
                                roundInputs[i] = ""
                                playerPhases[i] = 0
                            }
                            history.add(JankenRoundLog(currentRound, deltas, null))
                            currentRound++
                            saveSession()
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = jankenPink),
                        modifier = Modifier.fillMaxWidth().height(52.dp),
                        shape = RoundedCornerShape(14.dp)
                    ) {
                        Text("Ronde $currentRound opslaan", fontWeight = FontWeight.Bold)
                    }
                }

                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f))
                ) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                        Text("Snelle regels Janken", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = jankenPink)
                        Text("• Speel gelijk of hoger (meerdere gelijke tegelijk mag!).", fontSize = 12.sp)
                        Text("• 5 = Lager of gelijk (volgende speler speelt ≤ 5).", fontSize = 12.sp)
                        Text("• 4 gelijke op rij = stapel weg + nog een beurt.", fontSize = 12.sp)
                        Text("• Hand → 3 open → 3 blinde kaarten. Laatste speler jankt!", fontSize = 12.sp)
                    }
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Janken (999 Games)", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Elke speler krijgt 3 gedekte kaarten, 3 open kaarten erbovenop en 3 handkaarten.\n\n" +
                    "Speel gelijk of hoger dan de aflegstapel (meerdere gelijke mag). Kun je niet, dan pak je de hele aflegstapel.\n\n" +
                    "• 5 = volgende kaart moet 5 of lager zijn.\n" +
                    "• 4 gelijke op rij = aflegstapel uit het spel + extra beurt.\n" +
                    "• Pas als je hand & trekstapel leeg zijn speel je je 3 open kaarten en daarna blind je 3 gedekte kaarten.\n\n" +
                    "Wie als laatste kaarten over heeft 'jankt' (+1 strafpunt). Minste jank-punten wint!",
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
                if (history.isEmpty()) Text("Nog geen afgeronde rondes.")
                else Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    history.reversed().forEach { rec ->
                        if (rec.loserIndex != null) {
                            Text("Ronde ${rec.roundNumber}: 😭 ${names.getOrElse(rec.loserIndex) { "?" }} jankt (+1)", fontWeight = FontWeight.SemiBold)
                        } else {
                            Text("Ronde ${rec.roundNumber}: " + names.indices.joinToString(" • ") { "${names[it]} +${rec.deltas.getOrElse(it) { 0 }}" }, fontSize = 12.sp)
                        }
                        HorizontalDivider()
                    }
                }
            },
            dismissButton = {
                if (history.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = history.removeAt(history.lastIndex)
                        last.deltas.forEachIndexed { i, d -> if (i < 6) totalScores[i] = (totalScores[i] - d).coerceAtLeast(0) }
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
            title = "Janken Stand",
            subtitle = "Pas de jank-punten / strafpunten per speler aan.",
            onDismiss = { showEditScores = false },
            onSave = { sc -> sc.forEachIndexed { i, v -> if (i < 6) totalScores[i] = v }; saveSession() }
        )
    }
}

// ============================================================================
// 2. BEVERCLAN (999 Games — 2–6 spelers, HOOGSTE score wint!)
// ============================================================================

private data class BeverclanEval(
    val cardSum: Int,
    val bonus: Int,
    val bonusLabel: String?,
    val isInstantWin: Boolean
) {
    val total: Int get() = cardSum + bonus
}

private fun evaluateLodge(cards: List<Int?>): BeverclanEval {
    val vals = cards.filterNotNull()
    val sum = vals.sum()
    val counts = vals.groupingBy { it }.eachCount()
    val maxSame = counts.values.maxOrNull() ?: 0
    return when {
        maxSame >= 5 -> BeverclanEval(sum, 0, "5 gelijke! 🎉 DIRECTE WINST!", true)
        maxSame == 4 -> BeverclanEval(sum, 25, "4 gelijke (+25 pt)", false)
        maxSame == 3 -> BeverclanEval(sum, 15, "3 gelijke (+15 pt)", false)
        else -> BeverclanEval(sum, 0, null, false)
    }
}

private data class BeverclanRoundLog(val roundNumber: Int, val points: List<Int>, val bonuses: List<String>)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BeverclanScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Beverclan", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(2, 6) else 4) }
    var targetRounds by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelRondes"]?.toIntOrNull() ?: 4 else 4) }
    var customRounds by remember { mutableStateOf(false) }
    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var useLodgeMode by remember { mutableStateOf(true) }

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 6) add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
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
    // 6 spelers × 5 slots plat opgeslagen (30 slots)
    val lodgeSlots = remember { mutableStateListOf<Int?>().apply { repeat(30) { add(null) } } }
    var activeSlot by remember { mutableStateOf<Pair<Int, Int>?>(null) } // (player, slot 0..4)
    val directInputs = remember { mutableStateListOf<String>().apply { repeat(6) { add("") } } }
    val history = remember { mutableStateListOf<BeverclanRoundLog>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val beaverBrown = Color(0xFF795548)

    fun activeNames(): List<String> = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }
    fun getPlayerCards(p: Int): List<Int?> = (0 until 5).map { lodgeSlots[p * 5 + it] }

    fun saveSession() {
        val names = activeNames()
        val sc = (0 until playerCount).map { totalScores[it] }
        val bestIdx = sc.indices.maxByOrNull { sc[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Beverclan",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound/$targetRounds • Leider: ${names.getOrElse(bestIdx) { "-" }} (${sc.getOrElse(bestIdx) { 0 }} pt)",
            state = mapOf(
                "huidigeRonde" to currentRound.toString(),
                "doelRondes" to targetRounds.toString(),
                "totaalScores" to sc.joinToString(",")
            )
        )
    }

    fun finishNow(forcedWinnerName: String? = null) {
        val names = activeNames()
        val sc = (0 until playerCount).map { totalScores[it] }
        val winName = forcedWinnerName ?: run {
            val maxV = sc.maxOrNull() ?: 0
            val idx = sc.indexOfFirst { it == maxV }.coerceAtLeast(0)
            names[idx]
        }
        val result = names.indices.map { i ->
            PlayerScore(playerName = names[i], score = sc[i], isWinner = names[i] == winName)
        }
        scoreManager.saveGame("Beverclan", winName, result)
        activeGameManager.clearActiveGame()
        soundManager.playBalzakSuccess()
        winnerScores = result
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Beverclan",
            playerNames = activeNames(),
            isLowestScoreWins = false,
            scoreUnit = "punten",
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Beverclan",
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
                        GameLogoImage(gameType = GameType.BEVERCLAN, size = 32.dp, cornerRadius = 8.dp)
                        Text("Beverclan", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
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
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !isQuickScoreMode, onClick = { isQuickScoreMode = false }, label = { Text("Beverburcht & Bonus") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = isQuickScoreMode, onClick = { isQuickScoreMode = true }, label = { Text("Snelle Eindscore") }, modifier = Modifier.weight(1f))
                }

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    (2..6).forEach { n ->
                        FilterChip(
                            selected = playerCount == n,
                            onClick = {
                                playerCount = n
                                if (!customRounds) targetRounds = if (n == 2) 4 else n
                            },
                            label = { Text("$n", textAlign = TextAlign.Center, modifier = Modifier.fillMaxWidth()) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                if (!isQuickScoreMode) {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth().padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Column {
                                Text("Aantal rondes", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                Text("Officieel: ${if (playerCount == 2) 4 else playerCount} rondes", fontSize = 11.sp, color = Color.Gray)
                            }
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                FilledTonalIconButton(onClick = { if (targetRounds > 1) { targetRounds--; customRounds = true } }) {
                                    Icon(Icons.Default.Remove, contentDescription = null)
                                }
                                Text("$targetRounds", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                                FilledTonalIconButton(onClick = { if (targetRounds < 12) { targetRounds++; customRounds = true } }) {
                                    Icon(Icons.Default.Add, contentDescription = null)
                                }
                            }
                        }
                    }
                }

                Text("Spelers", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                SavedPlayersQuickChips(
                    selectedPlayers = (0 until playerCount).map { playerNames[it] }.filter { it.isNotBlank() },
                    onTogglePlayer = { name ->
                        val existing = (0 until playerCount).indexOfFirst { playerNames[it].equals(name, ignoreCase = true) }
                        if (existing >= 0) playerNames[existing] = ""
                        else {
                            val emptyIdx = (0 until playerCount).indexOfFirst { playerNames[it].isBlank() }
                            if (emptyIdx >= 0) playerNames[emptyIdx] = name
                        }
                    },
                    onApplyTafelschikking = { seated ->
                        playerCount = seated.size.coerceIn(2, 6)
                        if (!customRounds) targetRounds = if (playerCount == 2) 4 else playerCount
                        for (i in 0 until 6) playerNames[i] = seated.getOrElse(i) { "" }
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
                            for (i in 0 until 6) { totalScores[i] = 0; directInputs[i] = "" }
                            for (i in 0 until 30) lodgeSlots[i] = null
                            currentRound = 1
                            history.clear()
                            activeSlot = null
                            isStarted = true
                            saveSession()
                        }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = beaverBrown),
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Text(
                        if (isQuickScoreMode) "Start Snelle Eindscore" else "Bouw de Beverburcht! 🦫",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                }
            }
        } else {
            val names = activeNames()
            val pairs = names.indices.map { names[it] to totalScores[it] }
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text("Ronde $currentRound van $targetRounds", fontWeight = FontWeight.Bold, fontSize = 20.sp)
                        Text("Hoogste score wint! 3=+15 • 4=+25 • 5=Winst", fontSize = 11.sp, color = Color.Gray)
                    }
                    FilledTonalButton(onClick = { finishNow() }) {
                        Icon(Icons.Default.Flag, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Afronden", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                }

                if (pairs.any { it.second > 0 }) {
                    LiveGameLeadCard(playerScores = pairs, isLowestScoreWins = false, themeColor = beaverBrown)
                }

                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = useLodgeMode, onClick = { useLodgeMode = true }, label = { Text("🦫 5-Kaarten Burcht") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = !useLodgeMode, onClick = { useLodgeMode = false }, label = { Text("⚡️ Directe Punten") }, modifier = Modifier.weight(1f))
                }

                names.forEachIndexed { pIdx, name ->
                    val eval = evaluateLodge(getPlayerCards(pIdx))
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(name, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    Text("Totaal: ${totalScores[pIdx]} pt", fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = beaverBrown)
                                }
                                if (useLodgeMode) {
                                    Column(horizontalAlignment = Alignment.End) {
                                        Text("+${eval.total} pt", fontWeight = FontWeight.Bold, fontSize = 16.sp, color = if (eval.isInstantWin) SuccessGreen else MaterialTheme.colorScheme.onSurface)
                                        if (eval.bonusLabel != null) {
                                            Text(eval.bonusLabel, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = if (eval.isInstantWin) SuccessGreen else Color(0xFFEF6C00))
                                        }
                                    }
                                }
                            }

                            if (useLodgeMode) {
                                // Piramide: 2 boven, 3 onder
                                Column(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                        LodgeSlotBox(pIdx, 0, lodgeSlots[pIdx * 5 + 0], activeSlot == (pIdx to 0), beaverBrown) {
                                            activeSlot = if (activeSlot == (pIdx to 0)) null else (pIdx to 0)
                                        }
                                        LodgeSlotBox(pIdx, 1, lodgeSlots[pIdx * 5 + 1], activeSlot == (pIdx to 1), beaverBrown) {
                                            activeSlot = if (activeSlot == (pIdx to 1)) null else (pIdx to 1)
                                        }
                                    }
                                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                        for (s in 2..4) {
                                            LodgeSlotBox(pIdx, s, lodgeSlots[pIdx * 5 + s], activeSlot == (pIdx to s), beaverBrown) {
                                                activeSlot = if (activeSlot == (pIdx to s)) null else (pIdx to s)
                                            }
                                        }
                                    }
                                }

                                if (activeSlot?.first == pIdx) {
                                    val sIdx = activeSlot!!.second
                                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                            Text("Kies kaart (0–9) voor vak ${sIdx + 1}:", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = beaverBrown)
                                            TextButton(onClick = { lodgeSlots[pIdx * 5 + sIdx] = null }, contentPadding = PaddingValues(0.dp)) {
                                                Text("Wis", fontSize = 11.sp, color = Color(0xFFD32F2F))
                                            }
                                        }
                                        listOf(0..4, 5..9).forEach { range ->
                                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                                range.forEach { v ->
                                                    Box(
                                                        modifier = Modifier
                                                            .weight(1f)
                                                            .clip(RoundedCornerShape(8.dp))
                                                            .background(beaverBrown.copy(alpha = 0.16f))
                                                            .clickable {
                                                                lodgeSlots[pIdx * 5 + sIdx] = v
                                                                activeSlot = if (sIdx < 4) (pIdx to (sIdx + 1)) else null
                                                            }
                                                            .padding(vertical = 8.dp),
                                                        contentAlignment = Alignment.Center
                                                    ) {
                                                        Text("$v", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                if (eval.isInstantWin) {
                                    Button(
                                        onClick = {
                                            totalScores[pIdx] += eval.total
                                            finishNow(forcedWinnerName = name)
                                        },
                                        colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen),
                                        modifier = Modifier.fillMaxWidth(),
                                        shape = RoundedCornerShape(10.dp)
                                    ) {
                                        Text("👑 5 Gelijke! $name wint DIRECT!", fontWeight = FontWeight.Bold)
                                    }
                                }
                            } else {
                                OutlinedTextField(
                                    value = directInputs[pIdx],
                                    onValueChange = { s -> directInputs[pIdx] = s.filter { it.isDigit() } },
                                    label = { Text("Punten deze ronde (incl. bonus)") },
                                    keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                                    singleLine = true,
                                    modifier = Modifier.fillMaxWidth()
                                )
                            }
                        }
                    }
                }

                Button(
                    onClick = {
                        val pts = mutableListOf<Int>()
                        val bonuses = mutableListOf<String>()
                        var instantWinner: String? = null
                        for (i in 0 until playerCount) {
                            if (useLodgeMode) {
                                val ev = evaluateLodge(getPlayerCards(i))
                                pts.add(ev.total)
                                bonuses.add(ev.bonusLabel ?: "")
                                if (ev.isInstantWin) instantWinner = names[i]
                            } else {
                                pts.add(directInputs[i].toIntOrNull() ?: 0)
                                bonuses.add("")
                            }
                            totalScores[i] += pts[i]
                            directInputs[i] = ""
                        }
                        for (i in 0 until 30) lodgeSlots[i] = null
                        activeSlot = null
                        history.add(BeverclanRoundLog(currentRound, pts, bonuses))
                        when {
                            instantWinner != null -> finishNow(forcedWinnerName = instantWinner)
                            currentRound >= targetRounds -> finishNow()
                            else -> { currentRound++; saveSession() }
                        }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = beaverBrown),
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Text(
                        if (currentRound >= targetRounds) "Ronde $currentRound opslaan & Eindstand 🏆" else "Ronde $currentRound opslaan",
                        fontWeight = FontWeight.Bold,
                        fontSize = 15.sp
                    )
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Beverclan (999 Games)", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "De grote broer van Beverbende — maar bij Beverclan wint juist de HOOGSTE score!\n\n" +
                    "Elke speler heeft een beverburcht van 5 kaarten (3 onder, 2 boven) met waarden 0 t/m 9.\n\n" +
                    "Setbonussen:\n" +
                    "• 3 gelijke kaarten = +15 bonuspunten\n" +
                    "• 4 gelijke kaarten = +25 bonuspunten\n" +
                    "• 5 gelijke kaarten = DIRECTE WINST van het hele spel!\n\n" +
                    "Officieel speel je evenveel rondes als er spelers zijn (bij 2 spelers: 4 rondes).",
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
                if (history.isEmpty()) Text("Nog geen afgeronde rondes.")
                else Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    history.reversed().forEach { rec ->
                        Text("Ronde ${rec.roundNumber}", fontWeight = FontWeight.Bold)
                        Text(names.indices.joinToString(" • ") { i ->
                            val b = rec.bonuses.getOrElse(i) { "" }
                            "${names[i]}: +${rec.points.getOrElse(i) { 0 }}${if (b.isNotEmpty()) " ($b)" else ""}"
                        }, fontSize = 12.sp)
                        HorizontalDivider()
                    }
                }
            },
            dismissButton = {
                if (history.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = history.removeAt(history.lastIndex)
                        last.points.forEachIndexed { i, p -> if (i < 6) totalScores[i] = (totalScores[i] - p).coerceAtLeast(0) }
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
            isLowestScoreWins = false,
            title = "Beverclan Stand",
            subtitle = "Pas de punten per speler aan.",
            onDismiss = { showEditScores = false },
            onSave = { sc -> sc.forEachIndexed { i, v -> if (i < 6) totalScores[i] = v }; saveSession() }
        )
    }
}

@Composable
private fun LodgeSlotBox(
    playerIdx: Int,
    slotIdx: Int,
    value: Int?,
    isSelected: Boolean,
    accentColor: Color,
    onClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .size(width = 58.dp, height = 46.dp)
            .clip(RoundedCornerShape(10.dp))
            .background(if (value != null) accentColor.copy(alpha = 0.2f) else MaterialTheme.colorScheme.surface)
            .border(
                width = if (isSelected) 2.5.dp else 1.dp,
                color = if (isSelected) Color(0xFFEF6C00) else accentColor.copy(alpha = 0.4f),
                shape = RoundedCornerShape(10.dp)
            )
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = value?.toString() ?: "?",
            fontWeight = FontWeight.Bold,
            fontSize = if (value != null) 20.sp else 14.sp,
            color = if (value != null) MaterialTheme.colorScheme.onSurface else Color.Gray
        )
    }
}

// ============================================================================
// 3. CODENAMES (White Goblin Games — Team Rood vs Team Blauw)
// ============================================================================

private enum class CnTile(val color: Color, val label: String) {
    RED(Color(0xFFD63038), "R"),
    BLUE(Color(0xFF2370D9), "B"),
    NEUTRAL(Color(0xFFCCB88F), "•"),
    ASSASSIN(Color(0xFF21232B), "☠️")
}

private data class CnRoundLog(val roundNumber: Int, val redWon: Boolean, val reason: String)

private fun buildCodenamesBoard(redStarts: Boolean): List<CnTile> {
    val list = mutableListOf<CnTile>()
    repeat(if (redStarts) 9 else 8) { list.add(CnTile.RED) }
    repeat(if (redStarts) 8 else 9) { list.add(CnTile.BLUE) }
    repeat(7) { list.add(CnTile.NEUTRAL) }
    list.add(CnTile.ASSASSIN)
    return list.shuffled()
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CodenamesScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Codenames", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var teamRedName by remember { mutableStateOf(if (isResume && session != null) session.playerNames.getOrElse(0) { "Team Rood" } else "Team Rood") }
    var teamBlueName by remember { mutableStateOf(if (isResume && session != null) session.playerNames.getOrElse(1) { "Team Blauw" } else "Team Blauw") }
    val redPlayers = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) {
                session.stateData["redPlayers"]?.split("|")?.filter { it.isNotBlank() }?.forEach { add(it) }
            }
        }
    }
    val bluePlayers = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) {
                session.stateData["bluePlayers"]?.split("|")?.filter { it.isNotBlank() }?.forEach { add(it) }
            }
        }
    }
    var activeAssignRed by remember { mutableStateOf(true) }
    var newPlayerInput by remember { mutableStateOf("") }
    var doelWins by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelWins"]?.toIntOrNull() ?: 2 else 2) }
    var timerSeconds by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["timerSeconds"]?.toIntOrNull() ?: 90 else 90) }

    val savedScores = if (isResume && session != null) session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() } else null
    var redWins by remember { mutableIntStateOf(savedScores?.getOrNull(0) ?: 0) }
    var blueWins by remember { mutableIntStateOf(savedScores?.getOrNull(1) ?: 0) }
    var currentMatch by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigPotje"]?.toIntOrNull() ?: 1 else 1) }

    var redStarts by remember { mutableStateOf((0..1).random() == 0) }
    var board by remember { mutableStateOf(buildCodenamesBoard(redStarts)) }
    val revealed = remember { mutableStateListOf<Boolean>().apply { repeat(25) { add(false) } } }
    var showKeyColors by remember { mutableStateOf(true) }

    var remainingTime by remember { mutableIntStateOf(timerSeconds) }
    var timerRunning by remember { mutableStateOf(false) }

    var showAssassinDialog by remember { mutableStateOf(false) }
    val history = remember { mutableStateListOf<CnRoundLog>() }
    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val cleanRed = teamRedName.trim().ifEmpty { "Team Rood" }
    val cleanBlue = teamBlueName.trim().ifEmpty { "Team Blauw" }

    LaunchedEffect(timerRunning, remainingTime) {
        if (timerRunning && remainingTime > 0) {
            delay(1000L)
            remainingTime -= 1
            if (remainingTime == 0) {
                timerRunning = false
            }
        }
    }

    fun newKeyCard(flipStarter: Boolean) {
        if (flipStarter) redStarts = !redStarts
        board = buildCodenamesBoard(redStarts)
        for (i in 0 until 25) revealed[i] = false
        timerRunning = false
        remainingTime = timerSeconds
    }

    fun saveSession() {
        activeGameManager.saveActiveGame(
            gameName = "Codenames",
            playerNames = listOf(cleanRed, cleanBlue),
            currentRound = currentMatch,
            summary = "$cleanRed $redWins – $blueWins $cleanBlue • Potje $currentMatch",
            state = mapOf(
                "huidigPotje" to currentMatch.toString(),
                "doelWins" to doelWins.toString(),
                "timerSeconds" to timerSeconds.toString(),
                "totaalScores" to "$redWins,$blueWins",
                "redPlayers" to redPlayers.joinToString("|"),
                "bluePlayers" to bluePlayers.joinToString("|")
            )
        )
    }

    fun finishMatchNow() {
        timerRunning = false
        val redWon = redWins >= blueWins
        val baseWinner = if (redWon) cleanRed else cleanBlue
        val winningPlayers = if (redWon) redPlayers.toList() else bluePlayers.toList()
        val displayWinner = if (winningPlayers.isEmpty()) baseWinner else "$baseWinner (${winningPlayers.joinToString(" & ")})"
        val res = listOf(
            PlayerScore(
                playerName = if (redPlayers.isEmpty()) cleanRed else "$cleanRed (${redPlayers.joinToString(", ")})",
                score = redWins,
                isWinner = redWon
            ),
            PlayerScore(
                playerName = if (bluePlayers.isEmpty()) cleanBlue else "$cleanBlue (${bluePlayers.joinToString(", ")})",
                score = blueWins,
                isWinner = !redWon
            )
        )
        if (redPlayers.isNotEmpty() || bluePlayers.isNotEmpty()) {
            scoreManager.saveTeamGame(
                gameName = "Codenames",
                teams = listOf(
                    TeamGameInput(
                        teamName = cleanRed,
                        playerNames = if (redPlayers.isEmpty()) listOf(cleanRed) else redPlayers.toList(),
                        score = redWins,
                        isWinner = redWon
                    ),
                    TeamGameInput(
                        teamName = cleanBlue,
                        playerNames = if (bluePlayers.isEmpty()) listOf(cleanBlue) else bluePlayers.toList(),
                        score = blueWins,
                        isWinner = !redWon
                    )
                )
            )
        } else {
            scoreManager.saveGame("Codenames", displayWinner, res)
        }
        activeGameManager.clearActiveGame()
        soundManager.playBalzakSuccess()
        winnerScores = res
    }

    fun awardRound(redWon: Boolean, reason: String) {
        if (redWon) redWins++ else blueWins++
        history.add(CnRoundLog(currentMatch, redWon, reason))
        if (doelWins > 0 && (redWins >= doelWins || blueWins >= doelWins)) {
            finishMatchNow()
            return
        }
        currentMatch++
        newKeyCard(flipStarter = true)
        saveSession()
    }

    if (startQuickScore) {
        val qRed = if (redPlayers.isEmpty()) cleanRed else "$cleanRed (${redPlayers.joinToString(", ")})"
        val qBlue = if (bluePlayers.isEmpty()) cleanBlue else "$cleanBlue (${bluePlayers.joinToString(", ")})"
        SnelleEindscoreScreen(
            gameName = "Codenames",
            playerNames = listOf(qRed, qBlue),
            isLowestScoreWins = false,
            scoreUnit = "potjes",
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Codenames",
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: cleanRed,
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
                        GameLogoImage(gameType = GameType.CODENAMES, size = 32.dp, cornerRadius = 8.dp)
                        Text("Codenames", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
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
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(selected = !isQuickScoreMode, onClick = { isQuickScoreMode = false }, label = { Text("Sleutelkaart & Score") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = isQuickScoreMode, onClick = { isQuickScoreMode = true }, label = { Text("Snelle Eindscore") }, modifier = Modifier.weight(1f))
                }

                // Bestaande spelers toewijzen aan Team Rood of Team Blauw
                Text("Spelers kiezen per team", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(
                        selected = activeAssignRed,
                        onClick = { activeAssignRed = true },
                        label = { Text("🔴 Naar $cleanRed", maxLines = 1, overflow = TextOverflow.Ellipsis) },
                        modifier = Modifier.weight(1f)
                    )
                    FilterChip(
                        selected = !activeAssignRed,
                        onClick = { activeAssignRed = false },
                        label = { Text("🔵 Naar $cleanBlue", maxLines = 1, overflow = TextOverflow.Ellipsis) },
                        modifier = Modifier.weight(1f)
                    )
                }

                SavedPlayersQuickChips(
                    selectedPlayers = if (activeAssignRed) redPlayers.toList() else bluePlayers.toList(),
                    onTogglePlayer = { name ->
                        if (activeAssignRed) {
                            if (redPlayers.any { it.equals(name, ignoreCase = true) }) {
                                redPlayers.removeAll { it.equals(name, ignoreCase = true) }
                            } else {
                                bluePlayers.removeAll { it.equals(name, ignoreCase = true) }
                                redPlayers.add(name)
                            }
                        } else {
                            if (bluePlayers.any { it.equals(name, ignoreCase = true) }) {
                                bluePlayers.removeAll { it.equals(name, ignoreCase = true) }
                            } else {
                                redPlayers.removeAll { it.equals(name, ignoreCase = true) }
                                bluePlayers.add(name)
                            }
                        }
                    },
                    onApplyTafelschikking = { seated ->
                        redPlayers.clear()
                        bluePlayers.clear()
                        seated.forEachIndexed { idx, p ->
                            if (idx % 2 == 0) redPlayers.add(p) else bluePlayers.add(p)
                        }
                    }
                )

                // Nieuwe speler direct toevoegen aan gekozen team
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    OutlinedTextField(
                        value = newPlayerInput,
                        onValueChange = { newPlayerInput = it },
                        label = { Text("Nieuwe speler voor ${if (activeAssignRed) cleanRed else cleanBlue}") },
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    FilledTonalButton(
                        onClick = {
                            val trimmed = newPlayerInput.trim()
                            if (trimmed.isNotEmpty()) {
                                scoreManager.savePlayerName(trimmed)
                                if (activeAssignRed) {
                                    bluePlayers.removeAll { it.equals(trimmed, ignoreCase = true) }
                                    if (redPlayers.none { it.equals(trimmed, ignoreCase = true) }) redPlayers.add(trimmed)
                                } else {
                                    redPlayers.removeAll { it.equals(trimmed, ignoreCase = true) }
                                    if (bluePlayers.none { it.equals(trimmed, ignoreCase = true) }) bluePlayers.add(trimmed)
                                }
                                newPlayerInput = ""
                            }
                        },
                        enabled = newPlayerInput.isNotBlank()
                    ) {
                        Icon(Icons.Default.Add, contentDescription = "Toevoegen")
                    }
                }

                if (redPlayers.size + bluePlayers.size >= 2) {
                    OutlinedButton(
                        onClick = {
                            val all = (redPlayers + bluePlayers).shuffled()
                            val half = (all.size + 1) / 2
                            redPlayers.clear(); redPlayers.addAll(all.take(half))
                            bluePlayers.clear(); bluePlayers.addAll(all.drop(half))
                        },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(Icons.Default.Shuffle, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(6.dp))
                        Text("Verdeel spelers willekeurig over Rood & Blauw", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                    }
                }

                // Team Rood kaart
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(14.dp),
                    border = BorderStroke(if (activeAssignRed) 2.dp else 1.dp, CnTile.RED.color.copy(alpha = if (activeAssignRed) 0.7f else 0.3f)),
                    colors = CardDefaults.cardColors(containerColor = CnTile.RED.color.copy(alpha = 0.06f))
                ) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedTextField(
                            value = teamRedName,
                            onValueChange = { teamRedName = it },
                            label = { Text("🔴 Team Rood (${redPlayers.size} spelers)") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        if (redPlayers.isEmpty()) {
                            Text("Tik hierboven op spelers om ze in Team Rood te zetten.", fontSize = 12.sp, color = Color.Gray)
                        } else {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Text(
                                    "Spelers: ${redPlayers.joinToString(", ")}",
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = CnTile.RED.color,
                                    modifier = Modifier.weight(1f)
                                )
                                TextButton(onClick = { redPlayers.clear() }, contentPadding = PaddingValues(0.dp)) {
                                    Text("Wis", fontSize = 11.sp, color = CnTile.RED.color)
                                }
                            }
                        }
                    }
                }

                // Team Blauw kaart
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(14.dp),
                    border = BorderStroke(if (!activeAssignRed) 2.dp else 1.dp, CnTile.BLUE.color.copy(alpha = if (!activeAssignRed) 0.7f else 0.3f)),
                    colors = CardDefaults.cardColors(containerColor = CnTile.BLUE.color.copy(alpha = 0.06f))
                ) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedTextField(
                            value = teamBlueName,
                            onValueChange = { teamBlueName = it },
                            label = { Text("🔵 Team Blauw (${bluePlayers.size} spelers)") },
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                        if (bluePlayers.isEmpty()) {
                            Text("Tik hierboven op spelers om ze in Team Blauw te zetten.", fontSize = 12.sp, color = Color.Gray)
                        } else {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                Text(
                                    "Spelers: ${bluePlayers.joinToString(", ")}",
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.SemiBold,
                                    color = CnTile.BLUE.color,
                                    modifier = Modifier.weight(1f)
                                )
                                TextButton(onClick = { bluePlayers.clear() }, contentPadding = PaddingValues(0.dp)) {
                                    Text("Wis", fontSize = 11.sp, color = CnTile.BLUE.color)
                                }
                            }
                        }
                    }
                }

                if (!isQuickScoreMode) {
                    Text("Wedstrijdformaat", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(1 to "1 Potje", 2 to "Best of 3", 3 to "Best of 5", 0 to "Vrij").forEach { (v, l) ->
                            FilterChip(
                                selected = doelWins == v,
                                onClick = { doelWins = v },
                                label = { Text(l, fontSize = 11.sp, maxLines = 1) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }

                    Text("Zandloper / Beurttimer", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(0 to "Uit", 60 to "60s", 90 to "90s", 120 to "120s").forEach { (v, l) ->
                            FilterChip(
                                selected = timerSeconds == v,
                                onClick = { timerSeconds = v },
                                label = { Text(l, fontSize = 12.sp) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                }

                Button(
                    onClick = {
                        if (isQuickScoreMode) {
                            startQuickScore = true
                        } else {
                            redWins = 0; blueWins = 0; currentMatch = 1; history.clear()
                            newKeyCard(flipStarter = false)
                            isStarted = true
                            saveSession()
                        }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = CnTile.RED.color),
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Text(
                        if (isQuickScoreMode) "Start Snelle Eindscore" else "Genereer Sleutelkaart 🕵️",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                }
            }
        } else {
            val redRemaining = board.indices.count { board[it] == CnTile.RED && !revealed[it] }
            val blueRemaining = board.indices.count { board[it] == CnTile.BLUE && !revealed[it] }

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 16.dp, top = 12.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // Team scorekaarten
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    CnTeamCard(cleanRed, redPlayers.toList(), redWins, redRemaining, redStarts, CnTile.RED.color, Modifier.weight(1f))
                    CnTeamCard(cleanBlue, bluePlayers.toList(), blueWins, blueRemaining, !redStarts, CnTile.BLUE.color, Modifier.weight(1f))
                }

                // Start-indicator + Verberg/Toon knop
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        "Potje $currentMatch • ${if (redStarts) cleanRed else cleanBlue} begint (9)",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Bold
                    )
                    FilledTonalButton(
                        onClick = { showKeyColors = !showKeyColors },
                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 4.dp)
                    ) {
                        Icon(if (showKeyColors) Icons.Default.VisibilityOff else Icons.Default.Visibility, contentDescription = null, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(4.dp))
                        Text(if (showKeyColors) "Verberg" else "Toon", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                }

                // 5x5 Spelleider Sleutelkaart
                Card(
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(16.dp),
                    border = BorderStroke(2.5.dp, if (redStarts) CnTile.RED.color.copy(alpha = 0.65f) else CnTile.BLUE.color.copy(alpha = 0.65f)),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                ) {
                    Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (row in 0 until 5) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                for (col in 0 until 5) {
                                    val idx = row * 5 + col
                                    val tile = board[idx]
                                    val isRev = revealed[idx]
                                    val bgColor = if (showKeyColors || isRev) tile.color.copy(alpha = if (isRev) 0.35f else 0.95f) else MaterialTheme.colorScheme.surface
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .aspectRatio(1f)
                                            .clip(RoundedCornerShape(10.dp))
                                            .background(bgColor)
                                            .border(
                                                width = if (isRev) 2.dp else 1.dp,
                                                color = if (isRev) Color.White.copy(alpha = 0.7f) else Color.Black.copy(alpha = 0.12f),
                                                shape = RoundedCornerShape(10.dp)
                                            )
                                            .clickable {
                                                revealed[idx] = !revealed[idx]
                                                if (revealed[idx]) {
                                                    val rLeft = board.indices.count { board[it] == CnTile.RED && !revealed[it] }
                                                    val bLeft = board.indices.count { board[it] == CnTile.BLUE && !revealed[it] }
                                                    when {
                                                        tile == CnTile.ASSASSIN -> showAssassinDialog = true
                                                        rLeft == 0 -> awardRound(true, "Alle rode agenten gevonden!")
                                                        bLeft == 0 -> awardRound(false, "Alle blauwe agenten gevonden!")
                                                    }
                                                }
                                            },
                                        contentAlignment = Alignment.Center
                                    ) {
                                        when {
                                            isRev -> Icon(
                                                if (tile == CnTile.ASSASSIN) Icons.Default.Dangerous else Icons.Default.Check,
                                                contentDescription = null,
                                                tint = if (tile == CnTile.NEUTRAL) MaterialTheme.colorScheme.onSurface else tile.color
                                            )
                                            showKeyColors -> Text(
                                                tile.label,
                                                fontWeight = FontWeight.Black,
                                                fontSize = 16.sp,
                                                color = if (tile == CnTile.NEUTRAL) Color.Black.copy(alpha = 0.65f) else Color.White
                                            )
                                            else -> Text("${idx + 1}", fontSize = 11.sp, color = Color.Gray, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }
                            }
                        }
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Text("Tik vakje zodra geraden", fontSize = 11.sp, color = Color.Gray)
                            TextButton(onClick = { newKeyCard(flipStarter = false) }, contentPadding = PaddingValues(horizontal = 8.dp, vertical = 0.dp)) {
                                Icon(Icons.Default.Shuffle, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(Modifier.width(4.dp))
                                Text("Nieuwe kaart", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Optionele Zandloper / Timer
                if (timerSeconds > 0) {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth().padding(12.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Icon(Icons.Default.HourglassBottom, contentDescription = null, tint = if (remainingTime <= 10) CnTile.RED.color else Color(0xFFEF6C00))
                                val mins = remainingTime / 60
                                val secs = remainingTime % 60
                                Text(
                                    String.format("%d:%02d", mins, secs),
                                    fontWeight = FontWeight.Black,
                                    fontSize = 22.sp,
                                    color = if (remainingTime <= 10) CnTile.RED.color else MaterialTheme.colorScheme.onSurface
                                )
                            }
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = {
                                        if (remainingTime == 0) remainingTime = timerSeconds
                                        timerRunning = !timerRunning
                                    },
                                    colors = ButtonDefaults.buttonColors(containerColor = if (timerRunning) Color(0xFFEF6C00) else SuccessGreen),
                                    contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp)
                                ) {
                                    Text(if (timerRunning) "Pauze" else "Start", fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                }
                                FilledTonalIconButton(onClick = { timerRunning = false; remainingTime = timerSeconds }) {
                                    Icon(Icons.Default.Refresh, contentDescription = "Reset")
                                }
                            }
                        }
                    }
                }

                // Handmatig potje toekennen
                Text("Potje afronden", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(
                        onClick = { awardRound(true, "Alle rode agenten gevonden") },
                        colors = ButtonDefaults.buttonColors(containerColor = CnTile.RED.color),
                        modifier = Modifier.weight(1f).height(52.dp),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Text("🏆 $cleanRed +1", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                    Button(
                        onClick = { awardRound(false, "Alle blauwe agenten gevonden") },
                        colors = ButtonDefaults.buttonColors(containerColor = CnTile.BLUE.color),
                        modifier = Modifier.weight(1f).height(52.dp),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Text("🏆 $cleanBlue +1", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                    }
                }

                OutlinedButton(
                    onClick = { finishMatchNow() },
                    modifier = Modifier.fillMaxWidth().height(48.dp),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Icon(Icons.Default.Flag, contentDescription = null, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(6.dp))
                    Text("Wedstrijd beëindigen & Uitslag opslaan", fontWeight = FontWeight.Bold)
                }
            }
        }
    }

    if (showAssassinDialog) {
        AlertDialog(
            onDismissRequest = {
                showAssassinDialog = false
                val aIdx = board.indexOf(CnTile.ASSASSIN)
                if (aIdx >= 0) revealed[aIdx] = false
            },
            title = { Text("☠️ Huurmoordenaar geraakt!", fontWeight = FontWeight.Bold) },
            text = { Text("Welk team wees het zwarte huurmoordenaar-woord aan? De tegenstander wint dit potje direct!") },
            confirmButton = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Button(
                        onClick = { showAssassinDialog = false; awardRound(false, "$cleanRed raakte de Huurmoordenaar ☠️") },
                        colors = ButtonDefaults.buttonColors(containerColor = CnTile.BLUE.color),
                        modifier = Modifier.fillMaxWidth()
                    ) { Text("$cleanRed geraakt → $cleanBlue wint!") }
                    Button(
                        onClick = { showAssassinDialog = false; awardRound(true, "$cleanBlue raakte de Huurmoordenaar ☠️") },
                        colors = ButtonDefaults.buttonColors(containerColor = CnTile.RED.color),
                        modifier = Modifier.fillMaxWidth()
                    ) { Text("$cleanBlue geraakt → $cleanRed wint!") }
                }
            },
            dismissButton = {
                TextButton(onClick = {
                    showAssassinDialog = false
                    val aIdx = board.indexOf(CnTile.ASSASSIN)
                    if (aIdx >= 0) revealed[aIdx] = false
                }) { Text("Annuleren") }
            }
        )
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Codenames", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Team Rood vs Team Blauw! Op tafel liggen 25 woordkaarten in een 5×5 raster.\n\n" +
                    "Alleen de twee spelleiders (Spymasters) zien de 5×5 sleutelkaart:\n" +
                    "• Beginnend team: 9 agenten\n" +
                    "• Andere team: 8 agenten\n" +
                    "• 7 neutrale omstanders\n" +
                    "• 1 zwarte Huurmoordenaar ☠️ (direct verliezen!)\n\n" +
                    "Geef een hint van exact ÉÉN woord + ÉÉN getal (bijv. 'Oceaan 3'). Het team mag dat aantal + 1 woorden aanwijzen.",
                    modifier = Modifier.verticalScroll(rememberScrollState())
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }

    if (showHistory) {
        AlertDialog(
            onDismissRequest = { showHistory = false },
            title = { Text("Potjeshistorie", fontWeight = FontWeight.Bold) },
            text = {
                if (history.isEmpty()) Text("Nog geen afgeronde potjes.")
                else Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    history.reversed().forEach { rec ->
                        Text("Potje ${rec.roundNumber}: ${if (rec.redWon) "🔴 $cleanRed" else "🔵 $cleanBlue"}", fontWeight = FontWeight.Bold)
                        Text(rec.reason, fontSize = 12.sp, color = Color.Gray)
                        HorizontalDivider()
                    }
                }
            },
            dismissButton = {
                if (history.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = history.removeAt(history.lastIndex)
                        if (last.redWon) redWins = (redWins - 1).coerceAtLeast(0) else blueWins = (blueWins - 1).coerceAtLeast(0)
                        currentMatch = (currentMatch - 1).coerceAtLeast(1)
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
            playerNames = listOf(cleanRed, cleanBlue),
            currentScores = listOf(redWins, blueWins),
            isLowestScoreWins = false,
            title = "Codenames Stand",
            subtitle = "Pas de gewonnen potjes per team aan.",
            onDismiss = { showEditScores = false },
            onSave = { sc ->
                if (sc.size == 2) { redWins = sc[0]; blueWins = sc[1]; saveSession() }
            }
        )
    }
}

@Composable
private fun CnTeamCard(
    name: String,
    players: List<String>,
    wins: Int,
    remaining: Int,
    isStarter: Boolean,
    color: Color,
    modifier: Modifier = Modifier
) {
    Card(
        modifier = modifier,
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = color.copy(alpha = 0.12f)),
        border = BorderStroke(1.5.dp, color.copy(alpha = 0.45f))
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(vertical = 10.dp, horizontal = 8.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(name, fontWeight = FontWeight.Bold, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                if (isStarter) {
                    Surface(shape = RoundedCornerShape(6.dp), color = color) {
                        Text("START", fontSize = 8.sp, fontWeight = FontWeight.Black, color = Color.White, modifier = Modifier.padding(horizontal = 4.dp, vertical = 1.dp))
                    }
                }
            }
            if (players.isNotEmpty()) {
                Text(
                    players.joinToString(", "),
                    fontSize = 10.sp,
                    color = Color.Gray,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                    textAlign = TextAlign.Center
                )
            }
            Text("$wins", fontWeight = FontWeight.Black, fontSize = 32.sp, color = color)
            Text("$remaining agenten over", fontSize = 11.sp, color = Color.Gray)
        }
    }
}
