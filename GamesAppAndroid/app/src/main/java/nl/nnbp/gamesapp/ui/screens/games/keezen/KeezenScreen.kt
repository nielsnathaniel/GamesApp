package nl.nnbp.gamesapp.ui.screens.games.keezen

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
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
import nl.nnbp.gamesapp.data.TeamGameInput
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.games.SnelleEindscoreScreen
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

data class KeezenCardHelp(
    val card: String,
    val title: String,
    val description: String,
    val color: Color,
    val isSpecial: Boolean = false
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun KeezenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Keezen", ignoreCase = true)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var inputMode by remember { mutableStateOf("live") } // "live" of "snel"
    var isTeamMode by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["isTeamMode"] != "0"
            else true
        )
    }
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size
            else 4
        )
    }
    var pawnsPerPlayer by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["pionnenPerSpeler"]?.toIntOrNull() ?: 4
            else 4
        )
    }

    var selectedPlayerNames by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.toMutableList()
            else (1..4).map { "" }.toMutableList()
        )
    }

    // Active Game state
    var pawnsHome by remember {
        mutableStateOf(
            if (isResumeActive && session != null) {
                val raw = session.stateData["pionnenBinnen"] ?: ""
                val list = raw.split(",").mapNotNull { it.toIntOrNull() }
                if (list.size == session.playerNames.size) list else List(session.playerNames.size) { 0 }
            } else {
                List(playerCount) { 0 }
            }
        )
    }

    var pawnsKnockedOut by remember {
        mutableStateOf(
            if (isResumeActive && session != null) {
                val raw = session.stateData["pionnenGeslagen"] ?: ""
                val list = raw.split(",").mapNotNull { it.toIntOrNull() }
                if (list.size == session.playerNames.size) list else List(session.playerNames.size) { 0 }
            } else {
                List(playerCount) { 0 }
            }
        )
    }

    var currentCycle by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["huidigeCyclus"]?.toIntOrNull() ?: 1
            else 1
        )
    }

    var currentDealInCycle by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["huidigeDeelrondeInCyclus"]?.toIntOrNull() ?: 1
            else 1
        )
    }

    var dealerIndex by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["delerIndex"]?.toIntOrNull() ?: 0
            else 0
        )
    }

    var showTradeBanner by remember { mutableStateOf(true) }
    var selectedTab by remember { mutableStateOf(0) } // 0: Bord, 1: Kaartengids

    // Dialogs
    var showStartPlayerDialog by remember { mutableStateOf(false) }
    var showRulesDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }
    var showManualEditDialog by remember { mutableStateOf(false) }
    var showWinnerScreen by remember { mutableStateOf(false) }
    var winningName by remember { mutableStateOf("") }
    var winningTeamIdx by remember { mutableStateOf<Int?>(null) }

    // Helpers
    val activeNames = remember(selectedPlayerNames, playerCount) {
        (0 until playerCount).map { idx ->
            val name = selectedPlayerNames.getOrNull(idx)?.trim().orEmpty()
            if (name.isNotEmpty()) name else "Speler ${idx + 1}"
        }
    }

    val cardsThisRound = when (currentDealInCycle) {
        1 -> 5
        else -> 4
    }

    val numTeams = remember(isTeamMode, playerCount) {
        if (!isTeamMode) playerCount
        else if (playerCount == 4) 2
        else if (playerCount == 6) 3
        else maxOf(1, playerCount / 2)
    }

    fun getTeamIndex(playerIdx: Int): Int {
        if (!isTeamMode) return playerIdx
        return if (playerCount == 4) {
            if (playerIdx % 2 == 0) 0 else 1
        } else if (playerCount == 6) {
            playerIdx % 3
        } else {
            playerIdx % 2
        }
    }

    fun getPlayerIndicesForTeam(teamIdx: Int): List<Int> {
        if (!isTeamMode) return listOf(teamIdx)
        return (0 until playerCount).filter { getTeamIndex(it) == teamIdx }
    }

    fun getTeamName(teamIdx: Int): String {
        if (!isTeamMode) return activeNames.getOrElse(teamIdx) { "Speler ${teamIdx + 1}" }
        val members = getPlayerIndicesForTeam(teamIdx).map { activeNames.getOrElse(it) { "Speler ${it + 1}" } }
        return "Team ${teamIdx + 1} (${members.joinToString(" & ")})"
    }

    fun getTeamColor(teamIdx: Int): Color {
        return when (teamIdx) {
            0 -> PrimaryBlue
            1 -> AccentOrange
            2 -> SuccessGreen
            else -> RoyalPurple
        }
    }

    fun getTeamPawnsHome(teamIdx: Int): Int {
        val indices = getPlayerIndicesForTeam(teamIdx)
        return indices.sumOf { pawnsHome.getOrElse(it) { 0 } }
    }

    fun getTeamTargetPawns(teamIdx: Int): Int {
        return getPlayerIndicesForTeam(teamIdx).size * pawnsPerPlayer
    }

    fun saveDraft() {
        val summary = if (isTeamMode) {
            "Cyclus $currentCycle - Ronde $currentDealInCycle • Team 1: ${getTeamPawnsHome(0)}/${getTeamTargetPawns(0)}"
        } else {
            "Cyclus $currentCycle - Ronde $currentDealInCycle"
        }

        activeGameManager.saveActiveGame(
            gameName = "Keezen",
            playerNames = activeNames,
            currentRound = currentCycle,
            summary = summary,
            state = mapOf(
                "isTeamMode" to if (isTeamMode) "1" else "0",
                "pionnenPerSpeler" to "$pawnsPerPlayer",
                "huidigeCyclus" to "$currentCycle",
                "huidigeDeelrondeInCyclus" to "$currentDealInCycle",
                "delerIndex" to "$dealerIndex",
                "pionnenBinnen" to pawnsHome.joinToString(","),
                "pionnenGeslagen" to pawnsKnockedOut.joinToString(",")
            )
        )
    }

    fun finishGame(teamIdx: Int? = null, playerIdx: Int? = null) {
        if (isTeamMode) {
            val winTeam = teamIdx ?: run {
                var maxScore = -1
                var bestTeam = 0
                for (t in 0 until numTeams) {
                    val s = getTeamPawnsHome(t)
                    if (s > maxScore) {
                        maxScore = s
                        bestTeam = t
                    }
                }
                bestTeam
            }
            winningTeamIdx = winTeam
            winningName = getTeamName(winTeam)

            val teamsData: List<TeamGameInput> = (0 until numTeams).map { t ->
                TeamGameInput(
                    teamName = "Team ${t + 1}",
                    playerNames = getPlayerIndicesForTeam(t).map { activeNames[it] },
                    score = getTeamPawnsHome(t),
                    isWinner = t == winTeam
                )
            }
            scoreManager.saveTeamGame(gameName = "Keezen", teams = teamsData)
        } else {
            val winPlayer = playerIdx ?: run {
                val maxScore = pawnsHome.maxOrNull() ?: 0
                pawnsHome.indexOf(maxScore).takeIf { it >= 0 } ?: 0
            }
            winningName = activeNames.getOrElse(winPlayer) { "Speler ${winPlayer + 1}" }

            val playerScores = activeNames.mapIndexed { idx, name ->
                PlayerScore(
                    playerName = name,
                    score = pawnsHome.getOrElse(idx) { 0 },
                    isWinner = idx == winPlayer
                )
            }
            scoreManager.saveGame(
                gameName = "Keezen",
                winner = winningName,
                playerScores = playerScores
            )
        }

        soundManager.playFanfare()
        showWinnerScreen = true
    }

    fun checkAutoWinner() {
        if (isTeamMode) {
            for (t in 0 until numTeams) {
                if (getTeamPawnsHome(t) >= getTeamTargetPawns(t)) {
                    finishGame(teamIdx = t)
                    return
                }
            }
        } else {
            for (p in 0 until playerCount) {
                if (pawnsHome.getOrElse(p) { 0 } >= pawnsPerPlayer) {
                    finishGame(playerIdx = p)
                    return
                }
            }
        }
    }

    fun resetGame() {
        pawnsHome = List(playerCount) { 0 }
        pawnsKnockedOut = List(playerCount) { 0 }
        currentCycle = 1
        currentDealInCycle = 1
        dealerIndex = 0
        showTradeBanner = true
        activeGameManager.clearActiveGame()
    }

    // Snelle Eindscore Modus
    if (inputMode == "snel") {
        SnelleEindscoreScreen(
            gameName = "Keezen",
            playerNames = activeNames,
            onNavigateBack = { inputMode = "live" },
            isLowestScoreWins = false
        )
        return
    }

    // Winnaar Scherm
    if (showWinnerScreen) {
        val winnerScores = if (isTeamMode) {
            (0 until numTeams).map { t ->
                PlayerScore(
                    playerName = getTeamName(t),
                    score = getTeamPawnsHome(t),
                    isWinner = t == (winningTeamIdx ?: 0)
                )
            }
        } else {
            activeNames.mapIndexed { idx, name ->
                PlayerScore(
                    playerName = name,
                    score = pawnsHome.getOrElse(idx) { 0 },
                    isWinner = name == winningName
                )
            }
        }

        WinnaarScreen(
            gameName = "Keezen",
            winnerName = winningName,
            scores = winnerScores,
            onFinish = {
                showWinnerScreen = false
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
                        GameLogoImage(gameType = GameType.KEEZEN, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text(
                            text = "Keezen",
                            style = MaterialTheme.typography.titleLarge.copy(fontWeight = FontWeight.Bold)
                        )
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    if (isGameStarted) {
                        IconButton(onClick = { showRulesDialog = true }) {
                            Icon(Icons.Default.HelpOutline, contentDescription = "Regels")
                        }
                        IconButton(onClick = { showManualEditDialog = true }) {
                            Icon(Icons.Default.Edit, contentDescription = "Pionnen aanpassen")
                        }
                        IconButton(onClick = { showResetDialog = true }) {
                            Icon(Icons.Default.Refresh, contentDescription = "Reset")
                        }
                    }
                }
            )
        }
    ) { padding ->
        if (!isGameStarted) {
            // ==================== SETUP FASE ====================
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp),
                contentPadding = PaddingValues(vertical = 12.dp)
            ) {
                item {
                    GameSetupHeader(
                        gameType = GameType.KEEZEN,
                        subtitle = "Hollands bordspel met speelkaarten • Help je maat!",
                        themeColor = RoyalPurple
                    )
                }

                // Speelwijze Kiezer (Live vs Snelle Eindscore)
                item {
                    val setupModeOptions = listOf(
                        GameModeItem("live", "Ronde voor ronde", Icons.Default.PlayCircle, "Houd rondes, kaarten en pionnen live bij"),
                        GameModeItem("snel", "Snelle eindscore", Icons.Default.Bolt, "Direct de eindstand invoeren")
                    )
                    GameModeSegmentedPicker(
                        options = setupModeOptions,
                        selectedId = inputMode,
                        onSelect = { inputMode = it },
                        themeColor = RoyalPurple
                    )
                }

                // Spelopzet (Teams vs Individueel)
                if (playerCount % 2 == 0 && playerCount >= 4) {
                    item {
                        Column {
                            Text("Spelopzet", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                            Spacer(modifier = Modifier.height(6.dp))
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                FilterChip(
                                    selected = isTeamMode,
                                    onClick = { isTeamMode = true },
                                    label = { Text("🤝 Teams (2 vs 2)") },
                                    modifier = Modifier.weight(1f)
                                )
                                FilterChip(
                                    selected = !isTeamMode,
                                    onClick = { isTeamMode = false },
                                    label = { Text("👤 Individueel") },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }

                // Aantal Spelers
                item {
                    Column {
                        Text("Aantal Spelers", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.height(8.dp))
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            (2..8).forEach { num ->
                                val isSelected = playerCount == num
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .clip(RoundedCornerShape(10.dp))
                                        .background(if (isSelected) RoyalPurple else MaterialTheme.colorScheme.surfaceVariant)
                                        .clickable {
                                            playerCount = num
                                            if (num % 2 != 0) isTeamMode = false
                                            while (selectedPlayerNames.size < num) {
                                                selectedPlayerNames.add("")
                                            }
                                            pawnsHome = List(num) { 0 }
                                            pawnsKnockedOut = List(num) { 0 }
                                        }
                                        .padding(vertical = 10.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = "$num",
                                        fontWeight = FontWeight.Bold,
                                        color = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                            }
                        }
                    }
                }

                // Pionnen per speler
                item {
                    Column {
                        Text("Pionnen per Speler", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.height(6.dp))
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            FilterChip(
                                selected = pawnsPerPlayer == 4,
                                onClick = { pawnsPerPlayer = 4 },
                                label = { Text("4 pionnen (Standaard)") },
                                modifier = Modifier.weight(1f)
                            )
                            FilterChip(
                                selected = pawnsPerPlayer == 3,
                                onClick = { pawnsPerPlayer = 3 },
                                label = { Text("3 pionnen (Snel spel)") },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                }

                // Opgeslagen Spelers Quick Chips
                item {
                    SavedPlayersQuickChips(
                        selectedPlayers = selectedPlayerNames.take(playerCount),
                        onTogglePlayer = { name ->
                            val current = selectedPlayerNames.toMutableList()
                            val existingIndex = current.indexOfFirst { it.equals(name, ignoreCase = true) }
                            if (existingIndex >= 0) {
                                current[existingIndex] = ""
                            } else {
                                val emptyIndex = current.indexOfFirst { it.isBlank() }
                                if (emptyIndex in 0 until playerCount) {
                                    current[emptyIndex] = name
                                }
                            }
                            selectedPlayerNames = current
                        }
                    )
                }

                // Spelersnamen invoer
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Spelers (met de klok mee)", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        TextButton(onClick = { showStartPlayerDialog = true }) {
                            Icon(Icons.Default.Casino, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(4.dp))
                            Text("Wie begint?", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                        }
                    }
                }

                itemsIndexed((0 until playerCount).toList()) { index, _ ->
                    val teamIdx = getTeamIndex(index)
                    val teamColor = getTeamColor(teamIdx)
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        if (isTeamMode && playerCount % 2 == 0) {
                            Box(
                                modifier = Modifier
                                    .size(32.dp)
                                    .clip(CircleShape)
                                    .background(teamColor),
                                contentAlignment = Alignment.Center
                            ) {
                                Text("T${teamIdx + 1}", color = Color.White, fontSize = 11.sp, fontWeight = FontWeight.Bold)
                            }
                            Spacer(modifier = Modifier.width(8.dp))
                        }
                        OutlinedTextField(
                            value = selectedPlayerNames.getOrElse(index) { "" },
                            onValueChange = { newVal ->
                                val list = selectedPlayerNames.toMutableList()
                                while (list.size <= index) list.add("")
                                list[index] = newVal
                                selectedPlayerNames = list
                            },
                            placeholder = { Text("Speler ${index + 1}") },
                            singleLine = true,
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                // Team Indeling preview (bij teams)
                if (isTeamMode && playerCount % 2 == 0) {
                    item {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(12.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                Text("Teamindeling (tegenover elkaar):", fontWeight = FontWeight.Bold)
                                (0 until numTeams).forEach { tIdx ->
                                    val members = getPlayerIndicesForTeam(tIdx).map { activeNames[it] }
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(
                                            modifier = Modifier
                                                .size(12.dp)
                                                .clip(CircleShape)
                                                .background(getTeamColor(tIdx))
                                        )
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text("Team ${tIdx + 1}: ", fontWeight = FontWeight.Bold, color = getTeamColor(tIdx))
                                        Text(members.joinToString(" & "))
                                    }
                                }
                            }
                        }
                    }
                }

                // Start Spel Knop
                item {
                    Button(
                        onClick = {
                            pawnsHome = List(playerCount) { 0 }
                            pawnsKnockedOut = List(playerCount) { 0 }
                            currentCycle = 1
                            currentDealInCycle = 1
                            dealerIndex = 0
                            showTradeBanner = true
                            isGameStarted = true
                            saveDraft()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Start Spel", fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        } else {
            // ==================== LIVE SPELVERLOOP ====================
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
                contentPadding = PaddingValues(vertical = 10.dp)
            ) {
                // Deelronde Header Card
                item {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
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
                                    Text(
                                        "DEELRONDE $currentDealInCycle / 3 • CYCLUS $currentCycle",
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = RoyalPurple
                                    )
                                    Text(
                                        "$cardsThisRound kaarten per speler",
                                        style = MaterialTheme.typography.titleLarge,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                                Box(
                                    modifier = Modifier
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(RoyalPurple.copy(alpha = 0.15f))
                                        .padding(horizontal = 10.dp, vertical = 6.dp)
                                ) {
                                    Text(
                                        text = "Deler: ${activeNames.getOrElse(dealerIndex) { "Speler 1" }}",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = RoyalPurple
                                    )
                                }
                            }

                            // Cycle indicators (5, 4, 4)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                (1..3).forEach { round ->
                                    val isPassedOrCurrent = round <= currentDealInCycle
                                    Column(
                                        modifier = Modifier.weight(1f),
                                        horizontalAlignment = Alignment.CenterHorizontally
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .height(6.dp)
                                                .clip(RoundedCornerShape(3.dp))
                                                .background(if (isPassedOrCurrent) RoyalPurple else Color.Gray.copy(alpha = 0.3f))
                                        )
                                        Spacer(modifier = Modifier.height(2.dp))
                                        Text(
                                            if (round == 1) "5 krt" else "4 krt",
                                            fontSize = 10.sp,
                                            fontWeight = if (round == currentDealInCycle) FontWeight.Bold else FontWeight.Normal,
                                            color = if (round == currentDealInCycle) RoyalPurple else Color.Gray
                                        )
                                    }
                                }
                            }

                            // Volgende Deelronde knop
                            Button(
                                onClick = {
                                    soundManager.playBalzakSuccess()
                                    if (currentDealInCycle < 3) {
                                        currentDealInCycle++
                                    } else {
                                        currentDealInCycle = 1
                                        currentCycle++
                                    }
                                    dealerIndex = (dealerIndex + 1) % playerCount
                                    showTradeBanner = true
                                    saveDraft()
                                },
                                modifier = Modifier.fillMaxWidth(),
                                shape = RoundedCornerShape(10.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple.copy(alpha = 0.15f), contentColor = RoyalPurple)
                            ) {
                                Icon(Icons.Default.Forward, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(6.dp))
                                Text(
                                    if (currentDealInCycle < 3) "Volgende Deelronde (4 kaarten)"
                                    else "Nieuwe Cyclus Schudden (5 kaarten)",
                                    fontWeight = FontWeight.Bold
                                )
                            }
                        }
                    }
                }

                // Kaarten Ruil Alert (bij teams)
                if (isTeamMode && showTradeBanner) {
                    item {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(12.dp),
                            colors = CardDefaults.cardColors(containerColor = RoyalPurple.copy(alpha = 0.12f)),
                            border = androidx.compose.foundation.BorderStroke(1.dp, RoyalPurple.copy(alpha = 0.35f))
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                                    Text("🃏", fontSize = 22.sp)
                                    Spacer(modifier = Modifier.width(10.dp))
                                    Column {
                                        Text("Kaarten Ruilen!", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                        Text("Ruil 1 kaart gelijktijdig blind met je partner.", fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f))
                                    }
                                }
                                FilledTonalButton(
                                    onClick = { showTradeBanner = false },
                                    contentPadding = PaddingValues(horizontal = 10.dp, vertical = 4.dp),
                                    modifier = Modifier.height(32.dp)
                                ) {
                                    Text("Geruild", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }

                // Segmented Tabs: Bord vs Kaartengids
                item {
                    TabRow(
                        selectedTabIndex = selectedTab,
                        containerColor = MaterialTheme.colorScheme.surfaceVariant,
                        modifier = Modifier.clip(RoundedCornerShape(10.dp))
                    ) {
                        Tab(
                            selected = selectedTab == 0,
                            onClick = { selectedTab = 0 },
                            text = { Text("Bord & Pionnen", fontWeight = FontWeight.Bold) }
                        )
                        Tab(
                            selected = selectedTab == 1,
                            onClick = { selectedTab = 1 },
                            text = { Text("Kaartengids", fontWeight = FontWeight.Bold) }
                        )
                    }
                }

                if (selectedTab == 0) {
                    // Team voortgang
                    if (isTeamMode) {
                        item {
                            Text("Teamstand", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                        }
                        item {
                            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                (0 until numTeams).forEach { tIdx ->
                                    val score = getTeamPawnsHome(tIdx)
                                    val target = getTeamTargetPawns(tIdx)
                                    val color = getTeamColor(tIdx)
                                    Card(
                                        modifier = Modifier.fillMaxWidth(),
                                        shape = RoundedCornerShape(12.dp),
                                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                                    ) {
                                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                            Row(
                                                modifier = Modifier.fillMaxWidth(),
                                                horizontalArrangement = Arrangement.SpaceBetween,
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                Row(verticalAlignment = Alignment.CenterVertically) {
                                                    Box(
                                                        modifier = Modifier
                                                            .size(10.dp)
                                                            .clip(CircleShape)
                                                            .background(color)
                                                    )
                                                    Spacer(modifier = Modifier.width(8.dp))
                                                    Text(getTeamName(tIdx), fontWeight = FontWeight.Bold)
                                                }
                                                Text(
                                                    "$score / $target",
                                                    fontWeight = FontWeight.Bold,
                                                    color = color,
                                                    fontSize = 16.sp
                                                )
                                            }
                                            LinearProgressIndicator(
                                                progress = { (score.toFloat() / maxOf(1, target)).coerceIn(0f, 1f) },
                                                modifier = Modifier
                                                    .fillMaxWidth()
                                                    .height(8.dp)
                                                    .clip(RoundedCornerShape(4.dp)),
                                                color = color,
                                                trackColor = Color.Gray.copy(alpha = 0.2f)
                                            )
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Spelers lijst
                    item {
                        Text("Spelers & Pionnen", style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                    }

                    itemsIndexed((0 until playerCount).toList()) { index, _ ->
                        val teamIdx = getTeamIndex(index)
                        val color = if (isTeamMode) getTeamColor(teamIdx) else RoyalPurple
                        val homeCount = pawnsHome.getOrElse(index) { 0 }
                        val knockCount = pawnsKnockedOut.getOrElse(index) { 0 }
                        val isComplete = homeCount >= pawnsPerPlayer

                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
                            border = if (isComplete) androidx.compose.foundation.BorderStroke(1.5.dp, SuccessGreen) else null
                        ) {
                            Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(
                                            modifier = Modifier
                                                .size(36.dp)
                                                .clip(CircleShape)
                                                .background(color.copy(alpha = 0.15f)),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text(
                                                if (isTeamMode) "T${teamIdx + 1}" else "${index + 1}",
                                                fontWeight = FontWeight.Bold,
                                                color = color,
                                                fontSize = 12.sp
                                            )
                                        }
                                        Spacer(modifier = Modifier.width(10.dp))
                                        Column {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Text(activeNames[index], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                                if (index == dealerIndex) {
                                                    Spacer(modifier = Modifier.width(6.dp))
                                                    Box(
                                                        modifier = Modifier
                                                            .clip(RoundedCornerShape(4.dp))
                                                            .background(RoyalPurple)
                                                            .padding(horizontal = 6.dp, vertical = 2.dp)
                                                    ) {
                                                        Text("DELER", color = Color.White, fontSize = 9.sp, fontWeight = FontWeight.Bold)
                                                    }
                                                }
                                            }
                                            if (isComplete) {
                                                Text("🎉 Alle pionnen binnen! Helpt maat.", fontSize = 11.sp, color = SuccessGreen, fontWeight = FontWeight.SemiBold)
                                            } else {
                                                Text("$homeCount van $pawnsPerPlayer pionnen veilig in honk", fontSize = 11.sp, color = Color.Gray)
                                            }
                                        }
                                    }
                                    Text(
                                        "$homeCount/$pawnsPerPlayer",
                                        fontSize = 20.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = if (isComplete) SuccessGreen else color
                                    )
                                }

                                // Interactive Pawn Circles
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        (1..pawnsPerPlayer).forEach { pawnNum ->
                                            val isHome = pawnNum <= homeCount
                                            Box(
                                                modifier = Modifier
                                                    .size(34.dp)
                                                    .clip(CircleShape)
                                                    .background(if (isHome) color else Color.Transparent)
                                                    .border(2.dp, color, CircleShape)
                                                    .clickable {
                                                        val list = pawnsHome.toMutableList()
                                                        list[index] = if (list[index] == pawnNum) pawnNum - 1 else pawnNum
                                                        pawnsHome = list
                                                        soundManager.playBalzakSuccess()
                                                        checkAutoWinner()
                                                        saveDraft()
                                                    },
                                                contentAlignment = Alignment.Center
                                            ) {
                                                if (isHome) {
                                                    Icon(Icons.Default.Check, contentDescription = null, tint = Color.White, modifier = Modifier.size(18.dp))
                                                } else {
                                                    Text("$pawnNum", fontSize = 12.sp, color = Color.Gray)
                                                }
                                            }
                                        }
                                    }

                                    // Quick + / - buttons
                                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        IconButton(
                                            onClick = {
                                                if (homeCount > 0) {
                                                    val list = pawnsHome.toMutableList()
                                                    list[index] = homeCount - 1
                                                    pawnsHome = list
                                                    saveDraft()
                                                }
                                            },
                                            enabled = homeCount > 0,
                                            modifier = Modifier.size(32.dp)
                                        ) {
                                            Icon(Icons.Default.Remove, contentDescription = null)
                                        }
                                        Button(
                                            onClick = {
                                                if (homeCount < pawnsPerPlayer) {
                                                    val list = pawnsHome.toMutableList()
                                                    list[index] = homeCount + 1
                                                    pawnsHome = list
                                                    soundManager.playBalzakSuccess()
                                                    checkAutoWinner()
                                                    saveDraft()
                                                }
                                            },
                                            enabled = homeCount < pawnsPerPlayer,
                                            colors = ButtonDefaults.buttonColors(containerColor = color),
                                            contentPadding = PaddingValues(horizontal = 8.dp, vertical = 4.dp),
                                            modifier = Modifier.height(32.dp)
                                        ) {
                                            Text("+ Binnen", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }

                                HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                                // Sla-teller
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text("💥", fontSize = 14.sp)
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text("Pionnen geslagen: ", fontSize = 12.sp, color = Color.Gray)
                                        Text("$knockCount", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                    }
                                    FilledTonalButton(
                                        onClick = {
                                            val list = pawnsKnockedOut.toMutableList()
                                            list[index] = knockCount + 1
                                            pawnsKnockedOut = list
                                            soundManager.playTick()
                                            saveDraft()
                                        },
                                        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 2.dp),
                                        modifier = Modifier.height(28.dp)
                                    ) {
                                        Text("+1 Geslagen", fontSize = 10.sp, fontWeight = FontWeight.Bold, color = AccentOrange)
                                    }
                                }
                            }
                        }
                    }
                } else {
                    // Kaartengids Tab
                    item {
                        KeezenCardGuideContent()
                    }
                }

                // Spel Afronden Knop
                item {
                    Button(
                        onClick = { finishGame() },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(50.dp),
                        shape = RoundedCornerShape(12.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                    ) {
                        Icon(Icons.Default.Flag, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Spel Afronden", fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                }
            }
        }
    }

    // Startspeler Dialog
    if (showStartPlayerDialog) {
        StartspelerKiezerDialog(
            players = activeNames,
            onDismiss = { showStartPlayerDialog = false },
            onStartspelerChosen = { chosen ->
                val idx = activeNames.indexOf(chosen)
                if (idx >= 0) dealerIndex = idx
                showStartPlayerDialog = false
            }
        )
    }

    // Regels Dialog
    if (showRulesDialog) {
        KeezenRulesDialog(onDismiss = { showRulesDialog = false })
    }

    // Reset Alert
    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel opnieuw beginnen?") },
            text = { Text("Alle pionnen, deelrondes en geslagen tellers worden gewist.") },
            confirmButton = {
                TextButton(onClick = {
                    resetGame()
                    showResetDialog = false
                }) {
                    Text("Reset Spel", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showResetDialog = false }) {
                    Text("Annuleer")
                }
            }
        )
    }

    // Punten Handmatig Aanpassen Dialog
    if (showManualEditDialog) {
        PuntenWijzigenDialog(
            playerNames = activeNames,
            currentScores = pawnsHome,
            title = "Pionnen Binnen Aanpassen",
            subtitle = "Pas handmatig het aantal pionnen per speler aan.",
            isLowestScoreWins = false,
            onDismiss = { showManualEditDialog = false },
            onSave = { updatedScores ->
                pawnsHome = updatedScores.map { maxOf(0, minOf(pawnsPerPlayer, it)) }
                checkAutoWinner()
                saveDraft()
                showManualEditDialog = false
            }
        )
    }
}

@Composable
fun KeezenCardGuideContent() {
    val cards = listOf(
        KeezenCardHelp("A", "Aas", "Pion opstarten (op startveld) OF 1 stap vooruit", Color(0xFFFBC02D), isSpecial = true),
        KeezenCardHelp("K", "Heer (Koning)", "Pion opstarten (blokkeert veld voor anderen)", AccentOrange, isSpecial = true),
        KeezenCardHelp("Q", "Vrouw", "12 stappen vooruit", RoyalPurple),
        KeezenCardHelp("J", "Boer", "VERPLICHT 2 pionnen van plek omruilen!", Color(0xFFE53935), isSpecial = true),
        KeezenCardHelp("10", "Tien", "10 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("9", "Negen", "9 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("8", "Acht", "8 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("7", "Zeven", "7 stappen VERDELEN over 2 pionnen", SuccessGreen, isSpecial = true),
        KeezenCardHelp("6", "Zes", "6 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("5", "Vijf", "5 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("4", "Vier", "4 stappen ACHTERUIT! (afsteken naar honk)", RoyalPurple, isSpecial = true),
        KeezenCardHelp("3", "Drie", "3 stappen vooruit", PrimaryBlue),
        KeezenCardHelp("2", "Twee", "2 stappen vooruit", PrimaryBlue)
    )

    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        cards.forEach { item ->
            Card(
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(10.dp),
                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier
                            .size(36.dp)
                            .clip(RoundedCornerShape(6.dp))
                            .background(item.color.copy(alpha = 0.15f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(item.card, fontWeight = FontWeight.Bold, color = item.color, fontSize = 16.sp)
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(item.title, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                        Text(
                            item.description,
                            fontSize = 12.sp,
                            color = if (item.isSpecial) item.color else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f),
                            fontWeight = if (item.isSpecial) FontWeight.Medium else FontWeight.Normal
                        )
                    }
                }
            }
        }
    }
}

@Composable
fun KeezenRulesDialog(onDismiss: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("Keezen Spelregels & Kaarten", fontWeight = FontWeight.Bold) },
        text = {
            LazyColumn(
                modifier = Modifier.fillMaxWidth(),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                item {
                    Text("🃏 Deelrondes:", fontWeight = FontWeight.Bold, color = RoyalPurple)
                    Text("Elke cyclus bestaat uit 3 deelrondes: 5 kaarten, 4 kaarten en 4 kaarten. Daarna worden alle kaarten opnieuw geschud.", fontSize = 13.sp)
                }
                item {
                    Text("🤝 Kaarten Ruilen in Teams:", fontWeight = FontWeight.Bold, color = RoyalPurple)
                    Text("Aan het begin van elke deelronde ruil je gelijktijdig 1 kaart blind met je teamgenoot. Geen overleg toegestaan!", fontSize = 13.sp)
                }
                item {
                    Text("🏁 Al je pionnen binnen?", fontWeight = FontWeight.Bold, color = SuccessGreen)
                    Text("Zodra jouw 4 pionnen veilig in het honk staan, speel je jouw kaarten door voor de pionnen van je partner!", fontSize = 13.sp)
                }
                item {
                    Text("🔄 De Boer & De Vier:", fontWeight = FontWeight.Bold, color = AccentOrange)
                    Text("De Boer verplicht het ruilen van 2 pionnen op het bord. Met de 4 loop je 4 stappen achteruit (ideaal om direct af te steken naar je honk!).", fontSize = 13.sp)
                }
            }
        },
        confirmButton = {
            TextButton(onClick = onDismiss) {
                Text("Sluiten")
            }
        }
    )
}
