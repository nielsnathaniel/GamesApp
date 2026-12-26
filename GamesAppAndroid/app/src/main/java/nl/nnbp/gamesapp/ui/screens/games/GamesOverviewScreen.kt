package nl.nnbp.gamesapp.ui.screens.games

import android.content.Context
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items as lazyListItems
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.GridItemSpan
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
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
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.LiveScoreboardManager
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameSortOption
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.Player
import nl.nnbp.gamesapp.ui.components.GameLogoImage
import nl.nnbp.gamesapp.ui.components.GameLogoImageByName
import nl.nnbp.gamesapp.ui.components.GameRequestDialog
import nl.nnbp.gamesapp.ui.components.LiveScoreboardHubDialog
import nl.nnbp.gamesapp.ui.components.StartspelerKiezerDialog
import nl.nnbp.gamesapp.ui.components.TafelschikkingDialog
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GamesOverviewScreen(
    onGameSelected: (GameType) -> Unit,
    onResumeActiveGame: (String) -> Unit
) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }
    val liveScoreboardManager = remember { LiveScoreboardManager.getInstance(context) }

    val playedGames by scoreManager.playedGames.collectAsState()
    val activeSession by activeGameManager.activeSession.collectAsState()
    val isLiveHosting by liveScoreboardManager.isHosting.collectAsState()
    val liveHostCode by liveScoreboardManager.hostRoomCode.collectAsState()
    val liveHostPayload by liveScoreboardManager.currentHostPayload.collectAsState()

    val uiPrefs = remember { context.getSharedPreferences("games_app_ui_prefs", Context.MODE_PRIVATE) }
    var isListView by remember { mutableStateOf(uiPrefs.getBoolean("games_list_view", false)) }
    var sortOption by remember { mutableStateOf(GameSortOption.TOEGEVOEGD) }
    var showSortMenu by remember { mutableStateOf(false) }
    var showDiscardDraftDialog by remember { mutableStateOf(false) }
    var showTafelschikkingDialog by remember { mutableStateOf(false) }
    var showStartspelerDialog by remember { mutableStateOf(false) }
    var showLiveScoreboardDialog by remember { mutableStateOf(false) }
    var showGameRequestDialog by remember { mutableStateOf(false) }
    var searchQuery by remember { mutableStateOf("") }
    val savedPlayerNames by scoreManager.savedPlayerNames.collectAsState()

    val sortedGames = remember(sortOption, playedGames) {
        when (sortOption) {
            GameSortOption.POPULAIR -> {
                val counts = scoreManager.mostPlayedGames().toMap()
                GameType.entries.sortedByDescending { counts[it.displayName] ?: 0 }
            }
            GameSortOption.ALFABETISCH -> {
                GameType.entries.sortedWith(
                    compareBy<GameType> { stripLeadingArticle(it.displayName) }
                        .thenBy { it.displayName.lowercase() }
                )
            }
            GameSortOption.TOEGEVOEGD -> {
                GameType.entries
            }
        }
    }

    val filteredGames = remember(sortedGames, searchQuery) {
        val q = searchQuery.trim()
        if (q.isEmpty()) {
            sortedGames
        } else {
            val normQ = q.lowercase().replace(" ", "").replace(".", "").replace("-", "")
            sortedGames.filter { game ->
                val name = game.displayName
                val normName = name.lowercase().replace(" ", "").replace(".", "").replace("-", "")
                name.contains(q, ignoreCase = true) ||
                    game.description.contains(q, ignoreCase = true) ||
                    normName.contains(normQ) ||
                    (normQ.contains("crokinole") && normName.contains("crockinole")) ||
                    (normQ.contains("hartenjag") && normName.contains("schoppenvrouwen"))
            }
        }
    }

    val qTrimmed = searchQuery.trim()
    val showLiveTool = qTrimmed.isEmpty() || "live scorebord 2e telefoon scherm deler starter".contains(qTrimmed, ignoreCase = true)
    val showStartspelerTool = qTrimmed.isEmpty() || "wie begint startspeler kiezer willekeurig".contains(qTrimmed, ignoreCase = true)
    val showTafelschikkingTool = qTrimmed.isEmpty() || "tafelschikking tafel wie zit waar".contains(qTrimmed, ignoreCase = true)
    val showAnyTool = showLiveTool || showStartspelerTool || showTafelschikkingTool

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "Spellen",
                        style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold)
                    )
                },
                actions = {
                    IconButton(onClick = { showLiveScoreboardDialog = true }) {
                        Icon(
                            imageVector = Icons.Default.Sensors,
                            contentDescription = "Live Scorebord 2e scherm",
                            tint = if (isLiveHosting) SuccessGreen else PrimaryBlue
                        )
                    }

                    IconButton(onClick = {
                        isListView = !isListView
                        uiPrefs.edit().putBoolean("games_list_view", isListView).apply()
                    }) {
                        Icon(
                            imageVector = if (isListView) Icons.Default.GridView else Icons.Default.ViewList,
                            contentDescription = if (isListView) "Tegelweergave" else "Lijstweergave"
                        )
                    }

                    Box {
                        IconButton(onClick = { showSortMenu = true }) {
                            Icon(
                                imageVector = Icons.Default.FilterList,
                                contentDescription = "Sorteer spellen",
                                tint = if (sortOption != GameSortOption.TOEGEVOEGD) AccentOrange else MaterialTheme.colorScheme.onSurface
                            )
                        }
                        DropdownMenu(
                            expanded = showSortMenu,
                            onDismissRequest = { showSortMenu = false }
                        ) {
                            GameSortOption.entries.forEach { option ->
                                DropdownMenuItem(
                                    text = { Text(option.title) },
                                    onClick = {
                                        sortOption = option
                                        showSortMenu = false
                                    },
                                    leadingIcon = {
                                        when (option) {
                                            GameSortOption.POPULAIR -> Icon(Icons.Default.Whatshot, null, tint = AccentOrange)
                                            GameSortOption.TOEGEVOEGD -> Icon(Icons.Default.Schedule, null, tint = PrimaryBlue)
                                            GameSortOption.ALFABETISCH -> Icon(Icons.Default.SortByAlpha, null, tint = RoyalPurple)
                                        }
                                    },
                                    trailingIcon = {
                                        if (sortOption == option) {
                                            Icon(Icons.Default.Check, null, tint = PrimaryBlue)
                                        }
                                    }
                                )
                            }
                        }
                    }
                }
            )
        }
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
        ) {
            // Actieve Live Scorebord uitzending banner
            if (isLiveHosting) {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 6.dp)
                        .clickable { showLiveScoreboardDialog = true },
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = SuccessGreen.copy(alpha = 0.14f))
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(10.dp)
                                .clip(CircleShape)
                                .background(SuccessGreen)
                        )
                        Column(modifier = Modifier.weight(1f)) {
                            Text(
                                text = "LIVE • Code ${LiveScoreboardManager.shortDisplayCode(liveHostCode)}",
                                fontWeight = FontWeight.Bold,
                                fontSize = 13.sp,
                                color = SuccessGreen
                            )
                            val dealer = liveHostPayload?.safeDealerName
                            val starter = liveHostPayload?.safeStarterName
                            Text(
                                text = if (dealer != null && starter != null) "🃏 $dealer  •  🎯 $starter" else "2e telefoon kijkt live mee",
                                fontSize = 11.sp,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }
                        IconButton(onClick = { liveScoreboardManager.rotateDealerAndStarter() }) {
                            Icon(Icons.Default.SkipNext, contentDescription = "Schuif 1 door", tint = PrimaryBlue)
                        }
                        FilledTonalButton(
                            onClick = { showLiveScoreboardDialog = true },
                            contentPadding = PaddingValues(horizontal = 10.dp, vertical = 0.dp)
                        ) {
                            Text("Beheer", fontSize = 12.sp)
                        }
                    }
                }
            }

            // Actieve sessie banner (als er een concept/actief spel is)
            activeSession?.let { session ->
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 16.dp, vertical = 8.dp),
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = PrimaryBlue.copy(alpha = 0.12f))
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                GameLogoImageByName(gameName = session.gameName, size = 32.dp, cornerRadius = 8.dp)
                                Spacer(modifier = Modifier.width(10.dp))
                                Text(
                                    text = "Lopend potje: ${session.gameName}",
                                    style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                                    color = PrimaryBlue
                                )
                            }
                            Text(
                                text = "Ronde ${session.currentRound} • ${session.playerNames.joinToString(", ")}",
                                style = MaterialTheme.typography.bodySmall,
                                maxLines = 1,
                                overflow = TextOverflow.Ellipsis
                            )
                        }

                        Row(horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                            IconButton(onClick = { showDiscardDraftDialog = true }) {
                                Icon(Icons.Default.Close, contentDescription = "Verwijderen", tint = MaterialTheme.colorScheme.error)
                            }
                            Button(
                                onClick = { onResumeActiveGame(session.gameName) },
                                contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp)
                            ) {
                                Text("Hervat")
                            }
                        }
                    }
                }
            }

            // Zoekbalk voor spellen en tools
            OutlinedTextField(
                value = searchQuery,
                onValueChange = { searchQuery = it },
                placeholder = { Text("Zoek een spel of tool...") },
                leadingIcon = { Icon(Icons.Default.Search, contentDescription = "Zoeken") },
                trailingIcon = {
                    if (searchQuery.isNotEmpty()) {
                        IconButton(onClick = { searchQuery = "" }) {
                            Icon(Icons.Default.Close, contentDescription = "Zoekterm wissen")
                        }
                    }
                },
                singleLine = true,
                shape = RoundedCornerShape(16.dp),
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 6.dp)
            )

            if (filteredGames.isEmpty() && !showAnyTool) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(32.dp),
                    verticalArrangement = Arrangement.Center,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Icon(
                        imageVector = Icons.Default.SearchOff,
                        contentDescription = null,
                        tint = Color.Gray,
                        modifier = Modifier.size(48.dp)
                    )
                    Spacer(modifier = Modifier.height(12.dp))
                    Text(
                        text = "Geen spel gevonden voor \"$searchQuery\"",
                        fontWeight = FontWeight.Bold,
                        fontSize = 16.sp
                    )
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = "Probeer een andere zoekterm of vraag dit spel direct aan!",
                        style = MaterialTheme.typography.bodySmall,
                        color = Color.Gray
                    )
                    Spacer(modifier = Modifier.height(16.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        OutlinedButton(onClick = { searchQuery = "" }) {
                            Text("Wis zoekterm")
                        }
                        Button(onClick = { showGameRequestDialog = true }) {
                            Icon(Icons.Default.AddComment, contentDescription = null, modifier = Modifier.size(16.dp))
                            Spacer(modifier = Modifier.width(6.dp))
                            Text("Spel aanvragen")
                        }
                    }
                }
            } else if (!isListView) {
                // Normale tegelweergave (2 kolommen) + Tools onderaan als 2 brede tegels (breedte van 2 tegels naast elkaar)
                LazyVerticalGrid(
                    columns = GridCells.Fixed(2),
                    contentPadding = PaddingValues(16.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.fillMaxSize()
                ) {
                    items(filteredGames) { game ->
                        val playCount = playedGames.count { scoreManager.matchesGameName(it.gameName, game.displayName) }
                        GameGridCard(
                            game = game,
                            playCount = playCount,
                            onClick = { onGameSelected(game) }
                        )
                    }

                    if (showAnyTool) {
                        // Tools kopje onderaan (altijd volle breedte)
                        item(span = { GridItemSpan(2) }) {
                            ToolsSectionHeader(modifier = Modifier.padding(top = 8.dp))
                        }

                        if (showLiveTool) {
                            item(span = { GridItemSpan(2) }) {
                                ToolWideCard(
                                    emoji = "📡",
                                    title = "Live Scorebord",
                                    subtitle = "Koppel 2e telefoon voor live stand, deler & starter",
                                    badgeColor = PrimaryBlue,
                                    onClick = { showLiveScoreboardDialog = true }
                                )
                            }
                        }

                        if (showStartspelerTool) {
                            item(span = { GridItemSpan(2) }) {
                                ToolWideCard(
                                    emoji = "👆",
                                    title = "Wie begint?",
                                    subtitle = "Bepaal willekeurig de startspeler",
                                    badgeColor = AccentOrange,
                                    onClick = { showStartspelerDialog = true }
                                )
                            }
                        }

                        if (showTafelschikkingTool) {
                            item(span = { GridItemSpan(2) }) {
                                ToolWideCard(
                                    emoji = "🎲",
                                    title = "Tafelschikking",
                                    subtitle = "Wie zit waar? Draai & bepaal startspeler",
                                    badgeColor = SuccessGreen,
                                    onClick = { showTafelschikkingDialog = true }
                                )
                            }
                        }
                    }
                }
            } else {
                // Lijstweergave + Tools apart onderaan onder het kopje Tools
                LazyColumn(
                    contentPadding = PaddingValues(16.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp),
                    modifier = Modifier.fillMaxSize()
                ) {
                    lazyListItems(filteredGames) { game ->
                        val playCount = playedGames.count { scoreManager.matchesGameName(it.gameName, game.displayName) }
                        GameListCard(
                            game = game,
                            playCount = playCount,
                            onClick = { onGameSelected(game) }
                        )
                    }

                    if (showAnyTool) {
                        item {
                            ToolsSectionHeader(modifier = Modifier.padding(top = 10.dp))
                        }

                        if (showLiveTool) {
                            item {
                                ToolListCard(
                                    emoji = "📡",
                                    title = "Live Scorebord",
                                    subtitle = "Koppel 2e telefoon voor live stand, deler & starter",
                                    badgeColor = PrimaryBlue,
                                    onClick = { showLiveScoreboardDialog = true }
                                )
                            }
                        }

                        if (showStartspelerTool) {
                            item {
                                ToolListCard(
                                    emoji = "👆",
                                    title = "Wie begint?",
                                    subtitle = "Bepaal willekeurig de startspeler",
                                    badgeColor = AccentOrange,
                                    onClick = { showStartspelerDialog = true }
                                )
                            }
                        }

                        if (showTafelschikkingTool) {
                            item {
                                ToolListCard(
                                    emoji = "🎲",
                                    title = "Tafelschikking",
                                    subtitle = "Wie zit waar? Draai & bepaal startspeler",
                                    badgeColor = SuccessGreen,
                                    onClick = { showTafelschikkingDialog = true }
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    if (showDiscardDraftDialog) {
        AlertDialog(
            onDismissRequest = { showDiscardDraftDialog = false },
            title = { Text("Lopend spel verwijderen?") },
            text = { Text("Weet je zeker dat je het opgeslagen lopende spel wilt wissen?") },
            confirmButton = {
                TextButton(
                    onClick = {
                        activeGameManager.clearActiveGame()
                        showDiscardDraftDialog = false
                    }
                ) {
                    Text("Wissen", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { showDiscardDraftDialog = false }) {
                    Text("Annuleren")
                }
            }
        )
    }

    if (showStartspelerDialog) {
        val savedTafel = scoreManager.getSavedTafelschikking()
        val players = when {
            savedTafel.isNotEmpty() -> savedTafel
            savedPlayerNames.isNotEmpty() -> savedPlayerNames.take(8)
            else -> listOf("Speler 1", "Speler 2", "Speler 3", "Speler 4")
        }
        StartspelerKiezerDialog(
            players = players,
            onDismiss = { showStartspelerDialog = false },
            onStartspelerChosen = {}
        )
    }

    if (showLiveScoreboardDialog) {
        LiveScoreboardHubDialog(
            onDismiss = { showLiveScoreboardDialog = false }
        )
    }

    if (showGameRequestDialog) {
        GameRequestDialog(
            onDismiss = { showGameRequestDialog = false }
        )
    }

    if (showTafelschikkingDialog) {
        val savedTafel = scoreManager.getSavedTafelschikking()
        val players = if (savedTafel.isNotEmpty()) {
            savedTafel.map { name ->
                val prof = scoreManager.getPlayerProfile(name)
                Player(name = name, colorHex = prof.colorHex, avatarEmoji = prof.avatarEmoji)
            }
        } else if (savedPlayerNames.isNotEmpty()) {
            savedPlayerNames.take(6).map { name ->
                val prof = scoreManager.getPlayerProfile(name)
                Player(name = name, colorHex = prof.colorHex, avatarEmoji = prof.avatarEmoji)
            }
        } else {
            emptyList()
        }
        TafelschikkingDialog(
            players = players,
            onDismiss = { showTafelschikkingDialog = false },
            onApplyOrder = { ordered ->
                scoreManager.saveTafelschikking(ordered.map { it.name })
                showTafelschikkingDialog = false
            }
        )
    }
}

@Composable
fun GameGridCard(
    game: GameType,
    playCount: Int,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .height(180.dp)
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(14.dp)
        ) {
            Column(
                modifier = Modifier.fillMaxSize(),
                verticalArrangement = Arrangement.SpaceBetween
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.Top
                ) {
                    GameLogoImage(gameType = game, size = 52.dp, cornerRadius = 13.dp)

                    if (playCount > 0) {
                        Surface(
                            shape = RoundedCornerShape(10.dp),
                            color = AccentOrange.copy(alpha = 0.15f)
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "🔥 ${playCount}x",
                                    style = MaterialTheme.typography.labelSmall.copy(
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.Bold,
                                        color = AccentOrange
                                    )
                                )
                            }
                        }
                    }
                }

                Column {
                    Text(
                        text = game.displayName,
                        style = MaterialTheme.typography.titleMedium.copy(
                            fontWeight = FontWeight.Bold,
                            lineHeight = 19.sp
                        ),
                        maxLines = 2,
                        overflow = TextOverflow.Ellipsis
                    )
                    Spacer(modifier = Modifier.height(2.dp))
                    Text(
                        text = "${game.minPlayers}-${game.maxPlayers} spelers",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                    )
                    Spacer(modifier = Modifier.height(2.dp))
                    Text(
                        text = if (game.isLowestScoreWins) "Minste punten wint" else "Hoogste score wint",
                        style = MaterialTheme.typography.labelSmall.copy(fontSize = 10.sp),
                        color = if (game.isLowestScoreWins) AccentOrange else PrimaryBlue
                    )
                }
            }
        }
    }
}

@Composable
fun GameListCard(
    game: GameType,
    playCount: Int,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            GameLogoImage(gameType = game, size = 46.dp, cornerRadius = 10.dp)
            Spacer(modifier = Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = game.displayName,
                    style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
                Text(
                    text = "${game.minPlayers}-${game.maxPlayers} spelers • " +
                            if (game.isLowestScoreWins) "Minste wint" else "Hoogste wint",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
            if (playCount > 0) {
                Surface(
                    shape = RoundedCornerShape(10.dp),
                    color = AccentOrange.copy(alpha = 0.15f)
                ) {
                    Text(
                        text = "🔥 ${playCount}x",
                        style = MaterialTheme.typography.labelSmall.copy(
                            fontSize = 11.sp,
                            fontWeight = FontWeight.Bold,
                            color = AccentOrange
                        ),
                        modifier = Modifier.padding(horizontal = 7.dp, vertical = 3.dp)
                    )
                }
                Spacer(modifier = Modifier.width(6.dp))
            }
            Icon(
                imageVector = Icons.Default.ChevronRight,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.45f)
            )
        }
    }
}

@Composable
fun ToolsSectionHeader(modifier: Modifier = Modifier) {
    Row(
        modifier = modifier.fillMaxWidth(),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Icon(
            imageVector = Icons.Default.Build,
            contentDescription = null,
            tint = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f),
            modifier = Modifier.size(16.dp)
        )
        Text(
            text = "Tools",
            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold),
            color = MaterialTheme.colorScheme.onSurface
        )
    }
}

