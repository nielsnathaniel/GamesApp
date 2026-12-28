package nl.nnbp.gamesapp.ui.screens.games.regenwormen

import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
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
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.Player
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.games.SnelleEindscoreScreen
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.SuccessGreen
import nl.nnbp.gamesapp.ui.theme.WarningRed

val playerPalette = listOf(
    Color(0xFF29B6F6), // Sky Blue
    Color(0xFFFF7043), // Coral Orange
    Color(0xFFAB47BC), // Purple
    Color(0xFF66BB6A), // Green
    Color(0xFFEC407A), // Pink
    Color(0xFF26C6DA), // Cyan
    Color(0xFFFFCA28)  // Amber
)

fun getStoneWorms(stone: Int): Int = when (stone) {
    11, 13 -> 1
    in 21..24 -> 1
    in 25..28 -> 2
    in 29..32 -> 3
    in 33..36 -> 4
    else -> 0
}

private data class RegenwormenSpecialist(
    val id: String,
    val emoji: String,
    val shortName: String,
    val name: String,
    val startStone: Int,
    val power: String
)

private val regenwormenSpecialists = listOf(
    RegenwormenSpecialist("worm", "🪱", "Blik", "Ingeblikte worm", 11, "Telt als worm (5 pt) zonder gegooide worm"),
    RegenwormenSpecialist("kloek", "🐔", "Kloek", "Kloek", 21, "Beschermt bovenste steen bij stelen & mislukt"),
    RegenwormenSpecialist("raaf", "🐦‍⬛", "Raaf", "Raaf", 23, "Geeft +1 🪱 fiche & vliegt naar vrije steen"),
    RegenwormenSpecialist("wezel", "🦡", "Wezel", "Wezel", 25, "1× per beurt alle stenen hergooien"),
    RegenwormenSpecialist("goud", "🎲", "Goud", "Gouden steen", 27, "Extra 9e dobbelsteen (3× worm, 3× 1)")
)

private fun defaultSpecialistStones(): Map<String, Int> = mapOf(
    "worm" to 11,
    "kloek" to 21,
    "raaf" to 23,
    "wezel" to 25,
    "goud" to 27
)

