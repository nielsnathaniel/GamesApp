package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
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

private data class KoehandelAnimalInfo(val id: String, val name: String, val emoji: String, val value: Int)
private val AllKoehandelAnimals = listOf(
    KoehandelAnimalInfo("paard", "Paard", "🐴", 1000),
    KoehandelAnimalInfo("koe", "Koe", "🐄", 800),
    KoehandelAnimalInfo("varken", "Varken", "🐖", 650),
    KoehandelAnimalInfo("ezel", "Ezel", "🫏", 500),
    KoehandelAnimalInfo("geit", "Geit", "🐐", 350),
    KoehandelAnimalInfo("schaap", "Schaap", "🐑", 250),
    KoehandelAnimalInfo("hond", "Hond", "🐕", 160),
    KoehandelAnimalInfo("kat", "Kat", "🐈", 90),
    KoehandelAnimalInfo("gans", "Gans", "🪿", 40),
    KoehandelAnimalInfo("haan", "Haan", "🐓", 10)
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NineNineNineCardGameScreen(
    gameType: GameType,
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val accent = when (gameType) {
        GameType.TAKE_5 -> Color(0xFFE53935)
        GameType.LAMA_CLASSIC -> Color(0xFF009688)
        GameType.LIGRETTO -> Color(0xFF1E88E5)
        GameType.BOONANZA -> Color(0xFF43A047)
        GameType.KOEHANDEL -> Color(0xFFFB8C00)
        else -> Color(0xFF3949AB)
    }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals(gameType.displayName, ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var playerCount by remember { mutableStateOf(if (isResume && session != null) session.playerNames.size else minOf(4, gameType.maxPlayers)) }
    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) { session.playerNames.forEach { add(it) }; while (size < 10) add("") }
            else repeat(10) { add("") }
        }
    }

    // Shared round/score state
    var targetScore by remember {
        mutableStateOf(
            when (gameType) {
                GameType.TAKE_5 -> 66
                GameType.LAMA_CLASSIC -> 40
                GameType.LIGRETTO -> 99
                else -> 0
            }
        )
    }
    var currentRound by remember { mutableStateOf(1) }
    val totals = remember { mutableStateListOf<Int>().apply { repeat(10) { add(0) } } }
    val roundInput = remember { mutableStateListOf<Int>().apply { repeat(10) { add(0) } } }
    val ligrettoLeft = remember { mutableStateListOf<Int>().apply { repeat(10) { add(0) } } }
    val lamaSelectedCards = remember { mutableStateListOf<Set<Int>>().apply { repeat(10) { add(emptySet()) } } }
    val koehandelOwners = remember { mutableStateMapOf<String, Int>() }
    var selectedPlayerIdx by remember { mutableStateOf(0) }
    var boonanzaDeck by remember { mutableStateOf(1) }

    // De Crew state
    var crewMission by remember { mutableStateOf(1) }
    var crewAttempts by remember { mutableStateOf(1) }
    var crewCompleted by remember { mutableStateOf(0) }
    var crewTotalAttempts by remember { mutableStateOf(0) }

    var showFaq by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }
    fun koehandelScore(idx: Int): Int {
        val owned = AllKoehandelAnimals.filter { koehandelOwners[it.id] == idx }
        return owned.sumOf { it.value } * owned.size
    }

    fun finishAndSave(scoresList: List<PlayerScore>, winnerName: String) {
        scoreManager.saveGame(gameType.displayName, winnerName, scoresList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = scoresList
    }

    fun finishStandard() {
        val names = activeNames()
        val raw = names.mapIndexed { i, n ->
            val sc = if (gameType == GameType.KOEHANDEL) koehandelScore(i) else totals[i]
            PlayerScore(playerName = n, score = sc, isWinner = false)
        }
        val sorted = if (gameType.isLowestScoreWins) raw.sortedBy { it.score } else raw.sortedByDescending { it.score }
        val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
        finishAndSave(sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }, winner)
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = gameType.displayName,
            winnerName = if (gameType == GameType.DE_CREW) "Bemanning ($crewCompleted missies)" else (scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"),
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
                        GameLogoImage(gameType = gameType, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(Modifier.width(10.dp))
                        Text(gameType.displayName, fontWeight = FontWeight.Bold)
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
                gameType = gameType,
                subtitle = gameType.description,
                minPlayers = gameType.minPlayers,
                maxPlayers = gameType.maxPlayers,
                playerCount = playerCount,
                onPlayerCountChange = { playerCount = it },
                playerNames = playerNames,
                savedNames = savedNames,
                accentColor = accent,
                extraContent = if (targetScore > 0) {
                    {
                        val presets = when (gameType) {
                            GameType.TAKE_5 -> listOf(44, 66, 99)
                            GameType.LAMA_CLASSIC -> listOf(30, 40, 50)
                            else -> listOf(50, 99, 150)
                        }
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Text(if (gameType == GameType.LIGRETTO) "Doelscore:" else "Eindlimiet:", fontWeight = FontWeight.Bold)
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                presets.forEach { p ->
                                    FilterChip(selected = targetScore == p, onClick = { targetScore = p }, label = { Text("$p pt") })
                                }
                            }
                        }
                    }
                } else null,
                onStart = {
                    activeNames().forEach { if (!it.startsWith("Speler ")) scoreManager.savePlayerName(it) }
                    isStarted = true
                }
            )
        } else {
            val names = activeNames()
            LazyColumn(
                modifier = Modifier.fillMaxSize().padding(padding),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                when (gameType) {
                    GameType.TAKE_5 -> {
                        item {
                            AppCard {
                                Text("RONDE $currentRound • LIMIET: $targetScore 🐂", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Minste stierenkoppen wint!", fontWeight = FontWeight.Bold)
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("${names[idx]} (Totaal: ${totals[idx]} 🐂)", fontWeight = FontWeight.Bold)
                                        Text("+${roundInput[idx]}", fontWeight = FontWeight.Black, color = accent)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        listOf(-1, 1, 2, 5, 7).forEach { step ->
                                            Button(
                                                onClick = { roundInput[idx] = maxOf(0, roundInput[idx] + step) },
                                                modifier = Modifier.weight(1f),
                                                contentPadding = PaddingValues(vertical = 6.dp),
                                                colors = ButtonDefaults.buttonColors(containerColor = if (step < 0) Color.Gray else accent)
                                            ) { Text(if (step > 0) "+$step" else "$step", fontSize = 11.sp) }
                                        }
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    for (i in 0 until playerCount) { totals[i] += roundInput[i]; roundInput[i] = 0 }
                                    if ((0 until playerCount).any { totals[it] >= targetScore }) finishStandard()
                                    else { currentRound += 1; soundManager.playTick() }
                                },
                                modifier = Modifier.fillMaxWidth().height(50.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Ronde $currentRound Opslaan", fontWeight = FontWeight.Bold) }
                            TextButton(onClick = { finishStandard() }, modifier = Modifier.fillMaxWidth()) { Text("Spel nu afronden") }
                        }
                    }

                    GameType.LAMA_CLASSIC -> {
                        val cardOpts = listOf(1 to "1", 2 to "2", 3 to "3", 4 to "4", 5 to "5", 6 to "6", 10 to "🦙")
                        item {
                            AppCard {
                                Text("RONDE $currentRound • LIMIET: $targetScore PT", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Unieke kaarten 1× tellen • Lege hand = -1 of -10 fiche", fontSize = 12.sp, color = Color.Gray)
                            }
                        }
                        items(playerCount) { idx ->
                            val t = totals[idx]
                            val delta = lamaSelectedCards[idx].sum() + roundInput[idx]
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text(names[idx], fontWeight = FontWeight.Bold)
                                        Text("⚫️${t / 10} ⚪️${t % 10} = $t pt", fontWeight = FontWeight.Black, color = accent)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                        cardOpts.forEach { (valPt, lbl) ->
                                            val sel = lamaSelectedCards[idx].contains(valPt)
                                            Box(
                                                modifier = Modifier.weight(1f).clip(RoundedCornerShape(8.dp))
                                                    .background(if (sel) accent else MaterialTheme.colorScheme.surface)
                                                    .clickable {
                                                        lamaSelectedCards[idx] = if (sel) lamaSelectedCards[idx] - valPt else lamaSelectedCards[idx] + valPt
                                                    }
                                                    .padding(vertical = 8.dp),
                                                contentAlignment = Alignment.Center
                                            ) { Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) Color.White else MaterialTheme.colorScheme.onSurface) }
                                        }
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                            OutlinedButton(onClick = { roundInput[idx] -= 10 }, contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)) { Text("-10", fontSize = 11.sp) }
                                            OutlinedButton(onClick = { roundInput[idx] -= 1 }, contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp)) { Text("-1", fontSize = 11.sp) }
                                        }
                                        Text("Ronde: ${if (delta >= 0) "+$delta" else "$delta"} pt", fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    for (i in 0 until playerCount) {
                                        totals[i] = maxOf(0, totals[i] + lamaSelectedCards[i].sum() + roundInput[i])
                                        lamaSelectedCards[i] = emptySet(); roundInput[i] = 0
                                    }
                                    if ((0 until playerCount).any { totals[it] >= targetScore }) finishStandard()
                                    else { currentRound += 1; soundManager.playTick() }
                                },
                                modifier = Modifier.fillMaxWidth().height(50.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Ronde $currentRound Afronden", fontWeight = FontWeight.Bold) }
                            TextButton(onClick = { finishStandard() }, modifier = Modifier.fillMaxWidth()) { Text("Spel nu afronden") }
                        }
                    }

                    GameType.LIGRETTO -> {
                        item {
                            AppCard {
                                Text("RONDE $currentRound • DOEL: $targetScore PT", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Middenstapel = +1 pt • Ligretto-stapel over = -2 pt", fontSize = 12.sp, color = Color.Gray)
                            }
                        }
                        items(playerCount) { idx ->
                            val delta = roundInput[idx] - (2 * ligrettoLeft[idx])
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("${names[idx]} (${totals[idx]} pt)", fontWeight = FontWeight.Bold)
                                        Text("Ronde: ${if (delta >= 0) "+$delta" else "$delta"}", fontWeight = FontWeight.Black, color = if (delta >= 0) accent else Color.Red)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                        Text("Gespeeld (+1): ${roundInput[idx]}", fontSize = 12.sp)
                                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                            OutlinedButton(onClick = { roundInput[idx] = maxOf(0, roundInput[idx] - 1) }) { Text("-1") }
                                            Button(onClick = { roundInput[idx] += 1 }, colors = ButtonDefaults.buttonColors(containerColor = accent)) { Text("+1") }
                                            Button(onClick = { roundInput[idx] += 5 }, colors = ButtonDefaults.buttonColors(containerColor = accent)) { Text("+5") }
                                        }
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                        Text("Ligretto over (-2): ${ligrettoLeft[idx]}", fontSize = 12.sp, color = Color(0xFFE53935))
                                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                            OutlinedButton(onClick = { ligrettoLeft[idx] = maxOf(0, ligrettoLeft[idx] - 1) }) { Text("-1") }
                                            Button(onClick = { ligrettoLeft[idx] = minOf(10, ligrettoLeft[idx] + 1) }, colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFE53935))) { Text("+1") }
                                        }
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    for (i in 0 until playerCount) {
                                        totals[i] += roundInput[i] - (2 * ligrettoLeft[i])
                                        roundInput[i] = 0; ligrettoLeft[i] = 0
                                    }
                                    if ((0 until playerCount).any { totals[it] >= targetScore }) finishStandard()
                                    else { currentRound += 1; soundManager.playTick() }
                                },
                                modifier = Modifier.fillMaxWidth().height(50.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Ronde $currentRound Opslaan", fontWeight = FontWeight.Bold) }
                            TextButton(onClick = { finishStandard() }, modifier = Modifier.fillMaxWidth()) { Text("Spel nu afronden") }
                        }
                    }

                    GameType.BOONANZA -> {
                        item {
                            AppCard {
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                    Column {
                                        Text("BOONANZA • STAPEL $boonanzaDeck VAN 3", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                        Text("Verzamelde Bonenmunten 🪙", fontWeight = FontWeight.Bold)
                                    }
                                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        listOf(1, 2, 3).forEach { nr ->
                                            FilterChip(selected = boonanzaDeck == nr, onClick = { boonanzaDeck = nr }, label = { Text("$nr") })
                                        }
                                    }
                                }
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                                    Text("${names[idx]}: ${totals[idx]} 🪙", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        OutlinedButton(onClick = { totals[idx] = maxOf(0, totals[idx] - 1) }) { Text("-1") }
                                        Button(onClick = { totals[idx] += 1 }, colors = ButtonDefaults.buttonColors(containerColor = accent)) { Text("+1") }
                                        Button(onClick = { totals[idx] += 3 }, colors = ButtonDefaults.buttonColors(containerColor = accent)) { Text("+3") }
                                    }
                                }
                            }
                        }
                        item {
                            Button(onClick = { finishStandard() }, modifier = Modifier.fillMaxWidth().height(52.dp), colors = ButtonDefaults.buttonColors(containerColor = accent)) {
                                Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold)
                            }
                        }
                    }

                    GameType.KOEHANDEL -> {
                        item {
                            AppCard {
                                Text("KOEHANDEL • KWARTETTEN VERDELEN", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Score = (som waarden) × (aantal kwartetten)", fontSize = 12.sp, color = Color.Gray)
                            }
                        }
                        item {
                            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                items(playerCount) { idx ->
                                    FilterChip(
                                        selected = selectedPlayerIdx == idx,
                                        onClick = { selectedPlayerIdx = idx },
                                        label = { Text("${names[idx]} (${koehandelScore(idx)})") }
                                    )
                                }
                            }
                        }
                        items(AllKoehandelAnimals.size) { idx ->
                            val animal = AllKoehandelAnimals[idx]
                            val owner = koehandelOwners[animal.id]
                            val isMine = owner == selectedPlayerIdx
                            Card(
                                modifier = Modifier.fillMaxWidth().clickable {
                                    if (isMine) koehandelOwners.remove(animal.id) else koehandelOwners[animal.id] = selectedPlayerIdx
                                },
                                shape = RoundedCornerShape(12.dp),
                                colors = CardDefaults.cardColors(containerColor = if (isMine) accent else MaterialTheme.colorScheme.surfaceVariant)
                            ) {
                                Row(Modifier.fillMaxWidth().padding(12.dp), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                    Text("${animal.emoji} ${animal.name} (${animal.value})", fontWeight = FontWeight.Bold, color = if (isMine) Color.White else MaterialTheme.colorScheme.onSurface)
                                    Text(if (owner != null) names[owner] else "Nog vrij", fontSize = 12.sp, color = if (isMine) Color.White else Color.Gray)
                                }
                            }
                        }
                        item {
                            Button(onClick = { finishStandard() }, modifier = Modifier.fillMaxWidth().height(52.dp), colors = ButtonDefaults.buttonColors(containerColor = accent)) {
                                Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold)
                            }
                        }
                    }

                    else -> { // DE_CREW
                        item {
                            AppCard {
                                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Text("🚀 DE CREW • COÖPERATIEF LOGBOEK", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                    Text("Missie $crewMission / 50", fontSize = 28.sp, fontWeight = FontWeight.Black, color = accent)
                                    Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                                        OutlinedButton(onClick = { crewMission = maxOf(1, crewMission - 1) }) { Text("-1") }
                                        OutlinedButton(onClick = { crewMission = minOf(50, crewMission + 1) }) { Text("+1") }
                                    }
                                    Text("Poging $crewAttempts • Geslaagd deze sessie: $crewCompleted (totaal $crewTotalAttempts pogingen)", fontSize = 12.sp, color = Color.Gray)
                                }
                            }
                        }
                        item {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                Button(
                                    onClick = { crewAttempts += 1; crewTotalAttempts += 1 },
                                    modifier = Modifier.weight(1f).height(56.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFE53935))
                                ) { Text("💥 Mislukt (+1)", fontWeight = FontWeight.Bold) }
                                Button(
                                    onClick = {
                                        crewCompleted += 1; crewTotalAttempts += 1
                                        crewMission = minOf(50, crewMission + 1); crewAttempts = 1
                                        soundManager.playTick()
                                    },
                                    modifier = Modifier.weight(1f).height(56.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF43A047))
                                ) { Text("✅ Geslaagd!", fontWeight = FontWeight.Bold) }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    val list = names.map { PlayerScore(playerName = it, score = crewCompleted, isWinner = true) }
                                    finishAndSave(list, names.joinToString(", "))
                                },
                                modifier = Modifier.fillMaxWidth().height(52.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Sessie Opslaan ($crewCompleted missies) 🏆", fontWeight = FontWeight.Bold) }
                        }
                    }
                }
            }
        }
    }

    if (showFaq) {
        WieHeeftGelijkDialog(initialGameFilter = gameType.displayName, onDismiss = { showFaq = false })
    }
}
