package nl.nnbp.gamesapp.ui.screens.settings

import android.content.Intent
import android.net.Uri
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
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
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import nl.nnbp.gamesapp.data.ScoreManager
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.ui.audio.SoundManager
import nl.nnbp.gamesapp.ui.components.AppCard
import nl.nnbp.gamesapp.ui.components.AppFeedbackDialog
import nl.nnbp.gamesapp.ui.components.AppOnboardingDialog
import nl.nnbp.gamesapp.ui.components.BadgesOverviewDialog
import nl.nnbp.gamesapp.ui.components.GameRequestDialog
import nl.nnbp.gamesapp.ui.components.SectionTitle
import nl.nnbp.gamesapp.ui.components.WieHeeftGelijkDialog
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    onNavigateToPlayers: () -> Unit,
    onNavigateToSessions: () -> Unit,
    onNavigateToDataManagement: () -> Unit,
    onNavigateToCloudSync: () -> Unit,
    onNavigateToQuickReference: () -> Unit,
    onNavigateToKippenAITrainer: () -> Unit
) {
    val context = androidx.compose.ui.platform.LocalContext.current
    val scoreManager = remember { ScoreManager.getInstance(context) }
    val syncManager = remember { nl.nnbp.gamesapp.data.CloudSyncManager.getInstance(context) }
    val soundManager = remember { SoundManager.getInstance(context) }
    val players by scoreManager.savedPlayerNames.collectAsState()
    val games by scoreManager.playedGames.collectAsState()
    val currentThemeMode by scoreManager.themeMode.collectAsState()
    val syncCode by syncManager.syncCode.collectAsState()

    var isSoundEnabled by remember { mutableStateOf(soundManager.isSoundEnabled) }
    var showDisputeDialog by remember { mutableStateOf(false) }
    var showBadgesDialog by remember { mutableStateOf(false) }
    var showPrivacyDialog by remember { mutableStateOf(false) }
    var showDisclaimerDialog by remember { mutableStateOf(false) }
    var showOnboardingDialog by remember { mutableStateOf(false) }
    var showGameRequestDialog by remember { mutableStateOf(false) }
    var showFeedbackDialog by remember { mutableStateOf(false) }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Text(
                        text = "Instellingen",
                        style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold)
                    )
                }
            )
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            // Scheidsrechter Banner
            item {
                Card(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clickable { showDisputeDialog = true },
                    shape = RoundedCornerShape(16.dp),
                    colors = CardDefaults.cardColors(containerColor = PrimaryBlue.copy(alpha = 0.15f)),
                    border = androidx.compose.foundation.BorderStroke(1.dp, PrimaryBlue.copy(alpha = 0.35f))
                ) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(16.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.weight(1f)
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(44.dp)
                                    .clip(CircleShape)
                                    .background(PrimaryBlue),
                                contentAlignment = Alignment.Center
                            ) {
                                Text("⚖️", fontSize = 22.sp)
                            }
                            Spacer(modifier = Modifier.width(14.dp))
                            Column {
                                Text(
                                    "Wie heeft gelijk?",
                                    fontWeight = FontWeight.Bold,
                                    fontSize = 16.sp,
                                    color = Color.White
                                )
                                Text(
                                    "Bordspel scheidsrechter FAQ & twistpunten oplossen",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.White.copy(alpha = 0.7f)
                                )
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = PrimaryBlue)
                    }
                }
            }

            // Gegevensbeheer Hub
            item {
                SectionTitle(title = "Gegevens & Synchronisatie")
                AppCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(onClick = onNavigateToCloudSync)
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(PrimaryBlue.copy(alpha = 0.2f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.Sync, contentDescription = null, tint = PrimaryBlue, modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Online Synchronisatie (Koppelcode)", fontWeight = FontWeight.Bold)
                                Text("Live sync tussen iOS & Android met één code", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        if (syncCode.isNotBlank()) {
                            Text(
                                text = syncCode,
                                fontSize = 11.sp,
                                fontWeight = FontWeight.Bold,
                                color = PrimaryBlue,
                                modifier = Modifier
                                    .clip(RoundedCornerShape(6.dp))
                                    .background(PrimaryBlue.copy(alpha = 0.12f))
                                    .padding(horizontal = 6.dp, vertical = 2.dp)
                            )
                        } else {
                            Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                        }
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(onClick = onNavigateToDataManagement)
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(PrimaryBlue.copy(alpha = 0.15f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.Backup, contentDescription = null, tint = PrimaryBlue, modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Back-up & Export (JSON)", fontWeight = FontWeight.Bold)
                                Text("Exporteer, deel of importeer JSON-bestand", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(onClick = onNavigateToPlayers)
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.People, contentDescription = null, tint = PrimaryBlue)
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Opgeslagen Spelers", fontWeight = FontWeight.Bold)
                                Text("${players.size} spelers in beheer", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable(onClick = onNavigateToSessions)
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.History, contentDescription = null, tint = PrimaryBlue)
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Opgeslagen Spelsessies", fontWeight = FontWeight.Bold)
                                Text("${games.size} gespeelde potjes geregistreerd", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f))

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showBadgesDialog = true }
                            .padding(vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(Icons.Default.EmojiEvents, contentDescription = null, tint = AccentOrange)
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Bordspel Badges & Medailles", fontWeight = FontWeight.Bold)
                                Text("Bekijk alle 33 winnaars-, verliezers- & fun-badges", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }
                }
            }

            // Geluid & Beleving
            item {
                SectionTitle(title = "Geluid & Beleving")
                AppCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 4.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.weight(1f)
                        ) {
                            Icon(
                                if (isSoundEnabled) Icons.Default.VolumeUp else Icons.Default.VolumeOff,
                                contentDescription = null,
                                tint = PrimaryBlue
                            )
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Geluidseffecten & Zoemer", fontWeight = FontWeight.Bold)
                                Text(
                                    "Aftelticks, zoemer bij 30 Seconds / Cranium en Balzak-audio",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.Gray
                                )
                            }
                        }
                        Switch(
                            checked = isSoundEnabled,
                            onCheckedChange = {
                                isSoundEnabled = it
                                soundManager.isSoundEnabled = it
                                if (it) soundManager.playTick()
                            }
                        )
                    }

                    HorizontalDivider(color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f), modifier = Modifier.padding(vertical = 10.dp))

                    Column {
                        Text("Spelavond Weergave", fontWeight = FontWeight.Bold)
                        Text(
                            "Kies AMOLED Donker voor pure zwarttinten en sfeer aan de speeltafel",
                            style = MaterialTheme.typography.bodySmall,
                            color = Color.Gray
                        )
                        Spacer(modifier = Modifier.height(10.dp))

                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            listOf(
                                Triple("DARK_AMOLED", "🌙 AMOLED", "Puur zwart"),
                                Triple("LIGHT", "☀️ Licht", "Helder"),
                                Triple("SYSTEM", "⚙️ Systeem", "Volg toestel")
                            ).forEach { (mode, label, _) ->
                                val isSelected = currentThemeMode == mode
                                FilterChip(
                                    selected = isSelected,
                                    onClick = { scoreManager.setThemeMode(mode) },
                                    label = { Text(label, fontSize = 12.sp) },
                                    shape = RoundedCornerShape(10.dp),
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }
                }
            }

            // Spelregels & Quick Reference knop (opent apart scherm met zoekbalk)
            item {
                SectionTitle(title = "Spelregels & Quick Reference")
                AppCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { onNavigateToQuickReference() }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.weight(1f)
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(PrimaryBlue.copy(alpha = 0.14f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(
                                    imageVector = Icons.Default.MenuBook,
                                    contentDescription = null,
                                    tint = PrimaryBlue,
                                    modifier = Modifier.size(20.dp)
                                )
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Spelregels & Quick Reference", fontWeight = FontWeight.Bold)
                                Text(
                                    "Alle ${GameType.entries.size} spellen overzichtelijk met zoekbalk",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.Gray
                                )
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f),
                        modifier = Modifier.padding(vertical = 8.dp)
                    )

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { onNavigateToKippenAITrainer() }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            modifier = Modifier.weight(1f)
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(Color(0xFF9C27B0).copy(alpha = 0.14f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(
                                    imageVector = Icons.Default.Psychology,
                                    contentDescription = null,
                                    tint = Color(0xFF9C27B0),
                                    modifier = Modifier.size(20.dp)
                                )
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Kippen Schikken AI Trainen", fontWeight = FontWeight.Bold)
                                Text(
                                    "Train de offline kaartscanner op jouw echte kaarten",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = Color.Gray
                                )
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }
                }
            }

            // Hulp, Verzoekjes & Feedback (los van elkaar)
            item {
                SectionTitle(title = "Hulp, Verzoekjes & Feedback")
                AppCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showOnboardingDialog = true }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(PrimaryBlue.copy(alpha = 0.14f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.AutoAwesome, contentDescription = null, tint = PrimaryBlue, modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Introductie & Rondleiding", fontWeight = FontWeight.Bold)
                                Text("Uitleg over spellen, tools, koppelcode & instellingen", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f),
                        modifier = Modifier.padding(vertical = 8.dp)
                    )

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showGameRequestDialog = true }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(Color(0xFF00897B).copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.AddComment, contentDescription = null, tint = Color(0xFF00897B), modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Spel aanvragen", fontWeight = FontWeight.Bold)
                                Text("Mis je een spel? Stuur direct een spelverzoek", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f),
                        modifier = Modifier.padding(vertical = 8.dp)
                    )

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showFeedbackDialog = true }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(Color(0xFF3F51B5).copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.Feedback, contentDescription = null, tint = Color(0xFF3F51B5), modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Feedback geven", fontWeight = FontWeight.Bold)
                                Text("Tips, ideeën, vragen of een foutje melden", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }
                }
            }

            // Privacy, Disclaimer & Over GamesApp
            item {
                SectionTitle(title = "Privacy & Juridisch")
                AppCard {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showPrivacyDialog = true }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(Color(0xFF4CAF50).copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.VerifiedUser, contentDescription = null, tint = Color(0xFF4CAF50), modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Privacyverklaring", fontWeight = FontWeight.Bold)
                                Text("Gegevensopslag, Cloud Sync & verwijderen", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f),
                        modifier = Modifier.padding(vertical = 8.dp)
                    )

                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { showDisclaimerDialog = true }
                            .padding(vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.weight(1f)) {
                            Box(
                                modifier = Modifier
                                    .size(36.dp)
                                    .clip(RoundedCornerShape(8.dp))
                                    .background(AccentOrange.copy(alpha = 0.16f)),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.Gavel, contentDescription = null, tint = AccentOrange, modifier = Modifier.size(20.dp))
                            }
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text("Disclaimer", fontWeight = FontWeight.Bold)
                                Text("Onafhankelijke app — geen band met spelmakers", style = MaterialTheme.typography.bodySmall, color = Color.Gray)
                            }
                        }
                        Icon(Icons.Default.ChevronRight, contentDescription = null, tint = Color.Gray)
                    }

                    HorizontalDivider(
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.08f),
                        modifier = Modifier.padding(vertical = 10.dp)
                    )

                    Text(
                        text = "GamesApp voor Android",
                        style = MaterialTheme.typography.titleMedium.copy(fontWeight = FontWeight.Bold)
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "Versie 1.6.0 • ${GameType.entries.size} spellen (+ 3 tools)\nGamesApp is een onafhankelijke scoreteller van NNtertainment en is op geen enkele manier verbonden met de makers of uitgevers van de spellen.",
                        style = MaterialTheme.typography.bodySmall,
                        color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)
                    )
                }
            }
        }
    }

    if (showOnboardingDialog) {
        AppOnboardingDialog(onFinish = { showOnboardingDialog = false })
    }

    if (showGameRequestDialog) {
        GameRequestDialog(onDismiss = { showGameRequestDialog = false })
    }

    if (showFeedbackDialog) {
        AppFeedbackDialog(onDismiss = { showFeedbackDialog = false })
    }

    if (showDisputeDialog) {
        WieHeeftGelijkDialog(onDismiss = { showDisputeDialog = false })
    }

    if (showBadgesDialog) {
        BadgesOverviewDialog(onDismiss = { showBadgesDialog = false })
    }

    if (showPrivacyDialog) {
        AlertDialog(
            onDismissRequest = { showPrivacyDialog = false },
            title = { Text("Privacyverklaring", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text("1. Geen account, tracking of advertenties", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "GamesApp (van NNtertainment) werkt volledig zonder gebruikersaccount of login en bevat geen advertenties, analytics, crash-tracking of tracking-SDK's van derden.",
                        fontSize = 12.sp
                    )

                    Text("2. Lokale opslag & toestemmingen", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "Standaard worden alle spelersnamen, potjes, scores, statistieken en instellingen uitsluitend lokaal op je eigen apparaat opgeslagen. De app vraagt geen gevoelige permissies zoals camera, microfoon, locatie, contacten of foto's.",
                        fontSize = 12.sp
                    )

                    Text("3. Optionele Online Synchronisatie", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "Alleen wanneer je zelf een koppelcode aanmaakt of invoert bij Online Synchronisatie, worden de geselecteerde spelersnamen, potjes, scores en tafelschikking versleuteld (HTTPS) opgeslagen in een Google Firebase Realtime Database in de EU (België, europe-west1). Je kunt per speler kiezen of die wordt uitgesloten.",
                        fontSize = 12.sp
                    )

                    Text("4. Gegevens exporteren & verwijderen", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "Lokale gegevens kun je exporteren (JSON) of wissen via Instellingen > Back-up & Export. Online cloud-gegevens verwijder je direct en definitief van de server via Instellingen > Online Synchronisatie > Cloud-kluis Definitief Verwijderen.",
                        fontSize = 12.sp
                    )
                }
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        val intent = Intent(
                            Intent.ACTION_VIEW,
                            Uri.parse("https://www.nntertainment.nl/privacy/gamesapp.html")
                        )
                        context.startActivity(intent)
                    }
                ) {
                    Text("Online Privacyverklaring")
                }
            },
            dismissButton = {
                TextButton(onClick = { showPrivacyDialog = false }) {
                    Text("Sluiten")
                }
            }
        )
    }

    if (showDisclaimerDialog) {
        AlertDialog(
            onDismissRequest = { showDisclaimerDialog = false },
            title = { Text("Disclaimer", fontWeight = FontWeight.Bold) },
            text = {
                Column(
                    modifier = Modifier.verticalScroll(rememberScrollState()),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Text("Geen enkele verbondenheid met spelmakers", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "GamesApp (ontwikkeld door NNtertainment) is een volledig onafhankelijke, niet-officiële digitale scoreteller en hulpmiddel voor fysieke bord- en kaartspellen.",
                        fontSize = 12.sp
                    )
                    Text(
                        "Wij zijn op geen enkele manier verbonden met, gelieerd aan, goedgekeurd door of gesponsord door de makers, bedenkers, ontwerpers, uitgevers of merkhouders van de spellen die in deze app worden ondersteund.",
                        fontSize = 12.sp,
                        fontWeight = FontWeight.SemiBold
                    )

                    Text("Merknamen & auteursrechten", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "Alle genoemde spelnamen, termen en handelsmerken zijn uitsluitend eigendom van hun respectievelijke makers, uitgevers en rechthebbenden. Ze worden uitsluitend gebruikt ter identificatie van de scoretelling voor fysieke spellen.",
                        fontSize = 12.sp
                    )

                    Text("Hulpmiddel voor fysieke spellen", fontWeight = FontWeight.Bold, fontSize = 14.sp)
                    Text(
                        "GamesApp bevat geen digitaal speelbare versies van de spellen en vervangt het fysieke spel of de officiële spelregels niet. Aan regeloverzichten of berekeningen kunnen geen rechten worden ontleend.",
                        fontSize = 12.sp
                    )
                }
            },
            confirmButton = {
                TextButton(onClick = { showDisclaimerDialog = false }) {
                    Text("Begrepen")
                }
            }
        )
    }
}
