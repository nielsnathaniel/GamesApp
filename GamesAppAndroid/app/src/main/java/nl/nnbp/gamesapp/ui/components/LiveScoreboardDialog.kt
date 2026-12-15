package nl.nnbp.gamesapp.ui.components

import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.ContextWrapper
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Build
import android.view.WindowManager
import androidx.core.view.WindowCompat
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.compose.ui.window.DialogWindowProvider
import nl.nnbp.gamesapp.data.ActiveGameManager
import nl.nnbp.gamesapp.data.LiveScoreboardManager
import nl.nnbp.gamesapp.data.LiveScoreboardPayload
import nl.nnbp.gamesapp.data.LiveScoreboardPlayer
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LiveScoreboardHubDialog(
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val liveManager = remember { LiveScoreboardManager.getInstance(context) }
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val activeGameManager = remember { ActiveGameManager.getInstance(context) }

    val isHosting by liveManager.isHosting.collectAsState()
    val hostRoomCode by liveManager.hostRoomCode.collectAsState()
    val currentHostPayload by liveManager.currentHostPayload.collectAsState()
    val hostError by liveManager.hostError.collectAsState()
    val dealerIndex by liveManager.dealerIndex.collectAsState()
    val starterIndex by liveManager.starterIndex.collectAsState()
    val turnClockwise by liveManager.turnDirectionClockwise.collectAsState()
    val autoRotate by liveManager.autoRotateOnNextRound.collectAsState()
    val lobbyPlayers by liveManager.manualLobbyPlayers.collectAsState()

    val isViewing by liveManager.isViewing.collectAsState()
    val viewerRoomCode by liveManager.viewerRoomCode.collectAsState()
    val remotePayload by liveManager.remotePayload.collectAsState()
    val viewerError by liveManager.viewerError.collectAsState()
    val activeSession by activeGameManager.activeSession.collectAsState()

    var selectedTab by remember { mutableIntStateOf(if (isViewing) 1 else 0) }
    var codeInput by remember { mutableStateOf(LiveScoreboardManager.shortDisplayCode(viewerRoomCode)) }
    var copiedFeedback by remember { mutableStateOf(false) }
    var showFullscreenViewer by remember { mutableStateOf(false) }
    var newPlayerName by remember { mutableStateOf("") }
    var assigningRole by remember { mutableIntStateOf(0) } // 0 = Deler, 1 = Starter

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = {
                        Column {
                            Text("Live Scorebord", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                            Text("Koppel 2e telefoon (iOS & Android)", fontSize = 11.sp, color = Color.Gray)
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = onDismiss) {
                            Icon(Icons.Default.Close, contentDescription = "Sluiten")
                        }
                    }
                )
            }
        ) { innerPadding ->
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
                    .verticalScroll(rememberScrollState())
                    .padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp)
            ) {
                // Header info kaart
                Card(
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                ) {
                    Row(
                        modifier = Modifier.padding(14.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(48.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .background(Brush.linearGradient(listOf(PrimaryBlue, RoyalPurple))),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(Icons.Default.Sensors, contentDescription = null, tint = Color.White, modifier = Modifier.size(26.dp))
                        }
                        Column(modifier = Modifier.weight(1f)) {
                            Text("2e Telefoon Live Scorebord", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                            Text(
                                "Houd op telefoon 1 de score bij en toon op telefoon 2 live de stand, wie moet delen en wie begint.",
                                fontSize = 12.sp,
                                color = Color.Gray
                            )
                        }
                    }
                }

                // Modus keuze (Host vs 2e Scherm)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterChip(
                        selected = selectedTab == 0,
                        onClick = { selectedTab = 0 },
                        label = { Text("Telefoon 1: Uitzenden", maxLines = 1) },
                        modifier = Modifier.weight(1f)
                    )
                    FilterChip(
                        selected = selectedTab == 1,
                        onClick = { selectedTab = 1 },
                        label = { Text("Telefoon 2: 2e Scherm", maxLines = 1) },
                        modifier = Modifier.weight(1f)
                    )
                }

                if (selectedTab == 0) {
                    // HOST SECTIE
                    if (!isHosting) {
                        Card(
                            shape = RoundedCornerShape(16.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(20.dp),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Icon(Icons.Default.Sensors, contentDescription = null, tint = PrimaryBlue, modifier = Modifier.size(48.dp))
                                Text("Zet deze telefoon in Host-modus", fontWeight = FontWeight.Bold, fontSize = 17.sp)
                                Text(
                                    "Je krijgt direct een korte 4-tekencode. Alle scores en rondes die je in welk spel dan ook invoert verschijnen automatisch live op telefoon 2.",
                                    fontSize = 13.sp,
                                    color = Color.Gray,
                                    textAlign = TextAlign.Center
                                )
                                Button(
                                    onClick = { liveManager.startHosting() },
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .height(50.dp),
                                    shape = RoundedCornerShape(14.dp)
                                ) {
                                    Icon(Icons.Default.WifiTethering, contentDescription = null)
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text("Start Live Uitzending", fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    } else {
                        val shortCode = LiveScoreboardManager.shortDisplayCode(hostRoomCode)

                        // Actieve code kaart
                        Card(
                            shape = RoundedCornerShape(16.dp),
                            border = BorderStroke(1.5.dp, SuccessGreen.copy(alpha = 0.5f)),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(16.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    Box(
                                        modifier = Modifier
                                            .size(10.dp)
                                            .clip(CircleShape)
                                            .background(SuccessGreen)
                                    )
                                    Text("LIVE UITZENDING ACTIEF", fontSize = 12.sp, fontWeight = FontWeight.Black, color = SuccessGreen)
                                }
                                Text("Vul deze code in op de 2e telefoon:", fontSize = 12.sp, color = Color.Gray)

                                Box(
                                    modifier = Modifier
                                        .fillMaxWidth()
                                        .clip(RoundedCornerShape(14.dp))
                                        .background(MaterialTheme.colorScheme.surface)
                                        .padding(vertical = 10.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(
                                        text = shortCode.toCharArray().joinToString(" "),
                                        fontSize = 36.sp,
                                        fontWeight = FontWeight.Black,
                                        fontFamily = FontFamily.Monospace,
                                        letterSpacing = 4.sp
                                    )
                                }

                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                                ) {
                                    FilledTonalButton(
                                        onClick = {
                                            val cm = context.getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager
                                            cm?.setPrimaryClip(ClipData.newPlainText("Live Code", shortCode))
                                            copiedFeedback = true
                                        },
                                        modifier = Modifier.weight(1f),
                                        shape = RoundedCornerShape(10.dp)
                                    ) {
                                        Icon(if (copiedFeedback) Icons.Default.Check else Icons.Default.ContentCopy, null, modifier = Modifier.size(16.dp))
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text(if (copiedFeedback) "Gekopieerd!" else "Kopieer", fontSize = 13.sp)
                                    }
                                    FilledTonalButton(
                                        onClick = {
                                            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                                type = "text/plain"
                                                putExtra(
                                                    Intent.EXTRA_TEXT,
                                                    "Kijk live mee met ons spel in GamesApp! Open Live Scorebord → 2e Scherm en vul code $shortCode in."
                                                )
                                            }
                                            context.startActivity(Intent.createChooser(shareIntent, "Deel Live Scorebord code"))
                                        },
                                        modifier = Modifier.weight(1f),
                                        shape = RoundedCornerShape(10.dp)
                                    ) {
                                        Icon(Icons.Default.Share, null, modifier = Modifier.size(16.dp))
                                        Spacer(modifier = Modifier.width(6.dp))
                                        Text("Deel code", fontSize = 13.sp)
                                    }
                                }

                                currentHostPayload?.let { payload ->
                                    Text(
                                        text = "🎮 ${payload.gameName} • Ronde ${payload.currentRound}",
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                }

                                hostError?.let { err ->
                                    Text(err, fontSize = 12.sp, color = MaterialTheme.colorScheme.error)
                                }
                            }
                        }

                        // Deler & Starter Bediening
                        val players = currentHostPayload?.players ?: lobbyPlayers.map { LiveScoreboardPlayer(it, 0) }
                        Card(
                            shape = RoundedCornerShape(16.dp),
                            colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                        ) {
                            Column(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(14.dp),
                                verticalArrangement = Arrangement.spacedBy(10.dp)
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("Wie deelt & Wie begint", fontWeight = FontWeight.Bold, fontSize = 15.sp)
                                    AssistChip(
                                        onClick = { liveManager.toggleTurnDirection() },
                                        label = { Text(if (turnClockwise) "↻ Met klok mee" else "↺ Tegen klok in", fontSize = 11.sp) }
                                    )
                                }

                                if (players.isEmpty()) {
                                    Text(
                                        "Voeg hieronder spelers toe (of start een spel) om deler en startspeler live op telefoon 2 te tonen.",
                                        fontSize = 12.sp,
                                        color = Color.Gray
                                    )
                                } else {
                                    val dealerName = currentHostPayload?.safeDealerName ?: players[dealerIndex % players.size].name
                                    val starterName = currentHostPayload?.safeStarterName ?: players[starterIndex % players.size].name

                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                                    ) {
                                        Column(
                                            modifier = Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(12.dp))
                                                .background(AccentOrange.copy(alpha = 0.14f))
                                                .padding(10.dp)
                                        ) {
                                            Text("🃏 MOET DELEN", fontSize = 10.sp, fontWeight = FontWeight.Black, color = AccentOrange)
                                            Text(dealerName, fontWeight = FontWeight.Bold, fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                        }
                                        Column(
                                            modifier = Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(12.dp))
                                                .background(SuccessGreen.copy(alpha = 0.14f))
                                                .padding(10.dp)
                                        ) {
                                            Text("🎯 BEGINT", fontSize = 10.sp, fontWeight = FontWeight.Black, color = SuccessGreen)
                                            Text(starterName, fontWeight = FontWeight.Bold, fontSize = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                                        }
                                    }

                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        Button(
                                            onClick = { liveManager.rotateDealerAndStarter() },
                                            modifier = Modifier.weight(1f),
                                            shape = RoundedCornerShape(10.dp)
                                        ) {
                                            Icon(Icons.Default.SkipNext, null, modifier = Modifier.size(18.dp))
                                            Spacer(modifier = Modifier.width(4.dp))
                                            Text("Schuif 1 door", fontSize = 13.sp, fontWeight = FontWeight.Bold)
                                        }
                                        FilledTonalButton(
                                            onClick = { liveManager.randomizeStarterAndDealer() },
                                            modifier = Modifier.weight(1f),
                                            shape = RoundedCornerShape(10.dp)
                                        ) {
                                            Icon(Icons.Default.Casino, null, modifier = Modifier.size(18.dp))
                                            Spacer(modifier = Modifier.width(4.dp))
                                            Text("Willekeurig", fontSize = 13.sp, fontWeight = FontWeight.Bold)
                                        }
                                    }

                                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                        FilterChip(
                                            selected = assigningRole == 0,
                                            onClick = { assigningRole = 0 },
                                            label = { Text("Tik speler = Deler", fontSize = 11.sp) }
                                        )
                                        FilterChip(
                                            selected = assigningRole == 1,
                                            onClick = { assigningRole = 1 },
                                            label = { Text("Tik speler = Begint", fontSize = 11.sp) }
                                        )
                                    }

                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .horizontalScroll(rememberScrollState()),
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        players.forEachIndexed { idx, player ->
                                            val isDealer = idx == (dealerIndex % players.size)
                                            val isStarter = idx == (starterIndex % players.size)
                                            val chipLabel = buildString {
                                                if (isDealer) append("🃏 ")
                                                if (isStarter) append("🎯 ")
                                                append(player.name)
                                            }
                                            FilterChip(
                                                selected = isDealer || isStarter,
                                                onClick = {
                                                    if (assigningRole == 0) liveManager.setDealer(idx) else liveManager.setStarter(idx)
                                                },
                                                label = { Text(chipLabel, fontSize = 12.sp) }
                                            )
                                        }
                                    }

                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Text("Auto-doorschuiven bij nieuwe ronde", fontSize = 12.sp)
                                        Switch(
                                            checked = autoRotate,
                                            onCheckedChange = { liveManager.setAutoRotateOnNextRound(it) }
                                        )
                                    }
                                }
                            }
                        }

                        // Wachtruimte spelers (als er nog geen actief spel is)
                        if (activeSession == null) {
                            Card(
                                shape = RoundedCornerShape(14.dp),
                                colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                            ) {
                                Column(
                                    modifier = Modifier.padding(12.dp),
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        horizontalArrangement = Arrangement.SpaceBetween,
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        Text("Spelers aan tafel", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                                        val seating = scoreManager.getSavedTafelschikking()
                                        if (seating.isNotEmpty()) {
                                            TextButton(onClick = { liveManager.updateLobbyPlayers(seating) }) {
                                                Text("Laad Tafelschikking", fontSize = 12.sp)
                                            }
                                        }
                                    }
                                    Row(
                                        modifier = Modifier.fillMaxWidth(),
                                        verticalAlignment = Alignment.CenterVertically,
                                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                                    ) {
                                        OutlinedTextField(
                                            value = newPlayerName,
                                            onValueChange = { newPlayerName = it },
                                            placeholder = { Text("Naam speler...") },
                                            singleLine = true,
                                            modifier = Modifier.weight(1f)
                                        )
                                        IconButton(onClick = {
                                            val trimmed = newPlayerName.trim()
                                            if (trimmed.isNotEmpty() && !lobbyPlayers.contains(trimmed)) {
                                                liveManager.updateLobbyPlayers(lobbyPlayers + trimmed)
                                            }
                                            newPlayerName = ""
                                        }) {
                                            Icon(Icons.Default.AddCircle, contentDescription = "Toevoegen", tint = PrimaryBlue)
                                        }
                                    }
                                }
                            }
                        }

                        // Stop knop
                        OutlinedButton(
                            onClick = { liveManager.stopHosting() },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(48.dp),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.outlinedButtonColors(contentColor = MaterialTheme.colorScheme.error),
                            border = BorderStroke(1.dp, MaterialTheme.colorScheme.error.copy(alpha = 0.5f))
                        ) {
                            Icon(Icons.Default.StopCircle, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Stop Live Uitzending", fontWeight = FontWeight.Bold)
                        }
                    }
                } else {
                    // TELEFOON 2: MEEKIJKEN SECTIE
                    Card(
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .padding(18.dp),
                            horizontalAlignment = Alignment.CenterHorizontally,
                            verticalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Icon(Icons.Default.Tv, contentDescription = null, tint = RoyalPurple, modifier = Modifier.size(46.dp))
                            Text("Koppel als 2e Scherm", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                            Text(
                                "Vul de 4-tekencode in die op telefoon 1 staat (bijv. 7K4M). Dit scherm blijft automatisch wakker op tafel.",
                                fontSize = 13.sp,
                                color = Color.Gray,
                                textAlign = TextAlign.Center
                            )

                            OutlinedTextField(
                                value = codeInput,
                                onValueChange = { codeInput = it.uppercase().take(12) },
                                placeholder = { Text("Code (bijv. 7K4M)") },
                                singleLine = true,
                                textStyle = LocalTextStyle.current.copy(
                                    fontSize = 24.sp,
                                    fontWeight = FontWeight.Black,
                                    fontFamily = FontFamily.Monospace,
                                    textAlign = TextAlign.Center
                                ),
                                modifier = Modifier.fillMaxWidth()
                            )

                            Button(
                                onClick = {
                                    liveManager.startViewing(codeInput)
                                    showFullscreenViewer = true
                                },
                                enabled = codeInput.trim().length >= 4,
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .height(52.dp),
                                shape = RoundedCornerShape(14.dp)
                            ) {
                                Icon(Icons.Default.LiveTv, contentDescription = null)
                                Spacer(modifier = Modifier.width(8.dp))
                                Text("Open Live Scorebord", fontWeight = FontWeight.Bold)
                            }

                            viewerError?.let { err ->
                                Text(err, fontSize = 12.sp, color = MaterialTheme.colorScheme.error, textAlign = TextAlign.Center)
                            }

                            if (isViewing && remotePayload != null) {
                                FilledTonalButton(
                                    onClick = { showFullscreenViewer = true },
                                    modifier = Modifier.fillMaxWidth(),
                                    shape = RoundedCornerShape(12.dp)
                                ) {
                                    Text("Terug naar volledig Live Scorebord", fontWeight = FontWeight.Bold)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    if (showFullscreenViewer) {
        LiveScoreboardDisplayDialog(
            onClose = { showFullscreenViewer = false }
        )
    }
}

private tailrec fun Context.findActivity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.findActivity()
    else -> null
}

// MARK: - Volledig 2e Scherm Live Scorebord (Blijft Wakker op Tafel + Landscape Modus!)

@Composable
fun LiveScoreboardDisplayDialog(
    onClose: () -> Unit
) {
    val context = LocalContext.current
    val activity = remember(context) { context.findActivity() }
    val view = LocalView.current
    val configuration = LocalConfiguration.current
    val isLandscape = configuration.orientation == Configuration.ORIENTATION_LANDSCAPE

    val liveManager = remember { LiveScoreboardManager.getInstance(context) }

    val remotePayload by liveManager.remotePayload.collectAsState()
    val isConnecting by liveManager.isConnectingViewer.collectAsState()
    val viewerError by liveManager.viewerError.collectAsState()
    val roomCode by liveManager.viewerRoomCode.collectAsState()

    // Houd scherm wakker & sta automatisch kantelen naar landscape toe zolang het live scorebord open staat
    DisposableEffect(view, activity) {
        val prevKeepOn = view.keepScreenOn
        val prevOrientation = activity?.requestedOrientation ?: ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
        view.keepScreenOn = true
        activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR
        onDispose {
            view.keepScreenOn = prevKeepOn
            activity?.requestedOrientation = prevOrientation
        }
    }

    // key(isLandscape) dwingt Android (o.a. Samsung/Pixel) om bij rotatie een vers full-width venster te maken
    key(isLandscape) {
    Dialog(
        onDismissRequest = {
            activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            liveManager.stopViewing(clearCode = false)
            onClose()
        },
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            decorFitsSystemWindows = false,
            dismissOnClickOutside = false
        )
    ) {
        val dialogView = LocalView.current
        val dialogConfig = LocalConfiguration.current
        val dialogIsLandscape = dialogConfig.orientation == Configuration.ORIENTATION_LANDSCAPE ||
            dialogConfig.screenWidthDp > dialogConfig.screenHeightDp

        // Forceer volledige schermbreedte & -hoogte bij elke rotatie (voorkomt afknippen op Android)
        LaunchedEffect(dialogConfig.orientation, dialogConfig.screenWidthDp, dialogConfig.screenHeightDp) {
            (dialogView.parent as? DialogWindowProvider)?.window?.let { window ->
                WindowCompat.setDecorFitsSystemWindows(window, false)
                window.setLayout(
                    WindowManager.LayoutParams.MATCH_PARENT,
                    WindowManager.LayoutParams.MATCH_PARENT
                )
                window.setDimAmount(0f)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    window.attributes = window.attributes.apply {
                        layoutInDisplayCutoutMode =
                            WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                    }
                }
            }
        }

        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        listOf(Color(0xFF0F1424), Color(0xFF1A2238))
                    )
                )
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .safeDrawingPadding()
                    .padding(
                        horizontal = if (dialogIsLandscape) 12.dp else 16.dp,
                        vertical = if (dialogIsLandscape) 6.dp else 10.dp
                    )
            ) {
                // Bovenbalk
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(Color.White.copy(alpha = 0.12f))
                            .padding(horizontal = 10.dp, vertical = 5.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .size(9.dp)
                                .clip(CircleShape)
                                .background(if (remotePayload != null) Color(0xFF00E676) else AccentOrange)
                        )
                        Text("LIVE", color = Color.White, fontWeight = FontWeight.Black, fontSize = 11.sp)
                        Text(
                            "• ${LiveScoreboardManager.shortDisplayCode(roomCode)}",
                            color = Color.White.copy(alpha = 0.75f),
                            fontFamily = FontFamily.Monospace,
                            fontWeight = FontWeight.Bold,
                            fontSize = 11.sp
                        )
                    }

                    Row(
                        horizontalArrangement = Arrangement.spacedBy(6.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        // Draai-knop (werkt ook als Android auto-rotate uit staat)
                        Surface(
                            onClick = {
                                activity?.requestedOrientation = if (dialogIsLandscape) {
                                    ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                                } else {
                                    ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
                                }
                            },
                            color = PrimaryBlue.copy(alpha = 0.35f),
                            shape = CircleShape
                        ) {
                            Row(
                                modifier = Modifier.padding(horizontal = 10.dp, vertical = 6.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(4.dp)
                            ) {
                                Icon(
                                    imageVector = Icons.Default.ScreenRotation,
                                    contentDescription = "Draai scherm",
                                    tint = Color.White,
                                    modifier = Modifier.size(14.dp)
                                )
                                Text(
                                    text = if (dialogIsLandscape) "Staand" else "Liggend",
                                    color = Color.White,
                                    fontSize = 11.sp,
                                    fontWeight = FontWeight.Bold
                                )
                            }
                        }

                        val iconBtnSize = if (dialogIsLandscape) 32.dp else 36.dp
                        IconButton(
                            onClick = { liveManager.refreshViewerNow() },
                            modifier = Modifier
                                .size(iconBtnSize)
                                .clip(CircleShape)
                                .background(Color.White.copy(alpha = 0.12f))
                        ) {
                            Icon(Icons.Default.Refresh, contentDescription = "Ververs", tint = Color.White, modifier = Modifier.size(16.dp))
                        }
                        IconButton(
                            onClick = {
                                activity?.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                                liveManager.stopViewing(clearCode = false)
                                onClose()
                            },
                            modifier = Modifier
                                .size(iconBtnSize)
                                .clip(CircleShape)
                                .background(Color.White.copy(alpha = 0.16f))
                        ) {
                            Icon(Icons.Default.Close, contentDescription = "Sluiten", tint = Color.White, modifier = Modifier.size(16.dp))
                        }
                    }
                }

                Spacer(modifier = Modifier.height(if (dialogIsLandscape) 6.dp else 12.dp))

                val payload = remotePayload
                if (payload != null) {
                    if (dialogIsLandscape) {
                        // LANDSCAPE TV-MODUS: 2 kolommen (Links: Spel, Deler & Begint | Rechts: Live Stand)
                        Row(
                            modifier = Modifier.fillMaxSize(),
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Column(
                                modifier = Modifier
                                    .weight(0.40f)
                                    .fillMaxHeight()
                                    .verticalScroll(rememberScrollState()),
                                verticalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                LiveGameTitleBlock(payload = payload, compact = true)

                                if (payload.isGameFinished && !payload.winnerName.isNullOrBlank()) {
                                    LiveWinnerBanner(winnerName = payload.winnerName)
                                }

                                if (payload.players.isNotEmpty()) {
                                    LiveDealerStarterBlock(payload = payload, stacked = true)
                                } else {
                                    LiveWaitingCard()
                                }
                            }

                            if (payload.players.isNotEmpty()) {
                                Column(
                                    modifier = Modifier
                                        .weight(0.60f)
                                        .fillMaxHeight()
                                        .verticalScroll(rememberScrollState())
                                ) {
                                    LiveRankingListSection(payload = payload, compact = true)
                                    Spacer(modifier = Modifier.height(8.dp))
                                }
                            }
                        }
                    } else {
                        // PORTRAIT MODUS
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .verticalScroll(rememberScrollState()),
                            verticalArrangement = Arrangement.spacedBy(14.dp)
                        ) {
                            LiveGameTitleBlock(payload = payload, compact = false)

                            if (payload.isGameFinished && !payload.winnerName.isNullOrBlank()) {
                                LiveWinnerBanner(winnerName = payload.winnerName)
                            }

                            if (payload.players.isNotEmpty()) {
                                LiveDealerStarterBlock(payload = payload, stacked = false)
                                LiveRankingListSection(payload = payload, compact = false)
                            } else {
                                LiveWaitingCard()
                            }

                            Spacer(modifier = Modifier.height(16.dp))
                        }
                    }
                } else {
                    Column(
                        modifier = Modifier.fillMaxSize(),
                        verticalArrangement = Arrangement.Center,
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        if (isConnecting) {
                            CircularProgressIndicator(color = Color.White)
                            Spacer(modifier = Modifier.height(12.dp))
                            Text("Verbinden met live scorebord...", color = Color.White.copy(alpha = 0.8f))
                        } else {
                            Icon(Icons.Default.WifiOff, contentDescription = null, tint = AccentOrange, modifier = Modifier.size(48.dp))
                            Spacer(modifier = Modifier.height(10.dp))
                            Text(
                                text = viewerError ?: "Wachten op uitzending van telefoon 1...",
                                color = Color.White,
                                fontWeight = FontWeight.Bold,
                                textAlign = TextAlign.Center,
                                modifier = Modifier.padding(horizontal = 24.dp)
                            )
                            Spacer(modifier = Modifier.height(12.dp))
                            Button(onClick = { liveManager.refreshViewerNow() }) {
                                Text("Opnieuw proberen")
                            }
                        }
                    }
                }
            }
        }
    }
    }
}

