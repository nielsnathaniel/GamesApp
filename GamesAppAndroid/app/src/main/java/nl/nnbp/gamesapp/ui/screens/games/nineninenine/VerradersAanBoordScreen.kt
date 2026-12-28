package nl.nnbp.gamesapp.ui.screens.games.nineninenine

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

private data class VerradersConfig(val playerCount: Int) {
    val muiters: Int get() = if (playerCount >= 6) 2 else 1
    val piraten: Int get() = (playerCount - muiters).coerceAtLeast(1)
    val schatkistDoel: Int get() = ((playerCount - 3) * 3 + 5).coerceAtLeast(5)
    val plankkaarten: Int get() = 12 + (playerCount - 3).coerceAtLeast(0) * 2
}

private data class VerradersRoundLog(
    val roundNumber: Int,
    val piratenWon: Boolean,
    val finalChestGold: Int,
    val muiterIndices: Set<Int>,
    val winnerIndices: Set<Int>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VerradersAanBoordScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Verraders aan boord", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(3, 8) else 5) }
    var targetMatches by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelPotjes"]?.toIntOrNull() ?: 3 else 3) }

    val config = VerradersConfig(playerCount)

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            for (i in 0 until 8) {
                add(if (isResume && session != null && i < session.playerNames.size) session.playerNames[i] else "")
            }
        }
    }
    val totalWins = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) {
                session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() }
            } else null
            for (i in 0 until 8) add(saved?.getOrNull(i) ?: 0)
        }
    }
    val planks = remember { mutableStateListOf<Int>().apply { repeat(8) { add(0) } } }
    // 0 = onbekend, 1 = piraat, 2 = muiter
    val revealedRoles = remember { mutableStateListOf<Int>().apply { repeat(8) { add(0) } } }

    var currentMatch by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigPotje"]?.toIntOrNull() ?: 1 else 1) }
    var chestGold by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["chestGold"]?.toIntOrNull() ?: 0 else 0) }
    val chestCardsLog = remember { mutableStateListOf<Int>() }
    val matchHistory = remember { mutableStateListOf<VerradersRoundLog>() }

    var showFinishDialog by remember { mutableStateOf(false) }
    var pendingPiratenWon by remember { mutableStateOf(true) }
    val selectedMuiters = remember { mutableStateListOf<Int>() }

    var showRoleDealer by remember { mutableStateOf(false) }
    var roleList by remember { mutableStateOf<List<Boolean>>(emptyList()) }
    var roleDealerIdx by remember { mutableIntStateOf(0) }
    var roleRevealed by remember { mutableStateOf(false) }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> = (0 until playerCount).map { i ->
        playerNames[i].trim().ifEmpty { "Speler ${i + 1}" }
    }

    fun saveSession() {
        val names = activeNames()
        val winsNow = (0 until playerCount).map { totalWins[it] }
        val bestIdx = winsNow.indices.maxByOrNull { winsNow[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Verraders aan boord",
            playerNames = names,
            currentRound = currentMatch,
            summary = "Potje $currentMatch • Schatkist: $chestGold/${config.schatkistDoel} • Leider: ${names.getOrElse(bestIdx) { "-" }}",
            state = mapOf(
                "huidigPotje" to "$currentMatch",
                "doelPotjes" to "$targetMatches",
                "chestGold" to "$chestGold",
                "totaalScores" to winsNow.joinToString(",")
            )
        )
    }

    fun finishGameNow() {
        val names = activeNames()
        val winsNow = (0 until playerCount).map { totalWins[it] }
        val maxW = winsNow.maxOrNull() ?: 0
        val winIdx = winsNow.indexOfFirst { it == maxW }.coerceAtLeast(0)
        val winnerName = names[winIdx]
        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = winsNow[i], isWinner = i == winIdx)
        }.sortedByDescending { it.score }

        scoreManager.saveGame("Verraders aan boord", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Verraders aan boord",
            playerNames = activeNames(),
            isLowestScoreWins = false,
            onNavigateBack = { startQuickScore = false; onNavigateBack() }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Verraders aan boord",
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
                        GameLogoImage(gameType = GameType.VERRADERS_AAN_BOORD, size = 32.dp, cornerRadius = 8.dp)
                        Text("Verraders aan boord", fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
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
                    FilterChip(selected = !isQuickScoreMode, onClick = { isQuickScoreMode = false }, label = { Text("Spelassistent") }, modifier = Modifier.weight(1f))
                    FilterChip(selected = isQuickScoreMode, onClick = { isQuickScoreMode = true }, label = { Text("Snelle Eindscore") }, modifier = Modifier.weight(1f))
                }

                Text("Aantal spelers ($playerCount)", fontWeight = FontWeight.Bold)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    for (n in 3..8) {
                        FilterChip(
                            selected = playerCount == n,
                            onClick = { playerCount = n },
                            label = { Text("$n") },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                // Officiële 999 Games opstelling-kaart
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = AccentOrange.copy(alpha = 0.12f))
                ) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("Officiële opstelling ($playerCount spelers)", fontWeight = FontWeight.Bold, color = AccentOrange, fontSize = 13.sp)
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                            Text("🏴‍☠️ ${config.piraten} Piraten", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                            Text("🗡️ ${config.muiters} Muiter${if (config.muiters > 1) "s" else ""}", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                            Text("💰 ${config.schatkistDoel} goud", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = AccentOrange)
                            Text("🪵 ${config.plankkaarten}", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                        }
                    }
                }

                if (!isQuickScoreMode) {
                    Text("Aantal potjes", fontWeight = FontWeight.Bold)
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(1 to "1 Potje", 3 to "3 Potjes", 5 to "5 Potjes", 0 to "Vrij").forEach { (m, label) ->
                            FilterChip(
                                selected = targetMatches == m,
                                onClick = { targetMatches = m },
                                label = { Text(label, fontSize = 12.sp) },
                                modifier = Modifier.weight(1f)
                            )
                        }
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
                            for (i in 0 until 8) {
                                totalWins[i] = 0
                                planks[i] = 0
                                revealedRoles[i] = 0
                            }
                            currentMatch = 1
                            chestGold = 0
                            chestCardsLog.clear()
                            matchHistory.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    modifier = Modifier.fillMaxWidth().height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                ) {
                    Icon(Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        if (isQuickScoreMode) "Start Snelle Eindscore" else "Hijs de zeilen! (Doel: ${config.schatkistDoel} goud)",
                        fontWeight = FontWeight.Bold
                    )
                }
            }
        } else {
            val names = activeNames()
            val chestTargetReached = chestGold >= config.schatkistDoel
            val muitersOverboard = (0 until playerCount).count { planks[it] >= 3 && revealedRoles[it] == 2 }
            val progress = (chestGold.toFloat() / config.schatkistDoel.toFloat()).coerceIn(0f, 1f)

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(start = 14.dp, top = 12.dp, end = 14.dp, bottom = 36.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text(
                            if (targetMatches > 0) "Potje $currentMatch van $targetMatches" else "Potje $currentMatch",
                            fontSize = 20.sp,
                            fontWeight = FontWeight.Bold
                        )
                        Text(
                            "🏴‍☠️ ${config.piraten} Piraten vs 🗡️ ${config.muiters} Muiter${if (config.muiters > 1) "s" else ""} • 🪵 ${config.plankkaarten} planken",
                            fontSize = 12.sp,
                            color = Color.Gray
                        )
                    }
                    OutlinedButton(onClick = { finishGameNow() }) {
                        Text("Beëindig", color = Color(0xFFD32F2F))
                    }
                }

                if ((0 until playerCount).any { totalWins[it] > 0 }) {
                    LiveGameLeadCard(
                        playerScores = names.mapIndexed { i, n -> n to totalWins[i] },
                        isLowestScoreWins = false
                    )
                }

                // 1. SCHATKIST TRACKER
                Card(shape = RoundedCornerShape(16.dp)) {
                    Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text("💰 Schatkist", fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                Text("Tel geclaimde of opengelegde buitkaarten", fontSize = 11.sp, color = Color.Gray)
                            }
                            Text(
                                "$chestGold / ${config.schatkistDoel}",
                                fontWeight = FontWeight.ExtraBold,
                                fontSize = 22.sp,
                                color = if (chestTargetReached) SuccessGreen else AccentOrange
                            )
                        }

                        LinearProgressIndicator(
                            progress = { progress },
                            modifier = Modifier.fillMaxWidth().height(10.dp),
                            color = if (chestTargetReached) SuccessGreen else AccentOrange
                        )

                        if (chestTargetReached) {
                            Text("✅ Doel van ${config.schatkistDoel} goudstukken bereikt — Piraten op winstkoers!", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = SuccessGreen)
                        } else if (muitersOverboard >= config.muiters) {
                            Text("✅ Alle ${config.muiters} Muiter(s) overboord — Piraten winnen!", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = SuccessGreen)
                        }

                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            listOf("-2" to -2, "-1" to -1, "0" to 0, "+1" to 1, "+2" to 2, "+3" to 3).forEach { (label, delta) ->
                                FilledTonalButton(
                                    onClick = {
                                        chestGold += delta
                                        chestCardsLog.add(delta)
                                        saveSession()
                                    },
                                    modifier = Modifier.weight(1f),
                                    contentPadding = PaddingValues(vertical = 10.dp, horizontal = 2.dp)
                                ) {
                                    Text(label, fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }

                        if (chestCardsLog.isNotEmpty()) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    "In kist (${chestCardsLog.size}): ${chestCardsLog.takeLast(8).joinToString(", ") { if (it > 0) "+$it" else "$it" }}",
                                    fontSize = 11.sp,
                                    color = Color.Gray,
                                    modifier = Modifier.weight(1f),
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                                TextButton(onClick = {
                                    if (chestCardsLog.isNotEmpty()) {
                                        chestGold -= chestCardsLog.removeAt(chestCardsLog.lastIndex)
                                        saveSession()
                                    }
                                }) { Text("1 terug", fontSize = 12.sp) }
                                TextButton(onClick = {
                                    chestGold = 0
                                    chestCardsLog.clear()
                                    saveSession()
                                }) { Text("Wis", fontSize = 12.sp, color = Color(0xFFD32F2F)) }
                            }
                        }
                    }
                }

                // 2. PLANKKAARTEN & OVERBOORD
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text("🪵 Plankkaarten (3 = Overboord)", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                    FilledTonalButton(
                        onClick = {
                            roleList = (List(config.muiters) { true } + List(playerCount - config.muiters) { false }).shuffled()
                            roleDealerIdx = 0
                            roleRevealed = false
                            showRoleDealer = true
                        },
                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp)
                    ) {
                        Text("🃏 Rollen delen", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                }

                names.forEachIndexed { idx, name ->
                    val pCount = planks[idx]
                    val isOverboard = pCount >= 3
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(
                            containerColor = if (isOverboard) PrimaryBlue.copy(alpha = 0.12f) else MaterialTheme.colorScheme.surfaceVariant
                        )
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Text(name, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                        if (totalWins[idx] > 0) {
                                            Text("🏆 ${totalWins[idx]}", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = AccentOrange)
                                        }
                                        if (isOverboard) {
                                            Text("🌊 OVERBOORD", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = PrimaryBlue)
                                        }
                                    }
                                    val slots = (0 until 3).joinToString(" ") { if (it < pCount) "🪵" else "▫️" }
                                    Text("$slots  ($pCount/3 planken)", fontSize = 12.sp, color = Color.Gray)
                                }
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    IconButton(onClick = {
                                        if (planks[idx] > 0) {
                                            planks[idx]--
                                            if (planks[idx] < 3) revealedRoles[idx] = 0
                                            saveSession()
                                        }
                                    }) {
                                        Icon(Icons.Default.RemoveCircle, contentDescription = "Min plank", tint = if (pCount > 0) Color(0xFFD32F2F) else Color.Gray)
                                    }
                                    IconButton(onClick = {
                                        if (planks[idx] < 3) {
                                            planks[idx]++
                                            saveSession()
                                        }
                                    }) {
                                        Icon(Icons.Default.AddCircle, contentDescription = "Plus plank", tint = if (pCount < 3) AccentOrange else Color.Gray)
                                    }
                                }
                            }

                            if (isOverboard) {
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                                    Text("Onthulde rol:", fontSize = 12.sp, color = Color.Gray)
                                    FilterChip(
                                        selected = revealedRoles[idx] == 1,
                                        onClick = { revealedRoles[idx] = 1; saveSession() },
                                        label = { Text("🏴‍☠️ Piraat", fontSize = 12.sp) }
                                    )
                                    FilterChip(
                                        selected = revealedRoles[idx] == 2,
                                        onClick = { revealedRoles[idx] = 2; saveSession() },
                                        label = { Text("🗡️ Muiter!", fontSize = 12.sp) }
                                    )
                                }
                            }
                        }
                    }
                }

                // 3. POTJE AFRONDEN
                Text("🏆 Potje $currentMatch afronden — wie wint?", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    Button(
                        onClick = {
                            pendingPiratenWon = true
                            selectedMuiters.clear()
                            (0 until playerCount).filter { revealedRoles[it] == 2 }.forEach { selectedMuiters.add(it) }
                            showFinishDialog = true
                        },
                        modifier = Modifier.weight(1f).height(64.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen)
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("🏴‍☠️ Piraten", fontWeight = FontWeight.Bold)
                            Text("Kist vol / muiters weg", fontSize = 10.sp)
                        }
                    }
                    Button(
                        onClick = {
                            pendingPiratenWon = false
                            selectedMuiters.clear()
                            (0 until playerCount).filter { revealedRoles[it] == 2 }.forEach { selectedMuiters.add(it) }
                            showFinishDialog = true
                        },
                        modifier = Modifier.weight(1f).height(64.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFD32F2F))
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Text("🗡️ Muiters", fontWeight = FontWeight.Bold)
                            Text("Kist te laag / leeg", fontSize = 10.sp)
                        }
                    }
                }
            }
        }
    }

    // Potje afronden dialog: selecteer wie de Muiter(s) waren
    if (showFinishDialog) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showFinishDialog = false },
            title = {
                Text(
                    if (pendingPiratenWon) "🏴‍☠️ Piraten winnen potje $currentMatch!" else "🗡️ Muiters winnen potje $currentMatch!",
                    fontWeight = FontWeight.Bold
                )
            },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text("Tik aan wie de ${config.muiters} Muiter${if (config.muiters > 1) "s" else ""} ${if (config.muiters > 1) "waren" else "was"}:", fontSize = 13.sp, color = Color.Gray)
                    names.forEachIndexed { idx, n ->
                        val isMuiter = selectedMuiters.contains(idx)
                        FilterChip(
                            selected = isMuiter,
                            onClick = {
                                if (isMuiter) selectedMuiters.remove(idx) else selectedMuiters.add(idx)
                            },
                            label = { Text("$n  —  ${if (isMuiter) "🗡️ Muiter" else "🏴‍☠️ Piraat"}") },
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            },
            dismissButton = {
                TextButton(onClick = { showFinishDialog = false }) { Text("Annuleer") }
            },
            confirmButton = {
                Button(
                    enabled = selectedMuiters.isNotEmpty(),
                    onClick = {
                        val muiterSet = selectedMuiters.toSet()
                        val winnerSet = if (pendingPiratenWon) {
                            (0 until playerCount).filter { it !in muiterSet }.toSet()
                        } else {
                            muiterSet
                        }
                        winnerSet.forEach { totalWins[it]++ }
                        matchHistory.add(VerradersRoundLog(currentMatch, pendingPiratenWon, chestGold, muiterSet, winnerSet))
                        showFinishDialog = false

                        if (targetMatches > 0 && currentMatch >= targetMatches) {
                            finishGameNow()
                        } else {
                            currentMatch++
                            chestGold = 0
                            chestCardsLog.clear()
                            for (i in 0 until 8) { planks[i] = 0; revealedRoles[i] = 0 }
                            saveSession()
                        }
                    }
                ) {
                    Text("+1 punt toekennen")
                }
            }
        )
    }

    // Pass & Play Geheime Rol-verdeler dialog
    if (showRoleDealer) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showRoleDealer = false },
            title = { Text("Geheime rollen verdelen", fontWeight = FontWeight.Bold) },
            text = {
                if (roleDealerIdx < names.size && roleDealerIdx < roleList.size) {
                    val isMuiter = roleList[roleDealerIdx]
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Text("Geef de telefoon aan:", fontSize = 13.sp, color = Color.Gray)
                        Text(names[roleDealerIdx], fontSize = 24.sp, fontWeight = FontWeight.ExtraBold)
                        if (roleRevealed) {
                            Text(if (isMuiter) "🗡️ JE BENT EEN MUITER!" else "🏴‍☠️ JE BENT EEN PIRAAT!", fontSize = 18.sp, fontWeight = FontWeight.Bold, color = if (isMuiter) Color(0xFFD32F2F) else SuccessGreen, textAlign = TextAlign.Center)
                            Text(
                                if (isMuiter) "Houd de schatkist onder ${config.schatkistDoel} goudstukken en blijf verborgen!"
                                else "Vul de schatkist tot ${config.schatkistDoel} goudstukken of gooi alle muiters overboord!",
                                fontSize = 13.sp,
                                textAlign = TextAlign.Center
                            )
                        } else {
                            Button(
                                onClick = { roleRevealed = true },
                                colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                            ) {
                                Text("Toon mijn geheime rol")
                            }
                        }
                    }
                } else {
                    Text("⚓️ Alle rollen zijn verdeeld! Veel speelplezier!")
                }
            },
            confirmButton = {
                if (roleDealerIdx < names.size && roleRevealed) {
                    Button(onClick = {
                        roleRevealed = false
                        roleDealerIdx++
                    }) {
                        Text(if (roleDealerIdx + 1 < names.size) "Verberg & volgende" else "Klaar!")
                    }
                } else {
                    TextButton(onClick = { showRoleDealer = false }) { Text("Sluiten") }
                }
            }
        )
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Verraders aan boord (999 Games)", fontWeight = FontWeight.Bold) },
            text = {
                Text(
                    "Piraten willen de schatkist vullen tot het goud-doel of alle Muiters overboord gooien. Muiters saboteren de kist zodat de trekstapel opraakt voordat het doel bereikt is.\n\n" +
                    "Officiële opstelling:\n" +
                    "• 3 sp: 2 Piraten, 1 Muiter • Doel 5 goud • 12 planken\n" +
                    "• 4 sp: 3 Piraten, 1 Muiter • Doel 8 goud • 14 planken\n" +
                    "• 5 sp: 4 Piraten, 1 Muiter • Doel 11 goud • 16 planken\n" +
                    "• 6 sp: 4 Piraten, 2 Muiters • Doel 14 goud • 18 planken\n" +
                    "• 7 sp: 5 Piraten, 2 Muiters • Doel 17 goud • 20 planken\n" +
                    "• 8 sp: 6 Piraten, 2 Muiters • Doel 20 goud • 22 planken\n\n" +
                    "Bij 3 plankkaarten ga je overboord en onthul je jouw geheime rol!",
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
            title = { Text("Potjeshistorie", fontWeight = FontWeight.Bold) },
            text = {
                if (matchHistory.isEmpty()) {
                    Text("Nog geen afgeronde potjes.")
                } else {
                    Column(modifier = Modifier.verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        matchHistory.reversed().forEach { rec ->
                            Text("Potje ${rec.roundNumber}: ${if (rec.piratenWon) "🏴‍☠️ Piraten" else "🗡️ Muiters"}", fontWeight = FontWeight.Bold)
                            Text("Schatkist: ${rec.finalChestGold}/${config.schatkistDoel} goud", fontSize = 12.sp, color = Color.Gray)
                            val mNames = rec.muiterIndices.sorted().mapNotNull { names.getOrNull(it) }.joinToString(", ")
                            Text("Muiter(s): $mNames", fontSize = 12.sp, color = Color(0xFFD32F2F))
                            HorizontalDivider()
                        }
                    }
                }
            },
            dismissButton = {
                if (matchHistory.isNotEmpty()) {
                    TextButton(onClick = {
                        val last = matchHistory.removeAt(matchHistory.lastIndex)
                        last.winnerIndices.forEach { if (it < 8) totalWins[it] = (totalWins[it] - 1).coerceAtLeast(0) }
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
            playerNames = activeNames(),
            currentScores = (0 until playerCount).map { totalWins[it] },
            isLowestScoreWins = false,
            title = "Verraders aan boord Stand",
            subtitle = "Pas de overwinningen per speler aan.",
            onDismiss = { showEditScores = false },
            onSave = { newScores ->
                newScores.forEachIndexed { i, s -> if (i < 8) totalWins[i] = s }
                saveSession()
            }
        )
    }
}
