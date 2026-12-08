package nl.nnbp.gamesapp.ui.screens.games.lamacadabra

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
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
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

data class LamaCadabraRondeRecord(
    val ronde: Int,
    val deltaPerSpeler: List<Int>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LamaCadabraScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Lama Cadabra", ignoreCase = true)

    val pinkAccent = Color(0xFFD81B60)
    val redButtonColor = Color(0xFFE53935)
    val cardOptions = remember {
        listOf(1 to "1", 2 to "2", 3 to "3", 4 to "4", 5 to "5", 6 to "6", 10 to "🦙")
    }

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size
            else 4
        )
    }
    var lossLimit by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["verliesLimiet"]?.toIntOrNull() ?: 40
            else 40
        )
    }
    var startChips by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["startFiches"]?.toIntOrNull() ?: 3
            else 3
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
    var magicChipPlayerIndex by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["magischFicheSpelerIndex"]?.toIntOrNull() ?: -1
            else -1
        )
    }
    val selectedCards = remember {
        val list = mutableStateListOf<Set<Int>>()
        repeat(6) { list.add(emptySet()) }
        list
    }
    val extraChipDeltas = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["extraFichesDelta"]?.split(",")?.mapNotNull { it.toIntOrNull() }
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
                repeat(session.playerNames.size) { list.add(startChips) }
            }
        } else {
            repeat(6) { list.add(startChips) }
        }
        list
    }
    val roundHistory = remember { mutableStateListOf<LamaCadabraRondeRecord>() }

    // Dialogs
    var showStartspelerDialog by remember { mutableStateOf(false) }
    var showWieHeeftGelijkDialog by remember { mutableStateOf(false) }
    var showResetDialog by remember { mutableStateOf(false) }
    var showPuntenWijzigenDialog by remember { mutableStateOf(false) }
    var winnerPlayerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames(): List<String> {
        return (0 until playerCount).map { idx ->
            val raw = playerNames.getOrNull(idx)?.trim() ?: ""
            if (raw.isEmpty()) "Speler ${idx + 1}" else raw
        }
    }

    fun roundDeltaFor(index: Int): Int {
        val cardsSum = (selectedCards.getOrNull(index) ?: emptySet()).sum()
        val magic = if (magicChipPlayerIndex == index) 10 else 0
        val extra = extraChipDeltas.getOrNull(index) ?: 0
        return cardsSum + magic + extra
    }

    fun projectedTotalFor(index: Int): Int {
        val base = totalScores.getOrNull(index) ?: 0
        return maxOf(0, base + roundDeltaFor(index))
    }

    fun someoneHitsLimit(): Boolean {
        return (0 until playerCount).any { projectedTotalFor(it) >= lossLimit }
    }

    fun saveActiveSession() {
        val names = activeNames()
        val data = mapOf(
            "verliesLimiet" to "$lossLimit",
            "startFiches" to "$startChips",
            "huidigeRonde" to "$currentRound",
            "magischFicheSpelerIndex" to "$magicChipPlayerIndex",
            "totaleScores" to totalScores.take(playerCount).joinToString(","),
            "extraFichesDelta" to extraChipDeltas.take(playerCount).joinToString(",")
        )
        activeGameManager.saveActiveGame(
            gameName = "Lama Cadabra",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound • Limiet: $lossLimit pt",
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
            gameName = "Lama Cadabra",
            winner = winnerName,
            playerScores = detailedScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = detailedScores
    }

    fun completeRound() {
        val deltas = mutableListOf<Int>()
        for (i in 0 until playerCount) {
            val d = roundDeltaFor(i)
            deltas.add(d)
            if (i < totalScores.size) {
                totalScores[i] = maxOf(0, totalScores[i] + d)
            }
        }
        roundHistory.add(LamaCadabraRondeRecord(ronde = currentRound, deltaPerSpeler = deltas))

        for (i in 0 until playerCount) {
            if (i < selectedCards.size) selectedCards[i] = emptySet()
            if (i < extraChipDeltas.size) extraChipDeltas[i] = 0
        }
        magicChipPlayerIndex = -1

        if ((0 until playerCount).any { (totalScores.getOrNull(it) ?: 0) >= lossLimit }) {
            finalizeAfterScoreUpdate()
            return
        }

        currentRound += 1
        soundManager.playTick()
        saveActiveSession()
    }

    fun finishGame() {
        val hasInput = (0 until playerCount).any { i ->
            (selectedCards.getOrNull(i)?.isNotEmpty() == true) ||
            (extraChipDeltas.getOrNull(i) ?: 0) != 0 ||
            magicChipPlayerIndex == i
        }
        if (hasInput) {
            val deltas = mutableListOf<Int>()
            for (i in 0 until playerCount) {
                val d = roundDeltaFor(i)
                deltas.add(d)
                if (i < totalScores.size) {
                    totalScores[i] = maxOf(0, totalScores[i] + d)
                }
            }
            roundHistory.add(LamaCadabraRondeRecord(ronde = currentRound, deltaPerSpeler = deltas))
            for (i in 0 until playerCount) {
                if (i < selectedCards.size) selectedCards[i] = emptySet()
                if (i < extraChipDeltas.size) extraChipDeltas[i] = 0
            }
            magicChipPlayerIndex = -1
        }
        finalizeAfterScoreUpdate()
    }

    fun resetGame() {
        currentRound = 1
        magicChipPlayerIndex = -1
        for (i in 0 until selectedCards.size) selectedCards[i] = emptySet()
        for (i in 0 until extraChipDeltas.size) extraChipDeltas[i] = 0
        for (i in 0 until totalScores.size) totalScores[i] = startChips
        roundHistory.clear()
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "Lama Cadabra",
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
                        GameLogoImage(gameType = GameType.LAMA_CADABRA, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("Lama Cadabra", fontWeight = FontWeight.Bold)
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
                        text = "999 Games • Leg Alle Minpunten Af met magie ✨",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Aantal Spelers (2 t/m 6)
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Aantal Spelers (2 tot 6)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("$playerCount spelers", color = pinkAccent, fontWeight = FontWeight.Bold)
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        (2..6).forEach { count ->
                            val isSelected = playerCount == count
                            OutlinedButton(
                                onClick = { playerCount = count },
                                modifier = Modifier.weight(1f),
                                contentPadding = PaddingValues(vertical = 8.dp),
                                colors = ButtonDefaults.outlinedButtonColors(
                                    containerColor = if (isSelected) pinkAccent else Color.Transparent,
                                    contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                ),
                                border = BorderStroke(
                                    1.dp,
                                    if (isSelected) pinkAccent else MaterialTheme.colorScheme.outline
                                )
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Eindlimiet (officieel 40 minpunten)
                item {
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
                                Text("Eindlimiet (minpunten)", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                                Text("$lossLimit pt", fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = pinkAccent)
                            }

                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                listOf(30, 40, 50, 60).forEach { v ->
                                    val sel = lossLimit == v
                                    OutlinedButton(
                                        onClick = { lossLimit = v },
                                        modifier = Modifier.weight(1f),
                                        contentPadding = PaddingValues(vertical = 6.dp),
                                        colors = ButtonDefaults.outlinedButtonColors(
                                            containerColor = if (sel) pinkAccent else Color.Transparent,
                                            contentColor = if (sel) Color.White else MaterialTheme.colorScheme.onSurface
                                        )
                                    ) {
                                        Text(if (v == 40) "40 ★" else "$v", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                    }
                                }
                            }

                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = { lossLimit = maxOf(20, lossLimit - 5) },
                                    modifier = Modifier.weight(1f).height(38.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = redButtonColor.copy(alpha = 0.85f))
                                ) { Text("-5", fontWeight = FontWeight.Bold) }

                                Button(
                                    onClick = { lossLimit = minOf(200, lossLimit + 5) },
                                    modifier = Modifier.weight(1f).height(38.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = pinkAccent)
                                ) { Text("+5", fontWeight = FontWeight.Bold) }
                            }

                            Text(
                                "Zodra een speler $lossLimit of meer minpunten bereikt, eindigt het spel. Wie de minste minpunten heeft, wint!",
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }

                // Startfiches (officieel 3 witte fiches vs 0)
                item {
                    Text("Startfiches per speler", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = startChips == 3,
                            onClick = { startChips = 3 },
                            label = { Text("⚪ 3 witte (officieel)") },
                            modifier = Modifier.weight(1f)
                        )
                        FilterChip(
                            selected = startChips == 0,
                            onClick = { startChips = 0 },
                            label = { Text("Start op 0 pt") },
                            modifier = Modifier.weight(1f)
                        )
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

                // Spelersnamen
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
                            Text("Wie begint?", color = pinkAccent, fontWeight = FontWeight.Bold)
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
                            while (totalScores.size < playerCount) totalScores.add(startChips)
                            for (i in 0 until playerCount) totalScores[i] = startChips
                            while (extraChipDeltas.size < playerCount) extraChipDeltas.add(0)
                            while (selectedCards.size < playerCount) selectedCards.add(emptySet())
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = pinkAccent),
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
                        Column(modifier = Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text("Ronde $currentRound", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                                    Text(
                                        "Minpunten & Fiches",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                                Surface(color = pinkAccent, shape = RoundedCornerShape(8.dp)) {
                                    Text(
                                        "🦙 Limiet $lossLimit pt",
                                        color = Color.White,
                                        fontWeight = FontWeight.Bold,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                        fontSize = 13.sp
                                    )
                                }
                            }
                            Text(
                                "Tik per speler de unieke overgebleven handkaarten aan (dubbele waarden tellen 1×!). Hand leeg? Lever een wit (-1) of zwart (-10) fiche in.",
                                fontSize = 12.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }

                // Spelers sectie
                item {
                    Text("Kaarten & Fiches Deze Ronde", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                }

                itemsIndexed(names) { index, speler ->
                    val cards = selectedCards.getOrNull(index) ?: emptySet()
                    val hasMagic = magicChipPlayerIndex == index
                    val extra = extraChipDeltas.getOrNull(index) ?: 0
                    val delta = roundDeltaFor(index)
                    val total = projectedTotalFor(index)
                    val isOverLimit = total >= lossLimit
                    val blackChips = total / 10
                    val whiteChips = total % 10

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(
                            containerColor = if (isOverLimit) MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.35f)
                            else MaterialTheme.colorScheme.surface
                        ),
                        border = BorderStroke(
                            1.dp,
                            when {
                                isOverLimit -> MaterialTheme.colorScheme.error.copy(alpha = 0.6f)
                                hasMagic -> PrimaryBlue.copy(alpha = 0.5f)
                                else -> pinkAccent.copy(alpha = 0.25f)
                            }
                        )
                    ) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column(modifier = Modifier.weight(1f)) {
                                    Text(speler, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    if (isOverLimit) {
                                        Text(
                                            "💀 LIMIET BEREIKT! ($total ≥ $lossLimit pt)",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = MaterialTheme.colorScheme.error
                                        )
                                    } else if (cards.isEmpty() && !hasMagic) {
                                        Text(
                                            "🎩 Hand leeg! Lever 1 fiche in (-1 of -10)",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.SemiBold,
                                            color = SuccessGreen
                                        )
                                    } else {
                                        Text(
                                            "Fiches na ronde: ⚫ ${blackChips}×10  ⚪ ${whiteChips}×1",
                                            fontSize = 12.sp,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                }

                                Column(horizontalAlignment = Alignment.End) {
                                    Text(
                                        if (delta > 0) "+$delta" else "$delta",
                                        fontWeight = FontWeight.ExtraBold,
                                        fontSize = 22.sp,
                                        color = when {
                                            isOverLimit -> MaterialTheme.colorScheme.error
                                            delta < 0 -> SuccessGreen
                                            delta == 0 -> MaterialTheme.colorScheme.onSurfaceVariant
                                            else -> pinkAccent
                                        }
                                    )
                                    Text("Totaal: $total pt", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                }
                            }

                            // Voortgangsbalk
                            val progress = (total.toFloat() / maxOf(1, lossLimit).toFloat()).coerceIn(0f, 1f)
                            LinearProgressIndicator(
                                progress = { progress },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(6.dp)
                                    .clip(RoundedCornerShape(3.dp)),
                                color = if (isOverLimit) redButtonColor else if (progress > 0.75f) AccentOrange else pinkAccent
                            )

                            // Unieke kaarten toggle balk (1 t/m 6 en Lama)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(5.dp)
                            ) {
                                cardOptions.forEach { (value, label) ->
                                    val isSel = cards.contains(value)
                                    Surface(
                                        modifier = Modifier
                                            .weight(1f)
                                            .height(38.dp)
                                            .clickable {
                                                val prevTotal = projectedTotalFor(index)
                                                val updated = if (isSel) cards - value else cards + value
                                                if (index < selectedCards.size) selectedCards[index] = updated
                                                if (!isSel && prevTotal < lossLimit && projectedTotalFor(index) >= lossLimit) {
                                                    soundManager.playBuzzer()
                                                } else {
                                                    soundManager.playTick()
                                                }
                                                saveActiveSession()
                                            },
                                        shape = RoundedCornerShape(8.dp),
                                        color = if (isSel) (if (value == 10) RoyalPurple else pinkAccent) else MaterialTheme.colorScheme.surfaceVariant,
                                        border = if (isSel) null else BorderStroke(1.dp, pinkAccent.copy(alpha = 0.2f))
                                    ) {
                                        Box(contentAlignment = Alignment.Center) {
                                            Text(
                                                text = label,
                                                fontWeight = FontWeight.Bold,
                                                fontSize = 14.sp,
                                                color = if (isSel) Color.White else MaterialTheme.colorScheme.onSurface
                                            )
                                        }
                                    }
                                }
                            }

                            // Magisch fiche & extra fiches (-10, -1, +1)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Surface(
                                    modifier = Modifier
                                        .height(36.dp)
                                        .clickable {
                                            magicChipPlayerIndex = if (hasMagic) -1 else index
                                            if (projectedTotalFor(index) >= lossLimit) {
                                                soundManager.playBuzzer()
                                            } else {
                                                soundManager.playTick()
                                            }
                                            saveActiveSession()
                                        },
                                    shape = RoundedCornerShape(8.dp),
                                    color = if (hasMagic) PrimaryBlue else PrimaryBlue.copy(alpha = 0.14f)
                                ) {
                                    Box(
                                        modifier = Modifier.padding(horizontal = 10.dp),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text(
                                            text = if (hasMagic) "✨ Magisch +10" else "✨ Magisch",
                                            fontSize = 11.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = if (hasMagic) Color.White else PrimaryBlue
                                        )
                                    }
                                }

                                Spacer(modifier = Modifier.weight(1f))

                                Button(
                                    onClick = {
                                        if (index < extraChipDeltas.size) {
                                            val base = totalScores.getOrNull(index) ?: 0
                                            val cSum = cards.sum()
                                            val mVal = if (hasMagic) 10 else 0
                                            val minExtra = -(base + cSum + mVal)
                                            extraChipDeltas[index] = maxOf(minExtra, extra - 10)
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = total > 0,
                                    modifier = Modifier.height(36.dp).widthIn(min = 44.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(horizontal = 8.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = SuccessGreen.copy(alpha = 0.9f),
                                        contentColor = Color.White,
                                        disabledContainerColor = SuccessGreen.copy(alpha = 0.25f)
                                    )
                                ) {
                                    Text("-10", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }

                                Button(
                                    onClick = {
                                        if (index < extraChipDeltas.size) {
                                            val base = totalScores.getOrNull(index) ?: 0
                                            val cSum = cards.sum()
                                            val mVal = if (hasMagic) 10 else 0
                                            val minExtra = -(base + cSum + mVal)
                                            extraChipDeltas[index] = maxOf(minExtra, extra - 1)
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = total > 0,
                                    modifier = Modifier.height(36.dp).widthIn(min = 40.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(horizontal = 8.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = SuccessGreen,
                                        contentColor = Color.White,
                                        disabledContainerColor = SuccessGreen.copy(alpha = 0.25f)
                                    )
                                ) {
                                    Text("-1", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }

                                Button(
                                    onClick = {
                                        if (index < extraChipDeltas.size) {
                                            extraChipDeltas[index] = extra + 1
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.height(36.dp).widthIn(min = 40.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(horizontal = 8.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = redButtonColor.copy(alpha = 0.85f),
                                        contentColor = Color.White
                                    )
                                ) {
                                    Text("+1", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }

                // Tussenstand Leaderboard
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Text("Tussenstand (Minste wint)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(6.dp))

                    val ranked = names.indices.sortedBy { projectedTotalFor(it) }
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            ranked.forEachIndexed { rank, pIdx ->
                                val speler = names[pIdx]
                                val tot = projectedTotalFor(pIdx)
                                val isLimiet = tot >= lossLimit
                                val zw = tot / 10
                                val wi = tot % 10
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(
                                            when {
                                                isLimiet -> MaterialTheme.colorScheme.error.copy(alpha = 0.10f)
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
                                        Column {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Text(speler, fontWeight = if (rank == 0 || isLimiet) FontWeight.Bold else FontWeight.Normal)
                                                if (rank == 0) {
                                                    Spacer(modifier = Modifier.width(4.dp))
                                                    Text("👑", fontSize = 12.sp)
                                                } else if (isLimiet) {
                                                    Spacer(modifier = Modifier.width(4.dp))
                                                    Text("💀", fontSize = 12.sp)
                                                }
                                            }
                                            Text("⚫ $zw  ⚪ $wi", fontSize = 10.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        }
                                    }
                                    Text(
                                        "$tot pt",
                                        fontWeight = FontWeight.Bold,
                                        color = if (isLimiet) MaterialTheme.colorScheme.error else if (rank == 0) SuccessGreen else pinkAccent
                                    )
                                }
                            }
                        }
                    }
                }

                // Actieknop onderaan
                item {
                    Spacer(modifier = Modifier.height(8.dp))
                    Button(
                        onClick = {
                            if (hitsLimit) finishGame() else completeRound()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = if (hitsLimit) redButtonColor else pinkAccent),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(
                            if (hitsLimit) Icons.Default.CheckCircle else Icons.AutoMirrored.Filled.ArrowForward,
                            contentDescription = null
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            if (hitsLimit) "Spel Afronden (Limiet bereikt!)" else "Ronde $currentRound Voltooien",
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold
                        )
                    }
                    Spacer(modifier = Modifier.height(24.dp))
                }
            }
        }
    }

    if (showStartspelerDialog) {
        StartspelerKiezerDialog(
            players = activeNames(),
            onDismiss = { showStartspelerDialog = false },
            onStartspelerChosen = {}
        )
    }

    if (showWieHeeftGelijkDialog) {
        WieHeeftGelijkDialog(
            initialGameFilter = "Lama Cadabra",
            onDismiss = { showWieHeeftGelijkDialog = false }
        )
    }

    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel Resetten?") },
            text = { Text("Alle rondes en fiches worden teruggezet naar het begin.") },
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