@Composable
private fun LiveRankingListSection(payload: LiveScoreboardPayload, compact: Boolean = false) {
    val ranked = payload.sortedRanking
    val dealerName = payload.safeDealerName
    val starterName = payload.safeStarterName

    Column(verticalArrangement = Arrangement.spacedBy(if (compact) 7.dp else 10.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text("LIVE STAND", color = Color.White.copy(alpha = 0.65f), fontSize = 11.sp, fontWeight = FontWeight.Black)
            Text(
                if (payload.isLowestScoreWins) "Laagste score wint" else "Hoogste score wint",
                color = Color.White.copy(alpha = 0.55f),
                fontSize = 11.sp,
                fontWeight = FontWeight.Bold
            )
        }

        ranked.forEachIndexed { idx, player ->
            val isLeader = idx == 0
            val medalColor = when (idx) {
                0 -> Color(0xFFFFD600)
                1 -> Color(0xFFD0D5DD)
                2 -> AccentOrange
                else -> Color.White.copy(alpha = 0.45f)
            }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(if (compact) 13.dp else 16.dp))
                    .background(if (isLeader) Color.White.copy(alpha = 0.14f) else Color.White.copy(alpha = 0.07f))
                    .border(
                        width = 1.5.dp,
                        color = if (isLeader) Color(0xFFFFD600).copy(alpha = 0.55f) else Color.White.copy(alpha = 0.08f),
                        shape = RoundedCornerShape(if (compact) 13.dp else 16.dp)
                    )
                    .padding(horizontal = if (compact) 11.dp else 14.dp, vertical = if (compact) 7.dp else 12.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Box(
                    modifier = Modifier
                        .size(if (compact) 30.dp else 36.dp)
                        .clip(CircleShape)
                        .background(medalColor.copy(alpha = if (isLeader) 0.25f else 0.12f)),
                    contentAlignment = Alignment.Center
                ) {
                    Text(
                        text = if (isLeader) "👑" else "#${idx + 1}",
                        color = medalColor,
                        fontWeight = FontWeight.Black,
                        fontSize = if (isLeader) (if (compact) 14.sp else 16.sp) else 12.sp
                    )
                }

                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        text = player.name,
                        color = Color.White,
                        fontSize = if (compact) 16.sp else 19.sp,
                        fontWeight = FontWeight.Bold,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        if (player.name == dealerName) {
                            Surface(color = AccentOrange.copy(alpha = 0.30f), shape = CircleShape) {
                                Text(
                                    "🃏 DELER",
                                    color = AccentOrange,
                                    fontSize = 9.sp,
                                    fontWeight = FontWeight.Black,
                                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 1.dp)
                                )
                            }
                        }
                        if (player.name == starterName) {
                            Surface(color = Color(0xFF00E676).copy(alpha = 0.30f), shape = CircleShape) {
                                Text(
                                    "🎯 BEGINT",
                                    color = Color(0xFF00E676),
                                    fontSize = 9.sp,
                                    fontWeight = FontWeight.Black,
                                    modifier = Modifier.padding(horizontal = 6.dp, vertical = 1.dp)
                                )
                            }
                        }
                    }
                }

                Text(
                    text = "${player.score}",
                    color = if (isLeader) Color(0xFFFFD600) else Color.White,
                    fontSize = if (compact) 24.sp else 30.sp,
                    fontWeight = FontWeight.Black
                )
            }
        }
    }
}


