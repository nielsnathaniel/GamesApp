package nl.nnbp.gamesapp.ui.components

import android.os.Build
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Send
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import nl.nnbp.gamesapp.data.model.GameType
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen
import org.json.JSONObject
import java.io.OutputStreamWriter
import java.net.HttpURLConnection
import java.net.URL
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.UUID

private data class OnboardingSlideData(
    val icon: ImageVector,
    val gradient: List<Color>,
    val badge: String,
    val title: String,
    val subtitle: String,
    val bullets: List<Pair<ImageVector, String>>
)

// MARK: - 1. Interactieve Introductie / Rondleiding (Fullscreen)

@Composable
fun AppOnboardingDialog(
    onFinish: () -> Unit
) {
    val gameCount = GameType.entries.size
    val slides = remember(gameCount) {
        listOf(
            OnboardingSlideData(
                icon = Icons.Default.SportsEsports,
                gradient = listOf(PrimaryBlue, RoyalPurple),
                badge = "WELKOM",
                title = "Welkom bij GamesApp!",
                subtitle = "Jouw digitale scoreteller en spelavond-assistent voor ruim 40 bord-, kaart- en dobbelspellen.",
                bullets = listOf(
                    Icons.Default.GridView to "Alle $gameCount spellen staan direct op het tabblad Spellen.",
                    Icons.Default.ViewList to "Wissel rechtsboven tussen tegels en lijstweergave.",
                    Icons.Default.FilterList to "Sorteer op Populair, Toegevoegd of Alfabetisch (slim zonder lidwoorden)."
                )
            ),
            OnboardingSlideData(
                icon = Icons.Default.CheckCircle,
                gradient = listOf(Color(0xFF00897B), SuccessGreen),
                badge = "HOE HET WERKT",
                title = "Snel starten & slim tellen",
                subtitle = "Elk spel heeft zijn eigen officiële puntentelling, doelscores en handige shortcuts.",
                bullets = listOf(
                    Icons.Default.Groups to "Kies spelers met 1 tik uit je opgeslagen spelers of Tafelschikking.",
                    Icons.Default.FlashOn to "Speel Per Ronde of gebruik Snelle Eindscore om direct de eindstand op te slaan.",
                    Icons.Default.PlayCircle to "Lopende potjes worden automatisch bewaard zodat je ze later kunt hervatten."
                )
            ),
            OnboardingSlideData(
                icon = Icons.Default.Build,
                gradient = listOf(AccentOrange, Color(0xFFE53935)),
                badge = "TOOLS ONDERAAN",
                title = "Live Scorebord & Tafeltools",
                subtitle = "Scroll onderaan het Spellen-overzicht (of tik rechtsboven op het Live-icoon) voor extra tools.",
                bullets = listOf(
                    Icons.Default.Sensors to "Live Scorebord (2e telefoon): toon live de stand, wie moet delen en wie begint (ook liggend!).",
                    Icons.Default.TableRestaurant to "Tafelschikking: stel 1x in wie naast wie zit rond de tafel.",
                    Icons.Default.TouchApp to "Wie begint?: bepaal eerlijk en razendsnel de startspeler."
                )
            ),
            OnboardingSlideData(
                icon = Icons.Default.Sync,
                gradient = listOf(Color(0xFF00ACC1), PrimaryBlue),
                badge = "SAMEN SYNCHRONISEREN",
                title = "Koppelcode met je vrienden",
                subtitle = "Deel één spelerslijst, spelhistorie en statistieken tussen Android en iPhone.",
                bullets = listOf(
                    Icons.Default.Settings to "Ga naar Instellingen → Online Synchronisatie (Koppelcode).",
                    Icons.Default.Key to "Maak een unieke code aan (SPEL-...) en deel die met vrienden of je andere toestel.",
                    Icons.Default.VerifiedUser to "Standaard blijft alles 100% lokaal en privé; Cloud Sync is altijd vrijwillig."
                )
            ),
            OnboardingSlideData(
                icon = Icons.Default.BarChart,
                gradient = listOf(RoyalPurple, Color(0xFFD81B60)),
                badge = "INZICHT & REGELS",
                title = "Statistieken, Badges & Regels",
                subtitle = "Ontdek wie echt het vaakst wint en los regeldiscussies in seconden op.",
                bullets = listOf(
                    Icons.Default.EmojiEvents to "Statistieken-tab: winstpercentages, grafieken, kalenderoverzicht en leuke badges.",
                    Icons.Default.MenuBook to "Instellingen → Spelregels & Quick Reference: alle regels met zoekbalk.",
                    Icons.Default.Gavel to "Wie heeft gelijk?: snelle antwoorden op bekende bordspel-discussies."
                )
            ),
            OnboardingSlideData(
                icon = Icons.Default.AutoAwesome,
                gradient = listOf(Color(0xFF3949AB), Color(0xFF00897B)),
                badge = "INSTELLINGEN & VERZOEKJES",
                title = "Stel alles naar wens in",
                subtitle = "In Instellingen pas je thema, geluid, backups en spelers aan — én kun je ons bereiken.",
                bullets = listOf(
                    Icons.Default.Palette to "Kies AMOLED Donker, Licht of Systeemthema en zet geluidseffecten aan of uit.",
                    Icons.Default.AddComment to "Mis je een spel? Stuur direct een aanvraag via Instellingen → Spel aanvragen.",
                    Icons.Default.Feedback to "Tips of een foutje gezien? Laat het weten via Instellingen → Feedback geven!"
                )
            )
        )
    }

    val pagerState = rememberPagerState(pageCount = { slides.size })
    val scope = rememberCoroutineScope()
    val currentSlide = slides[pagerState.currentPage]
    val accent = currentSlide.gradient.first()

    Dialog(
        onDismissRequest = onFinish,
        properties = DialogProperties(usePlatformDefaultWidth = false, dismissOnClickOutside = false)
    ) {
        Surface(
            modifier = Modifier.fillMaxSize(),
            color = MaterialTheme.colorScheme.background
        ) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .statusBarsPadding()
                    .navigationBarsPadding()
            ) {
                // Bovenbalk
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp, vertical = 12.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Surface(
                        color = MaterialTheme.colorScheme.surfaceVariant,
                        shape = CircleShape
                    ) {
                        Text(
                            text = "${pagerState.currentPage + 1} / ${slides.size}",
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                            modifier = Modifier.padding(horizontal = 12.dp, vertical = 5.dp)
                        )
                    }

                    TextButton(onClick = onFinish) {
                        Text("Overslaan", fontWeight = FontWeight.Bold)
                    }
                }

                // Swipebare slides
                HorizontalPager(
                    state = pagerState,
                    modifier = Modifier.weight(1f)
                ) { page ->
                    val slide = slides[page]
                    val slideAccent = slide.gradient.first()

                    Column(
                        modifier = Modifier
                            .fillMaxSize()
                            .verticalScroll(rememberScrollState())
                            .padding(horizontal = 20.dp, vertical = 8.dp),
                        horizontalAlignment = Alignment.CenterHorizontally,
                        verticalArrangement = Arrangement.spacedBy(14.dp)
                    ) {
                        Spacer(modifier = Modifier.height(6.dp))

                        Box(
                            modifier = Modifier
                                .size(92.dp)
                                .clip(RoundedCornerShape(26.dp))
                                .background(Brush.linearGradient(slide.gradient)),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                imageVector = slide.icon,
                                contentDescription = null,
                                tint = Color.White,
                                modifier = Modifier.size(44.dp)
                            )
                        }

                        Surface(
                            color = slideAccent.copy(alpha = 0.14f),
                            shape = CircleShape
                        ) {
                            Text(
                                text = slide.badge,
                                fontSize = 10.sp,
                                fontWeight = FontWeight.Black,
                                letterSpacing = 1.sp,
                                color = slideAccent,
                                modifier = Modifier.padding(horizontal = 12.dp, vertical = 4.dp)
                            )
                        }

                        Text(
                            text = slide.title,
                            fontSize = 24.sp,
                            fontWeight = FontWeight.Black,
                            textAlign = TextAlign.Center
                        )

                        Text(
                            text = slide.subtitle,
                            fontSize = 14.sp,
                            color = Color.Gray,
                            textAlign = TextAlign.Center,
                            modifier = Modifier.padding(horizontal = 8.dp)
                        )

                        Column(
                            modifier = Modifier.fillMaxWidth(),
                            verticalArrangement = Arrangement.spacedBy(10.dp)
                        ) {
                            slide.bullets.forEach { (bIcon, bText) ->
                                Card(
                                    shape = RoundedCornerShape(14.dp),
                                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                                ) {
                                    Row(
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .padding(12.dp),
                                        verticalAlignment = Alignment.Top,
                                        horizontalArrangement = Arrangement.spacedBy(12.dp)
                                    ) {
                                        Box(
                                            modifier = Modifier
                                                .size(30.dp)
                                                .clip(RoundedCornerShape(8.dp))
                                                .background(slideAccent.copy(alpha = 0.14f)),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Icon(
                                                imageVector = bIcon,
                                                contentDescription = null,
                                                tint = slideAccent,
                                                modifier = Modifier.size(18.dp)
                                            )
                                        }
                                        Text(
                                            text = bText,
                                            fontSize = 13.sp,
                                            modifier = Modifier.weight(1f)
                                        )
                                    }
                                }
                            }
                        }

                        Spacer(modifier = Modifier.height(10.dp))
                    }
                }

                // Onderbalk: bolletjes + Vorige/Volgende
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 20.dp, vertical = 14.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    Row(horizontalArrangement = Arrangement.spacedBy(7.dp)) {
                        slides.indices.forEach { idx ->
                            val active = idx == pagerState.currentPage
                            Box(
                                modifier = Modifier
                                    .height(8.dp)
                                    .width(if (active) 22.dp else 8.dp)
                                    .clip(CircleShape)
                                    .background(if (active) accent else Color.Gray.copy(alpha = 0.35f))
                            )
                        }
                    }

                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        if (pagerState.currentPage > 0) {
                            FilledTonalButton(
                                onClick = {
                                    scope.launch {
                                        pagerState.animateScrollToPage(pagerState.currentPage - 1)
                                    }
                                },
                                modifier = Modifier
                                    .weight(1f)
                                    .height(50.dp),
                                shape = RoundedCornerShape(14.dp)
                            ) {
                                Icon(Icons.Default.ChevronLeft, contentDescription = null)
                                Text("Vorige", fontWeight = FontWeight.Bold)
                            }
                        }

                        Button(
                            onClick = {
                                if (pagerState.currentPage < slides.lastIndex) {
                                    scope.launch {
                                        pagerState.animateScrollToPage(pagerState.currentPage + 1)
                                    }
                                } else {
                                    onFinish()
                                }
                            },
                            modifier = Modifier
                                .weight(1f)
                                .height(50.dp),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = accent)
                        ) {
                            Text(
                                text = if (pagerState.currentPage < slides.lastIndex) "Volgende" else "Aan de slag!",
                                fontWeight = FontWeight.Bold,
                                fontSize = 15.sp
                            )
                            Spacer(modifier = Modifier.width(4.dp))
                            Icon(
                                imageVector = if (pagerState.currentPage < slides.lastIndex) Icons.Default.ChevronRight else Icons.Default.CheckCircle,
                                contentDescription = null
                            )
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Server Helper (Firebase Realtime Database - Write-Only Inbox)

private object ServerInboxClient {
    private const val DATABASE_URL = "https://gamesapp-858bc-default-rtdb.europe-west1.firebasedatabase.app"

    private fun makeEntryId(): String {
        val sdf = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("Europe/Amsterdam")
        }
        val stamp = sdf.format(Date())
        val suffix = UUID.randomUUID().toString().replace("-", "").take(6).uppercase(Locale.US)
        return "$stamp-$suffix"
    }

    fun makeReadableDate(): String {
        val sdf = SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("Europe/Amsterdam")
        }
        return sdf.format(Date())
    }

    suspend fun submit(collection: String, payload: JSONObject): Result<Unit> = withContext(Dispatchers.IO) {
        var connection: HttpURLConnection? = null
        try {
            val entryId = makeEntryId()
            val url = URL("$DATABASE_URL/$collection/$entryId.json")
            connection = (url.openConnection() as HttpURLConnection).apply {
                requestMethod = "PUT"
                connectTimeout = 15_000
                readTimeout = 15_000
                doOutput = true
                setRequestProperty("Content-Type", "application/json; charset=utf-8")
            }
            OutputStreamWriter(connection.outputStream, Charsets.UTF_8).use { writer ->
                writer.write(payload.toString())
                writer.flush()
            }
            val code = connection.responseCode
            if (code in 200..299) {
                Result.success(Unit)
            } else {
                Result.failure(Exception("Server foutcode $code"))
            }
        } catch (e: Exception) {
            Result.failure(e)
        } finally {
            connection?.disconnect()
        }
    }
}

