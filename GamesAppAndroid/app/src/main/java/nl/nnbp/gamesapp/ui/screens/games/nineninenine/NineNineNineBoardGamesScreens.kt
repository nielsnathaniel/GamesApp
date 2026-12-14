package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen

private val WeerwolfRoles = listOf("Burger 🧑‍🌾", "Weerwolf 🐺", "Ziener 🔮", "Heks 🧪", "Jager 🏹", "Cupido 💘", "Onschuldig Meisje 👀", "Burgemeester 🎖️")

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NineNineNineBoardGameScreen(
    gameType: GameType,
    onNavigateBack: () -> Unit
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val accent = when (gameType) {
        GameType.WINGSPAN -> Color(0xFF00ACC1)
        GameType.CATAN -> Color(0xFFFB8C00)
        GameType.CARCASSONNE -> Color(0xFF1E88E5)
        GameType.KWAKZALVERS -> Color(0xFF8E24AA)
        GameType.EL_DORADO -> Color(0xFFD4AF37)
        else -> Color(0xFFD32F2F)
    }

    var isStarted by remember { mutableStateOf(false) }
    var playerCount by remember { mutableStateOf(if (gameType == GameType.WEERWOLVEN) 8 else minOf(4, gameType.maxPlayers)) }
    val playerNames = remember { mutableStateListOf<String>().apply { repeat(16) { add("") } } }
    var selectedIdx by remember { mutableStateOf(0) }

    // Wingspan: 6 categories per player
    val wingspanSlots = remember { mutableStateListOf<MutableList<Int>>().apply { repeat(6) { add(mutableStateListOf(0, 0, 0, 0, 0, 0)) } } }
    // Catan
    var catanTarget by remember { mutableStateOf(10) }
    val catanDorpen = remember { mutableStateListOf<Int>().apply { repeat(6) { add(2) } } }
    val catanSteden = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    val catanOntw = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    var catanRouteOwner by remember { mutableStateOf<Int?>(null) }
    var catanKnightOwner by remember { mutableStateOf<Int?>(null) }
    // Carcassonne / Kwakzalvers / El Dorado
    val scores = remember { mutableStateListOf<Int>().apply { repeat(16) { add(0) } } }
    val rubies = remember { mutableStateListOf<Int>().apply { repeat(6) { add(1) } } }
    val explosions = remember { mutableStateListOf<Int>().apply { repeat(6) { add(0) } } }
    var kwakRound by remember { mutableStateOf(1) }
    // Weerwolven
    val roles = remember { mutableStateListOf<String>().apply { repeat(16) { add("Burger 🧑‍🌾") } } }
    val alive = remember { mutableStateListOf<Boolean>().apply { repeat(16) { add(true) } } }
    var dayNumber by remember { mutableStateOf(1) }
    var isNight by remember { mutableStateOf(true) }

    var showFaq by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }
    var customWinnerLabel by remember { mutableStateOf<String?>(null) }

    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }
    fun catanPoints(i: Int) = catanDorpen[i] + 2 * catanSteden[i] + catanOntw[i] + (if (catanRouteOwner == i) 2 else 0) + (if (catanKnightOwner == i) 2 else 0)
    fun wingspanTotal(i: Int) = wingspanSlots[i].sum()

    fun saveAndFinish(list: List<PlayerScore>, winnerName: String, displayWinner: String = winnerName) {
        scoreManager.saveGame(gameType.displayName, winnerName, list)
        soundManager.playBalzakSuccess()
        customWinnerLabel = displayWinner
        winnerScores = list
    }

    if (winnerScores != null) {
        val list = winnerScores!!
        WinnaarScreen(
            gameName = gameType.displayName,
            winnerName = customWinnerLabel ?: (list.firstOrNull { it.isWinner }?.playerName ?: "Speler 1"),
            scores = list,
            onFinish = { winnerScores = null; onNavigateBack() }
        )
        return
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        GameLogoImage(gameType = gameType, size = 32.dp, cornerRadius = 8.dp)
                        Spacer(Modifier.width(10.dp))
                        Text(gameType.displayName, fontWeight = FontWeight.Bold, maxLines = 1)
                    }
                },
                navigationIcon = { IconButton(onClick = onNavigateBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Terug") } },
                actions = { IconButton(onClick = { showFaq = true }) { Icon(Icons.AutoMirrored.Filled.HelpOutline, "Regels") } }
            )
        }
    ) { padding ->
        if (!isStarted) {
            NineNineNineSetupBody(
                padding = padding,
                gameType = gameType,
                subtitle = gameType.description,
                minPlayers = gameType.minPlayers,
                maxPlayers = gameType.maxPlayers,
                playerCount = playerCount,
                onPlayerCountChange = { playerCount = it },
                playerNames = playerNames,
                savedNames = savedNames,
                accentColor = accent,
                extraContent = if (gameType == GameType.CATAN) {
                    {
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Text("Winnen bij:", fontWeight = FontWeight.Bold)
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                listOf(10, 12, 14).forEach { t ->
                                    FilterChip(selected = catanTarget == t, onClick = { catanTarget = t }, label = { Text("$t pt") })
                                }
                            }
                        }
                    }
                } else null,
                onStart = {
                    activeNames().forEach { if (!it.startsWith("Speler ")) scoreManager.savePlayerName(it) }
                    isStarted = true
                }
            )
        } else {
            val names = activeNames()
            LazyColumn(
                modifier = Modifier.fillMaxSize().padding(padding),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                when (gameType) {
                    GameType.WINGSPAN -> {
                        val idx = selectedIdx.coerceIn(0, playerCount - 1)
                        val s = wingspanSlots[idx]
                        val cats = listOf(
                            Triple("🪶 Vogels (veerpunten)", Color(0xFF00ACC1), 0),
                            Triple("🃏 Bonuskaarten", Color(0xFF8E24AA), 1),
                            Triple("🎯 Einde-ronde-doelen", Color(0xFFFB8C00), 2),
                            Triple("🥚 Eieren (1 pt/ei)", Color(0xFFE91E63), 3),
                            Triple("🍒 Voedsel op kaarten", Color(0xFF43A047), 4),
                            Triple("📦 Weggestopte kaarten", Color(0xFF3949AB), 5)
                        )
                        item {
                            LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                items(playerCount) { p ->
                                    FilterChip(selected = idx == p, onClick = { selectedIdx = p }, label = { Text("${names[p]} (${wingspanTotal(p)} pt)") })
                                }
                            }
                        }
                        items(cats.size) { c ->
                            val (lbl, col, slotIdx) = cats[c]
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(12.dp)) {
                                Row(Modifier.fillMaxWidth().padding(10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                                    Text(lbl, fontWeight = FontWeight.Bold, fontSize = 13.sp, modifier = Modifier.weight(1f))
                                    Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
                                        SmallStepBtn("-5", Color(0xFFD32F2F)) { s[slotIdx] = maxOf(0, s[slotIdx] - 5) }
                                        SmallStepBtn("-1", Color(0xFFE53935)) { s[slotIdx] = maxOf(0, s[slotIdx] - 1) }
                                        Text("${s[slotIdx]}", fontWeight = FontWeight.Black, fontSize = 15.sp, modifier = Modifier.widthIn(min = 28.dp))
                                        SmallStepBtn("+1", col) { s[slotIdx] += 1 }
                                        SmallStepBtn("+5", col) { s[slotIdx] += 5 }
                                    }
                                }
                            }
                        }
                        item {
                            AppCard {
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                    Text("Totaal ${names[idx]}", fontWeight = FontWeight.Bold)
                                    Text("${wingspanTotal(idx)} pt", fontSize = 24.sp, fontWeight = FontWeight.Black, color = accent)
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = wingspanTotal(i), isWinner = false) }.sortedByDescending { it.score }
                                    val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
                                    saveAndFinish(sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }, winner)
                                },
                                modifier = Modifier.fillMaxWidth().height(52.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold) }
                        }
                    }

                    GameType.CATAN -> {
                        item {
                            AppCard {
                                Text("CATAN • DOEL: $catanTarget OVERWINNINGSPUNTEN", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Dorp=1 • Stad=2 • Ontw.=1 • Handelsroute=+2 • Riddermacht=+2", fontSize = 11.sp, color = Color.Gray)
                            }
                        }
                        items(playerCount) { idx ->
                            val pts = catanPoints(idx)
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                        Text("$pts / $catanTarget pt", fontWeight = FontWeight.Black, fontSize = 18.sp, color = if (pts >= catanTarget) Color(0xFF43A047) else accent)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        SmallStepBtn("🏠 -", Color.Gray) { catanDorpen[idx] = maxOf(0, catanDorpen[idx] - 1) }
                                        SmallStepBtn("🏠 + (${catanDorpen[idx]})", accent) { catanDorpen[idx] = minOf(5, catanDorpen[idx] + 1) }
                                        SmallStepBtn("🏰 + (${catanSteden[idx]})", Color(0xFF1E88E5)) { catanSteden[idx] = minOf(4, catanSteden[idx] + 1) }
                                        SmallStepBtn("📜 + (${catanOntw[idx]})", Color(0xFF8E24AA)) { catanOntw[idx] = minOf(5, catanOntw[idx] + 1) }
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        FilterChip(selected = catanRouteOwner == idx, onClick = { catanRouteOwner = if (catanRouteOwner == idx) null else idx }, label = { Text("🛣️ Route +2", fontSize = 11.sp) }, modifier = Modifier.weight(1f))
                                        FilterChip(selected = catanKnightOwner == idx, onClick = { catanKnightOwner = if (catanKnightOwner == idx) null else idx }, label = { Text("⚔️ Ridder +2", fontSize = 11.sp) }, modifier = Modifier.weight(1f))
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = catanPoints(i), isWinner = false) }.sortedByDescending { it.score }
                                    val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
                                    saveAndFinish(sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }, winner)
                                },
                                modifier = Modifier.fillMaxWidth().height(52.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold) }
                        }
                    }

                    GameType.CARCASSONNE -> {
                        item {
                            AppCard {
                                Text("CARCASSONNE • LIVE SCORESPOOR", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Weg +1/tegel • Stad +2/tegel • Klooster +9 • Weiland +3/stad", fontSize = 11.sp, color = Color.Gray)
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                        Text("${scores[idx]} pt", fontWeight = FontWeight.Black, fontSize = 20.sp, color = accent)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                                        SmallStepBtn("-1", Color(0xFFE53935)) { scores[idx] = maxOf(0, scores[idx] - 1) }
                                        SmallStepBtn("+1", accent) { scores[idx] += 1 }
                                        SmallStepBtn("+2", accent) { scores[idx] += 2 }
                                        SmallStepBtn("+3 🌾", Color(0xFF43A047)) { scores[idx] += 3 }
                                        SmallStepBtn("+4 🏰", Color(0xFF3949AB)) { scores[idx] += 4 }
                                        SmallStepBtn("+9 ⛪️", Color(0xFF8E24AA)) { scores[idx] += 9 }
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = scores[i], isWinner = false) }.sortedByDescending { it.score }
                                    val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
                                    saveAndFinish(sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }, winner)
                                },
                                modifier = Modifier.fillMaxWidth().height(52.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold) }
                        }
                    }

                    GameType.KWAKZALVERS -> {
                        item {
                            AppCard {
                                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                                    Column {
                                        Text("RONDE $kwakRound VAN 9", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                        Text("Kwakzalvers van Kakelenburg 🧪", fontWeight = FontWeight.Bold)
                                    }
                                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        OutlinedButton(onClick = { kwakRound = maxOf(1, kwakRound - 1) }) { Text("-1") }
                                        Button(onClick = { kwakRound = minOf(9, kwakRound + 1) }, colors = ButtonDefaults.buttonColors(containerColor = accent)) { Text("+1") }
                                    }
                                }
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("${names[idx]} (💎${rubies[idx]} • 💥${explosiesLabel(explosions[idx])})", fontWeight = FontWeight.Bold)
                                        Text("${scores[idx]} pt", fontWeight = FontWeight.Black, fontSize = 18.sp, color = accent)
                                    }
                                    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        SmallStepBtn("-1", Color(0xFFE53935)) { scores[idx] = maxOf(0, scores[idx] - 1) }
                                        SmallStepBtn("+1", accent) { scores[idx] += 1 }
                                        SmallStepBtn("+5", accent) { scores[idx] += 5 }
                                        SmallStepBtn("+1 💎", Color(0xFFE91E63)) { rubies[idx] += 1 }
                                        SmallStepBtn("💥", Color(0xFFFB8C00)) { explosions[idx] += 1 }
                                    }
                                }
                            }
                        }
                        item {
                            Button(
                                onClick = {
                                    val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = scores[i], isWinner = false) }.sortedByDescending { it.score }
                                    val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
                                    saveAndFinish(sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }, winner)
                                },
                                modifier = Modifier.fillMaxWidth().height(52.dp),
                                colors = ButtonDefaults.buttonColors(containerColor = accent)
                            ) { Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold) }
                        }
                    }

                    GameType.EL_DORADO -> {
                        item {
                            AppCard {
                                Text("DE ZOEKTOCHT NAAR EL DORADO 🌴", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = accent)
                                Text("Houd overwonnen barrières bij (tie-breaker!) en tik op Finish zodra iemand El Dorado bereikt.", fontSize = 11.sp, color = Color.Gray)
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(14.dp)) {
                                Row(Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                                    Column {
                                        Text(names[idx], fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                        Text("Barrières: ${scores[idx]}", fontSize = 12.sp, color = Color.Gray)
                                    }
                                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                        SmallStepBtn("-1", Color.Gray) { scores[idx] = maxOf(0, scores[idx] - 1) }
                                        SmallStepBtn("+1 🚧", accent) { scores[idx] += 1 }
                                        SmallStepBtn("🏆 Finish", Color(0xFF43A047)) {
                                            val detailed = names.mapIndexed { i, n ->
                                                PlayerScore(playerName = n, score = if (i == idx) maxOf(1, scores[i] + 10) else scores[i], isWinner = i == idx)
                                            }.sortedByDescending { it.score }
                                            saveAndFinish(detailed, names[idx])
                                        }
                                    }
                                }
                            }
                        }
                    }

                    else -> { // WEERWOLVEN
                        item {
                            AppCard {
                                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Text(if (isNight) "🌙 NACHT $dayNumber" else "☀️ DAG $dayNumber", fontSize = 22.sp, fontWeight = FontWeight.Black, color = if (isNight) Color(0xFF5C6BC0) else Color(0xFFFB8C00))
                                    Text(if (isNight) "Volgorde: Cupido (nacht 1) ➔ Ziener ➔ Weerwolven ➔ Heks" else "Het dorp ontwaakt — bespreek en stem iemand weg!", fontSize = 11.sp, color = Color.Gray)
                                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        Button(
                                            onClick = { if (isNight) isNight = false else { isNight = true; dayNumber += 1 } },
                                            colors = ButtonDefaults.buttonColors(containerColor = if (isNight) Color(0xFFFB8C00) else Color(0xFF3F51B5))
                                        ) { Text(if (isNight) "☀️ Naar Dag $dayNumber" else "🌙 Naar Nacht ${dayNumber + 1}", fontSize = 12.sp) }
                                        OutlinedButton(onClick = {
                                            val wolfCount = maxOf(2, playerCount / 4)
                                            val pool = mutableListOf<String>()
                                            repeat(wolfCount) { pool.add("Weerwolf 🐺") }
                                            pool.add("Ziener 🔮"); pool.add("Heks 🧪")
                                            if (playerCount >= 7) pool.add("Jager 🏹")
                                            if (playerCount >= 8) pool.add("Cupido 💘")
                                            while (pool.size < playerCount) pool.add("Burger 🧑‍🌾")
                                            pool.shuffle()
                                            for (i in 0 until playerCount) roles[i] = pool[i]
                                        }) { Text("🎲 Rollen", fontSize = 12.sp) }
                                    }
                                }
                            }
                        }
                        items(playerCount) { idx ->
                            Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(12.dp)) {
                                Row(Modifier.fillMaxWidth().padding(10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.clickable { alive[idx] = !alive[idx] }) {
                                        Icon(
                                            if (alive[idx]) Icons.Default.Favorite else Icons.Default.Close,
                                            contentDescription = null,
                                            tint = if (alive[idx]) Color(0xFF43A047) else Color(0xFFE53935)
                                        )
                                        Spacer(Modifier.width(8.dp))
                                        Text(
                                            names[idx],
                                            fontWeight = FontWeight.Bold,
                                            textDecoration = if (alive[idx]) TextDecoration.None else TextDecoration.LineThrough,
                                            color = if (alive[idx]) MaterialTheme.colorScheme.onSurface else Color.Gray
                                        )
                                    }
                                    Box(
                                        modifier = Modifier.clip(RoundedCornerShape(8.dp)).background(MaterialTheme.colorScheme.surface)
                                            .clickable {
                                                val cur = WeerwolfRoles.indexOf(roles[idx])
                                                roles[idx] = WeerwolfRoles[(cur + 1) % WeerwolfRoles.size]
                                            }.padding(horizontal = 10.dp, vertical = 6.dp)
                                    ) { Text(roles[idx], fontSize = 12.sp, fontWeight = FontWeight.SemiBold) }
                                }
                            }
                        }
                        item {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                                Button(
                                    onClick = {
                                        val winners = (0 until playerCount).filter { !roles[it].contains("Weerwolf") }
                                        val wNames = winners.map { names[it] }
                                        val detailed = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = if (winners.contains(i)) 1 else 0, isWinner = winners.contains(i)) }.sortedByDescending { it.score }
                                        saveAndFinish(detailed, wNames.joinToString(", "), "Dorp wint!")
                                    },
                                    modifier = Modifier.weight(1f).height(50.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF43A047))
                                ) { Text("🧑‍🌾 Dorp Wint!", fontWeight = FontWeight.Bold) }
                                Button(
                                    onClick = {
                                        val winners = (0 until playerCount).filter { roles[it].contains("Weerwolf") }
                                        val wNames = winners.map { names[it] }
                                        val detailed = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = if (winners.contains(i)) 1 else 0, isWinner = winners.contains(i)) }.sortedByDescending { it.score }
                                        saveAndFinish(detailed, wNames.joinToString(", "), "Weerwolven winnen!")
                                    },
                                    modifier = Modifier.weight(1f).height(50.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFFD32F2F))
                                ) { Text("🐺 Weerwolven!", fontWeight = FontWeight.Bold) }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showFaq) {
        WieHeeftGelijkDialog(initialGameFilter = gameType.displayName, onDismiss = { showFaq = false })
    }
}

private fun explosiesLabel(count: Int) = "$count"
