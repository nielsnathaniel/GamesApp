package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material.icons.automirrored.filled.Undo
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

internal data class KippenHokBreakdown(
    val henGroups: List<Int> = emptyList(), // 1=1, 2=3, 3=6, 4=10, 5=15, 6+=21
    val kuikenParen: Int = 0,               // × 5 pt
    val hanenGeldig: Int = 0,               // × 4 pt
    val eieren: Int = 0,                    // × 1 pt
    val kloekEieren: Int = 0,               // × 1 pt
    val ziekeKipZonderArts: Int = 0,        // × -2 pt
    val ziekeKipMetArts: Int = 0            // × +6 pt
) {
    val henTotal: Int get() = henGroups.sumOf { henGroupPoints(it) }
    val total: Int get() = henTotal +
        (kuikenParen * 5) +
        (hanenGeldig * 4) +
        eieren +
        kloekEieren -
        (ziekeKipZonderArts * 2) +
        (ziekeKipMetArts * 6)

    companion object {
        fun henGroupPoints(size: Int): Int = when {
            size <= 0 -> 0
            size == 1 -> 1
            size == 2 -> 3
            size == 3 -> 6
            size == 4 -> 10
            size == 5 -> 15
            else -> 21
        }
    }
}

// MARK: - Kippen Schikken (2-4 spelers, hoogste score wint)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun KippenSchikkenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Kippen Schikken", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size else 3) }
    var targetRounds by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelRondes"]?.toIntOrNull() ?: 1 else 1) }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) {
                session.playerNames.forEach { add(it) }
                while (size < 4) add("")
            } else {
                repeat(4) { add("") }
            }
        }
    }

    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var useCategories by remember { mutableStateOf(true) }

    val totals = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 4) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val directRoundScores = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["directeRondePunten"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 4) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val hokBreakdowns = remember {
        mutableStateListOf(
            KippenHokBreakdown(),
            KippenHokBreakdown(),
            KippenHokBreakdown(),
            KippenHokBreakdown()
        )
    }

    var showRules by remember { mutableStateOf(false) }
    var scannerPlayerIdx by remember { mutableStateOf<Int?>(null) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }
    fun roundScoreFor(i: Int) = if (useCategories) hokBreakdowns[i].total else directRoundScores[i]

    fun saveSession() {
        val names = activeNames()
        activeGameManager.saveActiveGame(
            gameName = "Kippen Schikken",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound/$targetRounds",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "doelRondes" to "$targetRounds",
                "totaalScores" to (0 until playerCount).joinToString(",") { "${totals[it]}" },
                "directeRondePunten" to (0 until playerCount).joinToString(",") { "${directRoundScores[it]}" }
            )
        )
    }

    fun commitRoundOrFinish() {
        for (i in 0 until playerCount) {
            totals[i] += roundScoreFor(i)
            directRoundScores[i] = 0
            hokBreakdowns[i] = KippenHokBreakdown()
        }
        if (currentRound >= targetRounds) {
            val names = activeNames()
            val sorted = names.mapIndexed { i, n ->
                PlayerScore(playerName = n, score = totals[i], isWinner = false)
            }.sortedByDescending { it.score }
            val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
            val finalList = sorted.mapIndexed { i, ps -> ps.copy(isWinner = i == 0) }
            scoreManager.saveGame("Kippen Schikken", winner, finalList)
            soundManager.playBalzakSuccess()
            activeGameManager.clearActiveGame()
            winnerScores = finalList
        } else {
            currentRound += 1
            soundManager.playTick()
            saveSession()
        }
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Kippen Schikken",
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
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = GameType.KIPPEN_SCHIKKEN, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(Modifier.width(10.dp))
                        Text("Kippen Schikken", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showRules = true }) {
                        Icon(Icons.AutoMirrored.Filled.HelpOutline, contentDescription = "Spelregels")
                    }
                }
            )
        }
    ) { padding ->
        if (!isStarted) {
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding(),
                contentPadding = PaddingValues(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                item {
                    AppCard {
                        Text("Aantal spelers (2–4)", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            (2..4).forEach { n ->
                                FilterChip(
                                    selected = playerCount == n,
                                    onClick = { playerCount = n },
                                    label = { Text("$n") },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                        Spacer(Modifier.height(14.dp))
                        Text("Speelwijze", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf(1 to "1 Potje", 3 to "3 Rondes", 5 to "5 Rondes").forEach { (r, lbl) ->
                                FilterChip(
                                    selected = targetRounds == r,
                                    onClick = { targetRounds = r },
                                    label = { Text(lbl) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }

                if (savedNames.isNotEmpty()) {
                    item {
                        LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            items(savedNames.size) { idx ->
                                val name = savedNames[idx]
                                AssistChip(
                                    onClick = {
                                        val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                                        if (emptyIdx != null) playerNames[emptyIdx] = name
                                    },
                                    label = { Text(name) }
                                )
                            }
                        }
                    }
                }

                item {
                    AppCard {
                        Text("Spelersnamen", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        (0 until playerCount).forEach { i ->
                            OutlinedTextField(
                                value = playerNames[i],
                                onValueChange = { playerNames[i] = it },
                                label = { Text("Speler ${i + 1}") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp)
                            )
                        }
                    }
                }

                item {
                    Button(
                        onClick = { isStarted = true; saveSession() },
                        modifier = Modifier.fillMaxWidth().height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                    ) {
                        Icon(Icons.Default.PlayArrow, null)
                        Spacer(Modifier.width(8.dp))
                        Text("Start Kippen Schikken", fontWeight = FontWeight.Bold)
                    }
                }
            }
        } else {
            val names = activeNames()
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding(),
                contentPadding = PaddingValues(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                item {
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(
                                    if (targetRounds == 1) "Kippenhok Eindtelling" else "Ronde $currentRound van $targetRounds",
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 16.sp
                                )
                                Text("Hoogste score wint", style = MaterialTheme.typography.bodySmall, color = AccentOrange)
                            }
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                FilterChip(selected = !useCategories, onClick = { useCategories = false }, label = { Text("Snel", fontSize = 12.sp) })
                                FilterChip(selected = useCategories, onClick = { useCategories = true }, label = { Text("Per hok", fontSize = 12.sp) })
                            }
                        }
                    }
                }

                items(playerCount) { idx ->
                    val rScore = roundScoreFor(idx)
                    val previewTotal = totals[idx] + rScore
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Button(
                                    onClick = { scannerPlayerIdx = idx },
                                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp),
                                    modifier = Modifier.height(32.dp),
                                    shape = RoundedCornerShape(16.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                                ) {
                                    Icon(Icons.Default.CameraAlt, null, modifier = Modifier.size(14.dp))
                                    Spacer(Modifier.width(4.dp))
                                    Text("4×3 Hok", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                }
                                Text("$previewTotal pt", fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = AccentOrange)
                            }
                        }
                        Spacer(Modifier.height(10.dp))
                        if (useCategories) {
                            val hok = hokBreakdowns[idx]
                            // 1. Hen-groepen
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("🐔 Hen-groepen (↔ ↕)", fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                                Text(
                                    "+${hok.henTotal} pt",
                                    fontWeight = FontWeight.Bold,
                                    color = if (hok.henTotal > 0) AccentOrange else Color.Gray,
                                    fontSize = 13.sp
                                )
                            }
                            Spacer(Modifier.height(6.dp))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                            ) {
                                listOf(1, 2, 3, 4, 5, 6).forEach { size ->
                                    val lbl = if (size == 6) "6+" else "$size"
                                    val pts = KippenHokBreakdown.henGroupPoints(size)
                                    FilledTonalButton(
                                        onClick = {
                                            hokBreakdowns[idx] = hok.copy(henGroups = hok.henGroups + size)
                                            saveSession()
                                        },
                                        modifier = Modifier.weight(1f).height(44.dp),
                                        contentPadding = PaddingValues(2.dp),
                                        shape = RoundedCornerShape(8.dp)
                                    ) {
                                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                            Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                            Text("+$pts", fontSize = 9.sp, color = AccentOrange)
                                        }
                                    }
                                }
                            }
                            if (hok.henGroups.isNotEmpty()) {
                                Spacer(Modifier.height(6.dp))
                                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    items(hok.henGroups.size) { gIdx ->
                                        val size = hok.henGroups[gIdx]
                                        val lbl = when {
                                            size >= 6 -> "6+ hennen"
                                            size == 1 -> "1 hen"
                                            else -> "$size hennen"
                                        }
                                        val pts = KippenHokBreakdown.henGroupPoints(size)
                                        InputChip(
                                            selected = true,
                                            onClick = {
                                                val updated = hok.henGroups.toMutableList().apply { removeAt(gIdx) }
                                                hokBreakdowns[idx] = hok.copy(henGroups = updated)
                                                saveSession()
                                            },
                                            label = { Text("$lbl (+$pts)", fontSize = 11.sp) },
                                            trailingIcon = { Icon(Icons.Default.Close, null, modifier = Modifier.size(14.dp)) }
                                        )
                                    }
                                }
                            }

                            HorizontalDivider(modifier = Modifier.padding(vertical = 8.dp), color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                            KippenMultiplierRow("🐥 Kuiken-paren", "+5 pt per paar (↔ ↕)", hok.kuikenParen, 5, Color(0xFFD4A017)) {
                                hokBreakdowns[idx] = hok.copy(kuikenParen = it); saveSession()
                            }
                            KippenMultiplierRow("🐓 Hanen (uniek rij & kolom)", "+4 pt elk • 2+ = 0 pt", hok.hanenGeldig, 4, AccentOrange) {
                                hokBreakdowns[idx] = hok.copy(hanenGeldig = it); saveSession()
                            }
                            KippenMultiplierRow("🥚 Eieren", "+1 pt per afgebeeld ei", hok.eieren, 1, PrimaryBlue) {
                                hokBreakdowns[idx] = hok.copy(eieren = it); saveSession()
                            }
                            KippenMultiplierRow("🪺 Kloek-eieren (↔ ↕)", "+1 pt per ei naast kloek", hok.kloekEieren, 1, Color(0xFF9C6644)) {
                                hokBreakdowns[idx] = hok.copy(kloekEieren = it); saveSession()
                            }
                            KippenMultiplierRow("🤒 Zieke kip (zonder arts)", "-2 pt per zieke kip", hok.ziekeKipZonderArts, -2, Color.Red) {
                                hokBreakdowns[idx] = hok.copy(ziekeKipZonderArts = it); saveSession()
                            }
                            KippenMultiplierRow("👩‍⚕️ Zieke kip (met arts ↔ ↕)", "+6 pt elk • arts = 0 pt", hok.ziekeKipMetArts, 6, SuccessGreen) {
                                hokBreakdowns[idx] = hok.copy(ziekeKipMetArts = it); saveSession()
                            }
                        } else {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    SmallScoreChip("-5", Color.Red) { directRoundScores[idx] -= 5; saveSession() }
                                    SmallScoreChip("-1", Color.Red.copy(alpha = 0.85f)) { directRoundScores[idx] -= 1; saveSession() }
                                }
                                Text("${directRoundScores[idx]}", fontSize = 20.sp, fontWeight = FontWeight.ExtraBold)
                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    SmallScoreChip("+1", AccentOrange) { directRoundScores[idx] += 1; saveSession() }
                                    SmallScoreChip("+3", AccentOrange) { directRoundScores[idx] += 3; saveSession() }
                                    SmallScoreChip("+5", SuccessGreen) { directRoundScores[idx] += 5; saveSession() }
                                }
                            }
                        }
                    }
                }

                item {
                    Button(
                        onClick = { commitRoundOrFinish() },
                        modifier = Modifier.fillMaxWidth().height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                    ) {
                        Text(
                            if (currentRound >= targetRounds) "Eindscore Opslaan & Winnaar 🏆" else "Ronde $currentRound Opslaan ➔ Ronde ${currentRound + 1}",
                            fontWeight = FontWeight.Bold
                        )
                    }
                }
            }
        }
    }

    scannerPlayerIdx?.let { idx ->
        val names = activeNames()
        KippenHokScannerDialog(
            playerName = names.getOrElse(idx) { "Speler ${idx + 1}" },
            onDismiss = { scannerPlayerIdx = null },
            onApplyScore = { calculated ->
                hokBreakdowns[idx] = calculated
                directRoundScores[idx] = calculated.total
                useCategories = true
                saveSession()
            }
        )
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Kippen Schikken Puntentelling", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Einde zodra alle 12 kaarten open liggen. Alleen horizontaal & verticaal telt (NOOIT diagonaal!).\n\n" +
                    "🐔 Hen (groepen): 1=1pt, 2=3pt, 3=6pt, 4=10pt, 5=15pt, 6+=21pt.\n" +
                    "🐥 Kuiken: +5 pt per paar naast elkaar (alleenstaand = 0 pt).\n" +
                    "🐓 Haan: +4 pt als geen andere haan in dezelfde rij én kolom ligt (anders 0 pt voor allemaal).\n" +
                    "🥚 Eieren: 1, 2 of 3 pt (1 pt per ei, overal in het hok).\n" +
                    "🪺 Kloek: +1 pt voor elk ei op aangrenzende kaarten.\n" +
                    "🤒 Zieke kip: -2 pt, óf +6 pt als er een dierenarts naast ligt.\n" +
                    "👩‍⚕️ Dierenarts: zelf 0 pt (geneest elke aangrenzende zieke kip naar +6 pt)."
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }
}