@Composable
fun ToolWideCard(
    emoji: String,
    title: String,
    subtitle: String,
    badgeColor: Color,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
        elevation = CardDefaults.cardElevation(defaultElevation = 2.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(16.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(56.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(badgeColor.copy(alpha = 0.18f)),
                contentAlignment = Alignment.Center
            ) {
                Text(emoji, fontSize = 26.sp)
            }
            Spacer(modifier = Modifier.width(14.dp))
            Column(modifier = Modifier.weight(1f)) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Text(
                        text = title,
                        style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                    )
                    Surface(
                        color = badgeColor,
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Text(
                            text = "TOOL",
                            color = Color.Black,
                            fontSize = 9.sp,
                            fontWeight = FontWeight.Black,
                            modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                        )
                    }
                }
                Spacer(modifier = Modifier.height(2.dp))
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                )
            }
            Icon(
                imageVector = Icons.Default.ChevronRight,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.5f)
            )
        }
    }
}

@Composable
fun ToolListCard(
    emoji: String,
    title: String,
    subtitle: String,
    badgeColor: Color,
    onClick: () -> Unit
) {
    Card(
        modifier = Modifier
            .fillMaxWidth()
            .clickable(onClick = onClick),
        shape = RoundedCornerShape(14.dp),
        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
        elevation = CardDefaults.cardElevation(defaultElevation = 1.dp)
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 12.dp, vertical = 10.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier
                    .size(46.dp)
                    .clip(RoundedCornerShape(10.dp))
                    .background(badgeColor.copy(alpha = 0.18f)),
                contentAlignment = Alignment.Center
            ) {
                Text(emoji, fontSize = 22.sp)
            }
            Spacer(modifier = Modifier.width(12.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = title,
                    style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                )
                Text(
                    text = subtitle,
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                )
            }
            Surface(
                color = badgeColor,
                shape = RoundedCornerShape(8.dp)
            ) {
                Text(
                    text = "TOOL",
                    color = Color.Black,
                    fontSize = 9.sp,
                    fontWeight = FontWeight.Black,
                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 2.dp)
                )
            }
            Spacer(modifier = Modifier.width(6.dp))
            Icon(
                imageVector = Icons.Default.ChevronRight,
                contentDescription = null,
                tint = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.45f)
            )
        }
    }
}


private fun stripLeadingArticle(name: String): String {
    val trimmed = name.trim()
    val lower = trimmed.lowercase()
    val articles = listOf("de ", "het ", "een ", "'t ", "the ", "a ", "an ")
    for (article in articles) {
        if (lower.startsWith(article)) {
            return lower.removePrefix(article).trim()
        }
    }
    return lower
}