data class RegenwormenTurnRecord(
    val turn: Int,
    val player: String,
    val description: String,
    val tableStones: List<Int>,
    val playerStacks: List<List<Int>>
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RegenwormenScreen(
    onNavigateBack: () -> Unit,
    autoResume: Boolean = false
) {
    val scoreManager = remember { ScoreManager.getInstance() }
    val activeGameManager = remember { ActiveGameManager.getInstance() }
    val haptic = LocalHapticFeedback.current

    val session = remember { activeGameManager.activeSession.value }
    val isResumeActive = autoResume && session != null && session.gameName == "Regenwormen"

    var isGameStarted by remember { mutableStateOf(isResumeActive) }
    var selectedPlayerNames by remember {
        mutableStateOf(
            if (isResumeActive && session != null) session.playerNames.toMutableList()
            else mutableListOf<String>()
        )
    }
    var selectedPlayerCount by remember { mutableIntStateOf(3) }
    var gameMode by remember { mutableStateOf("beurt") } // "beurt", "stenen", "snel"
    var useExpansion by remember { mutableStateOf(false) } // Optioneel: Regenwormen Extra
    var showTafelschikkingDialog by remember { mutableStateOf(false) }

    // Quick score screen navigation
    var startQuickScoreGame by remember { mutableStateOf(false) }
    if (startQuickScoreGame) {
        SnelleEindscoreScreen(
            gameName = "Regenwormen",
            playerNames = selectedPlayerNames,
            isLowestScoreWins = false,
            scoreUnit = "wormen",
            onNavigateBack = { startQuickScoreGame = false }
        )
        return
    }

    // In-game states (both for beurt and stenen modes)
    var activePlayerIndex by remember { mutableIntStateOf(0) }
    var turnNumber by remember { mutableIntStateOf(1) }
    var tableStones by remember { mutableStateOf((21..36).toMutableList()) }
    var flippedStones by remember { mutableStateOf(mutableSetOf<Int>()) }
    var playerStacks by remember { mutableStateOf(mutableListOf<MutableList<Int>>()) }
    var raafFiches by remember { mutableStateOf(mutableListOf<Int>()) }
    var specialistOwners by remember { mutableStateOf(mapOf<String, Int>()) }
    var specialistOnStone by remember { mutableStateOf(mapOf<String, Int>()) }
    var moveSpecialistId by remember { mutableStateOf<String?>(null) }
    // (playerIdx, oldSpecId, newSpecId, stoneNumberOrNull, targetStealIdxOrNull)
    var pendingSpecialistChoice by remember { mutableStateOf<List<Any?>?>(null) }
    var pendingKloekAttack by remember { mutableStateOf<Pair<Int, Int>?>(null) } // (targetIdx, protectedStone)
    var selectedAssignPlayerIndex by remember { mutableIntStateOf(0) }
    var turnHistory by remember { mutableStateOf(mutableListOf<RegenwormenTurnRecord>()) }
    var showHistoryDialog by remember { mutableStateOf(false) }
    var showMoveStonesDialog by remember { mutableStateOf(false) }
    var selectedMoveStone by remember { mutableStateOf<Int?>(null) }
    var showMissedRollConfirm by remember { mutableStateOf(false) }
    var pendingTransfer by remember { mutableStateOf<Triple<Int, Int, Int>?>(null) } // stone, from, to
    var statusFeedback by remember { mutableStateOf<String?>(null) }

    var isGameOver by remember { mutableStateOf(false) }
    var winnerPlayer by remember { mutableStateOf<String?>(null) }

    fun calculateWormsFor(index: Int): Int {
        val stack = playerStacks.getOrNull(index) ?: emptyList()
        val stoneWorms = stack.sumOf { getStoneWorms(it) }
        val extraFiches = if (useExpansion) (raafFiches.getOrNull(index) ?: 0) else 0
        return stoneWorms + extraFiches
    }

    fun specialistOn(stone: Int): RegenwormenSpecialist? {
        if (!useExpansion) return null
        return regenwormenSpecialists.firstOrNull { specialistOnStone[it.id] == stone }
    }

    fun specialistOwnedBy(playerIdx: Int): RegenwormenSpecialist? {
        if (!useExpansion) return null
        return regenwormenSpecialists.firstOrNull { it.id != "raaf" && specialistOwners[it.id] == playerIdx }
    }

    fun hasKloek(playerIdx: Int): Boolean = useExpansion && specialistOwners["kloek"] == playerIdx

    fun freeBarbecueStones(excludingId: String? = null): List<Int> {
        val occupied = specialistOnStone.filterKeys { it != excludingId }.values.toSet()
        return tableStones.filter { it !in occupied }.sorted()
    }

    fun placeSpecialistOnLowestFreeStone(id: String): Int? {
        val owners = specialistOwners.toMutableMap()
        owners.remove(id)
        specialistOwners = owners
        val stones = specialistOnStone.toMutableMap()
        val target = freeBarbecueStones(excludingId = id).firstOrNull()
        if (target != null) {
            stones[id] = target
        } else {
            stones.remove(id)
        }
        specialistOnStone = stones
        return target
    }

    fun giveSpecialistToPlayer(id: String, playerIdx: Int): String? {
        val stones = specialistOnStone.toMutableMap()
        stones.remove(id)
        specialistOnStone = stones
        var extraMsg: String? = null
        val currentSpec = specialistOwnedBy(playerIdx)
        if (currentSpec != null && currentSpec.id != id) {
            val backStone = placeSpecialistOnLowestFreeStone(currentSpec.id)
            if (backStone != null) {
                extraMsg = "${currentSpec.emoji} ${currentSpec.name} terug op $backStone"
            }
        }
        val owners = specialistOwners.toMutableMap()
        owners[id] = playerIdx
        specialistOwners = owners
        return extraMsg
    }

    fun saveDraft() {
        if (selectedPlayerNames.isEmpty() || !isGameStarted) return
        val scoreSummary = selectedPlayerNames.indices.joinToString(", ") { "${selectedPlayerNames[it]}:${calculateWormsFor(it)}" }
        val summary = "${selectedPlayerNames.size} spelers${if (useExpansion) " • Extra" else ""} • Stand: $scoreSummary"
        val state = mutableMapOf<String, String>()
        state["turnNumber"] = turnNumber.toString()
        state["activePlayerIndex"] = activePlayerIndex.toString()
        state["gameMode"] = gameMode
        state["useExpansion"] = if (useExpansion) "1" else "0"
        state["tableStones"] = tableStones.joinToString(",")
        state["flippedStones"] = flippedStones.joinToString(",")
        state["raafFiches"] = raafFiches.joinToString(",")
        state["specialistOwners"] = specialistOwners.entries.joinToString(";") { "${it.key}:${it.value}" }
        state["specialistOnStone"] = specialistOnStone.entries.joinToString(";") { "${it.key}:${it.value}" }
        for (i in selectedPlayerNames.indices) {
            state["stack_$i"] = (playerStacks.getOrNull(i) ?: emptyList()).joinToString(",")
        }

        activeGameManager.saveActiveGame(
            gameName = "Regenwormen",
            playerNames = selectedPlayerNames,
            currentRound = turnNumber,
            summary = summary,
            state = state
        )
    }

    LaunchedEffect(isResumeActive) {
        if (isResumeActive && session != null) {
            session.stateData["turnNumber"]?.toIntOrNull()?.let { turnNumber = it }
            session.stateData["activePlayerIndex"]?.toIntOrNull()?.let { activePlayerIndex = it }
            session.stateData["gameMode"]?.let { gameMode = it }
            useExpansion = session.stateData["useExpansion"] == "1"
            session.stateData["tableStones"]?.let { t ->
                tableStones = t.split(",").mapNotNull { it.toIntOrNull() }.toMutableList()
            }
            session.stateData["flippedStones"]?.let { f ->
                flippedStones = f.split(",").mapNotNull { it.toIntOrNull() }.toMutableSet()
            }
            val restoredFiches = session.stateData["raafFiches"]
                ?.split(",")
                ?.mapNotNull { it.toIntOrNull() }
                ?.toMutableList()
            raafFiches = if (restoredFiches != null && restoredFiches.size == selectedPlayerNames.size) {
                restoredFiches
            } else {
                MutableList(selectedPlayerNames.size) { 0 }
            }
            val specMap = mutableMapOf<String, Int>()
            session.stateData["specialistOwners"]?.split(";")?.forEach { entry ->
                val parts = entry.split(":")
                if (parts.size == 2) {
                    parts[1].toIntOrNull()?.let { idx -> specMap[parts[0]] = idx }
                }
            }
            specialistOwners = specMap
            val stoneMap = mutableMapOf<String, Int>()
            session.stateData["specialistOnStone"]?.split(";")?.forEach { entry ->
                val parts = entry.split(":")
                if (parts.size == 2) {
                    parts[1].toIntOrNull()?.let { st -> stoneMap[parts[0]] = st }
                }
            }
            specialistOnStone = if (stoneMap.isNotEmpty()) stoneMap else if (useExpansion) defaultSpecialistStones() else emptyMap()
            val restoredStacks = mutableListOf<MutableList<Int>>()
            for (i in selectedPlayerNames.indices) {
                val st = session.stateData["stack_$i"] ?: ""
                val list = st.split(",").mapNotNull { it.toIntOrNull() }.toMutableList()
                restoredStacks.add(list)
            }
            if (restoredStacks.size == selectedPlayerNames.size) {
                playerStacks = restoredStacks
            }
        }
    }

    if (isGameOver && winnerPlayer != null) {
        val playerScores = selectedPlayerNames.indices.map { i ->
            PlayerScore(
                playerName = selectedPlayerNames[i],
                score = calculateWormsFor(i),
                isWinner = selectedPlayerNames[i] == winnerPlayer
            )
        }
        WinnaarScreen(
            gameName = "Regenwormen",
            winnerName = winnerPlayer!!,
            scores = playerScores,
            onFinish = {
                activeGameManager.clearActiveGame()
                onNavigateBack()
            }
        )
        return
    }

    val modeOptions = listOf(
        GameModeItem(
            id = "beurt",
            title = "Beurt voor beurt",
            icon = Icons.Default.Casino,
            description = "🎮 Houd tijdens het spelen elke beurt bij, pak stenen van de barbecue of steel de bovenste steen van een medespeler!"
        ),
        GameModeItem(
            id = "stenen",
            title = "Stenen kiezen",
            icon = Icons.Default.Apps,
            description = "🎲 Wijs aan het einde van het spel direct de stenen aan per speler. Elke steen kan maar 1x gekozen worden en kleurt mee."
        ),
        GameModeItem(
            id = "snel",
            title = "Alleen wormen",
            icon = Icons.Default.Bolt,
            description = "⚡️ Vul direct het uiteindelijke aantal wormen per speler in zonder stenen te selecteren."
        )
    )

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = GameType.REGENWORMEN, size = 30.dp, cornerRadius = 8.dp)
                        Spacer(modifier = Modifier.width(8.dp))
                        Text("Regenwormen", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                    }
                },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.Default.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    if (isGameStarted) {
                        IconButton(onClick = { selectedMoveStone = null; showMoveStonesDialog = true }) {
                            Icon(Icons.Default.SwapHoriz, contentDescription = "Stenen verplaatsen", tint = AccentOrange)
                        }
                        IconButton(onClick = { showHistoryDialog = true }) {
                            Icon(Icons.Default.History, contentDescription = "Historie", tint = AccentOrange)
                        }
                    }
                }
            )
        }
    ) { padding ->
        if (!isGameStarted) {
            // SETUP FASE
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(16.dp),
                verticalArrangement = Arrangement.SpaceBetween
            ) {
                LazyColumn(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    item {
                        GameSetupHeader(
                            gameType = GameType.REGENWORMEN,
                            subtitle = "Reiner Knizia • Meeste wormen wint! 🪱",
                            themeColor = AccentOrange
                        )
                    }

                    item {
                        GameModeSegmentedPicker(
                            options = modeOptions,
                            selectedId = gameMode,
                            onSelect = { gameMode = it },
                            themeColor = AccentOrange
                        )
                    }

                    // Optionele Uitbreiding: Regenwormen Extra
                    item {
                        AppCard {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Column(modifier = Modifier.weight(1f).padding(end = 10.dp)) {
                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        Text("🐦‍⬛ Regenwormen Extra", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                                        Surface(
                                            shape = RoundedCornerShape(6.dp),
                                            color = AccentOrange.copy(alpha = 0.16f)
                                        ) {
                                            Text(
                                                "OPTIONEEL",
                                                fontSize = 9.sp,
                                                fontWeight = FontWeight.Black,
                                                color = AccentOrange,
                                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                                            )
                                        }
                                    }
                                    Spacer(modifier = Modifier.height(3.dp))
                                    Text(
                                        "Voegt stenen 11 & 13, de 5 specialisten (Ingeblikte worm, Kloek, Raaf, Wezel, Gouden steen) en 7 Raaf-wormfiches (+1 🪱) toe.",
                                        fontSize = 12.sp,
                                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                                    )
                                }
                                Switch(
                                    checked = useExpansion,
                                    onCheckedChange = { useExpansion = it }
                                )
                            }
                        }
                    }

                    item {
                        PlayerCountPicker(
                            minPlayers = 2,
                            maxPlayers = 7,
                            selectedCount = selectedPlayerCount,
                            onSelect = { count ->
                                selectedPlayerCount = count
                                while (selectedPlayerNames.size > count) {
                                    selectedPlayerNames.removeAt(selectedPlayerNames.lastIndex)
                                }
                            },
                            themeColor = AccentOrange
                        )
                    }

                    item {
                        SavedPlayersQuickChips(
                            selectedPlayers = selectedPlayerNames,
                            onTogglePlayer = { name ->
                                val list = selectedPlayerNames.toMutableList()
                                if (list.contains(name)) {
                                    list.remove(name)
                                } else if (list.size < selectedPlayerCount) {
                                    list.add(name)
                                }
                                selectedPlayerNames = list
                            },
                            onApplyTafelschikking = { seated ->
                                selectedPlayerCount = seated.size.coerceIn(2, 7)
                                selectedPlayerNames = seated.take(selectedPlayerCount).toMutableList()
                            }
                        )
                    }

                    item {
                        SectionTitle(title = "Deelnemers (${selectedPlayerNames.size} / $selectedPlayerCount)")
                        if (selectedPlayerNames.isEmpty()) {
                            Text(
                                text = "Tik hierboven op spelers om ze aan het spel toe te voegen.",
                                style = MaterialTheme.typography.bodyMedium,
                                color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                            )
                        } else {
                            AppCard {
                                selectedPlayerNames.forEachIndexed { idx, name ->
                                    val col = playerPalette[idx % playerPalette.size]
                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .padding(vertical = 4.dp),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Row(verticalAlignment = Alignment.CenterVertically) {
                                            Box(
                                                modifier = Modifier
                                                    .size(24.dp)
                                                    .clip(CircleShape)
                                                    .background(col.copy(alpha = 0.2f)),
                                                contentAlignment = Alignment.Center
                                            ) {
                                                Text("${idx + 1}", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = col)
                                            }
                                            Spacer(modifier = Modifier.width(10.dp))
                                            Text(name, fontWeight = FontWeight.SemiBold)
                                        }
                                        IconButton(onClick = {
                                            val list = selectedPlayerNames.toMutableList()
                                            list.removeAt(idx)
                                            selectedPlayerNames = list
                                        }) {
                                            Icon(Icons.Default.Close, contentDescription = null, tint = Color.Gray)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (selectedPlayerNames.size >= 2) {
                        OutlinedButton(
                            onClick = { showTafelschikkingDialog = true },
                            modifier = Modifier.fillMaxWidth().height(48.dp),
                            shape = RoundedCornerShape(12.dp)
                        ) {
                            Icon(Icons.Default.Refresh, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Tafelschikking (Wie zit waar?)")
                        }
                    }

                    Button(
                        onClick = {
                            if (gameMode == "snel") {
                                startQuickScoreGame = true
                            } else {
                                tableStones = if (useExpansion) (listOf(11, 13) + (21..36)).toMutableList() else (21..36).toMutableList()
                                flippedStones = mutableSetOf()
                                playerStacks = selectedPlayerNames.indices.map { mutableListOf<Int>() }.toMutableList()
                                raafFiches = MutableList(selectedPlayerNames.size) { 0 }
                                specialistOwners = emptyMap()
                                specialistOnStone = if (useExpansion) defaultSpecialistStones() else emptyMap()
                                activePlayerIndex = (0 until selectedPlayerNames.size).random()
                                turnNumber = 1
                                turnHistory.clear()
                                isGameStarted = true
                                saveDraft()
                            }
                        },
                        enabled = selectedPlayerNames.size >= 2,
                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange),
                        modifier = Modifier.fillMaxWidth().navigationBarsPadding().height(52.dp),
                        shape = RoundedCornerShape(14.dp)
                    ) {
                        Text(
                            when (gameMode) {
                                "snel" -> "⚡️ Snelle Eindscore Starten"
                                "stenen" -> "🎲 Stenen Aanwijzen (${selectedPlayerNames.size} spelers)"
                                else -> "🎮 Start Beurtbegeleider${if (useExpansion) " + Extra" else ""} (${selectedPlayerNames.size} spelers)"
                            },
                            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                        )
                    }
                }
            }
        } else {
            // IN-GAME FASE
            val scoresPairList = selectedPlayerNames.indices.map { i ->
                Pair(selectedPlayerNames[i], calculateWormsFor(i))
            }

            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding)
                    .padding(16.dp),
                verticalArrangement = Arrangement.SpaceBetween
            ) {
                LazyColumn(
                    modifier = Modifier.weight(1f),
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    // Modus-switch tabs tijdens het spel
                    item {
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(10.dp))
                                .background(MaterialTheme.colorScheme.surfaceVariant)
                                .padding(3.dp)
                        ) {
                            listOf("beurt" to "Beurt voor beurt", "stenen" to "Eindstand stenen").forEach { (id, label) ->
                                val isSel = gameMode == id
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .clip(RoundedCornerShape(8.dp))
                                        .background(if (isSel) AccentOrange else Color.Transparent)
                                        .clickable { gameMode = id }
                                        .padding(vertical = 8.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = label,
                                        fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium,
                                        color = if (isSel) Color.White else MaterialTheme.colorScheme.onSurface,
                                        fontSize = 13.sp
                                    )
                                }
                            }
                        }
                    }

                    // Live Lead Indicator
                    item {
                        LiveGameLeadCard(
                            playerScores = scoresPairList,
                            isLowestScoreWins = false,
                            themeColor = AccentOrange
                        )
                    }

                    if (statusFeedback != null) {
                        item {
                            Surface(
                                shape = RoundedCornerShape(10.dp),
                                color = SuccessGreen.copy(alpha = 0.12f),
                                border = androidx.compose.foundation.BorderStroke(1.dp, SuccessGreen.copy(alpha = 0.3f))
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth().padding(10.dp),
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Icon(Icons.Default.CheckCircle, contentDescription = null, tint = SuccessGreen, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text(statusFeedback!!, fontSize = 12.sp, fontWeight = FontWeight.Medium, color = MaterialTheme.colorScheme.onSurface)
                                }
                            }
                        }
                    }

                    if (gameMode == "beurt") {
                        // BEURT VOOR BEURT
                        val activePlayerName = selectedPlayerNames.getOrElse(activePlayerIndex) { "" }
                        val activeColor = playerPalette[activePlayerIndex % playerPalette.size]

                        item {
                            Card(
                                modifier = Modifier.fillMaxWidth(),
                                shape = RoundedCornerShape(14.dp),
                                colors = CardDefaults.cardColors(containerColor = activeColor.copy(alpha = 0.12f))
                            ) {
                                Row(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .border(1.5.dp, activeColor.copy(alpha = 0.4f), RoundedCornerShape(14.dp))
                                        .padding(14.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(
                                            modifier = Modifier
                                                .size(40.dp)
                                                .clip(CircleShape)
                                                .background(activeColor),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text(
                                                activePlayerName.take(2).uppercase(),
                                                color = Color.White,
                                                fontWeight = FontWeight.Bold
                                            )
                                        }
                                        Spacer(modifier = Modifier.width(12.dp))
                                        Column {
                                            Text("AAN DE BEURT • BEURT $turnNumber", fontSize = 10.sp, fontWeight = FontWeight.Bold, color = activeColor)
                                            Text(activePlayerName, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                                            val activeSpec = specialistOwnedBy(activePlayerIndex)
                                            val activeFiches = raafFiches.getOrNull(activePlayerIndex) ?: 0
                                            if (useExpansion && (activeSpec != null || activeFiches > 0)) {
                                                Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                                                    if (activeSpec != null) {
                                                        Text(
                                                            "${activeSpec.emoji} ${activeSpec.name}",
                                                            fontSize = 11.sp,
                                                            fontWeight = FontWeight.Bold,
                                                            color = if (activeSpec.id == "kloek") PrimaryBlue else AccentOrange
                                                        )
                                                    }
                                                    if (activeFiches > 0) {
                                                        Text("+$activeFiches 🪱 fiche", fontSize = 11.sp, color = Color.Gray)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Surface(
                                        shape = RoundedCornerShape(8.dp),
                                        color = activeColor.copy(alpha = 0.2f)
                                    ) {
                                        val stoneCount = playerStacks.getOrNull(activePlayerIndex)?.size ?: 0
                                        Text(
                                            "$stoneCount stenen",
                                            modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp),
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = activeColor
                                        )
                                    }
                                }
                            }
                        }

                        // BBQ Stenen
                        item {
                            SectionTitle(title = "Stenen op de Barbecue (${tableStones.size} open)")
                            if (tableStones.isEmpty()) {
                                Text("De barbecue is leeg! Tijd om het spel af te ronden.", color = AccentOrange, fontSize = 13.sp)
                            } else {
                                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    val rows = tableStones.chunked(4)
                                    rows.forEach { rowStones ->
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.spacedBy(6.dp)
                                        ) {
                                            rowStones.forEach { stone ->
                                                val worms = getStoneWorms(stone)
                                                val specHere = specialistOn(stone)
                                                val borderColor = if (specHere != null) Color(0xFF8E24AA) else AccentOrange
                                                Box(
                                                    modifier = Modifier
                                                        .weight(1f)
                                                        .clip(RoundedCornerShape(10.dp))
                                                        .background(if (specHere != null) Color(0xFF8E24AA).copy(alpha = 0.12f) else MaterialTheme.colorScheme.surfaceVariant)
                                                        .border(if (specHere != null) 1.5.dp else 1.dp, borderColor.copy(alpha = 0.55f), RoundedCornerShape(10.dp))
                                                        .clickable {
                                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                                            val dier = specialistOn(stone)
                                                            val existingOwned = specialistOwnedBy(activePlayerIndex)
                                                            if (dier != null && dier.id != "raaf" && existingOwned != null && existingOwned.id != dier.id) {
                                                                pendingSpecialistChoice = listOf(activePlayerIndex, existingOwned.id, dier.id, stone, null)
                                                                return@clickable
                                                            }
                                                            tableStones.remove(stone)
                                                            playerStacks[activePlayerIndex].add(stone)
                                                            var desc = "$activePlayerName pakt steen $stone ($worms 🪱)"
                                                            if (dier != null) {
                                                                if (dier.id == "raaf") {
                                                                    val used = raafFiches.sum()
                                                                    if (used < 7) {
                                                                        val list = raafFiches.toMutableList()
                                                                        while (list.size <= activePlayerIndex) list.add(0)
                                                                        list[activePlayerIndex] = list[activePlayerIndex] + 1
                                                                        raafFiches = list
                                                                        desc += " + 🐦‍⬛ Raaf (+1 🪱)"
                                                                    } else {
                                                                        desc += " + 🐦‍⬛ Raaf (7 fiches op)"
                                                                    }
                                                                    val newSt = placeSpecialistOnLowestFreeStone("raaf")
                                                                    desc += if (newSt != null) " → Raaf op $newSt" else " → Raaf uit spel"
                                                                } else {
                                                                    val stones = specialistOnStone.toMutableMap()
                                                                    stones.remove(dier.id)
                                                                    specialistOnStone = stones
                                                                    val owners = specialistOwners.toMutableMap()
                                                                    owners[dier.id] = activePlayerIndex
                                                                    specialistOwners = owners
                                                                    desc += " + ${dier.emoji} ${dier.name}"
                                                                }
                                                            }
                                                            turnHistory.add(
                                                                RegenwormenTurnRecord(
                                                                    turn = turnNumber,
                                                                    player = activePlayerName,
                                                                    description = desc,
                                                                    tableStones = tableStones.toList(),
                                                                    playerStacks = playerStacks.map { it.toList() }
                                                                )
                                                            )
                                                            statusFeedback = desc
                                                            activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
                                                            turnNumber++
                                                            saveDraft()
                                                        }
                                                        .padding(vertical = 7.dp, horizontal = 2.dp),
                                                    contentAlignment = Alignment.Center
                                                ) {
                                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                                        Text("$stone", fontWeight = FontWeight.Black, fontSize = 16.sp)
                                                        Text("🪱".repeat(worms), fontSize = 10.sp)
                                                        if (specHere != null) {
                                                            Text(
                                                                "${specHere.emoji} ${specHere.shortName}",
                                                                fontSize = 9.sp,
                                                                fontWeight = FontWeight.Bold,
                                                                color = Color(0xFF8E24AA),
                                                                maxLines = 1
                                                            )
                                                        } else if (useExpansion && (stone == 11 || stone == 13)) {
                                                            Text("Exact!", fontSize = 8.sp, fontWeight = FontWeight.Bold, color = AccentOrange)
                                                        }
                                                    }
                                                }
                                            }
                                            // Padding fill
                                            if (rowStones.size < 4) {
                                                repeat(4 - rowStones.size) {
                                                    Spacer(modifier = Modifier.weight(1f))
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                            if (useExpansion) {
                                Spacer(modifier = Modifier.height(8.dp))
                                val usedF = raafFiches.sum()
                                OutlinedButton(
                                    onClick = {
                                        if (usedF < 7) {
                                            val list = raafFiches.toMutableList()
                                            while (list.size <= activePlayerIndex) list.add(0)
                                            list[activePlayerIndex] = list[activePlayerIndex] + 1
                                            raafFiches = list
                                            statusFeedback = "$activePlayerName krijgt +1 🪱 fiche (dubbel 1)!"
                                            saveDraft()
                                        }
                                    },
                                    enabled = usedF < 7,
                                    modifier = Modifier.fillMaxWidth(),
                                    shape = RoundedCornerShape(10.dp)
                                ) {
                                    Text("🎲🎲 Dubbel 1 → +1 🪱 Fiche voor $activePlayerName (${7 - usedF} over)", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }
                            }
                        }

                        // Steen Stelen van Medespelers
                        item {
                            SectionTitle(title = "Steen Stelen (Bovenste steen)")
                            val otherPlayers = selectedPlayerNames.indices.filter { it != activePlayerIndex }
                            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                otherPlayers.forEach { otherIdx ->
                                    val otherName = selectedPlayerNames[otherIdx]
                                    val otherStack = playerStacks.getOrNull(otherIdx) ?: emptyList()
                                    val topStone = otherStack.lastOrNull()
                                    val otherColor = playerPalette[otherIdx % playerPalette.size]
                                    val otherSpec = specialistOwnedBy(otherIdx)
                                    val protectedByKloek = hasKloek(otherIdx)

                                    Card(
                                        modifier = Modifier.fillMaxWidth(),
                                        shape = RoundedCornerShape(12.dp),
                                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                                    ) {
                                        Row(
                                            modifier = Modifier.fillMaxWidth().padding(12.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.SpaceBetween
                                        ) {
                                            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                                                Box(
                                                    modifier = Modifier.size(10.dp).clip(CircleShape).background(otherColor)
                                                )
                                                Spacer(modifier = Modifier.width(8.dp))
                                                Column {
                                                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                                        Text(otherName, fontWeight = FontWeight.SemiBold)
                                                        if (otherSpec != null) {
                                                            Text(
                                                                "${otherSpec.emoji} ${otherSpec.shortName}",
                                                                fontSize = 10.sp,
                                                                fontWeight = FontWeight.Bold,
                                                                color = if (otherSpec.id == "kloek") PrimaryBlue else AccentOrange
                                                            )
                                                        }
                                                    }
                                                    Text(
                                                        "${otherStack.size} stenen${if (protectedByKloek) " • 🐔 beschermd" else ""}",
                                                        fontSize = 11.sp,
                                                        color = if (protectedByKloek) PrimaryBlue else MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                                                    )
                                                }
                                            }

                                            if (topStone != null) {
                                                val worms = getStoneWorms(topStone)
                                                val nonStealable = useExpansion && (topStone == 11 || topStone == 13)
                                                if (nonStealable) {
                                                    Surface(shape = RoundedCornerShape(8.dp), color = Color.Gray.copy(alpha = 0.16f)) {
                                                        Text(
                                                            "🔒 $topStone (veilig)",
                                                            fontSize = 11.sp,
                                                            fontWeight = FontWeight.Bold,
                                                            color = Color.Gray,
                                                            modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp)
                                                        )
                                                    }
                                                } else if (protectedByKloek) {
                                                    Button(
                                                        onClick = {
                                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                                            pendingKloekAttack = otherIdx to topStone
                                                        },
                                                        colors = ButtonDefaults.buttonColors(containerColor = PrimaryBlue),
                                                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 6.dp),
                                                        shape = RoundedCornerShape(8.dp)
                                                    ) {
                                                        Text("🐔 Kloek ($topStone veilig)", fontSize = 11.sp, fontWeight = FontWeight.Bold)
                                                    }
                                                } else {
                                                    Button(
                                                        onClick = {
                                                            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                                            playerStacks[otherIdx].removeAt(playerStacks[otherIdx].lastIndex)
                                                            playerStacks[activePlayerIndex].add(topStone)
                                                            turnHistory.add(
                                                                RegenwormenTurnRecord(
                                                                    turn = turnNumber,
                                                                    player = activePlayerName,
                                                                    description = "$activePlayerName steelt steen $topStone ($worms 🪱) van $otherName",
                                                                    tableStones = tableStones.toList(),
                                                                    playerStacks = playerStacks.map { it.toList() }
                                                                )
                                                            )
                                                            statusFeedback = "$activePlayerName steelt steen $topStone van $otherName!"
                                                            activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
                                                            turnNumber++
                                                            saveDraft()
                                                        },
                                                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange.copy(alpha = 0.85f)),
                                                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                                                        shape = RoundedCornerShape(8.dp)
                                                    ) {
                                                        Text("Steel $topStone ($worms 🪱)", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                                    }
                                                }
                                            } else {
                                                Text("Geen stenen", fontSize = 11.sp, color = Color.Gray)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Mislukte Worp Knop
                        item {
                            val activeHasKloek = hasKloek(activePlayerIndex)
                            OutlinedButton(
                                onClick = { showMissedRollConfirm = true },
                                colors = ButtonDefaults.outlinedButtonColors(contentColor = if (activeHasKloek) PrimaryBlue else WarningRed),
                                border = androidx.compose.foundation.BorderStroke(1.dp, (if (activeHasKloek) PrimaryBlue else WarningRed).copy(alpha = 0.45f)),
                                modifier = Modifier.fillMaxWidth().height(50.dp),
                                shape = RoundedCornerShape(12.dp)
                            ) {
                                Icon(Icons.Default.Close, contentDescription = null, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(6.dp))
                                Text(
                                    if (activeHasKloek) "Mislukte Worp ($activePlayerName • 🐔 Kloek beschermt!)"
                                    else "Mislukte Worp ($activePlayerName)",
                                    fontSize = 13.sp,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                        }
                    } else {
                        // STENEN KIEZEN (Eindstand)
                        item {
                            Text("Kies een speler om stenen aan toe te wijzen:", fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
                            Spacer(modifier = Modifier.height(6.dp))
                            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                itemsIndexed(selectedPlayerNames) { idx, name ->
                                    val isSel = selectedAssignPlayerIndex == idx
                                    val pColor = playerPalette[idx % playerPalette.size]
                                    val wormTotal = calculateWormsFor(idx)
                                    val stoneCount = playerStacks.getOrNull(idx)?.size ?: 0

                                    Surface(
                                        shape = RoundedCornerShape(10.dp),
                                        color = if (isSel) pColor else pColor.copy(alpha = 0.12f),
                                        border = androidx.compose.foundation.BorderStroke(1.5.dp, pColor),
                                        modifier = Modifier.clickable { selectedAssignPlayerIndex = idx }
                                    ) {
                                        Column(
                                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 6.dp),
                                            horizontalAlignment = Alignment.CenterHorizontally
                                        ) {
                                            Text(name, fontWeight = FontWeight.Bold, color = if (isSel) Color.White else pColor, fontSize = 13.sp)
                                            Text("$wormTotal 🪱 ($stoneCount stenen)", fontSize = 11.sp, color = if (isSel) Color.White else Color.Gray)
                                        }
                                    }
                                }
                            }
                        }

                        item {
                            val allStones = if (useExpansion) (listOf(11, 13) + (21..36)) else (21..36).toList()
                            SectionTitle(title = if (useExpansion) "Alle Stenen (11, 13 & 21 t/m 36)" else "Alle Stenen (21 t/m 36)")
                            val rows = allStones.chunked(4)
                            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                rows.forEach { rowStones ->
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        rowStones.forEach { stone ->
                                            val ownerIndex = playerStacks.indexOfFirst { it.contains(stone) }
                                            val ownerName = if (ownerIndex >= 0) selectedPlayerNames[ownerIndex] else null
                                            val ownerColor = if (ownerIndex >= 0) playerPalette[ownerIndex % playerPalette.size] else Color.Gray
                                            val worms = getStoneWorms(stone)

                                            Box(
                                                modifier = Modifier
                                                    .weight(1f)
                                                    .clip(RoundedCornerShape(10.dp))
                                                    .background(if (ownerIndex >= 0) ownerColor.copy(alpha = 0.2f) else MaterialTheme.colorScheme.surfaceVariant)
                                                    .border(
                                                        width = if (ownerIndex >= 0) 2.dp else 1.dp,
                                                        color = if (ownerIndex >= 0) ownerColor else AccentOrange.copy(alpha = 0.3f),
                                                        shape = RoundedCornerShape(10.dp)
                                                    )
                                                    .clickable {
                                                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                                        if (ownerIndex == selectedAssignPlayerIndex) {
                                                            // Deselect
                                                            playerStacks[selectedAssignPlayerIndex].remove(stone)
                                                        } else if (ownerIndex >= 0) {
                                                            // Transfer
                                                            pendingTransfer = Triple(stone, ownerIndex, selectedAssignPlayerIndex)
                                                        } else {
                                                            // Assign
                                                            playerStacks[selectedAssignPlayerIndex].add(stone)
                                                        }
                                                        saveDraft()
                                                    }
                                                    .padding(vertical = 8.dp),
                                                contentAlignment = Alignment.Center
                                            ) {
                                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                                    Text("$stone", fontWeight = FontWeight.Black, fontSize = 16.sp)
                                                    Text("🪱".repeat(worms), fontSize = 10.sp)
                                                    Text(
                                                        ownerName ?: "Vrij",
                                                        fontSize = 9.sp,
                                                        fontWeight = FontWeight.Bold,
                                                        color = if (ownerIndex >= 0) ownerColor else Color.Gray
                                                    )
                                                }
                                            }
                                        }
                                        if (rowStones.size < 4) {
                                            repeat(4 - rowStones.size) {
                                                Spacer(modifier = Modifier.weight(1f))
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Optionele Uitbreiding: Raaf-fiches (+1 worm) & 5 Specialisten
                    if (useExpansion) {
                        item {
                            val totalUsedFiches = raafFiches.sum()
                            AppCard {
                                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Text("🐦‍⬛ Raaf-wormfiches (+1 🪱)", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                        Text(
                                            "$totalUsedFiches / 7 uitgedeeld",
                                            fontSize = 12.sp,
                                            fontWeight = FontWeight.Bold,
                                            color = if (totalUsedFiches >= 7) WarningRed else AccentOrange
                                        )
                                    }

                                    selectedPlayerNames.forEachIndexed { idx, name ->
                                        val count = raafFiches.getOrNull(idx) ?: 0
                                        val pColor = playerPalette[idx % playerPalette.size]
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.SpaceBetween
                                        ) {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Box(modifier = Modifier.size(10.dp).clip(CircleShape).background(pColor))
                                                Spacer(modifier = Modifier.width(8.dp))
                                                Text(name, fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                                            }
                                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                                FilledTonalIconButton(
                                                    onClick = {
                                                        if (count > 0) {
                                                            val list = raafFiches.toMutableList()
                                                            while (list.size <= idx) list.add(0)
                                                            list[idx] = count - 1
                                                            raafFiches = list
                                                            saveDraft()
                                                        }
                                                    },
                                                    enabled = count > 0,
                                                    modifier = Modifier.size(32.dp)
                                                ) {
                                                    Icon(Icons.Default.Remove, contentDescription = null, modifier = Modifier.size(16.dp))
                                                }
                                                Text("$count 🪱", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                                                FilledTonalIconButton(
                                                    onClick = {
                                                        if (totalUsedFiches < 7) {
                                                            val list = raafFiches.toMutableList()
                                                            while (list.size <= idx) list.add(0)
                                                            list[idx] = count + 1
                                                            raafFiches = list
                                                            saveDraft()
                                                        }
                                                    },
                                                    enabled = totalUsedFiches < 7,
                                                    modifier = Modifier.size(32.dp)
                                                ) {
                                                    Icon(Icons.Default.Add, contentDescription = null, modifier = Modifier.size(16.dp))
                                                }
                                            }
                                        }
                                    }

                                    HorizontalDivider(modifier = Modifier.padding(vertical = 4.dp))

                                    Text("🎭 Specialisten (lopen automatisch mee • tik om te verplaatsen)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                    regenwormenSpecialists.forEach { spec ->
                                        val ownerIdx = specialistOwners[spec.id]
                                        val stoneNum = specialistOnStone[spec.id]
                                        val ownerLabel = when {
                                            ownerIdx != null && ownerIdx in selectedPlayerNames.indices -> "Bij ${selectedPlayerNames[ownerIdx]}"
                                            stoneNum != null -> "Op steen $stoneNum"
                                            else -> "Uit spel"
                                        }
                                        val ownerColor = when {
                                            ownerIdx != null -> playerPalette[ownerIdx % playerPalette.size]
                                            stoneNum != null -> Color(0xFF8E24AA)
                                            else -> Color.Gray
                                        }
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .clip(RoundedCornerShape(10.dp))
                                                .background(MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f))
                                                .clickable {
                                                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                                                    moveSpecialistId = spec.id
                                                }
                                                .padding(horizontal = 10.dp, vertical = 8.dp),
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.SpaceBetween
                                        ) {
                                            Column(modifier = Modifier.weight(1f)) {
                                                Text("${spec.emoji} ${spec.name}", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                                                Text(spec.power, fontSize = 11.sp, color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f))
                                            }
                                            Surface(
                                                shape = RoundedCornerShape(8.dp),
                                                color = ownerColor.copy(alpha = 0.18f)
                                            ) {
                                                Text(
                                                    ownerLabel,
                                                    fontSize = 11.sp,
                                                    fontWeight = FontWeight.Bold,
                                                    color = ownerColor,
                                                    modifier = Modifier.padding(horizontal = 8.dp, vertical = 4.dp)
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // Stenen verplaatsen / herstellen knop
                OutlinedButton(
                    onClick = { selectedMoveStone = null; showMoveStonesDialog = true },
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = AccentOrange),
                    border = androidx.compose.foundation.BorderStroke(1.dp, AccentOrange.copy(alpha = 0.45f)),
                    modifier = Modifier.fillMaxWidth().height(44.dp),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Icon(Icons.Default.SwapHoriz, contentDescription = null, modifier = Modifier.size(18.dp))
                    Spacer(modifier = Modifier.width(6.dp))
                    Text("Foutje gemaakt? Stenen verplaatsen", fontSize = 13.sp, fontWeight = FontWeight.Bold)
                }

                Spacer(modifier = Modifier.height(6.dp))

                // Afrondknop
                Button(
                    onClick = {
                        val maxWorms = selectedPlayerNames.indices.maxOfOrNull { calculateWormsFor(it) } ?: 0
                        val winner = selectedPlayerNames.indices.firstOrNull { calculateWormsFor(it) == maxWorms }
                        winnerPlayer = if (winner != null) selectedPlayerNames[winner] else selectedPlayerNames.firstOrNull()
                        isGameOver = true
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = AccentOrange),
                    modifier = Modifier.fillMaxWidth().navigationBarsPadding().height(52.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Text("Spel Afronden & Uitslag Bekijken 🏆", fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium)
                }
            }
        }
    }

    // Mislukte worp dialog (met 🐔 Kloek-ondersteuning!)
    if (showMissedRollConfirm) {
        val activeName = selectedPlayerNames.getOrElse(activePlayerIndex) { "" }
        val activeHasKloek = hasKloek(activePlayerIndex)

        fun executeMissedRoll(kloekProtects: Boolean, flipTableStone: Boolean) {
            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
            var msg = "Mislukte worp van $activeName"
            val toReturn = mutableListOf<String>()

            if (kloekProtects && activeHasKloek) {
                val owners = specialistOwners.toMutableMap()
                owners.remove("kloek")
                specialistOwners = owners
                toReturn.add("kloek")
                msg += ": bovenste steen blijft veilig door 🐔 Kloek"
            } else {
                val activeStack = playerStacks.getOrNull(activePlayerIndex)
                if (!activeStack.isNullOrEmpty()) {
                    val returnedStone = activeStack.removeAt(activeStack.lastIndex)
                    tableStones.add(returnedStone)
                    tableStones.sort()
                    msg += ": steen $returnedStone terug op tafel"
                }
                val activeSpec = specialistOwnedBy(activePlayerIndex)
                if (activeSpec != null) {
                    val owners = specialistOwners.toMutableMap()
                    owners.remove(activeSpec.id)
                    specialistOwners = owners
                    toReturn.add(activeSpec.id)
                }
            }
            if (flipTableStone) {
                val highest = tableStones.maxOrNull()
                if (highest != null) {
                    val dierOpHoogste = specialistOn(highest)
                    tableStones.remove(highest)
                    flippedStones.add(highest)
                    msg += ", $highest omgedraaid"
                    if (dierOpHoogste != null) {
                        val stones = specialistOnStone.toMutableMap()
                        stones.remove(dierOpHoogste.id)
                        specialistOnStone = stones
                        if (dierOpHoogste.id !in toReturn) toReturn.add(dierOpHoogste.id)
                    }
                }
            }
            for (dierId in toReturn) {
                val emoji = regenwormenSpecialists.firstOrNull { it.id == dierId }?.emoji ?: ""
                val backSt = placeSpecialistOnLowestFreeStone(dierId)
                msg += if (backSt != null) " • $emoji → steen $backSt" else " • $emoji uit spel"
            }
            turnHistory.add(
                RegenwormenTurnRecord(
                    turn = turnNumber,
                    player = activeName,
                    description = msg,
                    tableStones = tableStones.toList(),
                    playerStacks = playerStacks.map { it.toList() }
                )
            )
            statusFeedback = msg
            activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
            turnNumber++
            saveDraft()
            showMissedRollConfirm = false
        }

        AlertDialog(
            onDismissRequest = { showMissedRollConfirm = false },
            title = { Text(if (activeHasKloek) "🐔 Mislukte worp met Kloek!" else "Mislukte Worp?") },
            text = {
                Text(
                    if (activeHasKloek) {
                        "$activeName bezit de 🐔 Kloek! Lever de Kloek in (terug op de laagste vrije steen) zodat jouw bovenste steen en wormpunten veilig blijven."
                    } else {
                        "De bovenste steen van $activeName gaat terug naar tafel (samen met een eventuele specialist) en de hoogste open steen op tafel wordt omgedraaid."
                    }
                )
            },
            confirmButton = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    if (activeHasKloek) {
                        Button(
                            onClick = { executeMissedRoll(kloekProtects = true, flipTableStone = true) },
                            colors = ButtonDefaults.buttonColors(containerColor = PrimaryBlue),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("🐔 Kloek inleveren (steen veilig, tafel om)", fontSize = 12.sp)
                        }
                        OutlinedButton(
                            onClick = { executeMissedRoll(kloekProtects = true, flipTableStone = false) },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("🐔 Kloek vangt alles op (tafel gelijk)", fontSize = 12.sp)
                        }
                        TextButton(
                            onClick = { executeMissedRoll(kloekProtects = false, flipTableStone = true) },
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text("Normale mislukking (steen + Kloek terug)", color = WarningRed, fontSize = 12.sp)
                        }
                    } else {
                        Button(
                            onClick = { executeMissedRoll(kloekProtects = false, flipTableStone = true) },
                            colors = ButtonDefaults.buttonColors(containerColor = WarningRed)
                        ) {
                            Text("Bevestig Mislukking")
                        }
                    }
                }
            },
            dismissButton = {
                TextButton(onClick = { showMissedRollConfirm = false }) {
                    Text("Annuleren")
                }
            }
        )
    }

    // Keuze bij 2e specialist (max 1 tegelijk)
    if (pendingSpecialistChoice != null) {
        val ch = pendingSpecialistChoice!!
        val pIdx = ch[0] as Int
        val oudId = ch[1] as String
        val nieuwId = ch[2] as String
        val stoneNum = ch[3] as Int?
        val targetIdx = ch[4] as Int?
        val oudInfo = regenwormenSpecialists.firstOrNull { it.id == oudId }
        val nieuwInfo = regenwormenSpecialists.firstOrNull { it.id == nieuwId }
        val pName = selectedPlayerNames.getOrElse(pIdx) { "" }

        fun finishChoice(keepNew: Boolean) {
            pendingSpecialistChoice = null
            var desc = if (stoneNum != null) {
                tableStones.remove(stoneNum)
                playerStacks[pIdx].add(stoneNum)
                "$pName pakt steen $stoneNum"
            } else {
                val tName = targetIdx?.let { selectedPlayerNames.getOrNull(it) } ?: ""
                "🐔 $pName pakt Kloek van $tName"
            }
            val stones = specialistOnStone.toMutableMap()
            stones.remove(nieuwId)
            specialistOnStone = stones
            if (keepNew) {
                val backSt = placeSpecialistOnLowestFreeStone(oudId)
                val owners = specialistOwners.toMutableMap()
                owners[nieuwId] = pIdx
                specialistOwners = owners
                desc += " • houdt ${nieuwInfo?.emoji} ${nieuwInfo?.name}, ${oudInfo?.emoji} → ${backSt?.let { "steen $it" } ?: "uit spel"}"
            } else {
                val backSt = placeSpecialistOnLowestFreeStone(nieuwId)
                val owners = specialistOwners.toMutableMap()
                owners[oudId] = pIdx
                specialistOwners = owners
                desc += " • houdt ${oudInfo?.emoji} ${oudInfo?.name}, ${nieuwInfo?.emoji} → ${backSt?.let { "steen $it" } ?: "uit spel"}"
            }
            turnHistory.add(RegenwormenTurnRecord(turnNumber, pName, desc, tableStones.toList(), playerStacks.map { it.toList() }))
            statusFeedback = desc
            activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
            turnNumber++
            saveDraft()
        }

        AlertDialog(
            onDismissRequest = { pendingSpecialistChoice = null },
            title = { Text("Max. 1 specialist! Welke houd je?") },
            text = { Text("$pName heeft al ${oudInfo?.emoji} ${oudInfo?.name} en krijgt ${nieuwInfo?.emoji} ${nieuwInfo?.name}. De andere gaat terug op de laagste vrije open steen.") },
            confirmButton = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Button(onClick = { finishChoice(true) }, modifier = Modifier.fillMaxWidth()) {
                        Text("Behoud ${nieuwInfo?.emoji} ${nieuwInfo?.name} (${oudInfo?.emoji} → tafel)", fontSize = 12.sp)
                    }
                    OutlinedButton(onClick = { finishChoice(false) }, modifier = Modifier.fillMaxWidth()) {
                        Text("Behoud ${oudInfo?.emoji} ${oudInfo?.name} (${nieuwInfo?.emoji} → tafel)", fontSize = 12.sp)
                    }
                }
            },
            dismissButton = { TextButton(onClick = { pendingSpecialistChoice = null }) { Text("Annuleren") } }
        )
    }

    // Keuze bij aanval op speler met 🐔 Kloek
    if (pendingKloekAttack != null) {
        val (targetIdx, protectedStone) = pendingKloekAttack!!
        val targetName = selectedPlayerNames.getOrElse(targetIdx) { "" }
        val activeName = selectedPlayerNames.getOrElse(activePlayerIndex) { "" }
        AlertDialog(
            onDismissRequest = { pendingKloekAttack = null },
            title = { Text("🐔 Kloek beschermt steen $protectedStone!") },
            text = { Text("De bovenste steen ($protectedStone) van $targetName blijft veilig liggen. Kies wat er met de Kloek gebeurt:") },
            confirmButton = {
                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    Button(
                        onClick = {
                            pendingKloekAttack = null
                            val backSt = placeSpecialistOnLowestFreeStone("kloek")
                            val desc = "🐔 Kloek van $targetName beschermt steen $protectedStone en gaat terug op ${backSt?.let { "steen $it" } ?: "uit spel"}!"
                            turnHistory.add(RegenwormenTurnRecord(turnNumber, activeName, desc, tableStones.toList(), playerStacks.map { it.toList() }))
                            statusFeedback = desc
                            activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
                            turnNumber++
                            saveDraft()
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = PrimaryBlue),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text("🐔 Kloek terug op barbecue", fontSize = 12.sp)
                    }
                    OutlinedButton(
                        onClick = {
                            pendingKloekAttack = null
                            val existingOwned = specialistOwnedBy(activePlayerIndex)
                            if (existingOwned != null && existingOwned.id != "kloek") {
                                pendingSpecialistChoice = listOf(activePlayerIndex, existingOwned.id, "kloek", null, targetIdx)
                            } else {
                                val stones = specialistOnStone.toMutableMap(); stones.remove("kloek"); specialistOnStone = stones
                                val owners = specialistOwners.toMutableMap(); owners["kloek"] = activePlayerIndex; specialistOwners = owners
                                val desc = "🐔 $activeName pakt de Kloek af van $targetName (steen $protectedStone blijft veilig!)"
                                turnHistory.add(RegenwormenTurnRecord(turnNumber, activeName, desc, tableStones.toList(), playerStacks.map { it.toList() }))
                                statusFeedback = desc
                                activePlayerIndex = (activePlayerIndex + 1) % selectedPlayerNames.size
                                turnNumber++
                                saveDraft()
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text("🐔 $activeName pakt Kloek af", fontSize = 12.sp)
                    }
                }
            },
            dismissButton = { TextButton(onClick = { pendingKloekAttack = null }) { Text("Annuleren") } }
        )
    }

    // Algemene "Verplaats dier" dialog voor alle 5 specialisten
    if (moveSpecialistId != null) {
        val specId = moveSpecialistId!!
        val info = regenwormenSpecialists.firstOrNull { it.id == specId }
        val freeStones = freeBarbecueStones(specId)
        AlertDialog(
            onDismissRequest = { moveSpecialistId = null },
            title = { Text("${info?.emoji ?: ""} Verplaats ${info?.name ?: specId}") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text("Op vrije barbecue-steen zetten:", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    if (freeStones.isEmpty()) {
                        Text("Geen vrije open stenen over.", fontSize = 12.sp, color = Color.Gray)
                    } else {
                        freeStones.chunked(4).forEach { row ->
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                row.forEach { st ->
                                    val isCur = specialistOnStone[specId] == st
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .clip(RoundedCornerShape(8.dp))
                                            .background(if (isCur) Color(0xFF8E24AA) else MaterialTheme.colorScheme.surfaceVariant)
                                            .clickable {
                                                val owners = specialistOwners.toMutableMap(); owners.remove(specId); specialistOwners = owners
                                                val stones = specialistOnStone.toMutableMap(); stones[specId] = st; specialistOnStone = stones
                                                statusFeedback = "${info?.emoji} ${info?.name} staat nu op steen $st"
                                                saveDraft()
                                                moveSpecialistId = null
                                            }
                                            .padding(vertical = 8.dp),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text("$st", fontWeight = FontWeight.Bold, color = if (isCur) Color.White else MaterialTheme.colorScheme.onSurface)
                                    }
                                }
                                if (row.size < 4) repeat(4 - row.size) { Spacer(Modifier.weight(1f)) }
                            }
                        }
                    }
                    if (specId != "raaf") {
                        Text("Bij een speler zetten:", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                        selectedPlayerNames.forEachIndexed { idx, pName ->
                            val isOwn = specialistOwners[specId] == idx
                            OutlinedButton(
                                onClick = {
                                    val extra = giveSpecialistToPlayer(specId, idx)
                                    statusFeedback = "${info?.emoji} ${info?.name} bij $pName" + (extra?.let { " ($it)" } ?: "")
                                    saveDraft()
                                    moveSpecialistId = null
                                },
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                Text(if (isOwn) "$pName (huidig)" else pName, fontSize = 12.sp)
                            }
                        }
                    }
                    TextButton(
                        onClick = {
                            val owners = specialistOwners.toMutableMap(); owners.remove(specId); specialistOwners = owners
                            val stones = specialistOnStone.toMutableMap(); stones.remove(specId); specialistOnStone = stones
                            statusFeedback = "${info?.emoji} ${info?.name} uit het spel gehaald"
                            saveDraft()
                            moveSpecialistId = null
                        },
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text("Uit het spel halen", color = WarningRed, fontSize = 12.sp)
                    }
                }
            },
            confirmButton = { TextButton(onClick = { moveSpecialistId = null }) { Text("Sluiten") } }
        )
    }

    // Transfer dialog
    if (pendingTransfer != null) {
        val (stone, fromIdx, toIdx) = pendingTransfer!!
        val fromName = selectedPlayerNames.getOrElse(fromIdx) { "" }
        val toName = selectedPlayerNames.getOrElse(toIdx) { "" }
        AlertDialog(
            onDismissRequest = { pendingTransfer = null },
            title = { Text("Steen overdragen?") },
            text = {
                Text("Steen $stone is momenteel van $fromName. Wil je deze toewijzen aan $toName?")
            },
            confirmButton = {
                Button(
                    onClick = {
                        haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                        playerStacks[fromIdx].remove(stone)
                        playerStacks[toIdx].add(stone)
                        pendingTransfer = null
                    }
                ) {
                    Text("Overdragen aan $toName")
                }
            },
            dismissButton = {
                TextButton(onClick = { pendingTransfer = null }) {
                    Text("Annuleren")
                }
            }
        )
    }

    // Stenen handmatig verplaatsen / herstellen dialog
    if (showMoveStonesDialog) {
        fun moveStoneManually(stone: Int, targetType: String, targetPlayerIdx: Int = -1) {
            haptic.performHapticFeedback(HapticFeedbackType.LongPress)
            val wasOnTable = tableStones.contains(stone)
            val dierHere = specialistOn(stone)

            tableStones = tableStones.filter { it != stone }.toMutableList()
            flippedStones = flippedStones.filter { it != stone }.toMutableSet()
            playerStacks = playerStacks.map { st -> st.filter { it != stone }.toMutableList() }.toMutableList()

            when (targetType) {
                "bbq" -> {
                    val list = tableStones.toMutableList()
                    list.add(stone)
                    list.sort()
                    tableStones = list
                    statusFeedback = "Steen $stone teruggezet op de barbecue"
                }
                "flipped" -> {
                    val set = flippedStones.toMutableSet()
                    set.add(stone)
                    flippedStones = set
                    statusFeedback = "Steen $stone omgedraaid (uit het spel)"
                }
                "player" -> {
                    if (targetPlayerIdx in playerStacks.indices) {
                        val updated = playerStacks.map { it.toMutableList() }.toMutableList()
                        updated[targetPlayerIdx].add(stone)
                        playerStacks = updated
                        statusFeedback = "Steen $stone verplaatst naar ${selectedPlayerNames[targetPlayerIdx]} (bovenop)"
                    }
                }
            }

            if (wasOnTable && targetType != "bbq" && dierHere != null) {
                val stones = specialistOnStone.toMutableMap()
                stones.remove(dierHere.id)
                specialistOnStone = stones
                placeSpecialistOnLowestFreeStone(dierHere.id)
            }
            selectedMoveStone = null
            saveDraft()
        }

        AlertDialog(
            onDismissRequest = { selectedMoveStone = null; showMoveStonesDialog = false },
            title = { Text("Stenen verplaatsen / herstellen", fontWeight = FontWeight.Bold) },
            text = {
                LazyColumn(
                    modifier = Modifier.heightIn(max = 440.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    item {
                        if (selectedMoveStone != null) {
                            Surface(shape = RoundedCornerShape(10.dp), color = AccentOrange) {
                                Row(
                                    modifier = Modifier.fillMaxWidth().padding(10.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("Steen $selectedMoveStone opgepakt — kies doel!", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 12.sp)
                                    TextButton(onClick = { selectedMoveStone = null }, contentPadding = PaddingValues(0.dp)) {
                                        Text("Annuleer", color = Color.White, fontSize = 11.sp)
                                    }
                                }
                            }
                        } else {
                            Text("Tik een steen aan om hem op te pakken en tik daarna op Barbecue, een Speler (bovenop) of Omgedraaid.", fontSize = 12.sp, color = Color.Gray)
                        }
                    }

                    // Barbecue zone
                    item {
                        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                Text("🔥 Barbecue (${tableStones.size})", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = AccentOrange)
                                if (selectedMoveStone != null && !tableStones.contains(selectedMoveStone!!)) {
                                    Button(
                                        onClick = { moveStoneManually(selectedMoveStone!!, "bbq") },
                                        colors = ButtonDefaults.buttonColors(containerColor = AccentOrange),
                                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 2.dp)
                                    ) { Text("Zet hier", fontSize = 11.sp) }
                                }
                            }
                            tableStones.chunked(5).forEach { row ->
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                    row.forEach { st ->
                                        val isSel = selectedMoveStone == st
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(8.dp))
                                                .background(if (isSel) AccentOrange else AccentOrange.copy(alpha = 0.14f))
                                                .clickable { selectedMoveStone = if (isSel) null else st }
                                                .padding(vertical = 6.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text("$st", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (isSel) Color.White else MaterialTheme.colorScheme.onSurface)
                                        }
                                    }
                                    if (row.size < 5) repeat(5 - row.size) { Spacer(Modifier.weight(1f)) }
                                }
                            }
                        }
                    }

                    // Spelers zones
                    itemsIndexed(selectedPlayerNames) { pIdx, pName ->
                        val pStack = playerStacks.getOrNull(pIdx) ?: emptyList()
                        val pCol = playerPalette[pIdx % playerPalette.size]
                        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                Text("$pName (${calculateWormsFor(pIdx)} 🪱)", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = pCol)
                                if (selectedMoveStone != null) {
                                    Button(
                                        onClick = { moveStoneManually(selectedMoveStone!!, "player", pIdx) },
                                        colors = ButtonDefaults.buttonColors(containerColor = pCol),
                                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 2.dp)
                                    ) { Text("Bovenop", fontSize = 11.sp) }
                                }
                            }
                            if (pStack.isEmpty()) {
                                Text("Geen stenen", fontSize = 11.sp, color = Color.Gray)
                            } else {
                                LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    itemsIndexed(pStack) { idxInStack, st ->
                                        val isSel = selectedMoveStone == st
                                        val isTop = idxInStack == pStack.lastIndex
                                        Box(
                                            modifier = Modifier
                                                .clip(RoundedCornerShape(8.dp))
                                                .background(if (isSel) AccentOrange else pCol.copy(alpha = 0.18f))
                                                .border(if (isTop) 1.5.dp else 0.dp, if (isTop) pCol else Color.Transparent, RoundedCornerShape(8.dp))
                                                .clickable { selectedMoveStone = if (isSel) null else st }
                                                .padding(horizontal = 10.dp, vertical = 6.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text(if (isTop) "$st ↑" else "$st", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (isSel) Color.White else MaterialTheme.colorScheme.onSurface)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Omgedraaide stenen zone
                    item {
                        val sortedFlipped = flippedStones.sorted()
                        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                Text("🔄 Omgedraaid (${sortedFlipped.size})", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = WarningRed)
                                if (selectedMoveStone != null && !flippedStones.contains(selectedMoveStone!!)) {
                                    Button(
                                        onClick = { moveStoneManually(selectedMoveStone!!, "flipped") },
                                        colors = ButtonDefaults.buttonColors(containerColor = WarningRed),
                                        contentPadding = PaddingValues(horizontal = 10.dp, vertical = 2.dp)
                                    ) { Text("Draai om", fontSize = 11.sp) }
                                }
                            }
                            if (sortedFlipped.isEmpty()) {
                                Text("Geen omgedraaide stenen", fontSize = 11.sp, color = Color.Gray)
                            } else {
                                sortedFlipped.chunked(5).forEach { row ->
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                        row.forEach { st ->
                                            val isSel = selectedMoveStone == st
                                            Box(
                                                modifier = Modifier
                                                    .weight(1f)
                                                    .clip(RoundedCornerShape(8.dp))
                                                    .background(if (isSel) AccentOrange else WarningRed.copy(alpha = 0.14f))
                                                    .clickable { selectedMoveStone = if (isSel) null else st }
                                                    .padding(vertical = 6.dp),
                                                contentAlignment = Alignment.Center
                                            ) {
                                                Text("$st", fontWeight = FontWeight.Bold, fontSize = 13.sp, color = if (isSel) Color.White else WarningRed)
                                            }
                                        }
                                        if (row.size < 5) repeat(5 - row.size) { Spacer(Modifier.weight(1f)) }
                                    }
                                }
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { selectedMoveStone = null; showMoveStonesDialog = false }) { Text("Klaar", fontWeight = FontWeight.Bold) }
            }
        )
    }

    // Historie dialog
    if (showHistoryDialog) {
        AlertDialog(
            onDismissRequest = { showHistoryDialog = false },
            title = { Text("Beurtenhistorie (${turnHistory.size})") },
            text = {
                if (turnHistory.isEmpty()) {
                    Text("Nog geen geregistreerde beurten.")
                } else {
                    LazyColumn(modifier = Modifier.heightIn(max = 300.dp)) {
                        items(turnHistory.reversed()) { record ->
                            Column(modifier = Modifier.padding(vertical = 4.dp)) {
                                Text("Beurt ${record.turn}: ${record.description}", fontWeight = FontWeight.Medium, fontSize = 13.sp)
                                HorizontalDivider(modifier = Modifier.padding(top = 4.dp))
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = { showHistoryDialog = false }) {
                    Text("Sluiten")
                }
            }
        )
    }

    if (showTafelschikkingDialog) {
        val playerObjects = selectedPlayerNames.map { name ->
            val prof = scoreManager.getPlayerProfile(name)
            Player(name = name, colorHex = prof.colorHex, avatarEmoji = prof.avatarEmoji)
        }
        TafelschikkingDialog(
            players = playerObjects,
            onDismiss = { showTafelschikkingDialog = false },
            onApplyOrder = { newOrdered ->
                selectedPlayerNames = newOrdered.map { it.name }.toMutableList()
            }
        )
    }
}