@Composable
private fun LiveGameTitleBlock(payload: LiveScoreboardPayload, compact: Boolean) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(
            text = payload.gameName,
            fontSize = if (compact) 22.sp else 28.sp,
            fontWeight = FontWeight.Black,
            color = Color.White,
            textAlign = TextAlign.Center,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis
        )
        Spacer(modifier = Modifier.height(4.dp))
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Surface(
                color = PrimaryBlue.copy(alpha = 0.35f),
                shape = CircleShape
            ) {
                Text(
                    "Ronde ${payload.currentRound}",
                    color = Color.White,
                    fontSize = 12.sp,
                    fontWeight = FontWeight.Bold,
                    modifier = Modifier.padding(horizontal = 10.dp, vertical = 3.dp)
                )
            }
            if (!compact && payload.summary.isNotBlank()) {
                Text(
                    payload.summary,
                    color = Color.White.copy(alpha = 0.75f),
                    fontSize = 12.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
        if (compact && payload.summary.isNotBlank()) {
            Spacer(modifier = Modifier.height(3.dp))
            Text(
                payload.summary,
                color = Color.White.copy(alpha = 0.75f),
                fontSize = 11.sp,
                textAlign = TextAlign.Center,
                maxLines = 2,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

@Composable
private fun LiveWinnerBanner(winnerName: String) {
    Surface(
        color = Color(0xFFFFD600).copy(alpha = 0.22f),
        shape = RoundedCornerShape(18.dp),
        border = BorderStroke(1.5.dp, Color(0xFFFFD600).copy(alpha = 0.6f)),
        modifier = Modifier.fillMaxWidth()
    ) {
        Row(
            modifier = Modifier.padding(14.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text("🏆", fontSize = 30.sp)
            Column {
                Text("SPEL AFGELOPEN", fontSize = 10.sp, fontWeight = FontWeight.Black, color = Color(0xFFFFD600))
                Text("$winnerName wint!", fontSize = 20.sp, fontWeight = FontWeight.Black, color = Color.White)
            }
        }
    }
}

@Composable
private fun LiveDealerStarterBlock(payload: LiveScoreboardPayload, stacked: Boolean) {
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        if (stacked) {
            // Landscape: onder elkaar in het linkerpaneel voor maximale leesbaarheid
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(AccentOrange.copy(alpha = 0.18f))
                    .border(1.5.dp, AccentOrange.copy(alpha = 0.55f), RoundedCornerShape(14.dp))
                    .padding(horizontal = 12.dp, vertical = 7.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column {
                    Text("🃏 MOET DELEN", fontSize = 9.sp, fontWeight = FontWeight.Black, color = AccentOrange)
                    Text(
                        text = payload.safeDealerName ?: "-",
                        fontSize = 17.sp,
                        fontWeight = FontWeight.Black,
                        color = Color.White,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }

            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(Color(0xFF00E676).copy(alpha = 0.18f))
                    .border(1.5.dp, Color(0xFF00E676).copy(alpha = 0.55f), RoundedCornerShape(14.dp))
                    .padding(horizontal = 12.dp, vertical = 7.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Column {
                    Text("🎯 BEGINT", fontSize = 9.sp, fontWeight = FontWeight.Black, color = Color(0xFF00E676))
                    Text(
                        text = payload.safeStarterName ?: "-",
                        fontSize = 17.sp,
                        fontWeight = FontWeight.Black,
                        color = Color.White,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        } else {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(18.dp))
                        .background(AccentOrange.copy(alpha = 0.18f))
                        .border(1.5.dp, AccentOrange.copy(alpha = 0.55f), RoundedCornerShape(18.dp))
                        .padding(14.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("🃏 MOET DELEN", fontSize = 11.sp, fontWeight = FontWeight.Black, color = AccentOrange)
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = payload.safeDealerName ?: "-",
                        fontSize = 20.sp,
                        fontWeight = FontWeight.Black,
                        color = Color.White,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }

                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(18.dp))
                        .background(Color(0xFF00E676).copy(alpha = 0.18f))
                        .border(1.5.dp, Color(0xFF00E676).copy(alpha = 0.55f), RoundedCornerShape(18.dp))
                        .padding(14.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("🎯 BEGINT", fontSize = 11.sp, fontWeight = FontWeight.Black, color = Color(0xFF00E676))
                    Spacer(modifier = Modifier.height(6.dp))
                    Text(
                        text = payload.safeStarterName ?: "-",
                        fontSize = 20.sp,
                        fontWeight = FontWeight.Black,
                        color = Color.White,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis
                    )
                }
            }
        }

        payload.safeNextAfterStarterName?.let { nextName ->
            Text(
                text = "${if (payload.turnDirectionClockwise) "↻" else "↺"} Daarna aan de beurt: $nextName",
                color = Color.White.copy(alpha = 0.78f),
                fontSize = 12.sp,
                fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth()
            )
        }
    }
}

@Composable
private fun LiveWaitingCard() {
    Surface(
        color = Color.White.copy(alpha = 0.08f),
        shape = RoundedCornerShape(18.dp),
        modifier = Modifier.fillMaxWidth()
    ) {
        Column(
            modifier = Modifier.padding(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Text("⏳", fontSize = 32.sp)
            Spacer(modifier = Modifier.height(8.dp))
            Text("Gekoppeld met telefoon 1!", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            Text(
                "Start een spel op telefoon 1 om hier live de stand, deler en startspeler te zien.",
                color = Color.White.copy(alpha = 0.7f),
                fontSize = 12.sp,
                textAlign = TextAlign.Center
            )
        }
    }
}
