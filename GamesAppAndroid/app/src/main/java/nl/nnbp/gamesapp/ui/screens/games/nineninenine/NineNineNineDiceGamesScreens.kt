package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.HelpOutline
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.data.model.PlayerScore
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.*
import nl.nnbp.gamesapp.ui.screens.winner.WinnaarScreen

private data class DiceFieldRow(val label: String, val emoji: String, val value: Int, val bigStep: Int, val color: Color, val max: Int, val onChange: (Int) -> Unit)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun NineNineNineDiceGameScreen(
    gameType: GameType,
    onNavigateBack: () -> Unit
) {
    val context = LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val savedNames by scoreManager.savedPlayerNames.collectAsState()

    val accent = when (gameType) {
        GameType.KEER_OP_KEER -> Color(0xFFFB8C00)
        GameType.CLEVER -> Color(0xFF8E24AA)
        GameType.QWINTO -> Color(0xFF3949AB)
        else -> Color(0xFF00897B)
    }

    var isStarted by remember { mutableStateOf(false) }
    var playerCount by remember { mutableStateOf(minOf(3, gameType.maxPlayers)) }
    val playerNames = remember { mutableStateListOf<String>().apply { repeat(6) { add("") } } }
    var selectedIdx by remember { mutableStateOf(0) }

    // 6 generic int slots per player for all 4 dice games
    val slots = remember { mutableStateListOf<MutableList<Int>>().apply { repeat(6) { add(mutableStateListOf(0, 0, 0, 0, 0, 0)) } } }
    var showFaq by remember { mutableStateOf(false) }
    var winnerScores by remember { mutableStateOf<List<PlayerScore>?>(null) }

    fun activeNames() = (0 until playerCount).map { i -> playerNames[i].trim().ifEmpty { "Speler ${i + 1}" } }

    fun totalFor(idx: Int): Int {
        val s = slots[idx]
        return when (gameType) {
            GameType.KEER_OP_KEER -> s[0] + s[1] + s[2] - (2 * s[3])
            GameType.CLEVER -> {
                val lowest = minOf(s[0], s[1], s[2], s[3], s[4])
                s[0] + s[1] + s[2] + s[3] + s[4] + (s[5] * lowest)
            }
            GameType.QWINTO -> s[0] + s[1] + s[2] + s[3] - (5 * s[4])
            else -> s[0] + s[1] + s[2] - s[3] // Dizzle
        }
    }

    if (winnerScores != null) {
        val scores = winnerScores!!
        WinnaarScreen(
            gameName = gameType.displayName,
            winnerName = scores.firstOrNull { it.isWinner }?.playerName ?: "Speler 1",
            scores = scores,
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
                        Text(gameType.displayName, fontWeight = FontWeight.Bold)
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
                onStart = {
                    activeNames().forEach { if (!it.startsWith("Speler ")) scoreManager.savePlayerName(it) }
                    selectedIdx = 0
                    isStarted = true
                }
            )
        } else {
            val names = activeNames()
            val idx = selectedIdx.coerceIn(0, playerCount - 1)
            val s = slots[idx]
            val fields = when (gameType) {
                GameType.KEER_OP_KEER -> listOf(
                    DiceFieldRow("Voltooide kolommen", "📊", s[0], 5, Color(0xFFFB8C00), 100) { s[0] = it },
                    DiceFieldRow("Kleurbonussen (5/3 pt)", "🎨", s[1], 5, Color(0xFF43A047), 50) { s[1] = it },
                    DiceFieldRow("Jokers over (+1 pt)", "❗️", s[2], 2, Color(0xFF1E88E5), 8) { s[2] = it },
                    DiceFieldRow("Open sterren (-2 pt/ster)", "⭐️", s[3], 2, Color(0xFFE53935), 15) { s[3] = it }
                )
                GameType.CLEVER -> {
                    val lowest = minOf(s[0], s[1], s[2], s[3], s[4])
                    listOf(
                        DiceFieldRow("Geel", "🟨", s[0], 10, Color(0xFFFBC02D), 150) { s[0] = it },
                        DiceFieldRow("Blauw", "🟦", s[1], 10, Color(0xFF1E88E5), 150) { s[1] = it },
                        DiceFieldRow("Groen", "🟩", s[2], 10, Color(0xFF43A047), 150) { s[2] = it },
                        DiceFieldRow("Oranje", "🟧", s[3], 10, Color(0xFFFB8C00), 150) { s[3] = it },
                        DiceFieldRow("Paars", "🟪", s[4], 10, Color(0xFF8E24AA), 150) { s[4] = it },
                        DiceFieldRow("Vossen (× $lowest pt)", "🦊", s[5], 1, Color(0xFFE53935), 7) { s[5] = it }
                    )
                }
                GameType.QWINTO -> listOf(
                    DiceFieldRow("Oranje rij", "🟧", s[0], 5, Color(0xFFFB8C00), 30) { s[0] = it },
                    DiceFieldRow("Gele rij", "🟨", s[1], 5, Color(0xFFFBC02D), 30) { s[1] = it },
                    DiceFieldRow("Paarse rij", "🟪", s[2], 5, Color(0xFF8E24AA), 30) { s[2] = it },
                    DiceFieldRow("Volle vijfhoek-kolommen", "⬠", s[3], 5, Color(0xFF3949AB), 90) { s[3] = it },
                    DiceFieldRow("Misworpen (-5 pt/stuk)", "❌", s[4], 1, Color(0xFFE53935), 4) { s[4] = it }
                )
                else -> listOf(
                    DiceFieldRow("Voltooide velden & vlaggen", "🏁", s[0], 5, Color(0xFF00897B), 150) { s[0] = it },
                    DiceFieldRow("Edelstenen (punten)", "💎", s[1], 5, Color(0xFF1E88E5), 100) { s[1] = it },
                    DiceFieldRow("Sloten & bonussen", "🔑", s[2], 5, Color(0xFFFB8C00), 100) { s[2] = it },
                    DiceFieldRow("Bommen (strafpunten)", "💣", s[3], 5, Color(0xFFE53935), 100) { s[3] = it }
                )
            }

            LazyColumn(
                modifier = Modifier.fillMaxSize().padding(padding),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                item {
                    LazyRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        items(playerCount) { pIdx ->
                            FilterChip(
                                selected = idx == pIdx,
                                onClick = { selectedIdx = pIdx },
                                label = { Text("${names[pIdx]} (${totalFor(pIdx)} pt)") }
                            )
                        }
                    }
                }

                items(fields.size) { fIdx ->
                    val f = fields[fIdx]
                    Card(Modifier.fillMaxWidth(), shape = RoundedCornerShape(12.dp)) {
                        Row(Modifier.fillMaxWidth().padding(10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween) {
                            Text("${f.emoji} ${f.label}", fontWeight = FontWeight.Bold, fontSize = 13.sp, modifier = Modifier.weight(1f))
                            Row(horizontalArrangement = Arrangement.spacedBy(4.dp), verticalAlignment = Alignment.CenterVertically) {
                                if (f.bigStep > 1) {
                                    SmallStepBtn("-${f.bigStep}", Color(0xFFD32F2F)) { f.onChange(maxOf(0, f.value - f.bigStep)) }
                                }
                                SmallStepBtn("-1", Color(0xFFE53935)) { f.onChange(maxOf(0, f.value - 1)) }
                                Text("${f.value}", fontWeight = FontWeight.Black, fontSize = 15.sp, modifier = Modifier.widthIn(min = 28.dp))
                                SmallStepBtn("+1", f.color) { f.onChange(minOf(f.max, f.value + 1)) }
                                if (f.bigStep > 1) {
                                    SmallStepBtn("+${f.bigStep}", f.color) { f.onChange(minOf(f.max, f.value + f.bigStep)) }
                                }
                            }
                        }
                    }
                }

                item {
                    AppCard {
                        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween, verticalAlignment = Alignment.CenterVertically) {
                            Text("Totaal ${names[idx]}", fontWeight = FontWeight.Bold)
                            Text("${totalFor(idx)} pt", fontSize = 24.sp, fontWeight = FontWeight.Black, color = accent)
                        }
                    }
                }

                item {
                    Button(
                        onClick = {
                            val sorted = names.mapIndexed { i, n -> PlayerScore(playerName = n, score = totalFor(i), isWinner = false) }.sortedByDescending { it.score }
                            val winner = sorted.firstOrNull()?.playerName ?: "Speler 1"
                            val finalList = sorted.mapIndexed { i, p -> p.copy(isWinner = i == 0) }
                            scoreManager.saveGame(gameType.displayName, winner, finalList)
                            soundManager.playBalzakSuccess()
                            winnerScores = finalList
                        },
                        modifier = Modifier.fillMaxWidth().height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = accent)
                    ) { Text("Eindstand Opslaan & Winnaar Tonen 🏆", fontWeight = FontWeight.Bold) }
                }
            }
        }
    }

    if (showFaq) {
        WieHeeftGelijkDialog(initialGameFilter = gameType.displayName, onDismiss = { showFaq = false })
    }
}

@Composable
internal fun SmallStepBtn(label: String, color: Color, onClick: () -> Unit) {
    Button(
        onClick = onClick,
        shape = RoundedCornerShape(6.dp),
        colors = ButtonDefaults.buttonColors(containerColor = color, contentColor = Color.White),
        contentPadding = PaddingValues(horizontal = 7.dp, vertical = 2.dp),
        modifier = Modifier.height(30.dp)
    ) { Text(label, fontSize = 11.sp, fontWeight = FontWeight.Bold) }
}
