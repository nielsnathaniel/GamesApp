package nl.nnbp.gamesapp.ui.screens.settings

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import nl.nnbp.gamesapp.ui.components.AppCard
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.KippenCardCell
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.KippenHokScannerDialog
import nl.nnbp.gamesapp.ui.screens.games.nineninenine.KippenOfflineAI
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun KippenAITrainerScreen(
    onNavigateBack: () -> Unit
) {
    val context = LocalContext.current
    val offlineAI = remember { KippenOfflineAI.getInstance(context) }
    val scope = rememberCoroutineScope()

    val trainableCards = remember {
        listOf(
            KippenCardCell.HEN to "Hen",
            KippenCardCell.KUIKEN to "Kuiken",
            KippenCardCell.HAAN to "Haan",
            KippenCardCell.EI1 to "1 Ei",
            KippenCardCell.EI2 to "2 Eieren",
            KippenCardCell.EI3 to "3 Eieren",
            KippenCardCell.KLOEK to "Kloek",
            KippenCardCell.ZIEKE_KIP to "Zieke kip",
            KippenCardCell.DIERENARTS to "Dierenarts"
        )
    }

    var refreshTick by remember { mutableIntStateOf(0) }
    var targetCard by remember { mutableStateOf<KippenCardCell?>(null) }
    var statusMessage by remember { mutableStateOf<String?>(null) }
    var showFullHokDialog by remember { mutableStateOf(false) }
    var showResetAllDialog by remember { mutableStateOf(false) }

    fun trainBitmap(bmp: Bitmap, card: KippenCardCell) {
        scope.launch {
            val ok = withContext(Dispatchers.Default) { offlineAI.learnSingleCard(bmp, card) }
            refreshTick++
            statusMessage = if (ok) {
                val c = offlineAI.sampleCount(card)
                "✓ ${trainableCards.firstOrNull { it.first == card }?.second ?: card.shortLabel} geleerd! (Nu $c voorbeelden)"
            } else {
                "Kon foto niet verwerken, probeer opnieuw."
            }
        }
    }

    val cameraLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicturePreview()) { bmp ->
        val card = targetCard
        if (bmp != null && card != null) {
            trainBitmap(bmp, card)
        }
    }

    val galleryLauncher = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        val card = targetCard
        if (uri != null && card != null) {
            runCatching {
                context.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it) }
            }.getOrNull()?.let { bmp ->
                trainBitmap(bmp, card)
            }
        }
    }

    val totalSamples = remember(refreshTick) { offlineAI.learnedSampleCount }
    val trainedTypes = remember(refreshTick) { offlineAI.learnedCardTypesCount }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Kippen Schikken AI Trainen", fontWeight = FontWeight.Bold, fontSize = 19.sp) },
                navigationIcon = {
                    IconButton(onClick = onNavigateBack) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Terug")
                    }
                }
            )
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(padding),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            // Voortgangskaart
            item {
                AppCard {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                        Box(
                            modifier = Modifier.size(44.dp).clip(RoundedCornerShape(12.dp)).background(RoyalPurple.copy(alpha = 0.16f)),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(Icons.Default.Psychology, null, tint = RoyalPurple)
                        }
                        Column {
                            Text("$trainedTypes van ${trainableCards.size} kaartsoorten getraind", fontWeight = FontWeight.Bold)
                            Text("Totaal $totalSamples voorbeelden lokaal op je toestel", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                    LinearProgressIndicator(
                        progress = { trainedTypes.toFloat() / trainableCards.size.toFloat() },
                        modifier = Modifier.fillMaxWidth().height(8.dp).clip(RoundedCornerShape(4.dp)),
                        color = RoyalPurple
                    )
                    Spacer(Modifier.height(10.dp))
                    Text(
                        text = "100% offline: scan losse kaarten of een heel 4×3 kippenhok tegelijk. Ook tijdens het spelen leert de AI automatisch van elke aanpassing zodra je op 'Score overnemen' tikt!",
                        style = MaterialTheme.typography.bodySmall,
                        color = Color.Gray
                    )
                }
            }

            // Hele 4x3 hok tegelijk trainen
            item {
                Card(
                    modifier = Modifier.fillMaxWidth().clickable { showFullHokDialog = true },
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = RoyalPurple.copy(alpha = 0.14f))
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Icon(Icons.Default.CameraAlt, null, tint = RoyalPurple)
                            Spacer(Modifier.width(12.dp))
                            Column {
                                Text("Train 12 kaarten tegelijk (4×3 hok)", fontWeight = FontWeight.Bold)
                                Text("Maak 1 foto van een heel hok, corrigeer & sla op", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, null, tint = RoyalPurple)
                    }
                }
            }

            statusMessage?.let { msg ->
                item {
                    Card(
                        shape = RoundedCornerShape(12.dp),
                        colors = CardDefaults.cardColors(containerColor = SuccessGreen.copy(alpha = 0.14f))
                    ) {
                        Row(modifier = Modifier.fillMaxWidth().padding(12.dp), verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.CheckCircle, null, tint = SuccessGreen, modifier = Modifier.size(18.dp))
                            Spacer(Modifier.width(8.dp))
                            Text(msg, style = MaterialTheme.typography.bodySmall)
                        }
                    }
                }
            }

            item {
                Text(
                    text = "Train per kaartsoort (aanbevolen: 2–3 foto's per kaart)",
                    style = MaterialTheme.typography.labelMedium,
                    color = Color.Gray
                )
            }

            items(trainableCards) { (card, fullName) ->
                val count = remember(refreshTick) { offlineAI.sampleCount(card) }
                AppCard {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier.size(40.dp).clip(RoundedCornerShape(10.dp)).background(card.tint.copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(card.emoji, fontSize = if (card == KippenCardCell.EI3) 14.sp else 20.sp)
                            }
                            Spacer(Modifier.width(12.dp))
                            Column {
                                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                                    Text(fullName, fontWeight = FontWeight.Bold)
                                    if (count >= 2) {
                                        Icon(Icons.Default.Verified, null, tint = SuccessGreen, modifier = Modifier.size(15.dp))
                                    }
                                }
                                Text(
                                    text = if (count == 0) "Nog niet getraind (kleurherkenning actief)" else "$count ${if (count == 1) "voorbeeld" else "voorbeelden"} geleerd",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = if (count == 0) Color.Gray else RoyalPurple
                                )
                            }
                        }

                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalAlignment = Alignment.CenterVertically) {
                            FilledIconButton(
                                onClick = {
                                    targetCard = card
                                    cameraLauncher.launch(null)
                                },
                                modifier = Modifier.size(34.dp),
                                colors = IconButtonDefaults.filledIconButtonColors(containerColor = RoyalPurple)
                            ) {
                                Icon(Icons.Default.CameraAlt, contentDescription = "Camera", tint = Color.White, modifier = Modifier.size(18.dp))
                            }
                            FilledTonalIconButton(
                                onClick = {
                                    targetCard = card
                                    galleryLauncher.launch("image/*")
                                },
                                modifier = Modifier.size(34.dp)
                            ) {
                                Icon(Icons.Default.PhotoLibrary, contentDescription = "Galerij", modifier = Modifier.size(18.dp))
                            }
                            if (count > 0) {
                                IconButton(
                                    onClick = {
                                        offlineAI.resetCard(card)
                                        refreshTick++
                                        statusMessage = "Voorbeelden van $fullName gewist."
                                    },
                                    modifier = Modifier.size(30.dp)
                                ) {
                                    Icon(Icons.Default.Delete, contentDescription = "Wis", tint = MaterialTheme.colorScheme.error, modifier = Modifier.size(16.dp))
                                }
                            }
                        }
                    }
                }
            }

            if (totalSamples > 0) {
                item {
                    OutlinedButton(
                        onClick = { showResetAllDialog = true },
                        modifier = Modifier.fillMaxWidth(),
                        colors = ButtonDefaults.outlinedButtonColors(contentColor = MaterialTheme.colorScheme.error)
                    ) {
                        Icon(Icons.Default.DeleteForever, null)
                        Spacer(Modifier.width(6.dp))
                        Text("Alle geleerde AI-voorbeelden wissen")
                    }
                }
            }
        }
    }

    if (showFullHokDialog) {
        KippenHokScannerDialog(
            playerName = "AI-Training",
            onDismiss = {
                showFullHokDialog = false
                refreshTick++
            },
            onApplyScore = {
                statusMessage = "✨ 4×3 kippenhok opgeslagen in Offline AI-geheugen!"
                refreshTick++
            }
        )
    }

    if (showResetAllDialog) {
        AlertDialog(
            onDismissRequest = { showResetAllDialog = false },
            title = { Text("Alle Offline AI-training wissen?", fontWeight = FontWeight.Bold) },
            text = { Text("De basis kleurherkenning blijft altijd werken.") },
            confirmButton = {
                TextButton(onClick = {
                    offlineAI.resetLearnedData()
                    refreshTick++
                    statusMessage = "Alle AI-voorbeelden gewist."
                    showResetAllDialog = false
                }) { Text("Alles wissen", color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { showResetAllDialog = false }) { Text("Annuleer") }
            }
        )
    }
}
