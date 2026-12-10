package nl.nnbp.gamesapp.ui.components

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.PlayerBadge
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.CardBackgroundDark
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.SurfaceDark

@Composable
fun BadgesOverviewDialog(
    onDismiss: () -> Unit
) {
    val scoreManager = remember { ScoreManager.getInstance() }
    val players by scoreManager.savedPlayerNames.collectAsState()
    var selectedPlayer by remember(players) { mutableStateOf(players.firstOrNull() ?: "") }
    var selectedCategory by remember { mutableStateOf("Alles") }

    val categories = listOf(
        "Alles" to "✨ Alles",
        "Winnaars" to "🏆 Winnaars",
        "Pechvogels" to "💀 Pechvogels",
        "Spelavond" to "🎉 Spelavond",
        "Spellen" to "🎲 Spellen"
    )

    val allBadges: List<PlayerBadge> = remember(selectedPlayer) {
        scoreManager.playerBadges(selectedPlayer)
    }
    val filteredBadges = remember(allBadges, selectedCategory) {
        if (selectedCategory == "Alles") allBadges
        else allBadges.filter { it.category == selectedCategory }
    }
    val unlockedCount = allBadges.count { it.isUnlocked }

    Dialog(onDismissRequest = onDismiss) {
        Card(
            modifier = Modifier
                .fillMaxWidth()
                .padding(vertical = 12.dp),
            shape = RoundedCornerShape(24.dp),
            colors = CardDefaults.cardColors(containerColor = SurfaceDark)
        ) {
            Column(
                modifier = Modifier
                    .padding(18.dp)
                    .fillMaxWidth(),
                horizontalAlignment = Alignment.CenterHorizontally
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(36.dp)
                                .clip(CircleShape)
                                .background(AccentOrange.copy(alpha = 0.2f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("🏆", fontSize = 18.sp)
                        }
                        Column {
                            Text(
                                text = "Bordspel Badges",
                                style = MaterialTheme.typography.titleLarge,
                                fontWeight = FontWeight.Bold,
                                color = Color.White
                            )
                            Text(
                                text = if (selectedPlayer.isNotBlank()) "$selectedPlayer • $unlockedCount / ${allBadges.size} behaald" else "${allBadges.size} winnaars-, verliezers- & fun-badges",
                                style = MaterialTheme.typography.bodySmall,
                                color = Color.White.copy(alpha = 0.65f)
                            )
                        }
                    }
                    IconButton(onClick = onDismiss) {
                        Icon(Icons.Default.Close, contentDescription = "Sluiten", tint = Color.White)
                    }
                }

                if (players.isNotEmpty()) {
                    Spacer(modifier = Modifier.height(10.dp))
                    LazyRow(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        items(players) { p ->
                            FilterChip(
                                selected = selectedPlayer == p,
                                onClick = { selectedPlayer = p },
                                label = { Text(p, fontSize = 12.sp) }
                            )
                        }
                    }
                }

                Spacer(modifier = Modifier.height(6.dp))

                LazyRow(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    items(categories) { (key, label) ->
                        FilterChip(
                            selected = selectedCategory == key,
                            onClick = { selectedCategory = key },
                            label = { Text(label, fontSize = 11.sp) }
                        )
                    }
                }

                Spacer(modifier = Modifier.height(10.dp))

                LazyColumn(
                    modifier = Modifier
                        .fillMaxWidth()
                        .weight(1f, fill = false)
                        .heightIn(max = 390.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(filteredBadges) { badge ->
                        val isUnlocked = badge.isUnlocked
                        val accent = Color(badge.colorHex)
                        Card(
                            modifier = Modifier.fillMaxWidth(),
                            shape = RoundedCornerShape(14.dp),
                            colors = CardDefaults.cardColors(
                                containerColor = if (isUnlocked) CardBackgroundDark else CardBackgroundDark.copy(alpha = 0.55f)
                            )
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(12.dp)
                            ) {
                                Box(
                                    modifier = Modifier
                                        .size(42.dp)
                                        .clip(CircleShape)
                                        .background(if (isUnlocked) accent.copy(alpha = 0.22f) else Color.White.copy(alpha = 0.06f)),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = badge.iconName,
                                        fontSize = 20.sp,
                                        color = if (isUnlocked) Color.Unspecified else Color.White.copy(alpha = 0.35f)
                                    )
                                }

                                Column(modifier = Modifier.weight(1f)) {
                                    Row(
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                                    ) {
                                        Text(
                                            text = badge.title,
                                            fontWeight = FontWeight.Bold,
                                            color = if (isUnlocked) Color.White else Color.White.copy(alpha = 0.55f),
                                            fontSize = 14.sp
                                        )
                                        if (isUnlocked) {
                                            Icon(
                                                Icons.Default.CheckCircle,
                                                contentDescription = "Behaald",
                                                tint = if (badge.category == "Pechvogels") Color(0xFFF06292) else Color(0xFF43A047),
                                                modifier = Modifier.size(14.dp)
                                            )
                                        } else if (selectedPlayer.isNotBlank()) {
                                            Icon(
                                                Icons.Default.Lock,
                                                contentDescription = "Vergrendeld",
                                                tint = Color.White.copy(alpha = 0.3f),
                                                modifier = Modifier.size(13.dp)
                                            )
                                        }
                                    }
                                    Text(
                                        text = badge.subtitle,
                                        style = MaterialTheme.typography.bodySmall,
                                        color = Color.White.copy(alpha = if (isUnlocked) 0.72f else 0.45f),
                                        fontSize = 11.sp
                                    )
                                    if (badge.progressText.isNotBlank() && selectedPlayer.isNotBlank()) {
                                        Spacer(modifier = Modifier.height(3.dp))
                                        Text(
                                            text = badge.progressText,
                                            fontSize = 10.sp,
                                            fontWeight = FontWeight.SemiBold,
                                            color = if (isUnlocked) accent else PrimaryBlue.copy(alpha = 0.8f)
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                Spacer(modifier = Modifier.height(14.dp))

                Button(
                    onClick = onDismiss,
                    modifier = Modifier.fillMaxWidth(),
                    shape = RoundedCornerShape(12.dp)
                ) {
                    Text("Sluiten")
                }
            }
        }
    }
}