@Composable
private fun KippenMultiplierRow(
    label: String,
    subtitle: String,
    count: Int,
    pointsPerUnit: Int,
    color: Color,
    onCountChange: (Int) -> Unit
) {
    val total = count * pointsPerUnit
    val ptsText = when {
        total == 0 -> "0 pt"
        total > 0 -> "+$total pt"
        else -> "$total pt"
    }
    Row(
        modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(label, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.Medium)
            Text(subtitle, style = MaterialTheme.typography.labelSmall, color = Color.Gray)
        }
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(
                text = ptsText,
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                color = if (total == 0) Color.Gray else color
            )
            FilledTonalIconButton(
                onClick = { onCountChange(maxOf(0, count - 1)) },
                modifier = Modifier.size(30.dp)
            ) { Icon(Icons.Default.Remove, null, modifier = Modifier.size(16.dp)) }
            Text(
                text = "$count",
                fontWeight = FontWeight.ExtraBold,
                fontSize = 14.sp
            )
            FilledTonalIconButton(
                onClick = { onCountChange(count + 1) },
                modifier = Modifier.size(30.dp)
            ) { Icon(Icons.Default.Add, null, modifier = Modifier.size(16.dp)) }
        }
    }
}

@Composable
private fun SmallScoreChip(label: String, color: Color, onClick: () -> Unit) {
    Button(
        onClick = onClick,
        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp),
        modifier = Modifier.height(34.dp),
        shape = RoundedCornerShape(8.dp),
        colors = ButtonDefaults.buttonColors(containerColor = color)
    ) {
        Text(label, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = Color.White)
    }
}

