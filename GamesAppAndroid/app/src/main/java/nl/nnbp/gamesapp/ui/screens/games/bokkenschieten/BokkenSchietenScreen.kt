package nl.nnbp.gamesapp.ui.screens.games.bokkenschieten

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
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

data class BokkenRondeRecord(
    val ronde: Int,
    val geitenLimiet: Int,
    val geitenPerSpeler: List<Int>,
    val puntenPerSpeler: List<Int>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BokkenSchietenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Bokken Schieten", ignoreCase = true)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size
            else 4
        )
    }
    var isPerSpelMode by remember {
        mutableStateOf(
            if (isResumeActive && session != null) (session.stateData["doelRondes"]?.toIntOrNull() ?: 1) == 1
            else true
        )
    }
    var selectedMultiRounds by remember {
        mutableStateOf(
            if (isResumeActive && session != null) {
                val saved = session.stateData["doelRondes"]?.toIntOrNull() ?: 4
                if (saved > 1) saved else 4
            } else 4
        )
    }
    val targetRounds = if (isPerSpelMode) 1 else selectedMultiRounds
    val playerNames = remember {
        val list = mutableStateListOf<String>()
        if (isResumeActive && session != null) {
            list.addAll(session.playerNames)
        } else {
            repeat(6) { i -> list.add("") }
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
    var geitenLimiet by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["geitenLimiet"]?.toIntOrNull() ?: 0
            else 0
        )
    }
    val heuvelKaarten = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["heuvelKaarten"]?.split(",")?.mapNotNull { it.toIntOrNull() }
            if (saved != null && saved.size == 4) {
                list.addAll(saved)
            } else {
                list.addAll(listOf(0, 0, 0, 0))
            }
        } else {
            list.addAll(listOf(0, 0, 0, 0))
        }
        list
    }
    val geitenDezeRonde = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["geitenDezeRonde"]?.split(",")?.mapNotNull { it.toIntOrNull() }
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
    val roundHistory = remember { mutableStateListOf<BokkenRondeRecord>() }

    // Dialogs & Sheets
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

    fun saveActiveSession() {
        val names = activeNames()
        val data = mapOf(
            "huidigeRonde" to "$currentRound",
            "doelRondes" to "$targetRounds",
            "geitenLimiet" to "$geitenLimiet",
            "heuvelKaarten" to heuvelKaarten.joinToString(","),
            "totaleScores" to totalScores.take(playerCount).joinToString(","),
            "geitenDezeRonde" to geitenDezeRonde.take(playerCount).joinToString(",")
        )
        activeGameManager.saveActiveGame(
            gameName = "Bokken Schieten",
            playerNames = names,
            currentRound = currentRound,
            summary = if (isPerSpelMode) "Los spel • Limiet: $geitenLimiet" else "Ronde $currentRound/$targetRounds • Limiet: $geitenLimiet",
            state = data
        )
    }

    fun completeRound() {
        val names = activeNames()
        val roundPoints = mutableListOf<Int>()
        for (i in 0 until playerCount) {
            val geiten = geitenDezeRonde.getOrNull(i) ?: 0
            val pnt = if (geiten <= geitenLimiet) geiten else 0
            roundPoints.add(pnt)
            if (i < totalScores.size) {
                totalScores[i] += pnt
            }
        }

        roundHistory.add(
            BokkenRondeRecord(
                ronde = currentRound,
                geitenLimiet = geitenLimiet,
                geitenPerSpeler = geitenDezeRonde.take(playerCount).toList(),
                puntenPerSpeler = roundPoints
            )
        )

        currentRound += 1
        for (i in 0 until playerCount) {
            if (i < geitenDezeRonde.size) geitenDezeRonde[i] = 0
        }
        geitenLimiet = 0
        repeat(4) { idx -> heuvelKaarten[idx] = 0 }

        soundManager.playTick()
        saveActiveSession()
    }

    fun finishGame() {
        val names = activeNames()
        // Laatste ronde (of los spel) berekenen
        for (i in 0 until playerCount) {
            val geiten = geitenDezeRonde.getOrNull(i) ?: 0
            val pnt = if (geitenLimiet > 0 && geiten <= geitenLimiet) geiten else 0
            if (i < totalScores.size) {
                if (isPerSpelMode) {
                    totalScores[i] = pnt
                } else {
                    totalScores[i] += pnt
                }
            }
        }

        val maxScore = (0 until playerCount).maxOfOrNull { totalScores.getOrNull(it) ?: 0 } ?: 0
        val winnerIndex = (0 until playerCount).firstOrNull { (totalScores.getOrNull(it) ?: 0) == maxScore } ?: 0
        val winnerName = names.getOrNull(winnerIndex) ?: "Speler 1"

        val detailedScores = names.mapIndexed { idx, name ->
            val score = totalScores.getOrNull(idx) ?: 0
            PlayerScore(
                playerName = name,
                score = score,
                isWinner = (name == winnerName)
            )
        }

        scoreManager.saveGame(
            gameName = "Bokken Schieten",
            winner = winnerName,
            playerScores = detailedScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = detailedScores
    }

    fun resetGame() {
        currentRound = 1
        geitenLimiet = 0
        repeat(4) { idx -> heuvelKaarten[idx] = 0 }
        for (i in 0 until totalScores.size) totalScores[i] = 0
        for (i in 0 until geitenDezeRonde.size) geitenDezeRonde[i] = 0
        roundHistory.clear()
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm presenteren als klaar
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "Bokken Schieten",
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
                        GameLogoImage(gameType = GameType.BOKKEN_SCHIETEN, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("Bokken Schieten", fontWeight = FontWeight.Bold)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = { showWieHeeftGelijkDialog = true }) {
                        Icon(Icons.Default.HelpOutline, contentDescription = "Regels & FAQ")
                    }
                    if (isGameStarted) {
                        if (!isPerSpelMode) {
                            IconButton(onClick = { showPuntenWijzigenDialog = true }) {
                                Icon(Icons.Default.Edit, contentDescription = "Tussenstand Aanpassen")
                            }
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
                        text = "999 Games • Slagenspel met geiten en de heuvel",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Aantal Spelers (3 t/m 6)
                item {
                    Text("Aantal Spelers (3 tot 6)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        (3..6).forEach { count ->
                            val isSelected = playerCount == count
                            OutlinedButton(
                                onClick = { playerCount = count },
                                modifier = Modifier.weight(1f),
                                colors = ButtonDefaults.outlinedButtonColors(
                                    containerColor = if (isSelected) SuccessGreen else Color.Transparent,
                                    contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                ),
                                border = ButtonDefaults.outlinedButtonBorder.copy(
                                    brush = androidx.compose.ui.graphics.SolidColor(
                                        if (isSelected) SuccessGreen else MaterialTheme.colorScheme.outline
                                    )
                                )
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Spelmodus: Per spel vs Aantal rondes
                item {
                    Text("Spelmodus", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = isPerSpelMode,
                            onClick = { isPerSpelMode = true },
                            label = { Text("Per spel") },
                            modifier = Modifier.weight(1f)
                        )
                        FilterChip(
                            selected = !isPerSpelMode,
                            onClick = { isPerSpelMode = false },
                            label = { Text("Aantal rondes") },
                            modifier = Modifier.weight(1f)
                        )
                    }
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = if (isPerSpelMode) "1 spel zonder rondes: wie het dichtst bij de geitenlimiet zit zonder eroverheen te gaan, wint."
                        else "Speel meerdere rondes en verzamel de hoogste totaalscore.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Aantal Rondes (alleen bij modus Aantal rondes)
                if (!isPerSpelMode) {
                    item {
                        Text("Aantal Rondes", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Spacer(modifier = Modifier.height(8.dp))
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf(3, 4, 5, 6).forEach { r ->
                                val isSelected = selectedMultiRounds == r
                                OutlinedButton(
                                    onClick = { selectedMultiRounds = r },
                                    modifier = Modifier.weight(1f),
                                    colors = ButtonDefaults.outlinedButtonColors(
                                        containerColor = if (isSelected) SuccessGreen else Color.Transparent,
                                        contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                    )
                                ) {
                                    Text("$r r.")
                                }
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
                            Text("Wie begint?", color = SuccessGreen, fontWeight = FontWeight.Bold)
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
                            while (geitenDezeRonde.size < playerCount) geitenDezeRonde.add(0)
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen),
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

            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // Heuvel & Ronde Header Card
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f))
                    ) {
                        Column(modifier = Modifier.padding(16.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(
                                        if (isPerSpelMode) "Los spel" else "Ronde $currentRound van $targetRounds",
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 18.sp
                                    )
                                    Text(
                                        if (isPerSpelMode) "Dichtst bij geitenlimiet wint" else "Slag 1-4 bepalen de Heuvel (geitenlimiet)",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                                Surface(
                                    color = SuccessGreen,
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Text(
                                        "Max $geitenLimiet 🐐",
                                        color = Color.White,
                                        fontWeight = FontWeight.Bold,
                                        modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                        fontSize = 14.sp
                                    )
                                }
                            }

                            Spacer(modifier = Modifier.height(14.dp))

                            // 4 losse heuvelkaarten in een ruim 2x2 grid met grote knoppen
                            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                listOf(0 to 1, 2 to 3).forEach { (leftIdx, rightIdx) ->
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                                    ) {
                                        listOf(leftIdx, rightIdx).forEach { idx ->
                                            val cardVal = heuvelKaarten[idx]
                                            Surface(
                                                modifier = Modifier.weight(1f),
                                                shape = RoundedCornerShape(12.dp),
                                                color = MaterialTheme.colorScheme.surface
                                            ) {
                                                Column(
                                                    modifier = Modifier.padding(10.dp),
                                                    horizontalAlignment = Alignment.CenterHorizontally,
                                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                                ) {
                                                    Text(
                                                        "Heuvelkaart ${idx + 1}",
                                                        fontSize = 12.sp,
                                                        fontWeight = FontWeight.SemiBold,
                                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                                    )
                                                    Row(
                                                        modifier = Modifier.fillMaxWidth(),
                                                        horizontalArrangement = Arrangement.SpaceBetween,
                                                        verticalAlignment = Alignment.CenterVertically
                                                    ) {
                                                        FilledTonalIconButton(
                                                            onClick = {
                                                                if (cardVal > 0) {
                                                                    heuvelKaarten[idx] = cardVal - 1
                                                                    geitenLimiet = heuvelKaarten.sum()
                                                                    soundManager.playTick()
                                                                    saveActiveSession()
                                                                }
                                                            },
                                                            enabled = cardVal > 0,
                                                            modifier = Modifier.size(44.dp),
                                                            shape = RoundedCornerShape(12.dp)
                                                        ) {
                                                            Icon(Icons.Default.Remove, contentDescription = "Min")
                                                        }

                                                        Text(
                                                            "$cardVal",
                                                            fontSize = 22.sp,
                                                            fontWeight = FontWeight.ExtraBold
                                                        )

                                                        FilledIconButton(
                                                            onClick = {
                                                                if (cardVal < 20) {
                                                                    heuvelKaarten[idx] = cardVal + 1
                                                                    geitenLimiet = heuvelKaarten.sum()
                                                                    soundManager.playTick()
                                                                    saveActiveSession()
                                                                }
                                                            },
                                                            enabled = cardVal < 20,
                                                            modifier = Modifier.size(44.dp),
                                                            shape = RoundedCornerShape(12.dp),
                                                            colors = IconButtonDefaults.filledIconButtonColors(
                                                                containerColor = SuccessGreen,
                                                                contentColor = Color.White
                                                            )
                                                        ) {
                                                            Icon(Icons.Default.Add, contentDescription = "Plus")
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Geiten invoer per speler
                item {
                    Text("Geiten Verzameld Deze Ronde", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                }

                itemsIndexed(names) { index, speler ->
                    val geiten = geitenDezeRonde.getOrNull(index) ?: 0
                    val isBok = geitenLimiet > 0 && geiten > geitenLimiet
                    val totaal = totalScores.getOrNull(index) ?: 0
                    val redButtonColor = Color(0xFFE53935)

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(
                            containerColor = if (isBok) MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.35f)
                            else MaterialTheme.colorScheme.surface
                        ),
                        border = androidx.compose.foundation.BorderStroke(
                            1.dp,
                            if (isBok) MaterialTheme.colorScheme.error.copy(alpha = 0.5f) else SuccessGreen.copy(alpha = 0.25f)
                        )
                    ) {
                        Column(modifier = Modifier.padding(14.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Column {
                                    Text(speler, fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    if (!isPerSpelMode) {
                                        Text("Totaalscore: $totaal pnt", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                    }
                                }

                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    if (isBok) {
                                        Surface(
                                            color = MaterialTheme.colorScheme.error,
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(
                                                "💥 Bok! (0 pnt)",
                                                color = Color.White,
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                                            )
                                        }
                                    } else if (geiten > 0 && geitenLimiet == 0) {
                                        Surface(
                                            color = AccentOrange.copy(alpha = 0.15f),
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(
                                                "🏔️ Vul heuvel in",
                                                color = AccentOrange,
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                                            )
                                        }
                                    } else if (geiten > 0 && isPerSpelMode) {
                                        val verschil = geitenLimiet - geiten
                                        Surface(
                                            color = SuccessGreen.copy(alpha = 0.15f),
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(
                                                if (verschil == 0) "🎯 Exact!" else "✅ -$verschil onder",
                                                color = SuccessGreen,
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                                            )
                                        }
                                    } else {
                                        Surface(
                                            color = SuccessGreen.copy(alpha = 0.15f),
                                            shape = RoundedCornerShape(6.dp)
                                        ) {
                                            Text(
                                                "✅ +$geiten pnt",
                                                color = SuccessGreen,
                                                fontSize = 11.sp,
                                                fontWeight = FontWeight.Bold,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 3.dp)
                                            )
                                        }
                                    }

                                    Text(
                                        "🐐 $geiten",
                                        fontWeight = FontWeight.ExtraBold,
                                        fontSize = 20.sp,
                                        color = if (isBok) MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.onSurface
                                    )
                                }
                            }

                            Spacer(modifier = Modifier.height(12.dp))

                            // Knoppen balk (-5, -1 in rood; +1, +5 in groen)
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Button(
                                    onClick = {
                                        if (index < geitenDezeRonde.size && geiten > 0) {
                                            geitenDezeRonde[index] = maxOf(0, geiten - 5)
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = geiten > 0,
                                    modifier = Modifier.weight(1f).height(40.dp),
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
                                        if (index < geitenDezeRonde.size && geiten > 0) {
                                            geitenDezeRonde[index] = geiten - 1
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    enabled = geiten > 0,
                                    modifier = Modifier.weight(1f).height(40.dp),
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
                                        if (index < geitenDezeRonde.size) {
                                            geitenDezeRonde[index] = geiten + 1
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f).height(40.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(0.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = SuccessGreen,
                                        contentColor = Color.White
                                    )
                                ) {
                                    Text("+1", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                }

                                Button(
                                    onClick = {
                                        if (index < geitenDezeRonde.size) {
                                            geitenDezeRonde[index] = geiten + 5
                                            soundManager.playTick()
                                            saveActiveSession()
                                        }
                                    },
                                    modifier = Modifier.weight(1f).height(40.dp),
                                    shape = RoundedCornerShape(8.dp),
                                    contentPadding = PaddingValues(0.dp),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = SuccessGreen.copy(alpha = 0.85f),
                                        contentColor = Color.White
                                    )
                                ) {
                                    Text("+5", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                }
                            }
                        }
                    }
                }

                // Tussenstand Leaderboard
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        if (isPerSpelMode) "Stand (dichtst bij limiet)" else "Tussenstand",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                    Spacer(modifier = Modifier.height(6.dp))

                    val liveScores = names.indices.map { i ->
                        if (isPerSpelMode) {
                            val g = geitenDezeRonde.getOrNull(i) ?: 0
                            if (geitenLimiet > 0 && g <= geitenLimiet) g else 0
                        } else {
                            totalScores.getOrNull(i) ?: 0
                        }
                    }
                    val ranked = names.indices.sortedByDescending { liveScores[it] }
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            ranked.forEachIndexed { rank, pIdx ->
                                val speler = names[pIdx]
                                val score = liveScores[pIdx]
                                val geiten = geitenDezeRonde.getOrNull(pIdx) ?: 0
                                val isBok = isPerSpelMode && geitenLimiet > 0 && geiten > geitenLimiet
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(
                                            if (rank == 0 && score > 0) SuccessGreen.copy(alpha = 0.12f) else Color.Transparent,
                                            RoundedCornerShape(6.dp)
                                        )
                                        .padding(horizontal = 8.dp, vertical = 6.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text("${rank + 1}.", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text(speler, fontWeight = if (rank == 0 && score > 0) FontWeight.Bold else FontWeight.Normal)
                                        if (rank == 0 && score > 0) {
                                            Spacer(modifier = Modifier.width(4.dp))
                                            Text("👑", fontSize = 12.sp)
                                        }
                                    }
                                    if (isPerSpelMode) {
                                        if (isBok) {
                                            Text("💥 Bok (0)", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.error)
                                        } else if (geitenLimiet > 0 && score > 0) {
                                            val verschil = geitenLimiet - score
                                            Text(
                                                if (verschil == 0) "$score 🐐 (exact!)" else "$score 🐐 (-$verschil)",
                                                fontWeight = FontWeight.Bold,
                                                color = if (rank == 0) SuccessGreen else MaterialTheme.colorScheme.onSurface
                                            )
                                        } else {
                                            Text("$score 🐐", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        }
                                    } else {
                                        Text("$score pnt", fontWeight = FontWeight.Bold, color = SuccessGreen)
                                    }
                                }
                            }
                        }
                    }
                }

                // Ronde Voltooien / Spel Afronden Knop
                item {
                    Spacer(modifier = Modifier.height(8.dp))
                    Button(
                        onClick = {
                            if (currentRound >= targetRounds) {
                                finishGame()
                            } else {
                                completeRound()
                            }
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(
                            if (currentRound >= targetRounds) Icons.Default.CheckCircle else Icons.Default.ArrowForward,
                            contentDescription = null
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(
                            if (currentRound >= targetRounds) "Spel Afronden" else "Ronde $currentRound Voltooien",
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
            initialGameFilter = "Bokken Schieten",
            onDismiss = { showWieHeeftGelijkDialog = false }
        )
    }

    // Reset Spel Dialog
    if (showResetDialog) {
        AlertDialog(
            onDismissRequest = { showResetDialog = false },
            title = { Text("Spel Resetten?") },
            text = { Text("Weet je zeker dat je alle scores en rondes wilt wissen?") },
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
                    if (i < totalScores.size) totalScores[i] = updated[i]
                }
                saveActiveSession()
                showPuntenWijzigenDialog = false
            },
            onDismiss = { showPuntenWijzigenDialog = false }
        )
    }
}
