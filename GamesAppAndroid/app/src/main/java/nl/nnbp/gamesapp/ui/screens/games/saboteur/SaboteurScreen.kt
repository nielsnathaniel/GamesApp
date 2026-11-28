package nl.nnbp.gamesapp.ui.screens.games.saboteur

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.rememberScrollState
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
import androidx.compose.ui.window.Dialog
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.games.SnelleEindscoreScreen
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue

data class SaboteurRondeRecord(
    val ronde: Int,
    val winnaarTeam: String,
    val rollen: List<String>,
    val klompjesPerSpeler: List<Int>
)

fun getSaboteurRoleDistribution(players: Int): Pair<Int, Int> {
    return when (players) {
        3 -> Pair(3, 1)
        4 -> Pair(4, 1)
        5 -> Pair(4, 2)
        6 -> Pair(5, 2)
        7 -> Pair(5, 3)
        8 -> Pair(6, 3)
        9 -> Pair(7, 3)
        10 -> Pair(7, 4)
        else -> Pair(maxOf(1, players - 1), 1)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SaboteurScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName.equals("Saboteur", ignoreCase = true)

    // Setup state
    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var inputMode by remember { mutableStateOf("live") } // "live" of "snel"
    var playerCount by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.size
            else 5
        )
    }
    var targetRounds by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["doelRondes"]?.toIntOrNull() ?: 3
            else 3
        )
    }
    val playerNames = remember {
        val list = mutableStateListOf<String>()
        if (isResumeActive && session != null) {
            list.addAll(session.playerNames)
        } else {
            repeat(10) { list.add("") }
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
    var roundWinnerTeam by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.stateData["winnaarTeam"] ?: "Goudzoekers"
            else "Goudzoekers"
        )
    }
    val playerRoles = remember {
        val list = mutableStateListOf<String>()
        if (isResumeActive && session != null) {
            val roles = session.stateData["rollenDezeRonde"]?.split(",")
            if (roles != null && roles.size == session.playerNames.size) {
                list.addAll(roles)
            } else {
                repeat(session.playerNames.size) { list.add("Goudzoeker") }
            }
        } else {
            repeat(10) { list.add("Goudzoeker") }
        }
        list
    }
    val klompjesDezeRonde = remember {
        val list = mutableStateListOf<Int>()
        if (isResumeActive && session != null) {
            val saved = session.stateData["klompjesDezeRonde"]?.split(",")?.mapNotNull { it.toIntOrNull() }
            if (saved != null && saved.size == session.playerNames.size) {
                list.addAll(saved)
            } else {
                repeat(session.playerNames.size) { list.add(0) }
            }
        } else {
            repeat(10) { list.add(0) }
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
            repeat(10) { list.add(0) }
        }
        list
    }
    val roundHistory = remember { mutableStateListOf<SaboteurRondeRecord>() }

    // Dialogs & Sheets
    var showStartspelerDialog by remember { mutableStateOf(false) }
    var showWieHeeftGelijkDialog by remember { mutableStateOf(false) }
    var showPassAndPlayDialog by remember { mutableStateOf(false) }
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
            "winnaarTeam" to roundWinnerTeam,
            "totaleScores" to totalScores.take(playerCount).joinToString(","),
            "klompjesDezeRonde" to klompjesDezeRonde.take(playerCount).joinToString(","),
            "rollenDezeRonde" to playerRoles.take(playerCount).joinToString(",")
        )
        activeGameManager.saveActiveGame(
            gameName = "Saboteur",
            playerNames = names,
            currentRound = currentRound,
            summary = "Ronde $currentRound/$targetRounds • $roundWinnerTeam",
            state = data
        )
    }

    fun applyOfficialSaboteurReward() {
        val sabCount = (0 until playerCount).count { playerRoles.getOrNull(it) == "Saboteur" }
        val reward = when (sabCount) {
            1 -> 4
            2, 3 -> 3
            4 -> 2
            else -> if (sabCount > 0) 2 else 0
        }
        for (i in 0 until playerCount) {
            if (playerRoles.getOrNull(i) == "Saboteur") {
                if (i < klompjesDezeRonde.size) klompjesDezeRonde[i] = reward
            } else {
                if (i < klompjesDezeRonde.size) klompjesDezeRonde[i] = 0
            }
        }
        soundManager.playTick()
        saveActiveSession()
    }

    fun completeRound() {
        val names = activeNames()
        for (i in 0 until playerCount) {
            val k = klompjesDezeRonde.getOrNull(i) ?: 0
            if (i < totalScores.size) {
                totalScores[i] += k
            }
        }

        roundHistory.add(
            SaboteurRondeRecord(
                ronde = currentRound,
                winnaarTeam = roundWinnerTeam,
                rollen = playerRoles.take(playerCount).toList(),
                klompjesPerSpeler = klompjesDezeRonde.take(playerCount).toList()
            )
        )

        currentRound += 1
        for (i in 0 until playerCount) {
            if (i < klompjesDezeRonde.size) klompjesDezeRonde[i] = 0
            if (i < playerRoles.size) playerRoles[i] = "Goudzoeker"
        }
        roundWinnerTeam = "Goudzoekers"

        soundManager.playTick()
        saveActiveSession()
    }

    fun finishGame() {
        val names = activeNames()
        // Laatste ronde meetellen
        for (i in 0 until playerCount) {
            val k = klompjesDezeRonde.getOrNull(i) ?: 0
            if (i < totalScores.size) {
                totalScores[i] += k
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
            gameName = "Saboteur",
            winner = winnerName,
            playerScores = detailedScores
        )
        soundManager.playBalzakSuccess()
        activeGameManager.clearActiveGame()
        winnerPlayerScores = detailedScores
    }

    fun resetGame() {
        currentRound = 1
        roundWinnerTeam = "Goudzoekers"
        for (i in 0 until totalScores.size) totalScores[i] = 0
        for (i in 0 until klompjesDezeRonde.size) klompjesDezeRonde[i] = 0
        for (i in 0 until playerRoles.size) playerRoles[i] = "Goudzoeker"
        roundHistory.clear()
        activeGameManager.clearActiveGame()
    }

    // Winnaar scherm presenteren als klaar
    if (winnerPlayerScores != null) {
        val scores = winnerPlayerScores!!
        val winner = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"
        WinnaarScreen(
            gameName = "Saboteur",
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

    // Snelle Eindscore modus
    if (isGameStarted && inputMode == "snel") {
        SnelleEindscoreScreen(
            gameName = "Saboteur",
            playerNames = activeNames(),
            onNavigateBack = { isGameStarted = false },
            isLowestScoreWins = false
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = GameType.SABOTEUR, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(10.dp))
                        Text("Saboteur", fontWeight = FontWeight.Bold)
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
                        text = "999 Games • Goudzoekers graven naar de schat vs. Saboteurs",
                        style = MaterialTheme.typography.bodyMedium,
                        color = MaterialTheme.colorScheme.onSurfaceVariant
                    )
                }

                // Speelwijze Kiezer
                item {
                    Text("Speelwijze", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilterChip(
                            selected = inputMode == "live",
                            onClick = { inputMode = "live" },
                            label = { Text("Ronde voor ronde (3)") },
                            leadingIcon = { Icon(Icons.Default.PlayCircle, contentDescription = null, modifier = Modifier.size(18.dp)) },
                            modifier = Modifier.weight(1f)
                        )
                        FilterChip(
                            selected = inputMode == "snel",
                            onClick = { inputMode = "snel" },
                            label = { Text("Snelle eindscore") },
                            leadingIcon = { Icon(Icons.Default.Bolt, contentDescription = null, modifier = Modifier.size(18.dp)) },
                            modifier = Modifier.weight(1f)
                        )
                    }
                }

                // Aantal Spelers (3 t/m 10)
                item {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Aantal Spelers (3 tot 10)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                        Text("$playerCount spelers", color = AccentOrange, fontWeight = FontWeight.Bold)
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .horizontalScroll(rememberScrollState()),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        (3..10).forEach { count ->
                            val isSelected = playerCount == count
                            OutlinedButton(
                                onClick = { playerCount = count },
                                colors = ButtonDefaults.outlinedButtonColors(
                                    containerColor = if (isSelected) AccentOrange else Color.Transparent,
                                    contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                ),
                                border = ButtonDefaults.outlinedButtonBorder.copy(
                                    brush = androidx.compose.ui.graphics.SolidColor(
                                        if (isSelected) AccentOrange else MaterialTheme.colorScheme.outline
                                    )
                                )
                            ) {
                                Text("$count", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }

                // Aantal Rondes (Live)
                if (inputMode == "live") {
                    item {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Text("Aantal Rondes", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Text("Standaard: 3", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                        Spacer(modifier = Modifier.height(8.dp))
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            listOf(1, 2, 3, 4, 5).forEach { r ->
                                val isSelected = targetRounds == r
                                OutlinedButton(
                                    onClick = { targetRounds = r },
                                    modifier = Modifier.weight(1f),
                                    colors = ButtonDefaults.outlinedButtonColors(
                                        containerColor = if (isSelected) AccentOrange else Color.Transparent,
                                        contentColor = if (isSelected) Color.White else MaterialTheme.colorScheme.onSurface
                                    )
                                ) {
                                    Text("$r r.")
                                }
                            }
                        }
                    }
                }

                // Officiële Rolverdeling Spiekbriefje
                item {
                    val dist = getSaboteurRoleDistribution(playerCount)
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.5f))
                    ) {
                        Column(modifier = Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Text(
                                "Rolverdeling bij $playerCount Spelers",
                                fontWeight = FontWeight.Bold,
                                fontSize = 14.sp
                            )
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text("🪙 ${dist.first} Goudzoekers", fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = AccentOrange)
                                Text("⛏️ ${dist.second} Saboteurs", fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = MaterialTheme.colorScheme.error)
                            }
                            Text(
                                "Tip: 1 rolkaart wordt gedekt opzij gelegd. Niemand weet zeker hoeveel saboteurs er precies in het spel zitten!",
                                fontSize = 11.sp,
                                color = MaterialTheme.colorScheme.onSurfaceVariant
                            )
                        }
                    }
                }

                // Pass & Play Rollen Uitdelen knop
                item {
                    Button(
                        onClick = { showPassAndPlayDialog = true },
                        modifier = Modifier.fillMaxWidth(),
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange.copy(alpha = 0.15f)),
                        shape = RoundedCornerShape(10.dp)
                    ) {
                        Icon(Icons.Default.VisibilityOff, contentDescription = null, tint = AccentOrange)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Geheime Rollen Uitdelen (Pass & Play)", color = AccentOrange, fontWeight = FontWeight.Bold)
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
                            Text("Wie begint?", color = AccentOrange, fontWeight = FontWeight.Bold)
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
                            while (klompjesDezeRonde.size < playerCount) klompjesDezeRonde.add(0)
                            while (playerRoles.size < playerCount) playerRoles.add("Goudzoeker")
                            isGameStarted = true
                            saveActiveSession()
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange),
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
                // Header: Ronde & Winnaar Team Kiezer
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
                                        "Ronde $currentRound van $targetRounds",
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 18.sp
                                    )
                                    Text(
                                        "Wie wint deze ronde?",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurfaceVariant
                                    )
                                }
                                Text("⛏️ 🪙", fontSize = 24.sp)
                            }

                            Spacer(modifier = Modifier.height(12.dp))

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Button(
                                    onClick = {
                                        roundWinnerTeam = "Goudzoekers"
                                        soundManager.playTick()
                                        saveActiveSession()
                                    },
                                    modifier = Modifier.weight(1f),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = if (roundWinnerTeam == "Goudzoekers") AccentOrange else MaterialTheme.colorScheme.surface
                                    )
                                ) {
                                    Text("🪙 Goudzoekers", color = if (roundWinnerTeam == "Goudzoekers") Color.White else MaterialTheme.colorScheme.onSurface)
                                }

                                Button(
                                    onClick = {
                                        roundWinnerTeam = "Saboteurs"
                                        soundManager.playTick()
                                        saveActiveSession()
                                    },
                                    modifier = Modifier.weight(1f),
                                    colors = ButtonDefaults.buttonColors(
                                        containerColor = if (roundWinnerTeam == "Saboteurs") MaterialTheme.colorScheme.error else MaterialTheme.colorScheme.surface
                                    )
                                ) {
                                    Text("⛏️ Saboteurs", color = if (roundWinnerTeam == "Saboteurs") Color.White else MaterialTheme.colorScheme.onSurface)
                                }
                            }

                            if (roundWinnerTeam == "Saboteurs") {
                                Spacer(modifier = Modifier.height(10.dp))
                                Button(
                                    onClick = { applyOfficialSaboteurReward() },
                                    modifier = Modifier.fillMaxWidth(),
                                    colors = ButtonDefaults.buttonColors(containerColor = MaterialTheme.colorScheme.error.copy(alpha = 0.15f)),
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Icon(Icons.Default.AutoAwesome, contentDescription = null, tint = MaterialTheme.colorScheme.error, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(6.dp))
                                    Text(
                                        "Ken officiële saboteur-beloning toe",
                                        color = MaterialTheme.colorScheme.error,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                }
                            }
                        }
                    }
                }

                // Spelers lijst met rol en klompjes
                item {
                    Text("Klompjes Deze Ronde", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                }

                itemsIndexed(names) { index, speler ->
                    val rol = playerRoles.getOrNull(index) ?: "Goudzoeker"
                    val isSab = rol == "Saboteur"
                    val klompjes = klompjesDezeRonde.getOrNull(index) ?: 0
                    val totaal = totalScores.getOrNull(index) ?: 0

                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(
                            containerColor = if (isSab) MaterialTheme.colorScheme.errorContainer.copy(alpha = 0.25f)
                            else MaterialTheme.colorScheme.surface
                        ),
                        border = androidx.compose.foundation.BorderStroke(
                            1.dp,
                            if (isSab) MaterialTheme.colorScheme.error.copy(alpha = 0.4f) else AccentOrange.copy(alpha = 0.25f)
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
                                    Text("Totaal: $totaal 🪙", fontSize = 12.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                }

                                // Rol toggle badge
                                Surface(
                                    modifier = Modifier.clickable {
                                        playerRoles[index] = if (isSab) "Goudzoeker" else "Saboteur"
                                        soundManager.playTick()
                                        saveActiveSession()
                                    },
                                    color = if (isSab) MaterialTheme.colorScheme.error.copy(alpha = 0.2f) else AccentOrange.copy(alpha = 0.15f),
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Text(
                                        text = if (isSab) "⛏️ Saboteur" else "🪙 Goudzoeker",
                                        color = if (isSab) MaterialTheme.colorScheme.error else AccentOrange,
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 12.sp,
                                        modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                                    )
                                }
                            }

                            Spacer(modifier = Modifier.height(10.dp))

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                // Snelknoppen +1, +2, +3
                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    listOf(1, 2, 3).forEach { v ->
                                        FilledTonalButton(
                                            onClick = {
                                                if (index < klompjesDezeRonde.size) {
                                                    klompjesDezeRonde[index] = v
                                                    soundManager.playTick()
                                                    saveActiveSession()
                                                }
                                            },
                                            modifier = Modifier.size(width = 44.dp, height = 32.dp),
                                            contentPadding = PaddingValues(0.dp)
                                        ) {
                                            Text("+$v", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }
                                }

                                // Stepper
                                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    IconButton(
                                        onClick = {
                                            if (klompjes > 0 && index < klompjesDezeRonde.size) {
                                                klompjesDezeRonde[index] = klompjes - 1
                                                soundManager.playTick()
                                                saveActiveSession()
                                            }
                                        }
                                    ) {
                                        Icon(Icons.Default.RemoveCircleOutline, contentDescription = "Min")
                                    }

                                    Text(
                                        "$klompjes",
                                        fontWeight = FontWeight.Bold,
                                        fontSize = 16.sp,
                                        modifier = Modifier.widthIn(min = 20.dp)
                                    )

                                    IconButton(
                                        onClick = {
                                            if (index < klompjesDezeRonde.size) {
                                                klompjesDezeRonde[index] = klompjes + 1
                                                soundManager.playTick()
                                                saveActiveSession()
                                            }
                                        }
                                    ) {
                                        Icon(Icons.Default.AddCircleOutline, contentDescription = "Plus", tint = AccentOrange)
                                    }
                                }
                            }
                        }
                    }
                }

                // Tussenstand Leaderboard
                item {
                    Spacer(modifier = Modifier.height(4.dp))
                    Text("Tussenstand (Goudklompjes)", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                    Spacer(modifier = Modifier.height(6.dp))

                    val ranked = names.indices.sortedByDescending { totalScores.getOrNull(it) ?: 0 }
                    Card(
                        modifier = Modifier.fillMaxWidth(),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            ranked.forEachIndexed { rank, pIdx ->
                                val speler = names[pIdx]
                                val score = totalScores.getOrNull(pIdx) ?: 0
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .background(
                                            if (rank == 0) AccentOrange.copy(alpha = 0.12f) else Color.Transparent,
                                            RoundedCornerShape(6.dp)
                                        )
                                        .padding(horizontal = 8.dp, vertical = 6.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Text("${rank + 1}.", fontWeight = FontWeight.Bold, color = MaterialTheme.colorScheme.onSurfaceVariant)
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text(speler, fontWeight = if (rank == 0) FontWeight.Bold else FontWeight.Normal)
                                        if (rank == 0 && score > 0) {
                                            Spacer(modifier = Modifier.width(4.dp))
                                            Text("👑", fontSize = 12.sp)
                                        }
                                    }
                                    Text("$score 🪙", fontWeight = FontWeight.Bold, color = AccentOrange)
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
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange),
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

    // Pass & Play Rollen Uitdelen Dialog
    if (showPassAndPlayDialog) {
        val names = activeNames()
        val dist = getSaboteurRoleDistribution(names.size)
        val shuffledRoles = remember {
            val list = mutableListOf<String>()
            repeat(dist.first) { list.add("Goudzoeker") }
            repeat(dist.second) { list.add("Saboteur") }
            list.shuffle()
            list.take(names.size)
        }
        var currentPIdx by remember { mutableStateOf(0) }
        var isRoleRevealed by remember { mutableStateOf(false) }

        Dialog(onDismissRequest = { showPassAndPlayDialog = false }) {
            Card(
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(16.dp)
            ) {
                Column(
                    modifier = Modifier.padding(20.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    if (currentPIdx < names.size) {
                        val speler = names[currentPIdx]
                        val rol = shuffledRoles.getOrNull(currentPIdx) ?: "Goudzoeker"
                        val isSab = rol == "Saboteur"

                        Text("Geef de telefoon aan:", fontSize = 13.sp, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        Text(speler, fontWeight = FontWeight.Bold, fontSize = 22.sp, color = AccentOrange)

                        Card(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(160.dp)
                                .clickable { isRoleRevealed = !isRoleRevealed },
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                                if (isRoleRevealed) {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text(if (isSab) "⛏️" else "🪙", fontSize = 48.sp)
                                        Spacer(modifier = Modifier.height(4.dp))
                                        Text(
                                            rol,
                                            fontWeight = FontWeight.Bold,
                                            fontSize = 20.sp,
                                            color = if (isSab) MaterialTheme.colorScheme.error else AccentOrange
                                        )
                                        Text(
                                            if (isSab) "Verhinder dat de schat bereikt wordt!" else "Graaf naar het goud!",
                                            fontSize = 11.sp,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant
                                        )
                                    }
                                } else {
                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Icon(Icons.Default.VisibilityOff, contentDescription = null, tint = AccentOrange, modifier = Modifier.size(40.dp))
                                        Spacer(modifier = Modifier.height(4.dp))
                                        Text("Tik om je geheime rol te zien", fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
                                    }
                                }
                            }
                        }

                        Button(
                            onClick = {
                                isRoleRevealed = false
                                currentPIdx += 1
                            },
                            modifier = Modifier.fillMaxWidth(),
                            colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                        ) {
                            Text(if (currentPIdx == names.size - 1) "Alle Rollen Bekeken" else "Volgende Speler")
                        }
                    } else {
                        Text("🎉", fontSize = 48.sp)
                        Text("Iedereen kent zijn geheime rol!", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                        Text(
                            "Begin met de ronde en ontdek wie de saboteurs zijn!",
                            fontSize = 13.sp,
                            color = MaterialTheme.colorScheme.onSurfaceVariant
                        )
                        Button(
                            onClick = { showPassAndPlayDialog = false },
                            modifier = Modifier.fillMaxWidth(),
                            colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                        ) {
                            Text("Start de Ronde")
                        }
                    }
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
            initialGameFilter = "Saboteur",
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