// MARK: - Flits (999 Games — 3-6 spelers, eerste bij 3 punten wint)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FlitsScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Flits", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size else 4) }
    var targetPoints by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelPunten"]?.toIntOrNull() ?: 3 else 3) }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) {
                session.playerNames.forEach { add(it) }
                while (size < 6) add("")
            } else {
                repeat(6) { add("") }
            }
        }
    }
    val points = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["punten"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val roundHistory = remember { mutableStateListOf<Pair<Int, String>>() }
    var selectedReason by remember { mutableStateOf("Hand leeg") }
    var showRules by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }

    fun saveSession() {
        val names = activeNames()
        activeGameManager.saveActiveGame(
            gameName = "Flits",
            playerNames = names,
            currentRound = roundHistory.size + 1,
            summary = "Ronde ${roundHistory.size + 1} • Doel $targetPoints ★",
            state = mapOf(
                "doelPunten" to "$targetPoints",
                "punten" to (0 until playerCount).joinToString(",") { "${points[it]}" }
            )
        )
    }

    fun finishWithWinner(winnerIdx: Int) {
        val names = activeNames()
        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = points[i], isWinner = i == winnerIdx)
        }.sortedByDescending { it.score }
        val winnerName = names[winnerIdx]
        scoreManager.saveGame("Flits", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Flits",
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
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = GameType.FLITS, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(Modifier.width(10.dp))
                        Text("Flits", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showRules = true }) {
                        Icon(Icons.AutoMirrored.Filled.HelpOutline, contentDescription = "Spelregels")
                    }
                }
            )
        }
    ) { padding ->
        if (!isStarted) {
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding(),
                contentPadding = PaddingValues(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                item {
                    AppCard {
                        Text("Aantal spelers (3–6 aanbevolen)", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            (2..6).forEach { n ->
                                FilterChip(
                                    selected = playerCount == n,
                                    onClick = { playerCount = n },
                                    label = { Text("$n") },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                        Spacer(Modifier.height(14.dp))
                        Text("Doelpunten (officieel: 3)", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf(3 to "3 ★ Officieel", 5 to "5 ★", 7 to "7 ★").forEach { (t, lbl) ->
                                FilterChip(
                                    selected = targetPoints == t,
                                    onClick = { targetPoints = t },
                                    label = { Text(lbl, fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }

                if (savedNames.isNotEmpty()) {
                    item {
                        LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            items(savedNames.size) { idx ->
                                val name = savedNames[idx]
                                AssistChip(
                                    onClick = {
                                        val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                                        if (emptyIdx != null) playerNames[emptyIdx] = name
                                    },
                                    label = { Text(name) }
                                )
                            }
                        }
                    }
                }

                item {
                    AppCard {
                        Text("Spelersnamen", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        (0 until playerCount).forEach { i ->
                            OutlinedTextField(
                                value = playerNames[i],
                                onValueChange = { playerNames[i] = it },
                                label = { Text("Speler ${i + 1}") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth().padding(vertical = 4.dp)
                            )
                        }
                    }
                }

                item {
                    Button(
                        onClick = { isStarted = true; saveSession() },
                        modifier = Modifier.fillMaxWidth().height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                    ) {
                        Icon(Icons.Default.Bolt, null)
                        Spacer(Modifier.width(8.dp))
                        Text("Start Flits", fontWeight = FontWeight.Bold)
                    }
                }
            }
        } else {
            val names = activeNames()
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding(),
                contentPadding = PaddingValues(start = 16.dp, top = 16.dp, end = 16.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                item {
                    AppCard {
                        Text("Ronde ${roundHistory.size + 1} • Eerste bij $targetPoints ★ wint", fontWeight = FontWeight.Bold)
                        Spacer(Modifier.height(8.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf("Hand leeg", "Laatste over").forEach { reason ->
                                FilterChip(
                                    selected = selectedReason == reason,
                                    onClick = { selectedReason = reason },
                                    label = { Text(reason) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }

                items(playerCount) { idx ->
                    val score = points[idx]
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                Spacer(Modifier.height(4.dp))
                                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                                    repeat(targetPoints) { starIdx ->
                                        Icon(
                                            imageVector = if (starIdx < score) Icons.Default.Star else Icons.Default.StarBorder,
                                            contentDescription = null,
                                            tint = if (starIdx < score) Color(0xFFFFC107) else Color.Gray,
                                            modifier = Modifier.size(18.dp)
                                        )
                                    }
                                    Spacer(Modifier.width(6.dp))
                                    Text("$score/$targetPoints", style = MaterialTheme.typography.labelMedium, color = Color.Gray)
                                }
                            }

                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                if (score > 0) {
                                    FilledTonalIconButton(
                                        onClick = { points[idx] = maxOf(0, points[idx] - 1); saveSession() },
                                        modifier = Modifier.size(34.dp)
                                    ) { Icon(Icons.Default.Remove, contentDescription = "-1", modifier = Modifier.size(16.dp)) }
                                }
                                Button(
                                    onClick = {
                                        points[idx] += 1
                                        roundHistory.add(idx to selectedReason)
                                        if (points[idx] >= targetPoints) {
                                            finishWithWinner(idx)
                                        } else {
                                            soundManager.playTick()
                                            saveSession()
                                        }
                                    },
                                    shape = RoundedCornerShape(10.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                                ) {
                                    Icon(Icons.Default.Bolt, null, modifier = Modifier.size(16.dp))
                                    Spacer(Modifier.width(4.dp))
                                    Text("+1", fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }

                if (roundHistory.isNotEmpty()) {
                    item {
                        AppCard {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("Rondelogboek", fontWeight = FontWeight.Bold)
                                TextButton(onClick = {
                                    val last = roundHistory.removeAt(roundHistory.lastIndex)
                                    points[last.first] = maxOf(0, points[last.first] - 1)
                                    saveSession()
                                }) {
                                    Icon(Icons.AutoMirrored.Filled.Undo, null, modifier = Modifier.size(16.dp))
                                    Spacer(Modifier.width(4.dp))
                                    Text("Ongedaan")
                                }
                            }
                            roundHistory.reversed().forEachIndexed { revIdx, (wIdx, reason) ->
                                val rNum = roundHistory.size - revIdx
                                Row(
                                    modifier = Modifier.fillMaxWidth().padding(vertical = 3.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text("Ronde $rNum: ${names.getOrElse(wIdx) { "-" }}", fontWeight = FontWeight.Medium)
                                    Text(reason, style = MaterialTheme.typography.bodySmall, color = RoyalPurple)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Flits Regels", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "• 3 tot 6 spelers • vanaf 7 jaar • ca. 15 min.\n" +
                    "• Speel 1 kaart met een HOGERE waarde dan de aflegstapel, OF een kaart met een STER in dezelfde kleur (mag dan ook lager zijn!).\n" +
                    "• Jokers bevatten alle kleuren sterren.\n" +
                    "• Kun/wil je niet spelen? Dan pas je voor de rest van de ronde.\n" +
                    "• Laatste speler over óf eerste met lege hand scoort 1 punt.\n" +
                    "• Wie als eerste 3 punten haalt, wint!"
                )
            },
            confirmButton = { TextButton(onClick = { showRules = false }) { Text("Sluiten") } }
        )
    }
}
