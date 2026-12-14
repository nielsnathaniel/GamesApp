package nl.nnbp.gamesapp.ui.screens.games.fivetowers

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material.icons.automirrored.filled.MenuBook
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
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

data class FiveTowersSuitInfo(
    val id: Int,
    val name: String,
    val emoji: String,
    val color: Color
)

private val AllFiveTowersSuits = listOf(
    FiveTowersSuitInfo(0, "Snoeptoren", "🍬", Color(0xFFE6478F)),
    FiveTowersSuitInfo(1, "Spooktoren", "👻", Color(0xFF8A4CD9)),
    FiveTowersSuitInfo(2, "Boomtoren", "🌳", Color(0xFF2EA65C)),
    FiveTowersSuitInfo(3, "Schroottoren", "⚙️", Color(0xFF707A8A)),
    FiveTowersSuitInfo(4, "Zandtoren", "🏜️", Color(0xFFDBA61F))
)

data class FiveTowersPlayerBoard(
    val towerHeights: List<Int> = List(5) { 0 },
    val hasTowerTop: List<Boolean> = List(5) { false },
    val tornDownCards: Int = 0
) {
    val tallestHeight: Int get() = towerHeights.maxOrNull() ?: 0
    val tallestTowerIndex: Int? get() = if (tallestHeight > 0) towerHeights.indexOfFirst { it == tallestHeight } else null
    val baseCardPoints: Int get() = towerHeights.sum()
    val towerTopBonus: Int get() = (0 until 5).sumOf { i -> if (hasTowerTop[i] && towerHeights[i] > 0) towerHeights[i] else 0 }
    val tallestTowerBonus: Int get() = tallestHeight
    val teardownPenalty: Int get() {
        val n = maxOf(0, tornDownCards)
        return (n * (n + 1)) / 2
    }
    val totalScore: Int get() = baseCardPoints + towerTopBonus + tallestTowerBonus - teardownPenalty

    fun pointsForTower(index: Int): Int {
        val h = towerHeights.getOrElse(index) { 0 }
        if (h <= 0) return 0
        val topMult = if (hasTowerTop.getOrElse(index) { false }) 2 else 1
        val isTallest = tallestTowerIndex == index
        return (h * topMult) + if (isTallest) h else 0
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FiveTowersScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("5 Torens", ignoreCase = true)

    val indigoAccent = Color(0xFF5C6BC0)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var playerCount by remember {
        mutableStateOf(if (isResumeActive && session != null) session.playerNames.size else 3)
    }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResumeActive && session != null) {
                session.playerNames.forEach { add(it) }
                while (size < 5) add("")
            } else {
                repeat(5) { add("") }
            }
        }
    }

    // Live game state
    var currentDeck by remember {
        mutableStateOf(if (isResumeActive && session != null) session.stateData["huidigeStapel"]?.toIntOrNull() ?: 1 else 1)
    }
    var selectedPlayerIndex by remember { mutableStateOf(0) }
    val boards = remember {
        mutableStateListOf<FiveTowersPlayerBoard>().apply {
            val savedParts = if (isResumeActive && session != null) {
                session.stateData["boards"]?.split(";")
            } else null
            for (i in 0 until 5) {
                val part = savedParts?.getOrNull(i)
                if (part != null) {
                    val fields = part.split("|")
                    if (fields.size >= 3) {
                        val hs = fields[0].split(",").mapNotNull { it.toIntOrNull() }
                        val ts = fields[1].split(",").map { it == "1" }
                        val torn = fields[2].toIntOrNull() ?: 0
                        add(
                            FiveTowersPlayerBoard(
                                towerHeights = if (hs.size == 5) hs else List(5) { 0 },
                                hasTowerTop = if (ts.size == 5) ts else List(5) { false },
                                tornDownCards = torn
                            )
                        )
                    } else {
                        add(FiveTowersPlayerBoard())
                    }
                } else {
                    add(FiveTowersPlayerBoard())
                }
            }
        }
    }

    // Dialogs & Winner
    var showRulesDialog by remember { mutableStateOf(false) }
    var showWieHeeftGelijkDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }
    var winnerPlayerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    fun activeNames(): List<String> = (0 until playerCount).map { idx ->
        val raw = playerNames.getOrNull(idx)?.trim().orEmpty()
        if (raw.isEmpty()) "Speler ${idx + 1}" else raw
    }

    fun saveActiveSession() {
        val names = activeNames()
        val encodedBoards = (0 until playerCount).joinToString(";") { idx ->
            val b = boards[idx]
            val h = b.towerHeights.joinToString(",")
            val t = b.hasTowerTop.joinToString(",") { if (it) "1" else "0" }
            "$h|$t|${b.tornDownCards}"
        }
        val topLeader = names.indices.maxByOrNull { boards[it].totalScore } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "5 Torens",
            playerNames = names,
            currentRound = currentDeck,
            summary = "Stapel $currentDeck/2 • Leider: ${names[topLeader]} (${boards[topLeader].totalScore} pt)",
            state = mapOf(
                "huidigeStapel" to "$currentDeck",
                "boards" to encodedBoards
            )
        )
    }

    fun finishGame() {
        val names = activeNames()
        val detailed = names.mapIndexed { idx, name ->
            PlayerScore(
                playerName = name,
                score = boards[idx].totalScore,
                isWinner = false
            )
        }.sortedByDescending { it.score }

        val topScore = detailed.firstOrNull()?.score ?: 0
        val winnerName = detailed.firstOrNull()?.playerName ?: "Speler 1"
        val finalScores = detailed.mapIndexed { i, ps ->
            ps.copy(isWinner = i == 0 || ps.score == topScore && ps.playerName == winnerName)
        }

        scoreManager.saveGame(
            gameName = "5 Torens",
            winner = winnerName,
            playerScores = finalScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = finalScores
    }

    fun resetGame() {
        currentDeck = 1
        selectedPlayerIndex = 0
        for (i in 0 until 5) {
            boards[i] = FiveTowersPlayerBoard()
        }
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "5 Torens",
            winnerName = winner,
            scores = scores,
            onFinish = {
                winnerPlayerScores = null
                activeGameManager.clearActiveGame()
                onNavigateBack()
            }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = GameType.FIVE_TOWERS, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("5 Torens", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showWieHeeftGelijkDialog = true }) {
                        Icon(Icons.AutoMirrored.Filled.HelpOutline, contentDescription = "Wie heeft gelijk?")
                    }
                    IconButton(onClick = { showRulesDialog = true }) {
                        Icon(Icons.AutoMirrored.Filled.MenuBook, contentDescription = "Spelregels")
                    }
                    if (isGameStarted) {
                        IconButton(onClick = { showResetDialog = true }) {
                            Icon(Icons.Default.Refresh, contentDescription = "Opnieuw")
                        }
                    }
                }
            )
        }
    ) { paddingValues ->
        if (!isGameStarted) {
            // MARK: - SETUP
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                item {
                    AppCard {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            GameLogoImage(gameType = GameType.FIVE_TOWERS, size = 56.dp, cornerRadius = 14.dp)
                            Spacer(modifier = Modifier.width(14.dp))
                            Column {
                                Text("5 Torens", fontSize = 22.sp, fontWeight = FontWeight.Black)
                                Text(
                                    "Bied slim, bouw 5 torens & scoor met torentoppen!",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.Gray
                                )
                            }
                        }
                    }
                }

                item {
                    SectionTitle(title = "Aantal Spelers (2 tot 5)")
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        (2..5).forEach { count ->
                            val selected = playerCount == count
                            Button(
                                onClick = { playerCount = count },
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(10.dp),
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = if (selected) indigoAccent else MaterialTheme.colorScheme.surfaceVariant,
                                    contentColor = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                item {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = indigoAccent.copy(alpha = 0.12f))
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text("Automatische Puntentelling", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = indigoAccent)
                            Text(
                                "• 1 pt/kaart • 0-Torentop = 2× • Hoogste toren = +1 extra pt/kaart\n• Afgebroken kaarten: -1, -2, -3, -4… strafpunten",
                                fontSize = 11.sp,
                                color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.8f)
                            )
                        }
                    }
                }

                item {
                    SectionTitle(title = "Spelersnamen")
                    if (savedNames.isNotEmpty()) {
                        LazyRow(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 8.dp),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            items(savedNames.size) { idx ->
                                val saved = savedNames[idx]
                                AssistChip(
                                    onClick = {
                                        val emptyIdx = (0 until playerCount).firstOrNull { playerNames[it].isBlank() }
                                        if (emptyIdx != null) playerNames[emptyIdx] = saved
                                    },
                                    label = { Text(saved, fontSize = 11.sp) }
                                )
                            }
                        }
                    }

                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (i in 0 until playerCount) {
                            OutlinedTextField(
                                value = playerNames[i],
                                onValueChange = { playerNames[i] = it },
                                label = { Text("Speler ${i + 1}") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth(),
                                shape = RoundedCornerShape(12.dp)
                            )
                        }
                    }
                }

                item {
                    Button(
                        onClick = {
                            activeNames().forEach { name ->
                                if (!name.startsWith("Speler ")) scoreManager.savePlayerName(name)
                            }
                            selectedPlayerIndex = 0
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(54.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = indigoAccent)
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Start 5 Torens", fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        } else {
            // MARK: - LIVE SPELBORD
            val names = activeNames()
            val ranked = names.indices
                .map { Triple(it, names[it], boards[it].totalScore) }
                .sortedByDescending { it.third }
            val activeIdx = selectedPlayerIndex.coerceIn(0, playerCount - 1)
            val board = boards[activeIdx]

            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // 1. Stapel & Live Tussenstand
                item {
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text("5 TORENS • MEESTE PUNTEN WINT", fontSize = 10.sp, fontWeight = FontWeight.Bold, color = indigoAccent)
                                Text("Trekstapel $currentDeck van 2", fontSize = 17.sp, fontWeight = FontWeight.Black)
                            }
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                listOf(1, 2).forEach { nr ->
                                    FilterChip(
                                        selected = currentDeck == nr,
                                        onClick = {
                                            currentDeck = nr
                                            saveActiveSession()
                                        },
                                        label = { Text("Stapel $nr", fontSize = 11.sp) }
                                    )
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(8.dp))

                        LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            itemsIndexed(ranked) { rank, (_, pName, score) ->
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(20.dp))
                                        .background(if (rank == 0) indigoAccent.copy(alpha = 0.2f) else MaterialTheme.colorScheme.surface)
                                        .padding(horizontal = 10.dp, vertical = 5.dp)
                                ) {
                                    Text(
                                        text = "${if (rank == 0) "👑" else "#${rank + 1}"} $pName: $score pt",
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = if (rank == 0) indigoAccent else MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = "9 op alles (behalve 0) • Alles op 8 • 0 sluit toren af (2× punten)",
                            fontSize = 10.sp,
                            color = Color.Gray
                        )
                    }
                }

                // 2. Speler-tabs
                item {
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(playerCount) { idx ->
                            FilterChip(
                                selected = activeIdx == idx,
                                onClick = { selectedPlayerIndex = idx },
                                label = {
                                    Text(
                                        text = "${names[idx]} (${boards[idx].totalScore} pt)",
                                        fontWeight = if (activeIdx == idx) FontWeight.Bold else FontWeight.Normal
                                    )
                                }
                            )
                        }
                    }
                }

                // 3. De 5 Torens
                item {
                    SectionTitle(title = "Torens van ${names[activeIdx]}")
                }

                items(AllFiveTowersSuits.size) { suitIdx ->
                    val suit = AllFiveTowersSuits[suitIdx]
                    val height = board.towerHeights[suit.id]
                    val hasTop = board.hasTowerTop[suit.id]
                    val isTallest = board.tallestTowerIndex == suit.id
                    val pts = board.pointsForTower(suit.id)

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        border = BorderStroke(
                            width = if (isTallest) 1.5.dp else 1.dp,
                            color = when {
                                isTallest -> Color(0xFFFF9800)
                                hasTop && height > 0 -> suit.color
                                else -> Color.Gray.copy(alpha = 0.2f)
                            }
                        ),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                                    Box(
                                        modifier = Modifier
                                            .size(38.dp)
                                            .clip(RoundedCornerShape(10.dp))
                                            .background(suit.color.copy(alpha = 0.18f)),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text(suit.emoji, fontSize = 18.sp)
                                    }
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column {
                                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                            Text(suit.name, fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                            if (isTallest) {
                                                Text(
                                                    text = "⭐ HOOGSTE",
                                                    fontSize = 9.sp,
                                                    fontWeight = FontWeight.Black,
                                                    color = Color.White,
                                                    modifier = Modifier
                                                        .clip(RoundedCornerShape(6.dp))
                                                        .background(Color(0xFFFF9800))
                                                        .padding(horizontal = 6.dp, vertical = 2.dp)
                                                )
                                            }
                                        }
                                        val multLabel = when {
                                            hasTop && isTallest -> "3 pt/kaart (0-top + hoogste)"
                                            hasTop -> "2 pt/kaart (0-top)"
                                            isTallest -> "2 pt/kaart (hoogste)"
                                            else -> "1 pt/kaart"
                                        }
                                        Text(
                                            text = if (height == 0) "Nog niet gebouwd" else "$pts pt ($multLabel)",
                                            fontSize = 11.sp,
                                            color = if (height > 0) suit.color else Color.Gray
                                        )
                                    }
                                }

                                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    FilledIconButton(
                                        onClick = {
                                            if (height > 0) {
                                                val newH = board.towerHeights.toMutableList().apply { this[suit.id] = height - 1 }
                                                val newT = board.hasTowerTop.toMutableList().apply { if (height - 1 == 0) this[suit.id] = false }
                                                boards[activeIdx] = board.copy(towerHeights = newH, hasTowerTop = newT)
                                                saveActiveSession()
                                            }
                                        },
                                        enabled = height > 0,
                                        modifier = Modifier.size(34.dp),
                                        colors = IconButtonDefaults.filledIconButtonColors(
                                            containerColor = Color(0xFFE53935),
                                            contentColor = Color.White
                                        )
                                    ) {
                                        Icon(Icons.Default.Remove, contentDescription = "Min", modifier = Modifier.size(18.dp))
                                    }

                                    Text(
                                        text = "$height",
                                        fontSize = 18.sp,
                                        fontWeight = FontWeight.Black,
                                        modifier = Modifier.widthIn(min = 24.dp)
                                    )

                                    FilledIconButton(
                                        onClick = {
                                            if (height < 16) {
                                                val newH = board.towerHeights.toMutableList().apply { this[suit.id] = height + 1 }
                                                boards[activeIdx] = board.copy(towerHeights = newH)
                                                soundManager.playTick()
                                                saveActiveSession()
                                            }
                                        },
                                        enabled = height < 16,
                                        modifier = Modifier.size(34.dp),
                                        colors = IconButtonDefaults.filledIconButtonColors(
                                            containerColor = suit.color,
                                            contentColor = Color.White
                                        )
                                    ) {
                                        Icon(Icons.Default.Add, contentDescription = "Plus", modifier = Modifier.size(18.dp))
                                    }
                                }
                            }

                            if (height > 0) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(if (hasTop) suit.color else suit.color.copy(alpha = 0.12f))
                                        .clickable {
                                            val newT = board.hasTowerTop.toMutableList().apply { this[suit.id] = !hasTop }
                                            boards[activeIdx] = board.copy(hasTowerTop = newT)
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                        .padding(horizontal = 10.dp, vertical = 7.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text(
                                        text = if (hasTop) "👑 Torentop (0) geplaatst — 2× punten!" else "👑 Torentop (0) plaatsen voor 2× punten",
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = if (hasTop) Color.White else suit.color
                                    )
                                    Icon(
                                        imageVector = if (hasTop) Icons.Default.CheckCircle else Icons.Default.RadioButtonUnchecked,
                                        contentDescription = null,
                                        tint = if (hasTop) Color.White else suit.color,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }
                            }
                        }
                    }
                }

                // 4. Afgebroken kaarten (strafpunten)
                item {
                    val torn = board.tornDownCards
                    val penalty = board.teardownPenalty
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(14.dp),
                        border = BorderStroke(1.dp, if (torn > 0) Color(0xFFE53935).copy(alpha = 0.5f) else Color.Gray.copy(alpha = 0.2f)),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text("💥 Afgebroken kaarten", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                Text(
                                    text = if (torn == 0) "Geen strafpunten" else "$torn kaarten = -$penalty strafpunten (-1, -2, -3...)",
                                    fontSize = 11.sp,
                                    color = if (torn > 0) Color(0xFFE53935) else Color.Gray
                                )
                            }

                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                OutlinedIconButton(
                                    onClick = {
                                        if (torn > 0) {
                                            boards[activeIdx] = board.copy(tornDownCards = torn - 1)
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = torn > 0,
                                    modifier = Modifier.size(34.dp)
                                ) {
                                    Icon(Icons.Default.Remove, contentDescription = "Min", modifier = Modifier.size(18.dp))
                                }
                                Text(
                                    text = "$torn",
                                    fontSize = 18.sp,
                                    fontWeight = FontWeight.Black,
                                    color = if (torn > 0) Color(0xFFE53935) else MaterialTheme.colorScheme.onSurface
                                )
                                FilledIconButton(
                                    onClick = {
                                        boards[activeIdx] = board.copy(tornDownCards = torn + 1)
                                        saveActiveSession()
                                    },
                                    modifier = Modifier.size(34.dp),
                                    colors = IconButtonDefaults.filledIconButtonColors(
                                        containerColor = Color(0xFFE53935),
                                        contentColor = Color.White
                                    )
                                ) {
                                    Icon(Icons.Default.Add, contentDescription = "Plus", modifier = Modifier.size(18.dp))
                                }
                            }
                        }
                    }
                }

                // 5. Puntenspecificatie
                item {
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("Score-overzicht ${names[activeIdx]}", fontWeight = FontWeight.Bold)
                            Text("${board.totalScore} pt", fontSize = 22.sp, fontWeight = FontWeight.Black, color = indigoAccent)
                        }
                        HorizontalDivider(modifier = Modifier.padding(vertical = 8.dp), color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))
                        BreakdownLine("Kaarten in torens (1 pt/kaart)", "+${board.baseCardPoints}", MaterialTheme.colorScheme.onSurface)
                        BreakdownLine("Torentop (0) bonus (+1 pt/kaart)", "+${board.towerTopBonus}", Color(0xFF8A4CD9))
                        BreakdownLine("Hoogste toren bonus (+1 pt/kaart)", "+${board.tallestTowerBonus}", Color(0xFFFF9800))
                        BreakdownLine("Afgebroken kaarten (${board.tornDownCards}×)", "-${board.teardownPenalty}", if (board.teardownPenalty > 0) Color(0xFFE53935) else Color.Gray)
                    }
                }

                // 6. Afronden
                item {
                    Button(
                        onClick = { finishGame() },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(54.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = indigoAccent)
                    ) {
                        Icon(Icons.Default.EmojiEvents, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Eindstand Opslaan & Winnaar Tonen", fontSize = 15.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
    }

    if (showRulesDialog) {
        AlertDialog(
            onDismissRequest = { showRulesDialog = false },
            title = { Text("5 Torens Spelregels", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text("Doel & De 5 Torens", fontWeight = FontWeight.Bold)
                    Text("Bouw 5 verschillende torens (🍬 Snoep, 👻 Spook, 🌳 Boom, ⚙️ Schroot, 🏜️ Zand) aflopend van 15 naar 0. Het spel eindigt als de trekstapel voor de 2e keer leeg is.", fontSize = 12.sp)

                    Text("Speciale kaarten: 8, 9 en 0", fontWeight = FontWeight.Bold)
                    Text("• 9: mag op elk getal van dezelfde kleur (behalve op een 0).\n• 8: elk getal van dezelfde kleur mag bovenop een 8.\n• 0 (Torentop): sluit de toren af (niet meer bouwen/afbreken) en verdubbelt alle punten in die toren!", fontSize = 12.sp)

                    Text("Puntentelling", fontWeight = FontWeight.Bold)
                    Text("• 1 pt per kaart in je torens.\n• 0-Torentop = 2 pt per kaart in die toren.\n• Hoogste toren bonus = +1 extra punt per kaart (3 pt/kaart met 0-top!).\n• Afgebroken kaarten: -1, -2, -3, -4… (-n×(n+1)/2).", fontSize = 12.sp)
                }
            },
            confirmButton = {
                TextButton(onClick = { showRulesDialog = false }) { Text("Begrepen") }
            }
        )
    }

    if (showWieHeeftGelijkDialog) {
        WieHeeftGelijkDialog(
            initialGameFilter = "5 Torens",
            onDismiss = { showWieHeeftGelijkDialog = false }
        )
    }

    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel opnieuw starten?") },
            text = { Text("Alle ingevulde torens, toppen en afgebroken kaarten worden gereset.") },
            confirmButton = {
                TextButton(onClick = {
                    showResetDialog = false
                    resetGame()
                }) { Text("Opnieuw", color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { showResetDialog = false }) { Text("Annuleren") }
            }
        )
    }
}

@Composable
private fun BreakdownLine(label: String, value: String, color: Color) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 2.dp),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(label, fontSize = 12.sp, color = Color.Gray)
        Text(value, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = color)
    }
}
