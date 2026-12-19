package nl.nnbp.gamesapp.ui.screens.games.flip7

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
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

private val Flip7Teal = Color(0xFF00897B)

private data class Flip7Draft(
    val selectedNumbers: Set<Int> = emptySet(),
    val hasTimesTwo: Boolean = false,
    val selectedModifiers: Set<Int> = emptySet(),
    val isBust: Boolean = false,
    val directPoints: Int = 0
) {
    val numberSum: Int get() = selectedNumbers.sum()
    val modifierSum: Int get() = selectedModifiers.sum()
    val isFlip7: Boolean get() = !isBust && selectedNumbers.size >= 7

    fun score(useDirect: Boolean): Int {
        if (isBust) return 0
        if (useDirect) return directPoints.coerceAtLeast(0)
        val afterMultiplier = if (hasTimesTwo) numberSum * 2 else numberSum
        val flip7Bonus = if (isFlip7) 15 else 0
        return afterMultiplier + modifierSum + flip7Bonus
    }

    fun formulaText(useDirect: Boolean): String {
        if (isBust) return "💥 Bust (dubbel cijfer) → 0 pt"
        if (useDirect) return "Directe rondescore: ${directPoints.coerceAtLeast(0)} pt"
        if (selectedNumbers.isEmpty() && selectedModifiers.isEmpty() && !hasTimesTwo) {
            return "Tik cijferkaarten (0–12) en modifiers aan"
        }
        val parts = mutableListOf<String>()
        if (selectedNumbers.isNotEmpty()) {
            if (hasTimesTwo) {
                parts.add("($numberSum × 2 = ${numberSum * 2})")
            } else {
                parts.add("Cijfers $numberSum")
            }
        } else if (hasTimesTwo) {
            parts.add("×2 (0 cijfers)")
        }
        if (modifierSum > 0) parts.add("+$modifierSum mod")
        if (isFlip7) parts.add("🎉 +15 Flip 7!")
        return parts.joinToString("  •  ")
    }
}

