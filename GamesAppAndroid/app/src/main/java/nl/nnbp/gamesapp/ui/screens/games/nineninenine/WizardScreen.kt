package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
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
import kotlin.math.abs

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun WizardScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Wizard", ignoreCase = true)
    val accent = Color(0xFF3F51B5)

    var isStarted by remember { mutableStateOf(isResume) }
    var playerCount by remember { mutableStateOf(if (isResume && session != null) session.playerNames.size else 4) }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) { session.playerNames.forEach { add(it) }; while (size < 6) add("") }
            else repeat(6) { add("") }
        }
    }

    var currentRound by remember { mutableStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }
    var isBiddingPhase by remember { mutableStateOf(if (isResume && session != null) (session.stateData["faseBieden"] ?: "1") == "1" else true) }
    val bids = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["biedingen"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val tricks = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["behaald"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val totals = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.toIntOrNull() } else null
            for (i in 0 until 6) add(saved?.getOrNull(i) ?: 0)
        }
    }

    var showFaq by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val maxRounds = 60 / maxOf(1, playerCount)
    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }

    fun saveSession() {
        val names = activeNames()
        activeGameManager.saveActiveGame(
            gameName = "Wizard",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound/$maxRounds",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "faseBieden" to (if (isBiddingPhase) "1" else "0"),
                "biedingen" to (0 until playerCount).joinToString(",") { "${bids[it]}" },
                "behaald" to (0 until playerCount).joinToString(",") { "${tricks[it]}" },
                "totaalScores" to (0 until playerCount).joinToString(",") { "${totals[it]}" }
            )
        )
    }

    fun finishGame() {
        val names = activeNames()
        val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = totals[i], isWinner = false) }.sortedByDescending { it.score }
        val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
        val finalList = sorted.mapIndexed { i, ps -> ps.copy(isWinner = i == 0) }
        scoreManager.saveGame("Wizard", winner, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Wizard",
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
                        GameLogoImage(gameType = GameType.WIZARD, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(Modifier.width(10.dp))
                        Text("Wizard", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = { IconButton(onClick = onNavigateBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Terug") } },
                actions = { IconButton(onClick = { showFaq = true }) { Icon(Icons.AutoMirrored.Filled.HelpOutline, "Regels") } }
            )
        }
    ) { padding ->
        if (!isStarted) {
            NineNineNineSetupBody(
                padding = padding,
                gameType = GameType.WIZARD,
                subtitle = "Voorspel exact je slagen • $maxRounds rondes (+20 + 10/slag, fout -10/verschil)",
                minPlayers = 3,
                maxPlayers = 6,
                playerCount = playerCount,
                onPlayerCountChange = { playerCount = it },
                playerNames = playerNames,
                savedNames = savedNames,
                accentColor = accent,
                onStart = {
                    activeNames().forEach { if (!it.startsWith("Speler ")) scoreManager.savePlayerName(it) }
                    isStarted = true
                    saveSession()
                }
            )
        } else {
            val names = activeNames()
            val ranked = names.indices.map { Triple(it, names[it], totals[it]) }.sortedByDescending { it.third }
            val sumBid = (0 until playerCount).sumOf { bids[it] }
            val sumWon = (0 until playerCount).sumOf { tricks[it] }

            LazyColumn(
                modifier = Modifier.fillMaxSize().padding(padding),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                item {
                    AppCard {
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Column {
                                Text("RONDE $currentRound/$maxRounds • $currentRound KAARTEN", fontSize = 10.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text(if (isBiddingPhase) "1. Slagen Voorspellen" else "2. Behaalde Slagen", fontSize = 17.sp, fontWeight = FontWeight.Black)
                            }
                            Text(
                                text = if (isBiddingPhase) "Bod: $sumBid/$currentRound" else "Slagen: $sumWon/$currentRound",
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = accent
                            )
                        }
                        Spacer(Modifier.height(8.dp))
                        LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            itemsIndexed(ranked) { rank, (_, n, sc) ->
                                Box(Modifier.clip(RoundedCornerShape(16.dp)).background(accent.copy(alpha = if (rank == 0) 0.22f else 0.08f)).padding(horizontal = 10.dp, vertical = 4.dp)) {
                                    Text("${if (rank == 0) "🧙‍♂️" else "#${rank + 1}"} $n: $sc", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }

                item {
                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(selected = isBiddingPhase, onClick = { isBiddingPhase = true }, label = { Text("1. Voorspellen") }, modifier = Modifier.weight(1f))
                        FilterChip(selected = !isBiddingPhase, onClick = { isBiddingPhase = false }, label = { Text("2. Behaald") }, modifier = Modifier.weight(1f))
                    }
                }

                items(playerCount) { idx ->
                    val b = bids[idx]
                    val w = tricks[idx]
                    val delta = if (b == w) 20 + 10 * w else -10 * abs(b - w)
                    Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                        Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                            Column(Modifier.weight(1f)) {
                                Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 15.sp)
                                Text(
                                    if (isBiddingPhase) "Totaal: ${totals[idx]} pt"
                                    else "Bod: $b • Ronde: ${if (delta >= 0) "+$delta" else "$delta"} pt",
                                    fontSize = 11.sp,
                                    color = if (!isBiddingPhase) (if (delta >= 0) Color(0xFF4CAF50) else Color(0xFFE53935)) else Color.Gray
                                )
                            }
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                FilledIconButton(
                                    onClick = {
                                        if (isBiddingPhase) bids[idx] = maxOf(0, bids[idx] - 1)
                                        else tricks[idx] = maxOf(0, tricks[idx] - 1)
                                        saveSession()
                                    },
                                    modifier = Modifier.size(34.dp),
                                    colors = IconButtonDefaults.filledIconButtonColors(containerColor = Color(0xFFE53935), contentColor = Color.White)
                                ) { Icon(Icons.Default.Remove, null, Modifier.size(18.dp)) }

                                Text("${if (isBiddingPhase) b else w}", fontSize = 18.sp, fontWeight = FontWeight.Black)

                                FilledIconButton(
                                    onClick = {
                                        if (isBiddingPhase) bids[idx] = minOf(currentRound, bids[idx] + 1)
                                        else tricks[idx] = minOf(currentRound, tricks[idx] + 1)
                                        saveSession()
                                    },
                                    modifier = Modifier.size(34.dp),
                                    colors = IconButtonDefaults.filledIconButtonColors(containerColor = accent, contentColor = Color.White)
                                ) { Icon(Icons.Default.Add, null, Modifier.size(18.dp)) }
                            }
                        }
                    }
                }

                item {
                    if (isBiddingPhase) {
                        Button(
                            onClick = { isBiddingPhase = false; saveSession() },
                            modifier = Modifier.fillMaxWidth().height(50.dp),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = accent)
                        ) { Text("Biedingen bevestigen ➔ Slagen invullen", fontWeight = FontWeight.Bold) }
                    } else {
                        Button(
                            onClick = {
                                for (i in 0 until playerCount) {
                                    val diff = abs(bids[i] - tricks[i])
                                    totals[i] += if (diff == 0) (20 + 10 * tricks[i]) else (-10 * diff)
                                    bids[i] = 0; tricks[i] = 0
                                }
                                isBiddingPhase = true
                                if (currentRound >= maxRounds) finishGame()
                                else { currentRound += 1; soundManager.playTick(); saveSession() }
                            },
                            modifier = Modifier.fillMaxWidth().height(50.dp),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = accent)
                        ) { Text(if (currentRound >= maxRounds) "Eindstand Opslaan 🏆" else "Ronde $currentRound Opslaan ➔ Ronde ${currentRound + 1}", fontWeight = FontWeight.Bold) }
                    }
                    if (currentRound > 1) {
                        Spacer(Modifier.height(6.dp))
                        TextButton(onClick = { finishGame() }, modifier = Modifier.fillMaxWidth()) {
                            Text("Spel eerder afronden & opslaan")
                        }
                    }
                }
            }
        }
    }

    if (showFaq) {
        WieHeeftGelijkDialog(initialGameFilter = "Wizard", onDismiss = { showFaq = false })
    }
}