// MARK: - 2. Spel Aanvragen Dialog (Verzoekjes -> Direct naar Server)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun GameRequestDialog(
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var gameName by remember { mutableStateOf("") }
    var selectedCategory by remember { mutableStateOf("Kaartspel") }
    var selectedWinType by remember { mutableStateOf("Hoogste score") }
    var scoringNotes by remember { mutableStateOf("") }
    var senderName by remember { mutableStateOf("") }

    var isSending by remember { mutableStateOf(false) }
    var didSendSuccess by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }

    val categories = listOf("Kaartspel", "Bordspel", "Dobbelspel", "Partyspel", "Anders")
    val winTypes = listOf("Hoogste score", "Laagste score", "Eerste bij doel", "Weet ik niet")

    val versionName = remember {
        try {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName ?: "1.5.0"
        } catch (_: Exception) {
            "1.5.0"
        }
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("Spel aanvragen", fontWeight = FontWeight.Bold) },
                    navigationIcon = {
                        IconButton(onClick = onDismiss) {
                            Icon(Icons.Default.Close, contentDescription = "Sluiten")
                        }
                    }
                )
            }
        ) { innerPadding ->
            if (didSendSuccess) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .padding(28.dp),
                    verticalArrangement = Arrangement.Center,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(92.dp)
                            .clip(CircleShape)
                            .background(SuccessGreen.copy(alpha = 0.15f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Default.CheckCircle,
                            contentDescription = null,
                            tint = SuccessGreen,
                            modifier = Modifier.size(56.dp)
                        )
                    }
                    Spacer(modifier = Modifier.height(18.dp))
                    Text("Spelverzoek ontvangen!", fontSize = 22.sp, fontWeight = FontWeight.Bold)
                    Spacer(modifier = Modifier.height(10.dp))
                    Text(
                        "Bedankt! Jouw aanvraag voor \"${gameName.trim()}\" is direct binnengekomen op de server. We kijken of we dit spel in een volgende update kunnen toevoegen.",
                        fontSize = 14.sp,
                        color = Color.Gray,
                        textAlign = TextAlign.Center
                    )
                    Spacer(modifier = Modifier.height(24.dp))
                    Button(
                        onClick = {
                            gameName = ""
                            scoringNotes = ""
                            errorMessage = null
                            didSendSuccess = false
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(50.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF00897B))
                    ) {
                        Text("Nog een spel aanvragen", fontWeight = FontWeight.Bold)
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    TextButton(onClick = onDismiss) {
                        Text("Terug naar Instellingen")
                    }
                }
            } else {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .verticalScroll(rememberScrollState())
                        .padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = Color(0xFF00897B).copy(alpha = 0.12f))
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Icon(Icons.Default.AddComment, contentDescription = null, tint = Color(0xFF00897B), modifier = Modifier.size(28.dp))
                            Column {
                                Text("Mis je een spel in GamesApp?", fontWeight = FontWeight.Bold)
                                Text("Dien een verzoek in, dan komt het direct binnen op de GamesApp-server!", fontSize = 12.sp, color = Color.Gray)
                            }
                        }
                    }

                    OutlinedTextField(
                        value = gameName,
                        onValueChange = { gameName = it },
                        label = { Text("Naam van het spel *") },
                        placeholder = { Text("Bijv. Skyjo, Skip-Bo, Beverclan...") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    Text("Soort spel", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        categories.take(3).forEach { cat ->
                            FilterChip(
                                selected = selectedCategory == cat,
                                onClick = { selectedCategory = cat },
                                label = { Text(cat, fontSize = 12.sp) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        categories.drop(3).forEach { cat ->
                            FilterChip(
                                selected = selectedCategory == cat,
                                onClick = { selectedCategory = cat },
                                label = { Text(cat, fontSize = 12.sp) },
                                modifier = Modifier.weight(1f)
                            )
                        }
                    }

                    Text("Wie wint?", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            winTypes.take(2).forEach { wt ->
                                FilterChip(
                                    selected = selectedWinType == wt,
                                    onClick = { selectedWinType = wt },
                                    label = { Text(wt, fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            winTypes.drop(2).forEach { wt ->
                                FilterChip(
                                    selected = selectedWinType == wt,
                                    onClick = { selectedWinType = wt },
                                    label = { Text(wt, fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }

                    OutlinedTextField(
                        value = scoringNotes,
                        onValueChange = { scoringNotes = it },
                        label = { Text("Uitleg / wensen puntentelling (optioneel)") },
                        minLines = 3,
                        modifier = Modifier.fillMaxWidth()
                    )

                    OutlinedTextField(
                        value = senderName,
                        onValueChange = { senderName = it },
                        label = { Text("Jouw naam (optioneel)") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    errorMessage?.let { err ->
                        Card(
                            shape = RoundedCornerShape(10.dp),
                            colors = CardDefaults.cardColors(containerColor = Color(0xFFFFEBEE))
                        ) {
                            Row(
                                modifier = Modifier.padding(12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Icon(Icons.Default.Warning, contentDescription = null, tint = Color(0xFFD32F2F))
                                Text(err, fontSize = 12.sp, color = Color(0xFFB71C1C))
                            }
                        }
                    }

                    Button(
                        onClick = {
                            val trimmedName = gameName.trim().take(120)
                            if (trimmedName.isEmpty() || isSending) return@Button
                            isSending = true
                            errorMessage = null

                            val payload = JSONObject().apply {
                                put("gameName", trimmedName)
                                put("category", selectedCategory.take(40))
                                put("winCondition", selectedWinType.take(40))
                                if (scoringNotes.isNotBlank()) put("notes", scoringNotes.trim().take(1500))
                                if (senderName.isNotBlank()) put("senderName", senderName.trim().take(80))
                                put("platform", "Android ${Build.VERSION.RELEASE}".take(40))
                                put("appVersion", versionName.take(32))
                                put("createdAt", System.currentTimeMillis())
                                put("createdDate", ServerInboxClient.makeReadableDate())
                                put("status", "nieuw")
                            }

                            scope.launch {
                                val result = ServerInboxClient.submit("game_requests", payload)
                                isSending = false
                                if (result.isSuccess) {
                                    didSendSuccess = true
                                } else {
                                    errorMessage = "Versturen mislukt. Controleer je internetverbinding en probeer het opnieuw."
                                }
                            }
                        },
                        enabled = gameName.isNotBlank() && !isSending,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        shape = RoundedCornerShape(14.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF00897B))
                    ) {
                        if (isSending) {
                            CircularProgressIndicator(
                                modifier = Modifier.size(20.dp),
                                color = Color.White,
                                strokeWidth = 2.dp
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Versturen...", fontWeight = FontWeight.Bold)
                        } else {
                            Icon(Icons.AutoMirrored.Filled.Send, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Verstuur spelverzoek", fontWeight = FontWeight.Bold)
                        }
                    }

                    Text(
                        "Wordt direct en anoniem (zonder e-mailadres) verzonden naar de GamesApp-server.",
                        fontSize = 11.sp,
                        color = Color.Gray,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}

// MARK: - 3. Feedback Geven Dialog (Los van Spelverzoeken -> Direct naar Server)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AppFeedbackDialog(
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    val feedbackCategories = listOf(
        "💡 Idee / Verbetering",
        "🐛 Foutje / Bug",
        "⭐ Compliment",
        "❓ Vraag"
    )

    var selectedCategory by remember { mutableStateOf(feedbackCategories.first()) }
    var rating by remember { mutableIntStateOf(5) }
    var message by remember { mutableStateOf("") }
    var senderName by remember { mutableStateOf("") }

    var isSending by remember { mutableStateOf(false) }
    var didSendSuccess by remember { mutableStateOf(false) }
    var errorMessage by remember { mutableStateOf<String?>(null) }

    val versionName = remember {
        try {
            context.packageManager.getPackageInfo(context.packageName, 0).versionName ?: "1.5.0"
        } catch (_: Exception) {
            "1.5.0"
        }
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = { Text("Feedback geven", fontWeight = FontWeight.Bold) },
                    navigationIcon = {
                        IconButton(onClick = onDismiss) {
                            Icon(Icons.Default.Close, contentDescription = "Sluiten")
                        }
                    }
                )
            }
        ) { innerPadding ->
            if (didSendSuccess) {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .padding(28.dp),
                    verticalArrangement = Arrangement.Center,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .size(92.dp)
                            .clip(CircleShape)
                            .background(PrimaryBlue.copy(alpha = 0.15f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(
                            imageVector = Icons.Default.CheckCircle,
                            contentDescription = null,
                            tint = PrimaryBlue,
                            modifier = Modifier.size(56.dp)
                        )
                    }
                    Spacer(modifier = Modifier.height(18.dp))
                    Text("Bedankt voor je feedback!", fontSize = 22.sp, fontWeight = FontWeight.Bold)
                    Spacer(modifier = Modifier.height(10.dp))
                    Text(
                        "Jouw bericht is direct opgeslagen op de GamesApp-server. Zo helpen we samen de app steeds beter te maken.",
                        fontSize = 14.sp,
                        color = Color.Gray,
                        textAlign = TextAlign.Center
                    )
                    Spacer(modifier = Modifier.height(24.dp))
                    Button(
                        onClick = onDismiss,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(50.dp),
                        shape = RoundedCornerShape(14.dp)
                    ) {
                        Text("Terug naar Instellingen", fontWeight = FontWeight.Bold)
                    }
                    Spacer(modifier = Modifier.height(8.dp))
                    TextButton(
                        onClick = {
                            message = ""
                            errorMessage = null
                            didSendSuccess = false
                        }
                    ) {
                        Text("Nog een bericht sturen")
                    }
                }
            } else {
                Column(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .verticalScroll(rememberScrollState())
                        .padding(16.dp),
                    verticalArrangement = Arrangement.spacedBy(14.dp)
                ) {
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = PrimaryBlue.copy(alpha = 0.12f))
                    ) {
                        Row(
                            modifier = Modifier.padding(14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            Icon(Icons.Default.Feedback, contentDescription = null, tint = PrimaryBlue, modifier = Modifier.size(28.dp))
                            Column {
                                Text("Help GamesApp verbeteren", fontWeight = FontWeight.Bold)
                                Text("Deel een tip, idee, vraag of meld een foutje (los van spelverzoeken).", fontSize = 12.sp, color = Color.Gray)
                            }
                        }
                    }

                    Text("Waar gaat je feedback over?", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            feedbackCategories.take(2).forEach { cat ->
                                FilterChip(
                                    selected = selectedCategory == cat,
                                    onClick = { selectedCategory = cat },
                                    label = { Text(cat, fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                            feedbackCategories.drop(2).forEach { cat ->
                                FilterChip(
                                    selected = selectedCategory == cat,
                                    onClick = { selectedCategory = cat },
                                    label = { Text(cat, fontSize = 12.sp) },
                                    modifier = Modifier.weight(1f)
                                )
                            }
                        }
                    }

                    // Sterrenbeoordeling
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.padding(12.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("Hoe bevalt GamesApp?", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                                Text("$rating/5", fontWeight = FontWeight.Bold, color = AccentOrange, fontSize = 13.sp)
                            }
                            Spacer(modifier = Modifier.height(6.dp))
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                for (star in 1..5) {
                                    Icon(
                                        imageVector = if (star <= rating) Icons.Default.Star else Icons.Default.StarBorder,
                                        contentDescription = "$star sterren",
                                        tint = if (star <= rating) Color(0xFFFFC107) else Color.Gray,
                                        modifier = Modifier
                                            .size(34.dp)
                                            .clickable { rating = star }
                                    )
                                }
                            }
                        }
                    }

                    OutlinedTextField(
                        value = message,
                        onValueChange = { message = it },
                        label = { Text("Jouw feedback of melding *") },
                        placeholder = { Text("Typ hier je bericht...") },
                        minLines = 4,
                        modifier = Modifier.fillMaxWidth()
                    )

                    OutlinedTextField(
                        value = senderName,
                        onValueChange = { senderName = it },
                        label = { Text("Jouw naam (optioneel)") },
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )

                    errorMessage?.let { err ->
                        Card(
                            shape = RoundedCornerShape(10.dp),
                            colors = CardDefaults.cardColors(containerColor = Color(0xFFFFEBEE))
                        ) {
                            Row(
                                modifier = Modifier.padding(12.dp),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Icon(Icons.Default.Warning, contentDescription = null, tint = Color(0xFFD32F2F))
                                Text(err, fontSize = 12.sp, color = Color(0xFFB71C1C))
                            }
                        }
                    }

                    Button(
                        onClick = {
                            val trimmedMessage = message.trim().take(2000)
                            if (trimmedMessage.isEmpty() || isSending) return@Button
                            isSending = true
                            errorMessage = null

                            val payload = JSONObject().apply {
                                put("category", selectedCategory.take(50))
                                put("rating", rating.coerceIn(1, 5))
                                put("message", trimmedMessage)
                                if (senderName.isNotBlank()) put("senderName", senderName.trim().take(80))
                                put("platform", "Android ${Build.VERSION.RELEASE}".take(40))
                                put("appVersion", versionName.take(32))
                                put("createdAt", System.currentTimeMillis())
                                put("createdDate", ServerInboxClient.makeReadableDate())
                                put("status", "nieuw")
                            }

                            scope.launch {
                                val result = ServerInboxClient.submit("feedback", payload)
                                isSending = false
                                if (result.isSuccess) {
                                    didSendSuccess = true
                                } else {
                                    errorMessage = "Versturen mislukt. Controleer je internetverbinding en probeer het opnieuw."
                                }
                            }
                        },
                        enabled = message.isNotBlank() && !isSending,
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(52.dp),
                        shape = RoundedCornerShape(14.dp)
                    ) {
                        if (isSending) {
                            CircularProgressIndicator(
                                modifier = Modifier.size(20.dp),
                                color = Color.White,
                                strokeWidth = 2.dp
                            )
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Versturen...", fontWeight = FontWeight.Bold)
                        } else {
                            Icon(Icons.AutoMirrored.Filled.Send, contentDescription = null)
                            Spacer(modifier = Modifier.width(8.dp))
                            Text("Verstuur feedback", fontWeight = FontWeight.Bold)
                        }
                    }

                    Text(
                        "Wordt direct en anoniem (zonder e-mailadres) verzonden naar de GamesApp-server.",
                        fontSize = 11.sp,
                        color = Color.Gray,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    }
}
