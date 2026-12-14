package nl.nnbp.gamesapp.ui.screens.settings

import android.content.Context
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ViewList
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.ChevronLeft
import androidx.compose.material.icons.filled.ChevronRight
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayedGame
import nl.nnbp.gamesapp.ui.components.AppCard
import nl.nnbp.gamesapp.ui.components.GameLogoImageByName
import nl.nnbp.gamesapp.ui.components.SectionTitle
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen
import java.text.SimpleDateFormat
import java.util.*

private data class CalendarDayKey(val year: Int, val month: Int, val day: Int) : Comparable<CalendarDayKey> {
    override fun compareTo(other: CalendarDayKey): Int {
        if (year != other.year) return year.compareTo(other.year)
        if (month != other.month) return month.compareTo(other.month)
        return day.compareTo(other.day)
    }

    fun toCalendar(): Calendar = Calendar.getInstance().apply {
        set(Calendar.YEAR, year)
        set(Calendar.MONTH, month)
        set(Calendar.DAY_OF_MONTH, day)
        set(Calendar.HOUR_OF_DAY, 0)
        set(Calendar.MINUTE, 0)
        set(Calendar.SECOND, 0)
        set(Calendar.MILLISECOND, 0)
    }

    companion object {
        fun fromTimestamp(ts: Long): CalendarDayKey {
            val c = Calendar.getInstance().apply { timeInMillis = ts }
            return CalendarDayKey(c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH))
        }