@Composable
internal fun NineNineNineSetupBody(
    padding: PaddingValues,
    gameType: GameType,
    subtitle: String,
    minPlayers: Int,
    maxPlayers: Int,
    playerCount: Int,
    onPlayerCountChange: (Int) -> Unit,
    playerNames: MutableList<String>,
    savedNames: List<String>,
    accentColor: Color,
    extraContent: (@Composable () -> Unit)? = null,
    onStart: () -> Unit
) {
    LazyColumn(
        modifier = Modifier.fillMaxSize().padding(padding),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        item {
            AppCard {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    GameLogoImage(gameType = gameType, size = 56.dp, cornerRadius = 14.dp)
                    Spacer(Modifier.width(14.dp))
                    Column {
                        Text(gameType.displayName, fontSize = 20.sp, fontWeight = FontWeight.Black)
                        Text(subtitle, style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                    }
                }
            }
        }

        item {
            SectionTitle(title = "Aantal Spelers ($minPlayers tot $maxPlayers)")
            if (maxPlayers - minPlayers > 5) {
                Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                    Text("$playerCount spelers", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        OutlinedButton(onClick = { if (playerCount > minPlayers) onPlayerCountChange(playerCount - 1) }) { Text("-") }
                        Button(onClick = { if (playerCount < maxPlayers) onPlayerCountChange(playerCount + 1) }, colors = ButtonDefaults.buttonColors(containerColor = accentColor)) { Text("+") }
                    }
                }
            } else {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    (minPlayers..maxPlayers).forEach { count ->
                        val sel = playerCount == count
                        Button(
                            onClick = { onPlayerCountChange(count) },
                            modifier = Modifier.weight(1f),
                            shape = RoundedCornerShape(10.dp),
                            contentPadding = PaddingValues(vertical = 8.dp),
                            colors = ButtonDefaults.buttonColors(
                                containerColor = if (sel) accentColor else MaterialTheme.colorScheme.surfaceVariant,
                                contentColor = if (sel) Color.White else MaterialTheme.colorScheme.onSurface
                            )
                        ) { Text("$count", fontWeight = FontWeight.Bold) }
                    }
                }
            }
        }

        if (extraContent != null) {
            item { extraContent() }
        }

        item {
            SectionTitle(title = "Spelersnamen")
            if (savedNames.isNotEmpty()) {
                LazyRow(modifier = Modifier.fillMaxWidth().padding(bottom = 8.dp), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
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
                onClick = onStart,
                modifier = Modifier.fillMaxWidth().height(54.dp),
                shape = RoundedCornerShape(14.dp),
                colors = ButtonDefaults.buttonColors(containerColor = accentColor)
            ) {
                Icon(Icons.Default.PlayArrow, null)
                Spacer(Modifier.width(8.dp))
                Text("Start ${gameType.displayName}", fontSize = 15.sp, fontWeight = FontWeight.Bold)
            }
        }
    }
}
