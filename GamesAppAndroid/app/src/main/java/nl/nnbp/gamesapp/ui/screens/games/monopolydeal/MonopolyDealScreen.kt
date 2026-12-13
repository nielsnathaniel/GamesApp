package nl.nnbp.gamesapp.ui.screens.games.monopolydeal

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.data.model.RoundScoreDataPoint
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

data class MonopolyPropertySet(
    val id: String,
    val name: String,
    val neededCards: Int,
    val color: Color
)

private val AllMonopolyPropertySets = listOf(
    MonopolyPropertySet("bruin", "Bruin", 2, Color(0xFF8C5633)),
    MonopolyPropertySet("lichtblauw", "Lichtbl.", 3, Color(0xFF54B8F0)),
    MonopolyPropertySet("roze", "Roze", 3, Color(0xFFD94094)),
    MonopolyPropertySet("oranje", "Oranje", 3, Color(0xFFFF9800)),
    MonopolyPropertySet("rood", "Rood", 3, Color(0xFFE53935)),
    MonopolyPropertySet("geel", "Geel", 3, Color(0xFFE0B80D)),
    MonopolyPropertySet("groen", "Groen", 3, Color(0xFF1F9E52)),
    MonopolyPropertySet("donkerblauw", "Blauw", 2, Color(0xFF1A47BF)),
    MonopolyPropertySet("station", "Station", 4, Color(0xFF404552)),
    MonopolyPropertySet("nuts", "Nuts", 2, Color(0xFF009688))
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MonopolyDealScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Monopoly Deal", ignoreCase = true)

    val greenAccent = Color(0xFF2E9E5B)
    val tealAccent = Color(0xFF00897B)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size else 3
        )
    }
    var isSerieMode by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["spelModus"] == "Serie" else false
        )
    }
    var targetWins by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["doelPotjes"]?.toIntOrNull() ?: 3 else 3
        )
    }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResumeActive && session != null) {
                session.playerNames.forEach { add(it) }
                while (size < 6) add("")
            } else {
                repeat(6) { add("") }
            }
        }
    }

    // Live game state
    var currentGameNumber by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["huidigPotje"]?.toIntOrNull() ?: 1 else 1
        )
    }
    var activeTurnIndex by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["actieveSpelerIndex"]?.toIntOrNull() ?: 0 else 0
        )
    }
    var cardsPlayedInTurn by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["gespeeldeKaartenInBeurt"]?.toIntOrNull() ?: 0 else 0
        )
    }
    val wonGames = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResumeActive && session != null) {
                session.stateData["gewonnenPotjes"]?.split(",")?.mapNotNull { it.toIntOrNull() }
            } else null
            for (i in 0 until 6) {
                add(saved?.getOrNull(i) ?: 0)
            }
        }
    }
    val completedSets = remember {
        mutableStateListOf<Set<String>>().apply {
            val savedParts = if (isResumeActive && session != null) {
                session.stateData["completeSets"]?.split(";")
            } else null
            for (i in 0 until 6) {
                val part = savedParts?.getOrNull(i).orEmpty()
                val parsed = part.split("|").filter { it.isNotBlank() }.toSet()
                add(parsed)
            }
        }
    }
    val serieProgression = remember { mutableStateListOf<RoundScoreDataPoint>() }

    // Dialogs & Winner state
    var showRulesDialog by remember { mutableStateOf(false) }
    var showWieHeeftGelijkDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }
    var dealBreakerThiefIndex by remember { mutableStateOf<Int?>(null) }
    var winnerPlayerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    fun activeNames(): List<String> {
        return (0 until playerCount).map { idx ->
            val raw = playerNames.getOrNull(idx)?.trim().orEmpty()
            if (raw.isEmpty()) "Speler ${idx + 1}" else raw
        }
    }

    fun saveActiveSession() {
        val names = activeNames()
        val setsEncoded = (0 until playerCount).joinToString(";") { idx ->
            completedSets[idx].sorted().joinToString("|")
        }
        val state = mapOf(
            "spelModus" to (if (isSerieMode) "Serie" else "Enkel"),
            "doelPotjes" to "$targetWins",
            "huidigPotje" to "$currentGameNumber",
            "actieveSpelerIndex" to "$activeTurnIndex",
            "gespeeldeKaartenInBeurt" to "$cardsPlayedInTurn",
            "gewonnenPotjes" to (0 until playerCount).joinToString(",") { "${wonGames[it]}" },
            "completeSets" to setsEncoded
        )
        activeGameManager.saveActiveGame(
            gameName = "Monopoly Deal",
            playerNames = names,
            currentRound = currentGameNumber,
            summary = if (isSerieMode) "Potje $currentGameNumber • Doel: $targetWins zeges" else "Live sets bijhouden (0–3)",
            state = state
        )
    }

    fun finishAndSave(winnerName: String, detailedScores: List<PlayerScore>) {
        scoreManager.saveGame(
            gameName = "Monopoly Deal",
            winner = winnerName,
            playerScores = detailedScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = detailedScores
    }

    fun registerGameWinner(winnerIndex: Int) {
        val names = activeNames()
        val winnerName = names.getOrNull(winnerIndex) ?: "Speler 1"

        if (!isSerieMode) {
            val detailed = names.mapIndexed { idx, name ->
                val cnt = completedSets[idx].size
                val finalScore = if (idx == winnerIndex) maxOf(3, cnt) else minOf(2, cnt)
                PlayerScore(
                    playerName = name,
                    score = finalScore,
                    isWinner = idx == winnerIndex
                )
            }.sortedByDescending { it.score }
            finishAndSave(winnerName, detailed)
        } else {
            wonGames[winnerIndex] = wonGames[winnerIndex] + 1
            for (i in 0 until playerCount) {
                serieProgression.add(
                    RoundScoreDataPoint(
                        round = currentGameNumber,
                        playerName = names[i],
                        cumulativeScore = wonGames[i]
                    )
                )
            }

            if (wonGames[winnerIndex] >= targetWins) {
                val detailed = names.mapIndexed { idx, name ->
                    PlayerScore(
                        playerName = name,
                        score = wonGames[idx],
                        isWinner = idx == winnerIndex
                    )
                }.sortedByDescending { it.score }
                finishAndSave(winnerName, detailed)
            } else {
                soundManager.playTick()
                currentGameNumber += 1
                for (i in 0 until playerCount) {
                    completedSets[i] = emptySet()
                }
                cardsPlayedInTurn = 0
                activeTurnIndex = (activeTurnIndex + 1) % maxOf(1, playerCount)
                saveActiveSession()
            }
        }
    }

    fun finishSerieNow() {
        val names = activeNames()
        val maxW = (0 until playerCount).maxOfOrNull { wonGames[it] } ?: 0
        val winIdx = (0 until playerCount).firstOrNull { wonGames[it] == maxW } ?: 0
        val winnerName = names.getOrNull(winIdx) ?: "Speler 1"
        val detailed = names.mapIndexed { idx, name ->
            PlayerScore(
                playerName = name,
                score = wonGames[idx],
                isWinner = idx == winIdx
            )
        }.sortedByDescending { it.score }
        finishAndSave(winnerName, detailed)
    }

    fun resetGame() {
        currentGameNumber = 1
        activeTurnIndex = 0
        cardsPlayedInTurn = 0
        for (i in 0 until 6) {
            wonGames[i] = 0
            completedSets[i] = emptySet()
        }
        serieProgression.clear()
        if (isSerieMode) {
            activeNames().forEach { n ->
                serieProgression.add(RoundScoreDataPoint(round = 0, playerName = n, cumulativeScore = 0))
            }
        }
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "Monopoly Deal",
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
                        GameLogoImage(gameType = GameType.MONOPOLY_DEAL, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("Monopoly Deal", fontWeight = FontWeight.Bold)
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
                        Icon(Icons.Default.MenuBook, contentDescription = "Spelregels")
                    }
                    if (isGameStarted) {
                        IconButton(onClick = { showResetDialog = true }) {
                            Icon(Icons.Default.Refresh, contentDescription = "Opnieuw starten")
                        }
                    }
                }
            )
        }
    ) { paddingValues ->
        if (!isGameStarted) {
            // MARK: - SETUP SCHERM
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
                            GameLogoImage(gameType = GameType.MONOPOLY_DEAL, size = 56.dp, cornerRadius = 14.dp)
                            Spacer(modifier = Modifier.width(14.dp))
                            Column {
                                Text("Monopoly Deal", fontSize = 22.sp, fontWeight = FontWeight.Black)
                                Text(
                                    "Ruil, steel en win! • Verzamel 3 complete sets",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.Gray
                                )
                            }
                        }
                    }
                }

                // Aantal spelers (2-6, officieel 2-5)
                item {
                    SectionTitle(title = "Aantal Spelers (officieel 2–5)")
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        (2..6).forEach { count ->
                            val selected = playerCount == count
                            Button(
                                onClick = { playerCount = count },
                                modifier = Modifier.weight(1f),
                                shape = RoundedCornerShape(10.dp),
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = if (selected) greenAccent else MaterialTheme.colorScheme.surfaceVariant,
                                    contentColor = if (selected) Color.White else MaterialTheme.colorScheme.onSurface
                                ),
                                contentPadding = PaddingValues(vertical = 10.dp)
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Spelmodus
                item {
                    SectionTitle(title = "Spelmodus")
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(
                            Triple(false, "Enkel potje", "Eerste speler met 3 complete stratensets wint direct"),
                            Triple(true, "Serie (Meerdere potjes)", "Speel meerdere potjes; eerste op doel-aantal zeges wint")
                        ).forEach { (serie, title, desc) ->
                            val selected = isSerieMode == serie
                            Card(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable { isSerieMode = serie },
                                shape = RoundedCornerShape(12.dp),
                                border = BorderStroke(if (selected) 2.dp else 1.dp, if (selected) greenAccent else Color.Gray.copy(alpha = 0.25f)),
                                colors = CardDefaults.cardColors(
                                    containerColor = if (selected) greenAccent.copy(alpha = 0.12f) else MaterialTheme.colorScheme.surfaceVariant
                                )
                            ) {
                                Row(
                                    modifier = Modifier.padding(12.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(
                                        imageVector = if (serie) Icons.Default.EmojiEvents else Icons.Default.Style,
                                        contentDescription = null,
                                        tint = greenAccent
                                    )
                                    Spacer(modifier = Modifier.width(12.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(title, fontWeight = FontWeight.Bold)
                                        Text(desc, fontSize = 11.sp, color = Color.Gray)
                                    }
                                    if (selected) {
                                        Icon(Icons.Default.CheckCircle, contentDescription = null, tint = greenAccent)
                                    }
                                }
                            }
                        }

                        if (isSerieMode) {
                            Spacer(modifier = Modifier.height(4.dp))
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text("Winnen bij:", fontWeight = FontWeight.SemiBold)
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    listOf(2, 3, 5).forEach { target ->
                                        FilterChip(
                                            selected = targetWins == target,
                                            onClick = { targetWins = target },
                                            label = { Text("$target potjes") }
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                // Spelersnamen
                item {
                    SectionTitle(title = "Spelersnamen")
                    if (savedNames.isNotEmpty()) {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(bottom = 8.dp),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            savedNames.take(5).forEach { saved ->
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

                // Start Knop
                item {
                    Button(
                        onClick = {
                            activeNames().forEach { name ->
                                if (!name.startsWith("Speler ")) scoreManager.savePlayerName(name)
                            }
                            serieProgression.clear()
                            if (isSerieMode) {
                                activeNames().forEach { n ->
                                    serieProgression.add(RoundScoreDataPoint(round = 0, playerName = n, cumulativeScore = 0))
                                }
                            }
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(54.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = greenAccent)
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Start Monopoly Deal", fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        } else {
            // MARK: - LIVE SPELBORD
            val names = activeNames()
            val playerWithThreeSets = (0 until playerCount).firstOrNull { completedSets[it].size >= 3 }

            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // 1. Beurt & 3-kaarten-tracker
                item {
                    AppCard {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(
                                    text = if (isSerieMode) "POTJE $currentGameNumber • DOEL: $targetWins ZEGES" else "MONOPOLY DEAL • EERSTE TOT 3 SETS",
                                    fontSize = 10.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = greenAccent
                                )
                                Text(
                                    text = "Beurt: ${names.getOrNull(activeTurnIndex) ?: "Speler 1"}",
                                    fontSize = 18.sp,
                                    fontWeight = FontWeight.Black
                                )
                            }

                            Button(
                                onClick = {
                                    activeTurnIndex = (activeTurnIndex + 1) % maxOf(1, playerCount)
                                    cardsPlayedInTurn = 0
                                    soundManager.playTick()
                                    saveActiveSession()
                                },
                                shape = RoundedCornerShape(20.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = greenAccent),
                                contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp)
                            ) {
                                Text("Volgende", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                Spacer(modifier = Modifier.width(4.dp))
                                Icon(Icons.AutoMirrored.Filled.ArrowForward, contentDescription = null, modifier = Modifier.size(16.dp))
                            }
                        }

                        Spacer(modifier = Modifier.height(12.dp))

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            (1..3).forEach { nr ->
                                val played = cardsPlayedInTurn >= nr
                                Button(
                                    onClick = {
                                        cardsPlayedInTurn = if (cardsPlayedInTurn == nr) nr - 1 else nr
                                        saveActiveSession()
                                    },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(10.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = if (played) greenAccent else MaterialTheme.colorScheme.surfaceVariant,
                                        contentColor = if (played) Color.White else MaterialTheme.colorScheme.onSurface
                                    ),
                                    contentPadding = PaddingValues(vertical = 8.dp)
                                ) {
                                    Text(
                                        text = if (played) "✓ Kaart $nr" else "Kaart $nr",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = "Trek 2 kaarten (5 bij lege hand) • Speel max. 3 • Houd max. 7 over",
                            fontSize = 10.sp,
                            color = Color.Gray
                        )
                    }
                }

                // 2. Winnaar-banner bij 3 complete sets
                if (playerWithThreeSets != null) {
                    val winName = names[playerWithThreeSets]
                    item {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(16.dp))
                                .background(Brush.horizontalGradient(listOf(greenAccent, tealAccent)))
                                .padding(16.dp)
                        ) {
                            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Text(
                                    text = "🏆 $winName heeft 3 complete sets!",
                                    color = Color.White,
                                    fontWeight = FontWeight.Black,
                                    fontSize = 17.sp
                                )
                                Button(
                                    onClick = { registerGameWinner(playerWithThreeSets) },
                                    modifier = Modifier.fillMaxWidth(),
                                    shape = RoundedCornerShape(10.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = Color.White,
                                        contentColor = greenAccent
                                    )
                                ) {
                                    Text(
                                        text = if (isSerieMode) "+1 Zege voor $winName" else "Winnaar Opslaan ($winName)",
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }
                        }
                    }
                }

                // 3. Spelerskaarten met 10-kleuren stratensets
                items(playerCount) { idx ->
                    val name = names[idx]
                    val owned = completedSets[idx]
                    val count = owned.size
                    val isTurn = activeTurnIndex == idx
                    val otherHasSets = (0 until playerCount).any { it != idx && completedSets[it].isNotEmpty() }

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        border = BorderStroke(
                            width = if (count >= 3) 2.dp else if (isTurn) 1.5.dp else 1.dp,
                            color = when {
                                count >= 3 -> Color(0xFFFFC107)
                                isTurn -> greenAccent
                                else -> Color.Gray.copy(alpha = 0.2f)
                            }
                        ),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(
                            modifier = Modifier.padding(14.dp),
                            verticalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Text(name, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                                        if (isTurn) {
                                            Text(
                                                text = "BEURT",
                                                fontSize = 9.sp,
                                                fontWeight = FontWeight.Black,
                                                color = Color.White,
                                                modifier = Modifier
                                                    .clip(RoundedCornerShape(6.dp))
                                                    .background(greenAccent)
                                                    .padding(horizontal = 6.dp, vertical = 2.dp)
                                            )
                                        }
                                    }
                                    if (isSerieMode) {
                                        Text(
                                            text = "Gewonnen potjes: ${wonGames[idx]} / $targetWins",
                                            fontSize = 11.sp,
                                            color = Color.Gray
                                        )
                                    }
                                }

                                Text(
                                    text = "🏠 $count / 3 sets",
                                    fontSize = 14.sp,
                                    fontWeight = FontWeight.Black,
                                    color = if (count >= 3) Color(0xFFFFB300) else greenAccent
                                )
                            }

                            // 2 rijen van 5 set-kleuren
                            AllMonopolyPropertySets.chunked(5).forEach { rowSets ->
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    rowSets.forEach { propSet ->
                                        val isOwned = owned.contains(propSet.id)
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(8.dp))
                                                .background(
                                                    if (isOwned) propSet.color
                                                    else MaterialTheme.colorScheme.surface
                                                )
                                                .clickable {
                                                    if (isOwned) {
                                                        completedSets[idx] = completedSets[idx] - propSet.id
                                                    } else {
                                                        for (other in 0 until playerCount) {
                                                            if (other != idx && completedSets[other].contains(propSet.id)) {
                                                                completedSets[other] = completedSets[other] - propSet.id
                                                            }
                                                        }
                                                        completedSets[idx] = completedSets[idx] + propSet.id
                                                        if (completedSets[idx].size >= 3) {
                                                            soundManager.playBalzakSuccess()
                                                        }
                                                    }
                                                    saveActiveSession()
                                                }
                                                .padding(vertical = 7.dp, horizontal = 2.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                                Box(
                                                    modifier = Modifier
                                                        .fillMaxWidth(0.75f)
                                                        .height(5.dp)
                                                        .clip(RoundedCornerShape(3.dp))
                                                        .background(if (isOwned) Color.White else propSet.color)
                                                )
                                                Spacer(modifier = Modifier.height(3.dp))
                                                Text(
                                                    text = propSet.name,
                                                    fontSize = 9.sp,
                                                    fontWeight = FontWeight.Bold,
                                                    color = if (isOwned) Color.White else MaterialTheme.colorScheme.onSurface,
                                                    maxLines = 1,
                                                    overflow = TextOverflow.Ellipsis
                                                )
                                            }
                                        }
                                    }
                                }
                            }

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                if (otherHasSets) {
                                    TextButton(
                                        onClick = { dealBreakerThiefIndex = idx },
                                        colors = ButtonDefaults.textButtonColors(contentColor = RoyalPurple),
                                        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                                    ) {
                                        Icon(Icons.Default.Bolt, contentDescription = null, modifier = Modifier.size(16.dp))
                                        Spacer(modifier = Modifier.width(4.dp))
                                        Text("Deal Breaker", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                    }
                                } else {
                                    Spacer(modifier = Modifier.width(1.dp))
                                }

                                TextButton(
                                    onClick = { registerGameWinner(idx) },
                                    colors = ButtonDefaults.textButtonColors(contentColor = SuccessGreen),
                                    contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)
                                ) {
                                    Icon(Icons.Default.EmojiEvents, contentDescription = null, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text(
                                        text = if (isSerieMode) "+1 Potje" else "Wint direct",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }
                        }
                    }
                }

                if (isSerieMode && (0 until playerCount).any { wonGames[it] > 0 }) {
                    item {
                        OutlinedButton(
                            onClick = { finishSerieNow() },
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(12.dp)
                        ) {
                            Icon(Icons.Default.Flag, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Serie nu afronden & opslaan", fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
        }
    }

    // Dialoog: Deal Breaker (Steel een complete set)
    dealBreakerThiefIndex?.let { thiefIdx ->
        val names = activeNames()
        val thiefName = names.getOrNull(thiefIdx) ?: "Speler"
        AlertDialog(
            onDismissRequest = { dealBreakerThiefIndex = null },
            title = { Text("⚡ Deal Breaker voor $thiefName", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text("Kies welke complete set wordt gestolen:", fontSize = 12.sp, color = Color.Gray)
                    for (victimIdx in 0 until playerCount) {
                        if (victimIdx != thiefIdx && completedSets[victimIdx].isNotEmpty()) {
                            AllMonopolyPropertySets.filter { completedSets[victimIdx].contains(it.id) }.forEach { propSet ->
                                Card(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clickable {
                                            completedSets[victimIdx] = completedSets[victimIdx] - propSet.id
                                            completedSets[thiefIdx] = completedSets[thiefIdx] + propSet.id
                                            soundManager.playTick()
                                            saveActiveSession()
                                            dealBreakerThiefIndex = null
                                        },
                                    shape = RoundedCornerShape(10.dp)
                                ) {
                                    Row(
                                        modifier = Modifier.padding(10.dp),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .size(18.dp)
                                                .clip(CircleShape)
                                                .background(propSet.color)
                                        )
                                        Spacer(modifier = Modifier.width(10.dp))
                                        Column(modifier = Modifier.weight(1f)) {
                                            Text("${propSet.name} (complete set)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                            Text("Van ${names[victimIdx]} ➔ $thiefName", fontSize = 11.sp, color = Color.Gray)
                                        }
                                        Text("Steel!", color = RoyalPurple, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                    }
                                }
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { dealBreakerThiefIndex = null }) {
                    Text("Annuleren")
                }
            }
        )
    }

    // Dialoog: Spelregels Spiekbrief
    if (showRulesDialog) {
        AlertDialog(
            onDismissRequest = { showRulesDialog = false },
            title = { Text("Monopoly Deal Regels", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text("Doel", fontWeight = FontWeight.Bold)
                    Text("Verzamel als eerste 3 complete stratensets in verschillende kleuren!", fontSize = 12.sp)

                    Text("Beurtverloop", fontWeight = FontWeight.Bold)
                    Text("• Trek 2 kaarten (of 5 als je hand leeg is)\n• Speel max. 3 kaarten (bank, straat of actie)\n• Houd max. 7 kaarten over aan het eind", fontSize = 12.sp)

                    Text("Kaarten per complete set", fontWeight = FontWeight.Bold)
                    Text("• 2 kaarten: Bruin, Donkerblauw, Nuts\n• 3 kaarten: Lichtblauw, Roze, Oranje, Rood, Geel, Groen\n• 4 kaarten: Stations", fontSize = 12.sp)

                    Text("Actiekaarten & Betalen", fontWeight = FontWeight.Bold)
                    Text("• Geen wisselgeld bij betaling!\n• Betaal alleen vanaf tafel (bank/straten), nooit uit je hand.\n• Deal Breaker steelt een complete set.\n• Zeg gewoon Nee! blokkeert elke actie, zelfs buiten je beurt (en ook een andere Nee!).", fontSize = 12.sp)
                }
            },
            confirmButton = {
                TextButton(onClick = { showRulesDialog = false }) { Text("Begrepen") }
            }
        )
    }

    if (showWieHeeftGelijkDialog) {
        WieHeeftGelijkDialog(
            initialGameFilter = "Monopoly Deal",
            onDismiss = { showWieHeeftGelijkDialog = false }
        )
    }

    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel opnieuw starten?") },
            text = { Text("Alle complete sets en tussenstanden worden gereset.") },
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