        fun today(): CalendarDayKey = fromTimestamp(System.currentTimeMillis())
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SpelsessiesBeheerScreen(
    onNavigateBack: () -> Unit
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val games by scoreManager.playedGames.collectAsState()
    val uiPrefs = remember { context.getSharedPreferences("games_app_ui_prefs", Context.MODE_PRIVATE) }
    val dutchLocale = remember { Locale.forLanguageTag("nl-NL") }

    var isCalendarView by remember { mutableStateOf(uiPrefs.getBoolean("sessions_calendar_view", false)) }
    var selectedGameFilter by remember { mutableStateOf<String?>(null) }
    var sessionToDelete by remember { mutableStateOf<PlayedGame?>(null) }

    val filteredGames = remember(games, selectedGameFilter) {
        if (selectedGameFilter == null || selectedGameFilter == "Alle") {
            games.sortedByDescending { it.timestamp }
        } else {
            games.filter { scoreManager.matchesGameName(it.gameName, selectedGameFilter!!) }
                .sortedByDescending { it.timestamp }
        }
    }

    // Map per kalenderdag (voor zowel lijst als kalender)
    val gamesByDayKey = remember(filteredGames) {
        val map = linkedMapOf<CalendarDayKey, MutableList<PlayedGame>>()
        for (game in filteredGames) {
            val key = CalendarDayKey.fromTimestamp(game.timestamp)
            map.getOrPut(key) { mutableListOf() }.add(game)
        }
        map
    }

    // Kalender staat: start op vandaag of meest recente speeldag
    val initialDay = remember(games) {
        val today = CalendarDayKey.today()
        if (games.any { CalendarDayKey.fromTimestamp(it.timestamp) == today }) {
            today
        } else {
            games.maxByOrNull { it.timestamp }?.let { CalendarDayKey.fromTimestamp(it.timestamp) } ?: today
        }
    }
    var displayedYear by remember { mutableIntStateOf(initialDay.year) }
    var displayedMonth by remember { mutableIntStateOf(initialDay.month) } // 0-based Calendar.MONTH
    var selectedDay by remember { mutableStateOf(initialDay) }

    // Als het spelfilter verandert en de geselecteerde dag leeg is, spring naar de nieuwste speeldag van dat filter
    LaunchedEffect(selectedGameFilter) {
        if (isCalendarView && gamesByDayKey[selectedDay].isNullOrEmpty()) {
            filteredGames.firstOrNull()?.let { latest ->
                val latestKey = CalendarDayKey.fromTimestamp(latest.timestamp)
                selectedDay = latestKey
                displayedYear = latestKey.year
                displayedMonth = latestKey.month
            }
        }
    }

    // Groepeer per dag (Vandaag, Gisteren, of Datum) voor lijstweergave
    val groupedGames = remember(filteredGames) {
        val calNow = Calendar.getInstance()
        val calYesterday = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
        val dateFormat = SimpleDateFormat("EEEE d MMMM yyyy", dutchLocale)

        val map = linkedMapOf<String, MutableList<PlayedGame>>()
        for (game in filteredGames) {
            val calGame = Calendar.getInstance().apply { timeInMillis = game.timestamp }
            val key = when {
                calGame.get(Calendar.YEAR) == calNow.get(Calendar.YEAR) &&
                    calGame.get(Calendar.DAY_OF_YEAR) == calNow.get(Calendar.DAY_OF_YEAR) -> "Vandaag"
                calGame.get(Calendar.YEAR) == calYesterday.get(Calendar.YEAR) &&
                    calGame.get(Calendar.DAY_OF_YEAR) == calYesterday.get(Calendar.DAY_OF_YEAR) -> "Gisteren"
                else -> dateFormat.format(Date(game.timestamp)).replaceFirstChar { it.uppercase() }
            }
            map.getOrPut(key) { mutableListOf() }.add(game)
        }
        map
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Spelsessies", fontWeight = FontWeight.Bold) },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                },
                actions = {
                    IconButton(onClick = {
                        isCalendarView = !isCalendarView
                        uiPrefs.edit().putBoolean("sessions_calendar_view", isCalendarView).apply()
                    }) {
                        Icon(
                            imageVector = if (isCalendarView) Icons.AutoMirrored.Filled.ViewList else Icons.Default.CalendarMonth,
                            contentDescription = if (isCalendarView) "Lijstweergave" else "Kalenderweergave",
                            tint = PrimaryBlue
                        )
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
            // Segmented Lijst / Kalender schakelaar
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 6.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilterChip(
                    selected = !isCalendarView,
                    onClick = {
                        isCalendarView = false
                        uiPrefs.edit().putBoolean("sessions_calendar_view", false).apply()
                    },
                    label = { Text("Lijst") },
                    leadingIcon = {
                        Icon(Icons.AutoMirrored.Filled.ViewList, contentDescription = null, modifier = Modifier.size(16.dp))
                    },
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(12.dp)
                )
                FilterChip(
                    selected = isCalendarView,
                    onClick = {
                        isCalendarView = true
                        uiPrefs.edit().putBoolean("sessions_calendar_view", true).apply()
                    },
                    label = { Text("Kalender") },
                    leadingIcon = {
                        Icon(Icons.Default.CalendarMonth, contentDescription = null, modifier = Modifier.size(16.dp))
                    },
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(12.dp)
                )
            }

            // Filter chips per spel
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .horizontalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp, vertical = 4.dp),
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                FilterChip(
                    selected = selectedGameFilter == null || selectedGameFilter == "Alle",
                    onClick = { selectedGameFilter = "Alle" },
                    label = { Text("Alle (${games.size})") },
                    shape = RoundedCornerShape(16.dp)
                )

                GameType.entries.forEach { game ->
                    val count = games.count { scoreManager.matchesGameName(it.gameName, game.displayName) }
                    if (count > 0) {
                        FilterChip(
                            selected = selectedGameFilter == game.displayName,
                            onClick = { selectedGameFilter = game.displayName },
                            label = { Text("${game.displayName} ($count)") },
                            shape = RoundedCornerShape(16.dp)
                        )
                    }
                }
            }

            if (isCalendarView) {
                val monthCells = remember(displayedYear, displayedMonth) {
                    buildMonthGridCells(displayedYear, displayedMonth)
                }
                val monthSessions = monthCells.filterNotNull().sumOf { gamesByDayKey[it]?.size ?: 0 }
                val monthActiveDays = monthCells.filterNotNull().count { !gamesByDayKey[it].isNullOrEmpty() }
                val todayKey = CalendarDayKey.today()
                val isCurrentMonth = displayedYear == todayKey.year && displayedMonth == todayKey.month
                val selectedDayGames = gamesByDayKey[selectedDay].orEmpty()

                val monthTitle = remember(displayedYear, displayedMonth) {
                    val cal = Calendar.getInstance().apply {
                        set(Calendar.YEAR, displayedYear)
                        set(Calendar.MONTH, displayedMonth)
                        set(Calendar.DAY_OF_MONTH, 1)
                    }
                    SimpleDateFormat("MMMM yyyy", dutchLocale).format(cal.time).replaceFirstChar { it.uppercase() }
                }

                val selectedDayTitle = remember(selectedDay) {
                    formatDayTitle(selectedDay, dutchLocale)
                }

                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(16.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    // Kalenderkaart
                    item {
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(16.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(14.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                // Maand header + navigatie
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    IconButton(onClick = {
                                        val c = Calendar.getInstance().apply {
                                            set(Calendar.YEAR, displayedYear)
                                            set(Calendar.MONTH, displayedMonth)
                                            set(Calendar.DAY_OF_MONTH, 1)
                                            add(Calendar.MONTH, -1)
                                        }
                                        displayedYear = c.get(Calendar.YEAR)
                                        displayedMonth = c.get(Calendar.MONTH)
                                        val newCells = buildMonthGridCells(displayedYear, displayedMonth).filterNotNull()
                                        selectedDay = newCells.lastOrNull { !gamesByDayKey[it].isNullOrEmpty() }
                                            ?: CalendarDayKey(displayedYear, displayedMonth, 1)
                                    }) {
                                        Icon(Icons.Default.ChevronLeft, contentDescription = "Vorige maand")
                                    }

                                    Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                        Text(
                                            text = monthTitle,
                                            style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                                        )
                                        Text(
                                            text = if (monthSessions == 0) {
                                                "Geen potjes deze maand"
                                            } else {
                                                "$monthSessions ${if (monthSessions == 1) "potje" else "potjes"} • $monthActiveDays ${if (monthActiveDays == 1) "speeldag" else "speeldagen"}"
                                            },
                                            style = MaterialTheme.typography.labelSmall,
                                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                                        )
                                    }

                                    IconButton(onClick = {
                                        val c = Calendar.getInstance().apply {
                                            set(Calendar.YEAR, displayedYear)
                                            set(Calendar.MONTH, displayedMonth)
                                            set(Calendar.DAY_OF_MONTH, 1)
                                            add(Calendar.MONTH, 1)
                                        }
                                        displayedYear = c.get(Calendar.YEAR)
                                        displayedMonth = c.get(Calendar.MONTH)
                                        val newCells = buildMonthGridCells(displayedYear, displayedMonth).filterNotNull()
                                        selectedDay = newCells.lastOrNull { !gamesByDayKey[it].isNullOrEmpty() }
                                            ?: CalendarDayKey(displayedYear, displayedMonth, 1)
                                    }) {
                                        Icon(Icons.Default.ChevronRight, contentDescription = "Volgende maand")
                                    }
                                }

                                if (!isCurrentMonth) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.Center
                                    ) {
                                        AssistChip(
                                            onClick = {
                                                displayedYear = todayKey.year
                                                displayedMonth = todayKey.month
                                                selectedDay = todayKey
                                            },
                                            label = { Text("Naar vandaag", fontSize = 12.sp) }
                                        )
                                    }
                                }

                                // Weekdagen header (Ma t/m Zo)
                                Row(modifier = Modifier.fillMaxWidth()) {
                                    listOf("Ma", "Di", "Wo", "Do", "Vr", "Za", "Zo").forEach { dayName ->
                                        Text(
                                            text = dayName,
                                            modifier = Modifier.weight(1f),
                                            textAlign = TextAlign.Center,
                                            style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.SemiBold),
                                            color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                                        )
                                    }
                                }

                                // Weken (rijen van 7 cellen)
                                val rows = monthCells.chunked(7)
                                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    rows.forEach { week ->
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.spacedBy(4.dp)
                                        ) {
                                            for (i in 0 until 7) {
                                                val cell = week.getOrNull(i)
                                                if (cell == null) {
                                                    Spacer(modifier = Modifier.weight(1f).height(44.dp))
                                                } else {
                                                    val dayGames = gamesByDayKey[cell].orEmpty()
                                                    val hasGames = dayGames.isNotEmpty()
                                                    val isSelected = cell == selectedDay
                                                    val isToday = cell == todayKey

                                                    val bgColor = when {
                                                        isSelected -> PrimaryBlue
                                                        hasGames -> PrimaryBlue.copy(alpha = 0.14f)
                                                        else -> Color.Transparent
                                                    }

                                                    Box(
                                                        modifier = Modifier
                                                            .weight(1f)
                                                            .height(44.dp)
                                                            .clip(RoundedCornerShape(10.dp))
                                                            .background(bgColor)
                                                            .then(
                                                                if (isToday && !isSelected) {
                                                                    Modifier.border(
                                                                        BorderStroke(1.5.dp, PrimaryBlue.copy(alpha = 0.75f)),
                                                                        RoundedCornerShape(10.dp)
                                                                    )
                                                                } else {
                                                                    Modifier
                                                                }
                                                            )
                                                            .clickable { selectedDay = cell },
                                                        contentAlignment = Alignment.Center
                                                    ) {
                                                        Column(
                                                            horizontalAlignment = Alignment.CenterHorizontally,
                                                            verticalArrangement = Arrangement.Center
                                                        ) {
                                                            Text(
                                                                text = cell.day.toString(),
                                                                fontSize = 13.sp,
                                                                fontWeight = if (isSelected || hasGames) FontWeight.Bold else FontWeight.Normal,
                                                                color = when {
                                                                    isSelected -> Color.White
                                                                    hasGames -> MaterialTheme.colorScheme.onSurface
                                                                    else -> MaterialTheme.colorScheme.onSurface.copy(alpha = 0.65f)
                                                                }
                                                            )
                                                            Spacer(modifier = Modifier.height(2.dp))
                                                            if (hasGames) {
                                                                Row(
                                                                    horizontalArrangement = Arrangement.spacedBy(2.dp),
                                                                    verticalAlignment = Alignment.CenterVertically
                                                                ) {
                                                                    dayGames.take(3).forEachIndexed { idx, _ ->
                                                                        val dotColor = if (isSelected) {
                                                                            Color.White
                                                                        } else {
                                                                            when (idx % 3) {
                                                                                0 -> PrimaryBlue
                                                                                1 -> AccentOrange
                                                                                else -> SuccessGreen
                                                                            }
                                                                        }
                                                                        Box(
                                                                            modifier = Modifier
                                                                                .size(5.dp)
                                                                                .clip(CircleShape)
                                                                                .background(dotColor)
                                                                        )
                                                                    }
                                                                    if (dayGames.size > 3) {
                                                                        Text(
                                                                            text = "+",
                                                                            fontSize = 9.sp,
                                                                            fontWeight = FontWeight.Black,
                                                                            color = if (isSelected) Color.White else RoyalPurple
                                                                        )
                                                                    }
                                                                }
                                                            } else {
                                                                Spacer(modifier = Modifier.height(5.dp))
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

                    // Sessies op de gekozen dag
                    if (selectedDayGames.isNotEmpty()) {
                        item {
                            SectionTitle(
                                title = selectedDayTitle,
                                trailingText = "${selectedDayGames.size} ${if (selectedDayGames.size == 1) "potje" else "potjes"}"
                            )
                        }
                        items(selectedDayGames, key = { it.id }) { game ->
                            SessionRowCard(
                                game = game,
                                onDeleteClick = { sessionToDelete = game }
                            )
                        }
                    } else {
                        item {
                            AppCard {
                                Column(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .padding(vertical = 12.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Text(
                                        text = "Geen spelsessies op $selectedDayTitle",
                                        style = MaterialTheme.typography.titleSmall.copy(fontWeight = FontWeight.SemiBold),
                                        textAlign = TextAlign.Center
                                    )
                                    val latestInMonth = monthCells.filterNotNull().lastOrNull { !gamesByDayKey[it].isNullOrEmpty() }
                                    val latestOverall = filteredGames.firstOrNull()?.let { CalendarDayKey.fromTimestamp(it.timestamp) }
                                    if (latestInMonth != null) {
                                        TextButton(onClick = { selectedDay = latestInMonth }) {
                                            Text("Toon laatste speeldag deze maand (${latestInMonth.day} ${monthTitle.substringBefore(" ").lowercase()})")
                                        }
                                    } else if (latestOverall != null) {
                                        TextButton(onClick = {
                                            selectedDay = latestOverall
                                            displayedYear = latestOverall.year
                                            displayedMonth = latestOverall.month
                                        }) {
                                            Text("Spring naar laatste speeldag (${formatDayTitle(latestOverall, dutchLocale)})")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            } else if (filteredGames.isEmpty()) {
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(32.dp),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = "Geen spelsessies gevonden.",
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                    )
                }
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    contentPadding = PaddingValues(16.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    groupedGames.forEach { (dagTitel, dagGames) ->
                        item(key = dagTitel) {
                            SectionTitle(
                                title = dagTitel,
                                trailingText = "${dagGames.size} ${if (dagGames.size == 1) "potje" else "potjes"}"
                            )
                        }

                        items(dagGames, key = { it.id }) { game ->
                            SessionRowCard(
                                game = game,
                                onDeleteClick = { sessionToDelete = game }
                            )
                        }
                    }
                }
            }
        }
    }

    sessionToDelete?.let { session ->
        AlertDialog(
            onDismissRequest = { sessionToDelete = null },
            title = { Text("Spelsessie verwijderen?") },
            text = { Text("Weet je zeker dat je ${session.sessionTitle} wilt verwijderen?") },
            confirmButton = {
                TextButton(
                    onClick = {
                        scoreManager.deleteGame(session.id)
                        sessionToDelete = null
                    }
                ) {
                    Text("Verwijderen", color = MaterialTheme.colorScheme.error)
                }
            },
            dismissButton = {
                TextButton(onClick = { sessionToDelete = null }) {
                    Text("Annuleren")
                }
            }
        )
    }
}

@Composable
private fun SessionRowCard(
    game: PlayedGame,
    onDeleteClick: () -> Unit
) {
    AppCard {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Row(
                modifier = Modifier.weight(1f),
                verticalAlignment = Alignment.CenterVertically
            ) {
                GameLogoImageByName(gameName = game.gameName, size = 40.dp, cornerRadius = 10.dp)
                Spacer(modifier = Modifier.width(12.dp))
                Column {
                    Text(
                        text = game.sessionTitle,
                        style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                    )
                    Spacer(modifier = Modifier.height(2.dp))
                    val timeStr = SimpleDateFormat("HH:mm", Locale.getDefault()).format(Date(game.timestamp))
                    Text(
                        text = "$timeStr • Winnaar: ${if (game.winner.isEmpty()) "Gelijkspel" else game.winner}",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.6f)
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = game.scores.joinToString(", ") { "${it.playerName}: ${it.score}" },
                        style = MaterialTheme.typography.bodySmall,
                        color = PrimaryBlue
                    )
                }
            }

            IconButton(onClick = onDeleteClick) {
                Icon(
                    Icons.Default.Delete,
                    contentDescription = "Verwijderen",
                    tint = MaterialTheme.colorScheme.error.copy(alpha = 0.7f),
                    modifier = Modifier.size(20.dp)
                )
            }
        }
    }
}

private fun buildMonthGridCells(year: Int, month: Int): List<CalendarDayKey?> {
    val cal = Calendar.getInstance().apply {
        set(Calendar.YEAR, year)
        set(Calendar.MONTH, month)
        set(Calendar.DAY_OF_MONTH, 1)
    }
    val daysInMonth = cal.getActualMaximum(Calendar.DAY_OF_MONTH)
    val firstDayOfWeek = cal.get(Calendar.DAY_OF_WEEK) // Sunday=1, Monday=2..Saturday=7
    val leadingEmpty = (firstDayOfWeek + 5) % 7 // Monday=0 .. Sunday=6

    val result = mutableListOf<CalendarDayKey?>()
    repeat(leadingEmpty) { result.add(null) }
    for (day in 1..daysInMonth) {
        result.add(CalendarDayKey(year, month, day))
    }
    return result
}

private fun formatDayTitle(dayKey: CalendarDayKey, locale: Locale): String {
    val today = CalendarDayKey.today()
    val yesterdayCal = Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) }
    val yesterday = CalendarDayKey(
        yesterdayCal.get(Calendar.YEAR),
        yesterdayCal.get(Calendar.MONTH),
        yesterdayCal.get(Calendar.DAY_OF_MONTH)
    )
    val shortDate = SimpleDateFormat("d MMM", locale).format(dayKey.toCalendar().time)
    return when (dayKey) {
        today -> "Vandaag ($shortDate)"
        yesterday -> "Gisteren ($shortDate)"
        else -> SimpleDateFormat("EEEE d MMMM yyyy", locale)
            .format(dayKey.toCalendar().time)
            .replaceFirstChar { it.uppercase() }
    }
}
