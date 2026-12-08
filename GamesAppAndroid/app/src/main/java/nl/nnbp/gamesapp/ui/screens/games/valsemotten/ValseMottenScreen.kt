package nl.nnbp.gamesapp.ui.screens.games.valsemotten

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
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
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

data class ValseMottenRondeRecord(
    val ronde: Int,
    val strafpuntenPerSpeler: List<Int>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ValseMottenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Valse Motten", ignoreCase = true)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var isLimitMode by remember {
        mutableStateOf(
            if (isResumeActive && session != null) {
                session.stateData["eindModus"] != "Aantal rondes"
            } else true
        )
    }
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size
            else 4
        )
    }
    var lossLimit by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["verliesLimiet"]?.toIntOrNull() ?: 50
            else 50
        )
    }
    var targetRounds by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["doelRondes"]?.toIntOrNull() ?: 4
            else 4
        )
    }
    val playerNames = remember {
        val list = mutableStateListOf<String>()
        if (isResumeActive && session != null) {
            list.addAll(session.playerNames)
        } else {
            repeat(6) { list.add("") }
        }
        list
    }

    // Active Game state
    var currentRound by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1
            else 1
        )
    }
    var guardIndex by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["bewakerIndex"]?.toIntOrNull() ?: 0
            else 0
        )
    }
    val roundPenalties = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["strafpuntenDezeRonde"]?.split(",")?.mapNotNull { it.toIntOrNull() }
            if (saved != null && saved.size == session.playerNames.size) {
                list.addAll(saved)
            } else {
                repeat(session.playerNames.size) { list.add(0) }
            }
        } else {
            repeat(6) { list.add(0) }
        }
        list
    }
    val totalScores = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["totaleScores"]?.split(",")?.mapNotNull { it.toIntOrNull() }
            if (saved != null && saved.size == session.playerNames.size) {
                list.addAll(saved)
            } else {
                repeat(session.playerNames.size) { list.add(0) }
            }
        } else {
            repeat(6) { list.add(0) }
        }
        list
    }
    val roundHistory = remember { mutableStateListOf<ValseMottenRondeRecord>() }

    // Dialogs
    var showStartspelerDialog by remember { mutableStateOf(false) }
    var showWieHeeftGelijkDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }
    var showPuntenWijzigenDialog by remember { mutableStateOf(false) }
    var winnerPlayerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    val redButtonColor = Color(0xFFE53935)
    val pinkMothColor = Color(0xFFD81B60)

    fun activeNames(): List<String> {
        return (0 until playerCount).map { idx ->
            val raw = playerNames.getOrNull(idx)?.trim() ?: ""
            if (raw.isEmpty()) "Speler ${idx + 1}" else raw
        }
    }

    fun someoneHitsLimit(): Boolean {
        if (!isLimitMode) return false
        return (0 until playerCount).any { idx ->
            val proj = (totalScores.getOrNull(idx) ?: 0) + (roundPenalties.getOrNull(idx) ?: 0)
            proj >= lossLimit
        }
    }

    fun saveActiveSession() {
        val names = activeNames()
        val data = mapOf(
            "eindModus" to if (isLimitMode) "Verlieslimiet" else "Aantal rondes",
            "verliesLimiet" to "$lossLimit",
            "doelRondes" to "$targetRounds",
            "huidigeRonde" to "$currentRound",
            "bewakerIndex" to "$guardIndex",
            "totaleScores" to totalScores.take(playerCount).joinToString(","),
            "strafpuntenDezeRonde" to roundPenalties.take(playerCount).joinToString(",")
        )
        val summaryText = if (isLimitMode) {
            "Ronde $currentRound • Limiet: $lossLimit pt"
        } else {
            "Ronde $currentRound/$targetRounds"
        }
        activeGameManager.saveActiveGame(
            gameName = "Valse Motten",
            playerNames = names,
            currentRound = currentRound,
            summary = summaryText,
            state = data
        )
    }

    fun finalizeAfterScoreUpdate() {
        val names = activeNames()
        val minScore = (0 until playerCount).minOfOrNull { totalScores.getOrNull(it) ?: 0 } ?: 0
        val winnerIndex = (0 until playerCount).firstOrNull { (totalScores.getOrNull(it) ?: 0) == minScore } ?: 0
        val winnerName = names.getOrNull(winnerIndex) ?: "Speler 1"

        val detailedScores = names.mapIndexed { idx, name ->
            val score = totalScores.getOrNull(idx) ?: 0
            PlayerScore(
                playerName = name,
                score = score,
                isWinner = (name == winnerName)
            )
        }.sortedBy { it.score }

        scoreManager.saveGame(
            gameName = "Valse Motten",
            winner = winnerName,
            playerScores = detailedScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = detailedScores
    }

    fun completeRound() {
        for (i in 0 until playerCount) {
            val pts = roundPenalties.getOrNull(i) ?: 0
            if (i < totalScores.size) {
                totalScores[i] += pts
            }
        }
        roundHistory.add(
            ValseMottenRondeRecord(
                ronde = currentRound,
                strafpuntenPerSpeler = roundPenalties.take(playerCount).toList()
            )
        )

        if (isLimitMode && (0 until playerCount).any { (totalScores.getOrNull(it) ?: 0) >= lossLimit }) {
            for (i in 0 until playerCount) {
                if (i < roundPenalties.size) roundPenalties[i] = 0
            }
            finalizeAfterScoreUpdate()
            return
        }

        currentRound += 1
        guardIndex = (guardIndex + 1) % maxOf(1, playerCount)
        for (i in 0 until playerCount) {
            if (i < roundPenalties.size) roundPenalties[i] = 0
        }
        soundManager.playTick()
        saveActiveSession()
    }

    fun finishGame() {
        val hasInput = (0 until playerCount).any { (roundPenalties.getOrNull(it) ?: 0) > 0 }
        if (hasInput || roundHistory.size < currentRound) {
            for (i in 0 until playerCount) {
                val pts = roundPenalties.getOrNull(i) ?: 0
                if (i < totalScores.size) {
                    totalScores[i] += pts
                }
            }
            roundHistory.add(
                ValseMottenRondeRecord(
                    ronde = currentRound,
                    strafpuntenPerSpeler = roundPenalties.take(playerCount).toList()
                )
            )
            for (i in 0 until playerCount) {
                if (i < roundPenalties.size) roundPenalties[i] = 0
            }
        }
        finalizeAfterScoreUpdate()
    }

    fun resetGame() {
        currentRound = 1
        guardIndex = 0
        for (i in 0 until totalScores.size) totalScores[i] = 0
        for (i in 0 until roundPenalties.size) roundPenalties[i] = 0
        roundHistory.clear()
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "Valse Motten",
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
                        GameLogoImage(gameType = GameType.VALSE_MOTTEN, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("Valse Motten", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showWieHeeftGelijkDialog = true }) {
                        Icon(Icons.AutoMirrored.Filled.HelpOutline, contentDescription = "Regels & FAQ")
                    }
                    if (isGameStarted) {
                        IconButton(onClick = { showPuntenWijzigenDialog = true }) {
                            Icon(Icons.Default.Edit, contentDescription = "Tussenstand Aanpassen")
                        }
                        IconButton(onClick = { showResetDialog = true }) {
                            Icon(Icons.Default.Refresh, contentDescription = "Reset Spel")
                        }
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = MaterialTheme.colorScheme.surface
                )
            )
        }
    ) { padding ->
        if (!isGameStarted) {
            // SETUP SCHERM
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "999 Games • Valsspelen mag! Minste strafpunten wint 🦋",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Aantal Spelers (3 t/m 6)
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Aantal Spelers", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("Officieel: 3–5", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        (3..6).forEach { count ->
                            val isSelected = playerCount == count
                            OutlinedButton(
                                onClick = {
                                    playerCount = count
                                    targetRounds = count
                                },
                                modifier = Modifier.weight(1f),
                                colors = ButtonDefaults.outlinedButtonColors(
                                    containerColor = if (isSelected) RoyalPurple else Color.Transparent,
                                    contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                ),
                                border = BorderStroke(
                                    1.dp,
                                    if (isSelected) RoyalPurple else MaterialTheme.colorScheme.outline
                                )
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Eindvoorwaarde: Verlieslimiet of Aantal Rondes
                item {
                    Text("Wanneer eindigt het spel?", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = isLimitMode,
                            onClick = { isLimitMode = true },
                            label = { Text("Verlieslimiet") },
                            modifier = Modifier.weight(1f)
                        )
                        FilterChip(
                            selected = !isLimitMode,
                            onClick = { isLimitMode = false },
                            label = { Text("Aantal rondes") },
                            modifier = Modifier.weight(1f)
                        )
                    }

                    Spacer(modifier = Modifier.height(10.dp))

                    if (isLimitMode) {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(12.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f))
                        ) {
                            Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("Verloren bij totaalscore:", fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                                    Text("$lossLimit pt", fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = RoyalPurple)
                                }

                                // Presets rij 1 en 2
                                listOf(listOf(30, 40, 50), listOf(60, 75, 100)).forEach { rowVals ->
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        rowVals.forEach { v ->
                                            val sel = lossLimit == v
                                            OutlinedButton(
                                                onClick = { lossLimit = v },
                                                modifier = Modifier.weight(1f),
                                                contentPadding = PaddingValues(vertical = 6.dp),
                                                colors = ButtonDefaults.outlinedButtonColors(
                                                    containerColor = if (sel) RoyalPurple else Color.Transparent,
                                                    contentColor = if (sel) Color.White else MaterialTheme.colorScheme.onSurface
                                                )
                                            ) {
                                                Text("$v pt", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                            }
                                        }
                                    }
                                }

                                // Fijn afstellen (-5, -1, +1, +5)
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Button(
                                        onClick = { lossLimit = maxOf(10, lossLimit - 5) },
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        contentPadding = PaddingValues(0.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = redButtonColor.copy(alpha = 0.85f))
                                    ) { Text("-5", fontWeight = FontWeight.Bold) }

                                    Button(
                                        onClick = { lossLimit = maxOf(10, lossLimit - 1) },
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        contentPadding = PaddingValues(0.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = redButtonColor)
                                    ) { Text("-1", fontWeight = FontWeight.Bold) }

                                    Button(
                                        onClick = { lossLimit = minOf(500, lossLimit + 1) },
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        contentPadding = PaddingValues(0.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                                    ) { Text("+1", fontWeight = FontWeight.Bold) }

                                    Button(
                                        onClick = { lossLimit = minOf(500, lossLimit + 5) },
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        contentPadding = PaddingValues(0.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple.copy(alpha = 0.85f))
                                    ) { Text("+5", fontWeight = FontWeight.Bold) }
                                }

                                Text(
                                    "Zodra een speler $lossLimit of meer strafpunten bereikt, verliest die speler en eindigt het spel. Minste strafpunten wint!",
                                    fontSize = 12.sp,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    } else {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(12.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f))
                        ) {
                            Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("Aantal rondes:", fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                                    Text(
                                        "$targetRounds ${if (targetRounds == 1) "ronde" else "rondes"}",
                                        fontWeight = FontWeight.ExtraBold,
                                        fontSize = 18.sp,
                                        color = RoyalPurple
                                    )
                                }

                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(3, 4, 5, 6, 8).forEach { r ->
                                        val sel = targetRounds == r
                                        OutlinedButton(
                                            onClick = { targetRounds = r },
                                            modifier = Modifier.weight(1f),
                                            contentPadding = PaddingValues(vertical = 6.dp),
                                            colors = ButtonDefaults.outlinedButtonColors(
                                                containerColor = if (sel) RoyalPurple else Color.Transparent,
                                                contentColor = if (sel) Color.White else MaterialTheme.colorScheme.onSurface
                                            )
                                        ) {
                                            Text("$r", fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }

                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Button(
                                        onClick = { targetRounds = maxOf(1, targetRounds - 1) },
                                        enabled = targetRounds > 1,
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = redButtonColor)
                                    ) { Text("-1 ronde", fontWeight = FontWeight.Bold) }

                                    Button(
                                        onClick = { targetRounds = minOf(20, targetRounds + 1) },
                                        enabled = targetRounds < 20,
                                        modifier = Modifier.weight(1f).height(38.dp),
                                        shape = RoundedCornerShape(8.dp),
                                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                                    ) { Text("+1 ronde", fontWeight = FontWeight.Bold) }
                                }

                                Text(
                                    "Na $targetRounds ${if (targetRounds == 1) "ronde" else "rondes"} verliest de speler met de meeste minpunten. Minste strafpunten wint!",
                                    fontSize = 12.sp,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant
                                )
                            }
                        }
                    }
                }

                // Kaartwaarden Spiekbriefje
                item {
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = RoyalPurple.copy(alpha = 0.1f))
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Text("Strafpunten per achtergebleven kaart", fontWeight = FontWeight.Bold, fontSize = 12.sp, color = RoyalPurple)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text("🔢 Cijfer = +1 pt", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                                Text("🕷️ Actie = +5 pt", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                                Text("🦋 Mot = +10 pt", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }
                }

                // Quick chips voor opgeslagen spelers
                item {
                    SavedPlayersQuickChips(
                        selectedPlayers = playerNames.take(playerCount),
                        onTogglePlayer = { name ->
                            val emptyIdx = playerNames.take(playerCount).indexOfFirst { it.isBlank() }
                            if (emptyIdx != -1) {
                                playerNames[emptyIdx] = name
                            }
                        }
                    )
                }

                // Spelersnamen invoervelden
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Spelers", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        TextButton(onClick = { showStartspelerDialog = true }) {
                            Icon(Icons.Default.Casino, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(4.dp))
                            Text("Wie begint?", color = RoyalPurple, fontWeight = FontWeight.Bold)
                        }
                    }

                    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                        for (i in 0 until playerCount) {
                            OutlinedTextField(
                                value = playerNames.getOrNull(i) ?: "",
                                onValueChange = { newVal ->
                                    if (i < playerNames.size) playerNames[i] = newVal
                                },
                                label = { Text("Speler ${i + 1}") },
                                singleLine = true,
                                modifier = Modifier.fillMaxWidth()
                            )
                        }
                    }
                }

                // Start Spel Knop
                item {
                    Spacer(modifier = Modifier.height(8.dp))
                    Button(
                        onClick = {
                            while (totalScores.size < playerCount) totalScores.add(0)
                            while (roundPenalties.size < playerCount) roundPenalties.add(0)
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(Icons.Default.PlayArrow, contentDescription = null)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Start Spel", fontSize = 16.sp, fontWeight = FontWeight.Bold)
                    }
                    Spacer(modifier = Modifier.height(24.dp))
                }
            }
        } else {
            // LIVE GAME SCHERM
            val names = activeNames()
            val hitsLimit = someoneHitsLimit()
            val isLastOrLimit = if (isLimitMode) hitsLimit else currentRound >= targetRounds

            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // Header Card
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f))
                    ) {
                        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(
                                        if (isLimitMode) "Ronde $currentRound" else "Ronde $currentRound van $targetRounds",
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 18.sp
                                    )
                                    Text(
                                        if (isLimitMode) "Verloren bij $lossLimit+ strafpunten" else "Meeste minpunten verliest",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }

                                Surface(
                                    color = if (isLimitMode) redButtonColor else RoyalPurple,
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Text(
                                        if (isLimitMode) "💀 $lossLimit pt" else "🦋 Minste wint",
                                        color = Color.White,
                                        fontWeight = FontWeight.Bold,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                        fontSize = 13.sp
                                    )
                                }
                            }

                            // Bewakingskever selector
                            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                Text(
                                    "🪲 Bewakingskever deze ronde (tik om te wisselen):",
                                    fontSize = 12.sp,
                                    color = MaterialTheme.colorScheme.onSurfaceVariant,
                                    fontWeight = FontWeight.SemiBold
                                )
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .horizontalScroll(rememberScrollState()),
                                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                                ) {
                                    names.forEachIndexed { idx, speler ->
                                        val isGuard = guardIndex == idx
                                        Surface(
                                            modifier = Modifier.clickable {
                                                guardIndex = idx
                                                soundManager.playTick()
                                                saveActiveSession()
                                            },
                                            shape = RoundedCornerShape(8.dp),
                                            color = if (isGuard) RoyalPurple else MaterialTheme.colorScheme.surface
                                        ) {
                                            Text(
                                                text = if (isGuard) "🪲 $speler" else speler,
                                                color = if (isGuard) Color.White else MaterialTheme.colorScheme.onSurface,
                                                fontWeight = if (isGuard) FontWeight.Bold else FontWeight.Normal,
                                                fontSize = 12.sp,
                                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                            )
                                        }
                                    }
                                }
                            }

                            Surface(
                                color = RoyalPurple.copy(alpha = 0.12f),
                                shape = RoundedCornerShape(8.dp),
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text(
                                    "🔢 Cijfer = +1  •  🕷️ Actie = +5  •  🦋 Mot = +10",
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = RoyalPurple,
                                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                )
                            }
                        }
                    }
                }

                // Spelers strafpunten sectie
                item {
                    Text("Strafpunten Deze Ronde", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                }

                itemsIndexed(names) { index, speler ->
                    val rondePts = roundPenalties.getOrNull(index) ?: 0
                    val baseTotal = totalScores.getOrNull(index) ?: 0
                    val projectedTotal = baseTotal + rondePts
                    val isGuard = guardIndex == index
                    val isOverLimit = isLimitMode && projectedTotal >= lossLimit

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(
                            containerColor = if (isOverLimit) MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.35f)
                            else MaterialTheme.colorScheme.surface
                        ),
                        border = BorderStroke(
                            1.dp,
                            if (isOverLimit) MaterialTheme.colorScheme.error.copy(alpha = 0.6f) else RoyalPurple.copy(alpha = 0.25f)
                        )
                    ) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Text(speler, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                        if (isGuard) {
                                            Surface(
                                                color = RoyalPurple.copy(alpha = 0.15f),
                                                shape = RoundedCornerShape(6.dp)
                                            ) {
                                                Text(
                                                    "🪲 Bewaker",
                                                    fontSize = 10.sp,
                                                    fontWeight = FontWeight.Bold,
                                                    color = RoyalPurple,
                                                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                                )
                                            }
                                        }
                                    }

                                    if (isOverLimit) {
                                        Text(
                                            "💀 VERLOREN! Totaal $projectedTotal ≥ $lossLimit pt",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = MaterialTheme.colorScheme.error
                                        )
                                    } else if (rondePts == 0) {
                                        Text(
                                            "🏆 Uit / 0 strafpunten (totaal: $baseTotal pt)",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.SemiBold,
                                            color = SuccessGreen
                                        )
                                    } else {
                                        Text(
                                            "Totaal wordt $projectedTotal pt (was $baseTotal pt)",
                                            fontSize = 12.sp,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                }

                                Column(horizontalAlignment = Alignment.End) {
                                    Text(
                                        if (rondePts == 0) "0" else "+$rondePts",
                                        fontWeight = FontWeight.ExtraBold,
                                        fontSize = 24.sp,
                                        color = if (isOverLimit) MaterialTheme.colorScheme.error else if (rondePts == 0) SuccessGreen else RoyalPurple
                                    )
                                    Text("strafpt", fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                }
                            }

                            if (isLimitMode) {
                                val progress = (projectedTotal.toFloat() / maxOf(1, lossLimit).toFloat()).coerceIn(0f, 1f)
                                LinearProgressIndicator(
                                    progress = { progress },
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(6.dp)
                                        .clip(RoundedCornerShape(3.dp)),
                                    color = if (isOverLimit) redButtonColor else if (progress > 0.75f) AccentOrange else RoyalPurple
                                )
                            }

                            // Rij 1: +1 (Cijfer), +5 (Actie), +10 (Mot)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size) {
                                            roundPenalties[index] = rondePts + 1
                                            if (isLimitMode && projectedTotal < lossLimit && projectedTotal + 1 >= lossLimit) {
                                                soundManager.playBuzzer()
                                            } else {
                                                soundManager.playTick()
                                            }
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(vertical = 6.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                                ) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text("+1", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                        Text("Cijfer", fontSize = 10.sp)
                                    }
                                }

                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size) {
                                            roundPenalties[index] = rondePts + 5
                                            if (isLimitMode && projectedTotal < lossLimit && projectedTotal + 5 >= lossLimit) {
                                                soundManager.playBuzzer()
                                            } else {
                                                soundManager.playTick()
                                            }
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(vertical = 6.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                                ) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text("+5", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                        Text("🕷️ Actie", fontSize = 10.sp)
                                    }
                                }

                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size) {
                                            roundPenalties[index] = rondePts + 10
                                            if (isLimitMode && projectedTotal < lossLimit && projectedTotal + 10 >= lossLimit) {
                                                soundManager.playBuzzer()
                                            } else {
                                                soundManager.playTick()
                                            }
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(vertical = 6.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = pinkMothColor)
                                ) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text("+10", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                        Text("🦋 Mot", fontSize = 10.sp)
                                    }
                                }
                            }

                            // Rij 2: Rode -5, -1 en groene 0 (Uit)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size && rondePts > 0) {
                                            roundPenalties[index] = maxOf(0, rondePts - 5)
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = rondePts > 0,
                                    modifier = Modifier.weight(1f).height(38.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(0.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = redButtonColor.copy(alpha = 0.85f),
                                        contentColor = Color.White,
                                        disabledContainerColor = redButtonColor.copy(alpha = 0.30f),
                                        disabledContentColor = Color.White.copy(alpha = 0.7f)
                                    )
                                ) {
                                    Text("-5", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                }

                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size && rondePts > 0) {
                                            roundPenalties[index] = rondePts - 1
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = rondePts > 0,
                                    modifier = Modifier.weight(1f).height(38.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(0.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = redButtonColor,
                                        contentColor = Color.White,
                                        disabledContainerColor = redButtonColor.copy(alpha = 0.30f),
                                        disabledContentColor = Color.White.copy(alpha = 0.7f)
                                    )
                                ) {
                                    Text("-1", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                }

                                Button(
                                    onClick = {
                                        if (index < roundPenalties.size) {
                                            roundPenalties[index] = 0
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f).height(38.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(0.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = if (rondePts == 0) SuccessGreen else SuccessGreen.copy(alpha = 0.18f),
                                        contentColor = if (rondePts == 0) Color.White else SuccessGreen
                                    )
                                ) {
                                    Text("0 (Uit)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                }
                            }
                        }
                    }
                }

                // Tussenstand (Minste strafpunten wint, meeste verliest)
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Tussenstand (Strafpunten)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("Meeste = verloren 💀", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.error)
                    }
                    Spacer(modifier = Modifier.height(6.dp))

                    val projected = names.indices.map { i ->
                        (totalScores.getOrNull(i) ?: 0) + (roundPenalties.getOrNull(i) ?: 0)
                    }
                    val maxProjected = projected.maxOrNull() ?: 0
                    val ranked = names.indices.sortedBy { projected[it] }

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            ranked.forEachIndexed { rank, pIdx ->
                                val speler = names[pIdx]
                                val base = totalScores.getOrNull(pIdx) ?: 0
                                val deze = roundPenalties.getOrNull(pIdx) ?: 0
                                val tot = projected[pIdx]
                                val isHighest = maxProjected > 0 && tot == maxProjected
                                val isLimiet = isLimitMode && tot >= lossLimit

                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(
                                            when {
                                                isLimiet || isHighest -> MaterialTheme.colorScheme.error.copy(alpha = 0.10f)
                                                rank == 0 -> SuccessGreen.copy(alpha = 0.10f)
                                                else -> Color.Transparent
                                            },
                                            RoundedCornerShape(6.dp)
                                        )
                                        .padding(horizontal = 8.dp, vertical = 6.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text("${rank + 1}.", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text(speler, fontWeight = if (rank == 0 || isHighest) FontWeight.Bold else FontWeight.Normal)
                                        if (rank == 0 && maxProjected > 0) {
                                            Spacer(modifier = Modifier.width(4.dp))
                                            Text("👑", fontSize = 12.sp)
                                        } else if (isLimiet) {
                                            Spacer(modifier = Modifier.width(6.dp))
                                            Text("💀 Limiet!", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.error)
                                        } else if (isHighest) {
                                            Spacer(modifier = Modifier.width(6.dp))
                                            Text("💀 Meeste", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.error)
                                        }
                                    }
                                    Text(
                                        if (deze > 0) "$base +$deze = $tot pt" else "$tot pt",
                                        fontWeight = FontWeight.Bold,
                                        color = if (isHighest || isLimiet) MaterialTheme.colorScheme.error else if (rank == 0) SuccessGreen else RoyalPurple
                                    )
                                }
                            }
                        }
                    }
                }

                // Ronde voltooien / Spel afronden knop
                item {
                    Spacer(modifier = Modifier.height(8.dp))
                    Button(
                        onClick = {
                            if (isLastOrLimit) {
                                finishGame()
                            } else {
                                completeRound()
                            }
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = if (hitsLimit) redButtonColor else RoyalPurple),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(
                            if (isLastOrLimit) Icons.Default.CheckCircle else Icons.AutoMirrored.Filled.ArrowForward,
                            contentDescription = null
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            when {
                                isLimitMode && hitsLimit -> "Spel Afronden (Limiet bereikt!)"
                                !isLimitMode && currentRound >= targetRounds -> "Spel Afronden"
                                else -> "Ronde $currentRound Voltooien"
                            },
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Spacer(modifier = Modifier.height(24.dp))
                }
            }
        }
    }

    // Startspeler Dialog
    if (showStartspelerDialog) {
        StartspelerKiezerDialog(
            players = activeNames(),
            onDismiss = { showStartspelerDialog = false },
            onStartspelerChosen = {}
        )
    }

    // Wie Heeft Gelijk FAQ Dialog
    if (showWieHeeftGelijkDialog) {
        WieHeeftGelijkDialog(
            initialGameFilter = "Valse Motten",
            onDismiss = { showWieHeeftGelijkDialog = false }
        )
    }

    // Reset Spel Dialog
    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel Resetten?") },
            text = { Text("Weet je zeker dat je alle rondes en strafpunten wilt wissen?") },
            confirmButton = {
                TextButton(
                    onClick = {
                        resetGame()
                        showResetDialog = false
                    }
                ) {
                    Text("Reset", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showResetDialog = false }) {
                    Text("Annuleer")
                }
            }
        )
    }

    // Punten Wijzigen Dialog
    if (showPuntenWijzigenDialog) {
        PuntenWijzigenDialog(
            playerNames = activeNames(),
            currentScores = totalScores.take(playerCount),
            onSave = { updated ->
                for (i in updated.indices) {
                    if (i < totalScores.size) totalScores[i] = maxOf(0, updated[i])
                }
                saveActiveSession()
                showPuntenWijzigenDialog = false
            },
            onDismiss = { showPuntenWijzigenDialog = false }
        )
    }
}