private data class Flip7RoundLogEntry(
    val roundNumber: Int,
    val roundScores: List<Int>,
    val busted: Set<Int>,
    val flipped7: Set<Int>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun Flip7Screen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val session = remember { activeGameManager.activeSession.value }
    val isResume = autoResume && session != null && session.gameName.equals("Flip 7", ignoreCase = true)

    var isStarted by remember { mutableStateOf(isResume) }
    var isQuickScoreMode by remember { mutableStateOf(false) }
    var startQuickScore by remember { mutableStateOf(false) }

    var playerCount by remember { mutableIntStateOf(if (isResume && session != null) session.playerNames.size.coerceIn(2, 12) else 4) }
    var targetScore by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["doelScore"]?.toIntOrNull() ?: 200 else 200) }
    var currentRound by remember { mutableIntStateOf(if (isResume && session != null) session.stateData["huidigeRonde"]?.toIntOrNull() ?: 1 else 1) }

    val playerNames = remember {
        mutableStateListOf<String>().apply {
            if (isResume && session != null) {
                session.playerNames.forEach { add(it) }
                while (size < 12) add("")
            } else {
                repeat(12) { add("") }
            }
        }
    }

    val totalScores = remember {
        mutableStateListOf<Int>().apply {
            val saved = if (isResume && session != null) {
                session.stateData["totaalScores"]?.split(",")?.mapNotNull { it.trim().toIntOrNull() }
            } else null
            for (i in 0 until 12) add(saved?.getOrNull(i) ?: 0)
        }
    }

    val drafts = remember {
        mutableStateListOf<Flip7Draft>().apply {
            repeat(12) { add(Flip7Draft()) }
        }
    }

    var selectedPlayerIdx by remember { mutableIntStateOf(0) }
    var useDirectInput by remember { mutableStateOf(false) }
    val roundHistory = remember { mutableStateListOf<Flip7RoundLogEntry>() }

    var showRules by remember { mutableStateOf(false) }
    var showHistory by remember { mutableStateOf(false) }
    var showEditScores by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> = (0 until playerCount).map { i ->
        playerNames[i].trim().ifEmpty { "Speler ${i + 1}" }
    }

    fun saveSession() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val bestIdx = scoresNow.indices.maxByOrNull { scoresNow[it] } ?: 0
        activeGameManager.saveActiveGame(
            gameName = "Flip 7",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • Doel $targetScore pt • Leider: ${names.getOrElse(bestIdx) { "-" }} (${scoresNow.getOrElse(bestIdx) { 0 }} pt)",
            state = mapOf(
                "huidigeRonde" to "$currentRound",
                "doelScore" to "$targetScore",
                "totaalScores" to scoresNow.joinToString(",")
            )
        )
    }

    fun finishGameNow() {
        val names = activeNames()
        val scoresNow = (0 until playerCount).map { totalScores[it] }
        val maxScore = scoresNow.maxOrNull() ?: 0
        val winIdx = scoresNow.indexOfFirst { it == maxScore }.coerceAtLeast(0)
        val winnerName = names[winIdx]

        val finalList = names.mapIndexed { i, n ->
            PlayerScore(playerName = n, score = scoresNow[i], isWinner = i == winIdx)
        }.sortedByDescending { it.score }

        scoreManager.saveGame("Flip 7", winnerName, finalList)
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerScores = finalList
    }

    if (startQuickScore) {
        SnelleEindscoreScreen(
            gameName = "Flip 7",
            playerNames = activeNames(),
            isLowestScoreWins = false,
            onNavigateBack = {
                startQuickScore = false
                onNavigateBack()
            }
        )
        return
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = "Flip 7",
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1",
            scores = scores,
            onFinish = {
                winnerScores = null
                onNavigateBack()
            }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        GameLogoImage(gameType = GameType.FLIP_7, size = 32.dp, cornerRadius = 8.dp)
                        Text("Flip 7", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    if (isStarted) {
                        IconButton(onClick = { showHistory = true }) {
                            Icon(Icons.Default.History, contentDescription = "Historie", tint = Flip7Teal)
                        }
                        IconButton(onClick = { showEditScores = true }) {
                            Icon(Icons.Default.Edit, contentDescription = "Stand wijzigen", tint = AccentOrange)
                        }
                    }
                    IconButton(onClick = { showRules = true }) {
                        Icon(Icons.Default.MenuBook, contentDescription = "Spelregels", tint = Flip7Teal)
                    }
                }
            )
        }
    ) { paddingValues ->
        if (!isStarted) {
            // SETUP
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(16.dp)
            ) {
                Text("Push-your-luck kaartspel • Eerste bij $targetScore pt wint", color = Color.Gray, fontSize = 13.sp)

                // Speelwijze
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(
                        selected = !isQuickScoreMode,
                        onClick = { isQuickScoreMode = false },
                        label = { Text("Per Ronde (Kaarten)") },
                        modifier = Modifier.weight(1f)
                    )
                    FilterChip(
                        selected = isQuickScoreMode,
                        onClick = { isQuickScoreMode = true },
                        label = { Text("Snelle Eindscore") },
                        modifier = Modifier.weight(1f)
                    )
                }

                // Doelscore
                if (!isQuickScoreMode) {
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text("Doelscore", fontWeight = FontWeight.Bold)
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf(100, 150, 200, 300).forEach { goal ->
                                FilterChip(
                                    selected = targetScore == goal,
                                    onClick = { targetScore = goal },
                                    label = {
                                        Text(
                                            if (goal == 200) "200 ★" else "$goal",
                                            fontWeight = FontWeight.Bold
                                        )
                                    },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }

                // Aantal spelers (2–12)
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Aantal spelers (2–12)", fontWeight = FontWeight.Bold)
                        Text("$playerCount spelers", color = Flip7Teal, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    }
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf(2, 3, 4, 5, 6, 7, 8).forEach { n ->
                            FilledTonalButton(
                                onClick = { playerCount = n },
                                modifier = Modifier.weight(1f),
                                contentPadding = PaddingValues(0.dp),
                                colors = ButtonDefaults.filledTonalButtonColors(
                                    containerColor = if (playerCount == n) Flip7Teal else MaterialTheme.colorScheme.surfaceVariant,
                                    contentColor = if (playerCount == n) Color.White else MaterialTheme.colorScheme.onSurface
                                )
                            ) {
                                Text("$n", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Grote groep (9–12 spelers)", fontSize = 12.sp, color = Color.Gray)
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            OutlinedButton(
                                onClick = { if (playerCount > 2) playerCount-- },
                                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 0.dp)
                            ) { Text("-") }
                            OutlinedButton(
                                onClick = { if (playerCount < 12) playerCount++ },
                                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 0.dp)
                            ) { Text("+") }
                        }
                    }
                }

                // Tafelschikking & Opgeslagen spelers
                val seating = scoreManager.getSavedTafelschikking()
                if (seating.isNotEmpty()) {
                    FilledTonalButton(
                        onClick = {
                            val c = seating.size.coerceIn(2, 12)
                            playerCount = c
                            for (i in 0 until c) playerNames[i] = seating[i]
                        },
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(Icons.Default.Groups, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Laad Tafelschikking (${seating.size} spelers)")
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
                            if (emptyIdx != null) {
                                playerNames[emptyIdx] = chosen
                            }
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
                            for (i in 0 until 12) {
                                totalScores[i] = 0
                                drafts[i] = Flip7Draft()
                            }
                            currentRound = 1
                            selectedPlayerIdx = 0
                            roundHistory.clear()
                            isStarted = true
                            saveSession()
                        }
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = Flip7Teal)
                ) {
                    Icon(Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(
                        if (isQuickScoreMode) "Start Snelle Eindscore" else "Start Flip 7 ($targetScore pt)",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                }
            }
        } else {
            // GAMEPLAY
            val names = activeNames()
            val safeIdx = selectedPlayerIdx.coerceIn(0, (playerCount - 1).coerceAtLeast(0))
            val activeDraft = drafts[safeIdx]
            val activeRoundScore = activeDraft.score(useDirectInput)
            val totalRoundPoints = (0 until playerCount).sumOf { drafts[it].score(useDirectInput) }

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(paddingValues)
                    .verticalScroll(rememberScrollState())
                    .padding(14.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // Ronde header
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column {
                        Text("Ronde $currentRound", fontWeight = FontWeight.Black, fontSize = 20.sp)
                        Text("Doel: $targetScore pt • Hoogste score wint", fontSize = 12.sp, color = Color.Gray)
                    }
                    FilledTonalButton(
                        onClick = { finishGameNow() },
                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 4.dp)
                    ) {
                        Text("Beëindig", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                    }
                }

                LiveGameLeadCard(
                    playerScores = names.mapIndexed { i, n -> n to totalScores[i] },
                    isLowestScoreWins = false,
                    themeColor = Flip7Teal
                )

                // Speler tegels (2 per rij)
                Text("Tik op een speler om diens kaarten/score in te vullen:", fontSize = 12.sp, color = Color.Gray)
                for (rowStart in 0 until playerCount step 2) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        for (col in 0..1) {
                            val idx = rowStart + col
                            if (idx < playerCount) {
                                val isSelected = idx == safeIdx
                                val d = drafts[idx]
                                val rScore = d.score(useDirectInput)
                                val projected = totalScores[idx] + rScore
                                val progress = (projected.toFloat() / targetScore.coerceAtLeast(1).toFloat()).coerceIn(0f, 1f)

                                Card(
                                    modifier = Modifier
                                        .weight(1f)
                                        .clickable { selectedPlayerIdx = idx },
                                    shape = RoundedCornerShape(14.dp),
                                    colors = CardDefaults.cardColors(
                                        containerColor = if (isSelected) Flip7Teal.copy(alpha = 0.16f) else MaterialTheme.colorScheme.surfaceVariant
                                    ),
                                    border = if (isSelected) BorderStroke(2.dp, Flip7Teal) else null
                                ) {
                                    Column(modifier = Modifier.padding(10.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Text(
                                                names[idx],
                                                fontWeight = FontWeight.Bold,
                                                fontSize = 13.sp,
                                                maxLines = 1,
                                                overflow = TextOverflow.Ellipsis,
                                                modifier = Modifier.weight(1f)
                                            )
                                            if (d.isBust) Text("💥", fontSize = 12.sp)
                                            else if (d.isFlip7 && !useDirectInput) Text("7️⃣", fontSize = 12.sp)
                                        }
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            verticalAlignment = Alignment.Bottom,
                                            horizontalArrangement = Arrangement.SpaceBetween
                                        ) {
                                            Row(verticalAlignment = Alignment.Bottom, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                                Text("${totalScores[idx]}", fontWeight = FontWeight.Black, fontSize = 20.sp)
                                                if (rScore > 0) {
                                                    Text("+$rScore", color = Flip7Teal, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                                } else if (d.isBust) {
                                                    Text("Bust", color = MaterialTheme.colorScheme.error, fontWeight = FontWeight.Bold, fontSize = 11.sp)
                                                }
                                            }
                                            Text(
                                                "$projected/$targetScore",
                                                fontSize = 10.sp,
                                                color = if (projected >= targetScore) SuccessGreen else Color.Gray
                                            )
                                        }
                                        LinearProgressIndicator(
                                            progress = { progress },
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .height(5.dp)
                                                .clip(CircleShape),
                                            color = if (projected >= targetScore) SuccessGreen else Flip7Teal
                                        )
                                    }
                                }
                            } else {
                                Spacer(modifier = Modifier.weight(1f))
                            }
                        }
                    }
                }

                // Invoermodus toggle
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(
                        selected = !useDirectInput,
                        onClick = { useDirectInput = false },
                        label = { Text("🃏 Kaarten-teller") },
                        modifier = Modifier.weight(1f)
                    )
                    FilterChip(
                        selected = useDirectInput,
                        onClick = { useDirectInput = true },
                        label = { Text("🔢 Directe punten") },
                        modifier = Modifier.weight(1f)
                    )
                }

                // Actieve speler invoerkaart
                Card(
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                ) {
                    Column(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(14.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Column {
                                Text(names[safeIdx], fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                Text(
                                    "Deze ronde: $activeRoundScore pt",
                                    color = if (activeDraft.isBust) MaterialTheme.colorScheme.error else Flip7Teal,
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 13.sp
                                )
                            }
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                                FilterChip(
                                    selected = activeDraft.isBust,
                                    onClick = {
                                        val nextBust = !activeDraft.isBust
                                        drafts[safeIdx] = if (nextBust) {
                                            Flip7Draft(isBust = true)
                                        } else {
                                            activeDraft.copy(isBust = false)
                                        }
                                    },
                                    label = { Text(if (activeDraft.isBust) "💥 Bust ✓" else "💥 Bust", fontWeight = FontWeight.Bold, fontSize = 12.sp) }
                                )
                                if (playerCount > 1) {
                                    IconButton(onClick = { selectedPlayerIdx = (safeIdx + 1) % playerCount }) {
                                        Icon(Icons.Default.ArrowCircleRight, contentDescription = "Volgende speler", tint = Flip7Teal)
                                    }
                                }
                            }
                        }

                        // Formule-balk
                        Surface(
                            color = MaterialTheme.colorScheme.surface,
                            shape = RoundedCornerShape(10.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = activeDraft.formulaText(useDirectInput),
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Bold,
                                color = if (activeDraft.isFlip7) AccentOrange else if (activeDraft.isBust) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface,
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp)
                            )
                        }

                        if (!useDirectInput) {
                            // Cijferkaarten 0..12 (2 rijen: 0..6 en 7..12)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text("Cijferkaarten (0–12)", fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = Color.Gray)
                                Text(
                                    "${activeDraft.selectedNumbers.size}/7 uniek",
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (activeDraft.isFlip7) AccentOrange else Flip7Teal
                                )
                            }

                            val row1 = listOf(0, 1, 2, 3, 4, 5, 6)
                            val row2 = listOf(7, 8, 9, 10, 11, 12)
                            listOf(row1, row2).forEach { rowNums ->
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                                    rowNums.forEach { num ->
                                        val isOn = activeDraft.selectedNumbers.contains(num)
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .height(40.dp)
                                                .clip(RoundedCornerShape(9.dp))
                                                .background(if (isOn) Flip7Teal else MaterialTheme.colorScheme.surface)
                                                .clickable {
                                                    val newSet = if (isOn) activeDraft.selectedNumbers - num else activeDraft.selectedNumbers + num
                                                    drafts[safeIdx] = activeDraft.copy(selectedNumbers = newSet, isBust = false)
                                                },
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text(
                                                "$num",
                                                fontWeight = FontWeight.Bold,
                                                fontSize = 14.sp,
                                                color = if (isOn) Color.White else MaterialTheme.colorScheme.onSurface
                                            )
                                        }
                                    }
                                    if (rowNums.size < 7) {
                                        Spacer(modifier = Modifier.weight(1f))
                                    }
                                }
                            }

                            // Score Modifiers: ×2, +2, +4, +6, +8, +10
                            Text("Score Modifiers (×2 verdubbelt alleen cijfers!)", fontSize = 11.sp, fontWeight = FontWeight.SemiBold, color = Color.Gray)
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(38.dp)
                                        .clip(RoundedCornerShape(9.dp))
                                        .background(if (activeDraft.hasTimesTwo) AccentOrange else AccentOrange.copy(alpha = 0.18f))
                                        .clickable {
                                            drafts[safeIdx] = activeDraft.copy(hasTimesTwo = !activeDraft.hasTimesTwo, isBust = false)
                                        },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        "×2",
                                        fontWeight = FontWeight.Black,
                                        fontSize = 13.sp,
                                        color = if (activeDraft.hasTimesTwo) Color.White else AccentOrange
                                    )
                                }

                                listOf(2, 4, 6, 8, 10).forEach { mod ->
                                    val isOn = activeDraft.selectedModifiers.contains(mod)
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .height(38.dp)
                                            .clip(RoundedCornerShape(9.dp))
                                            .background(if (isOn) RoyalPurple else RoyalPurple.copy(alpha = 0.16f))
                                            .clickable {
                                                val newMods = if (isOn) activeDraft.selectedModifiers - mod else activeDraft.selectedModifiers + mod
                                                drafts[safeIdx] = activeDraft.copy(selectedModifiers = newMods, isBust = false)
                                            },
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text(
                                            "+$mod",
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 12.sp,
                                            color = if (isOn) Color.White else RoyalPurple
                                        )
                                    }
                                }
                            }

                            if (activeDraft.isFlip7) {
                                Surface(
                                    color = AccentOrange.copy(alpha = 0.18f),
                                    shape = RoundedCornerShape(10.dp),
                                    modifier = Modifier.fillMaxWidth()
                                ) {
                                    Text(
                                        "🎉 FLIP 7 behaald! +15 bonuspunten automatisch opgeteld.",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = AccentOrange,
                                        modifier = Modifier.padding(8.dp)
                                    )
                                }
                            }

                            TextButton(
                                onClick = { drafts[safeIdx] = Flip7Draft() },
                                contentPadding = PaddingValues(0.dp)
                            ) {
                                Icon(Icons.Default.RestartAlt, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(4.dp))
                                Text("Wis kaarten van ${names[safeIdx]}", fontSize = 12.sp)
                            }
                        } else {
                            // Directe punten
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceEvenly,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                FilledTonalButton(onClick = { drafts[safeIdx] = activeDraft.copy(isBust = false, directPoints = (activeDraft.directPoints - 5).coerceAtLeast(0)) }) { Text("-5") }
                                FilledTonalButton(onClick = { drafts[safeIdx] = activeDraft.copy(isBust = false, directPoints = (activeDraft.directPoints - 1).coerceAtLeast(0)) }) { Text("-1") }
                                Text(
                                    "${if (activeDraft.isBust) 0 else activeDraft.directPoints}",
                                    fontSize = 30.sp,
                                    fontWeight = FontWeight.Black,
                                    textAlign = TextAlign.Center
                                )
                                FilledTonalButton(onClick = { drafts[safeIdx] = activeDraft.copy(isBust = false, directPoints = activeDraft.directPoints + 1) }) { Text("+1") }
                                FilledTonalButton(onClick = { drafts[safeIdx] = activeDraft.copy(isBust = false, directPoints = activeDraft.directPoints + 5) }) { Text("+5") }
                            }
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                listOf(10, 15, 20, 25).forEach { add ->
                                    FilledTonalButton(
                                        onClick = { drafts[safeIdx] = activeDraft.copy(isBust = false, directPoints = activeDraft.directPoints + add) },
                                        modifier = Modifier.weight(1f),
                                        contentPadding = PaddingValues(0.dp)
                                    ) { Text("+$add", fontWeight = FontWeight.Bold) }
                                }
                            }
                        }
                    }
                }

                // Ronde opslaan knop
                Button(
                    onClick = {
                        val scoresThisRound = (0 until playerCount).map { drafts[it].score(useDirectInput) }
                        val busted = (0 until playerCount).filter { drafts[it].isBust }.toSet()
                        val flipped = (0 until playerCount).filter { drafts[it].isFlip7 && !useDirectInput }.toSet()

                        for (i in 0 until playerCount) {
                            totalScores[i] += scoresThisRound[i]
                        }
                        roundHistory.add(Flip7RoundLogEntry(currentRound, scoresThisRound, busted, flipped))

                        val anyReached = (0 until playerCount).any { totalScores[it] >= targetScore }
                        if (anyReached) {
                            finishGameNow()
                        } else {
                            currentRound++
                            for (i in 0 until playerCount) drafts[i] = Flip7Draft()
                            selectedPlayerIdx = 0
                            saveSession()
                        }
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(54.dp),
                    shape = RoundedCornerShape(14.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = Flip7Teal)
                ) {
                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Ronde $currentRound opslaan (+$totalRoundPoints pt)", fontWeight = FontWeight.Bold)
                }
            }
        }
    }

    if (showRules) {
        AlertDialog(
            onDismissRequest = { showRules = false },
            title = { Text("Spelregels Flip 7", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text("Doel: Verzamel zo veel mogelijk punten zonder een dubbel cijfer te trekken. Eerste bij 200 punten (hoogste score in die eindronde) wint!", fontSize = 13.sp)
                    Text("Officiële telvolgorde:\n1. Som van unieke cijferkaarten (0–12)\n2. ×2 toepassen (alleen op cijferkaarten!)\n3. +2, +4, +6, +8, +10 modifiers optellen\n4. 7 unieke cijferkaarten = FLIP 7! Ronde eindigt direct + 15 bonuspunten.", fontSize = 13.sp)
                    Text("Actiekaarten:\n• Freeze: speler moet direct stoppen & banken\n• Flip Three: speler moet direct 3 kaarten trekken\n• Second Chance: beschermt 1x tegen een dubbele cijferkaart.", fontSize = 13.sp)
                    Text("Bust: trek je een dubbel cijfer zonder Second Chance? Dan scoor je 0 punten voor de hele ronde.", fontSize = 13.sp)
                }
            },
            confirmButton = {
                TextButton(onClick = { showRules = false }) { Text("Klaar") }
            }
        )
    }

    if (showHistory) {
        val names = activeNames()
        AlertDialog(
            onDismissRequest = { showHistory = false },
            title = { Text("Rondehistorie Flip 7", fontWeight = FontWeight.Bold) },
            text = {
                LazyColumn(modifier = Modifier.heightIn(max = 340.dp)) {
                    if (roundHistory.isEmpty()) {
                        item { Text("Nog geen rondes voltooid.") }
                    } else {
                        items(roundHistory.reversed()) { rec ->
                            Column(modifier = Modifier.padding(vertical = 6.dp)) {
                                Text("Ronde ${rec.roundNumber}", fontWeight = FontWeight.Bold, color = Flip7Teal)
                                names.forEachIndexed { i, n ->
                                    val tag = when {
                                        rec.busted.contains(i) -> " 💥 Bust"
                                        rec.flipped7.contains(i) -> " 🎉 Flip 7!"
                                        else -> ""
                                    }
                                    Text("$n$tag: +${rec.roundScores.getOrElse(i) { 0 }} pt", fontSize = 13.sp)
                                }
                                HorizontalDivider(modifier = Modifier.padding(top = 6.dp))
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showHistory = false }) { Text("Sluiten") }
            }
        )
    }

    if (showEditScores) {
        val names = activeNames()
        PuntenWijzigenDialog(
            playerNames = names,
            currentScores = (0 until playerCount).map { totalScores[it] },
            isLowestScoreWins = false,
            title = "Flip 7 Stand Wijzigen",
            subtitle = "Pas de totaalscores direct aan.",
            onDismiss = { showEditScores = false },
            onSave = { newScores ->
                newScores.forEachIndexed { i, s -> if (i < 12) totalScores[i] = s }
                saveSession()
            }
        )
    }
}
