package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.RectF
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import nl.nnbp.gamesapp.ui.theme.AccentOrange
import nl.nnbp.gamesapp.ui.theme.PrimaryBlue
import nl.nnbp.gamesapp.ui.theme.RoyalPurple
import nl.nnbp.gamesapp.ui.theme.SuccessGreen
import kotlin.math.roundToInt

internal enum class KippenCardCell(
    val emoji: String,
    val shortLabel: String,
    val eggValue: Int,
    val tint: Color
) {
    EMPTY("+", "Wis", 0, Color.Gray),
    HEN("🐔", "Hen", 0, AccentOrange),
    KUIKEN("🐥", "Kuiken", 0, Color(0xFFD4A017)),
    HAAN("🐓", "Haan", 0, Color(0xFFE53935)),
    EI1("🥚", "1 Ei", 1, PrimaryBlue),
    EI2("🥚🥚", "2 Ei", 2, PrimaryBlue),
    EI3("🥚🥚🥚", "3 Ei", 3, PrimaryBlue),
    KLOEK("🪺", "Kloek", 0, Color(0xFF9C6644)),
    ZIEKE_KIP("🤒", "Ziek", 0, Color(0xFFE91E63)),
    DIERENARTS("👩‍⚕️", "Arts", 0, SuccessGreen);

    companion object {
        val palette = listOf(HEN, KUIKEN, HAAN, EI1, EI2, EI3, KLOEK, ZIEKE_KIP, DIERENARTS, EMPTY)
    }
}

internal data class KippenGridEval(
    val breakdown: KippenHokBreakdown,
    val badges: Map<Int, Pair<String, Color>>
)

internal fun evaluateKippenGrid(cells: List<KippenCardCell>, rows: Int, cols: Int): KippenGridEval {
    val count = rows * cols
    if (cells.size != count) return KippenGridEval(KippenHokBreakdown(), emptyMap())

    fun idx(r: Int, c: Int) = r * cols + c
    fun neighbors(r: Int, c: Int): List<Pair<Int, Int>> = buildList {
        if (r > 0) add(r - 1 to c)
        if (r + 1 < rows) add(r + 1 to c)
        if (c > 0) add(r to c - 1)
        if (c + 1 < cols) add(r to c + 1)
    }

    val badges = mutableMapOf<Int, Pair<String, Color>>()

    // 1. Hennen: BFS verbonden componenten (horizontaal/verticaal)
    val visitedHen = BooleanArray(count)
    val henGroups = mutableListOf<Int>()
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            val start = idx(r, c)
            if (cells[start] == KippenCardCell.HEN && !visitedHen[start]) {
                val queue = ArrayDeque<Pair<Int, Int>>()
                queue.add(r to c)
                visitedHen[start] = true
                val component = mutableListOf<Int>()
                while (queue.isNotEmpty()) {
                    val (cr, cc) = queue.removeFirst()
                    val ci = idx(cr, cc)
                    component.add(ci)
                    for ((nr, nc) in neighbors(cr, cc)) {
                        val ni = idx(nr, nc)
                        if (cells[ni] == KippenCardCell.HEN && !visitedHen[ni]) {
                            visitedHen[ni] = true
                            queue.add(nr to nc)
                        }
                    }
                }
                val size = component.size
                henGroups.add(size)
                val pts = KippenHokBreakdown.henGroupPoints(size)
                component.forEach { badges[it] = "grp $pts" to AccentOrange }
            }
        }
    }

    // 2. Kuikens: Exacte maximum bipartiete matching (schaakbordkleuring)
    val leftNodes = mutableListOf<Int>()
    val adj = mutableMapOf<Int, List<Int>>()
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            val u = idx(r, c)
            if (cells[u] == KippenCardCell.KUIKEN && (r + c) % 2 == 0) {
                leftNodes.add(u)
                adj[u] = neighbors(r, c).map { idx(it.first, it.second) }.filter { cells[it] == KippenCardCell.KUIKEN }
            }
        }
    }

    val matchRight = mutableMapOf<Int, Int>()
    fun dfsMatch(u: Int, visited: MutableSet<Int>): Boolean {
        for (v in adj[u].orEmpty()) {
            if (!visited.add(v)) continue
            val existing = matchRight[v]
            if (existing == null || dfsMatch(existing, visited)) {
                matchRight[v] = u
                return true
            }
        }
        return false
    }

    var kuikenParen = 0
    for (u in leftNodes) {
        if (dfsMatch(u, mutableSetOf())) kuikenParen++
    }
    val matchedKuikens = mutableSetOf<Int>()
    matchRight.forEach { (rNode, lNode) ->
        matchedKuikens.add(rNode)
        matchedKuikens.add(lNode)
    }
    for (i in 0 until count) {
        if (cells[i] == KippenCardCell.KUIKEN) {
            badges[i] = if (i in matchedKuikens) "paar" to SuccessGreen else "0 pt" to Color.Gray
        }
    }

    // 3. Hanen: uniek in rij én kolom
    val rowRoosters = IntArray(rows)
    val colRoosters = IntArray(cols)
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            if (cells[idx(r, c)] == KippenCardCell.HAAN) {
                rowRoosters[r]++
                colRoosters[c]++
            }
        }
    }
    var hanenGeldig = 0
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            val i = idx(r, c)
            if (cells[i] == KippenCardCell.HAAN) {
                if (rowRoosters[r] == 1 && colRoosters[c] == 1) {
                    hanenGeldig++
                    badges[i] = "+4" to SuccessGreen
                } else {
                    badges[i] = "0" to Color.Red
                }
            }
        }
    }

    // 4. Eieren
    var eieren = 0
    for (i in 0 until count) {
        val v = cells[i].eggValue
        if (v > 0) {
            eieren += v
            badges[i] = "+$v" to PrimaryBlue
        }
    }

    // 5. Kloek: +1 per afgebeeld ei op orthogonale buren
    var kloekEieren = 0
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            val i = idx(r, c)
            if (cells[i] == KippenCardCell.KLOEK) {
                val adjEggs = neighbors(r, c).sumOf { cells[idx(it.first, it.second)].eggValue }
                kloekEieren += adjEggs
                badges[i] = (if (adjEggs > 0) "+$adjEggs" else "0") to (if (adjEggs > 0) Color(0xFF9C6644) else Color.Gray)
            }
        }
    }

    // 6. Zieke kip & Dierenarts
    var ziekeZonder = 0
    var ziekeMet = 0
    for (r in 0 until rows) {
        for (c in 0 until cols) {
            val i = idx(r, c)
            when (cells[i]) {
                KippenCardCell.ZIEKE_KIP -> {
                    val hasVet = neighbors(r, c).any { cells[idx(it.first, it.second)] == KippenCardCell.DIERENARTS }
                    if (hasVet) {
                        ziekeMet++
                        badges[i] = "+6" to SuccessGreen
                    } else {
                        ziekeZonder++
                        badges[i] = "-2" to Color.Red
                    }
                }
                KippenCardCell.DIERENARTS -> badges[i] = "0" to Color(0xFF009688)
                else -> {}
            }
        }
    }

    return KippenGridEval(
        breakdown = KippenHokBreakdown(
            henGroups = henGroups,
            kuikenParen = kuikenParen,
            hanenGeldig = hanenGeldig,
            eieren = eieren,
            kloekEieren = kloekEieren,
            ziekeKipZonderArts = ziekeZonder,
            ziekeKipMetArts = ziekeMet
        ),
        badges = badges
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
internal fun KippenHokScannerDialog(
    playerName: String,
    onDismiss: () -> Unit,
    onApplyScore: (KippenHokBreakdown) -> Unit
) {
    val context = LocalContext.current
    val offlineAI = remember { KippenOfflineAI.getInstance(context) }
    val coroutineScope = rememberCoroutineScope()
    var isLandscapeGrid by remember { mutableStateOf(true) } // 4x3 vs 3x4
    val cells = remember { mutableStateListOf<KippenCardCell>().apply { repeat(12) { add(KippenCardCell.EMPTY) } } }
    var selectedStamp by remember { mutableStateOf(KippenCardCell.HEN) }
    var referenceBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var cropLeft by remember { mutableFloatStateOf(0.06f) }
    var cropRight by remember { mutableFloatStateOf(0.94f) }
    var cropTop by remember { mutableFloatStateOf(0.15f) }
    var cropBottom by remember { mutableFloatStateOf(0.88f) }
    var isScanningAI by remember { mutableStateOf(false) }
    var aiStatusMessage by remember { mutableStateOf<String?>(null) }
    var learnFromThisPhoto by remember { mutableStateOf(true) }
    var learnedCount by remember { mutableIntStateOf(offlineAI.learnedSampleCount) }
    var showResetAIDialog by remember { mutableStateOf(false) }

    fun currentBounds() = RectF(cropLeft, cropTop, cropRight, cropBottom)

    fun runScanWithBitmap(bmp: Bitmap, autoDetectBounds: Boolean) {
        isScanningAI = true
        aiStatusMessage = null
        val r = if (isLandscapeGrid) 3 else 4
        val c = if (isLandscapeGrid) 4 else 3
        coroutineScope.launch {
            val bounds = if (autoDetectBounds) {
                withContext(Dispatchers.Default) { offlineAI.detectAutoBounds(bmp) }
            } else {
                currentBounds()
            }
            if (autoDetectBounds) {
                cropLeft = bounds.left
                cropRight = bounds.right
                cropTop = bounds.top
                cropBottom = bounds.bottom
            }
            val (predicted, usedMemory) = withContext(Dispatchers.Default) {
                offlineAI.predictGrid(bmp, r, c, bounds)
            }
            for (i in predicted.indices) {
                if (i < cells.size) cells[i] = predicted[i]
            }
            isScanningAI = false
            aiStatusMessage = if (usedMemory) {
                "✨ 12 kaarten herkend met jouw geleerde Offline AI! Sleep zo nodig de 4 gele hoeken bij."
            } else {
                "✨ 12 kaarten gescand! Sleep eventueel de 4 gele hoeken strak om je kaarten en tik opnieuw op 'Auto-scan'."
            }
        }
    }

    val cameraLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicturePreview()) { bmp ->
        if (bmp != null) {
            referenceBitmap = bmp
            runScanWithBitmap(bmp, autoDetectBounds = true)
        }
    }

    val galleryLauncher = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) {
            runCatching {
                context.contentResolver.openInputStream(uri)?.use { stream ->
                    BitmapFactory.decodeStream(stream)
                }
            }.getOrNull()?.let { bmp ->
                referenceBitmap = bmp
                runScanWithBitmap(bmp, autoDetectBounds = true)
            }
        }
    }

    val rows = if (isLandscapeGrid) 3 else 4
    val cols = if (isLandscapeGrid) 4 else 3
    val evaluation = evaluateKippenGrid(cells.toList(), rows, cols)
    val filledCount = cells.count { it != KippenCardCell.EMPTY }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            decorFitsSystemWindows = false
        )
    ) {
        Scaffold(
            modifier = Modifier
                .fillMaxSize()
                .systemBarsPadding(),
            topBar = {
                TopAppBar(
                    title = { Text("Kippenhok: $playerName", fontWeight = FontWeight.Bold, fontSize = 18.sp) },
                    navigationIcon = {
                        IconButton(onClick = onDismiss) {
                            Icon(Icons.Default.Close, contentDescription = "Sluiten")
                        }
                    },
                    actions = {
                        TextButton(onClick = { for (i in 0 until 12) cells[i] = KippenCardCell.EMPTY }) {
                            Text("Wis", color = MaterialTheme.colorScheme.error)
                        }
                    }
                )
            },
            bottomBar = {
                Surface(
                    tonalElevation = 4.dp,
                    shadowElevation = 8.dp,
                    color = MaterialTheme.colorScheme.surface
                ) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .navigationBarsPadding()
                            .padding(horizontal = 14.dp, vertical = 10.dp)
                    ) {
                        Button(
                            onClick = {
                                val bmp = referenceBitmap
                                if (bmp != null && learnFromThisPhoto && filledCount > 0) {
                                    val snapshot = cells.toList()
                                    val bounds = currentBounds()
                                    coroutineScope.launch(Dispatchers.Default) {
                                        offlineAI.learnFromGrid(bmp, snapshot, rows, cols, bounds)
                                    }
                                }
                                onApplyScore(evaluation.breakdown)
                                onDismiss()
                            },
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(52.dp),
                            shape = RoundedCornerShape(14.dp),
                            colors = ButtonDefaults.buttonColors(containerColor = SuccessGreen)
                        ) {
                            Icon(Icons.Default.CheckCircle, null)
                            Spacer(Modifier.width(8.dp))
                            Text("Score overnemen (${evaluation.breakdown.total} pt)", fontWeight = FontWeight.Bold)
                        }
                    }
                }
            }
        ) { padding ->
            LazyColumn(
                modifier = Modifier
                    .fillMaxSize()
                    .padding(padding),
                contentPadding = PaddingValues(start = 14.dp, top = 14.dp, end = 14.dp, bottom = 24.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // 1. Foto-referentie sectie (100% offline, geen externe server)
                item {
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.fillMaxWidth().padding(12.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                Button(
                                    onClick = { cameraLauncher.launch(null) },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(10.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = AccentOrange)
                                ) {
                                    Icon(Icons.Default.CameraAlt, null, modifier = Modifier.size(18.dp))
                                    Spacer(Modifier.width(6.dp))
                                    Text(if (referenceBitmap == null) "Maak foto" else "Nieuwe foto", fontWeight = FontWeight.Bold)
                                }
                                OutlinedButton(
                                    onClick = { galleryLauncher.launch("image/*") },
                                    shape = RoundedCornerShape(10.dp)
                                ) {
                                    Icon(Icons.Default.PhotoLibrary, null, modifier = Modifier.size(18.dp))
                                    Spacer(Modifier.width(4.dp))
                                    Text("Galerij")
                                }
                            }

                            val bmp = referenceBitmap
                            if (bmp != null) {
                                val aspect = (bmp.width.toFloat() / bmp.height.toFloat().coerceAtLeast(1f)).coerceIn(0.45f, 2.2f)
                                var boxSize by remember { mutableStateOf(IntSize.Zero) }
                                Box(
                                    modifier = Modifier.fillMaxWidth(),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .heightIn(max = 320.dp)
                                            .aspectRatio(aspect)
                                            .clip(RoundedCornerShape(12.dp))
                                            .onSizeChanged { boxSize = it }
                                    ) {
                                        Image(
                                            bitmap = bmp.asImageBitmap(),
                                            contentDescription = "Foto van kippenhok",
                                            contentScale = ContentScale.Fit,
                                            modifier = Modifier.fillMaxSize()
                                        )
                                        // 4x3 / 3x4 uitlijn-kader precies over de echte foto-beeldverhouding!
                                        Canvas(modifier = Modifier.fillMaxSize()) {
                                            val ix = size.width * cropLeft
                                            val iy = size.height * cropTop
                                            val gw = (size.width * (cropRight - cropLeft)).coerceAtLeast(10f)
                                            val gh = (size.height * (cropBottom - cropTop)).coerceAtLeast(10f)
                                            drawRect(
                                                color = Color(0xFFFFD54F),
                                                topLeft = Offset(ix, iy),
                                                size = Size(gw, gh),
                                                style = Stroke(width = 4f)
                                            )
                                            for (c in 1 until cols) {
                                                val x = ix + gw * c / cols
                                                drawLine(Color(0xBBFFD54F), Offset(x, iy), Offset(x, iy + gh), strokeWidth = 2.5f)
                                            }
                                            for (r in 1 until rows) {
                                                val y = iy + gh * r / rows
                                                drawLine(Color(0xBBFFD54F), Offset(ix, y), Offset(ix + gw, y), strokeWidth = 2.5f)
                                            }
                                        }

                                        if (boxSize.width > 0 && boxSize.height > 0) {
                                            val bw = boxSize.width.toFloat()
                                            val bh = boxSize.height.toFloat()
                                            // 4 versleepbare gele hoekbolletjes
                                            CornerDragHandle(cropLeft * bw, cropTop * bh) { dx, dy ->
                                                cropLeft = (cropLeft + dx / bw).coerceIn(0f, cropRight - 0.20f)
                                                cropTop = (cropTop + dy / bh).coerceIn(0f, cropBottom - 0.20f)
                                            }
                                            CornerDragHandle(cropRight * bw, cropTop * bh) { dx, dy ->
                                                cropRight = (cropRight + dx / bw).coerceIn(cropLeft + 0.20f, 1f)
                                                cropTop = (cropTop + dy / bh).coerceIn(0f, cropBottom - 0.20f)
                                            }
                                            CornerDragHandle(cropLeft * bw, cropBottom * bh) { dx, dy ->
                                                cropLeft = (cropLeft + dx / bw).coerceIn(0f, cropRight - 0.20f)
                                                cropBottom = (cropBottom + dy / bh).coerceIn(cropTop + 0.20f, 1f)
                                            }
                                            CornerDragHandle(cropRight * bw, cropBottom * bh) { dx, dy ->
                                                cropRight = (cropRight + dx / bw).coerceIn(cropLeft + 0.20f, 1f)
                                                cropBottom = (cropBottom + dy / bh).coerceIn(cropTop + 0.20f, 1f)
                                            }
                                        }

                                        IconButton(
                                            onClick = {
                                                referenceBitmap = null
                                                aiStatusMessage = null
                                            },
                                            modifier = Modifier
                                                .align(Alignment.TopEnd)
                                                .padding(6.dp)
                                                .size(30.dp)
                                                .clip(CircleShape)
                                                .background(Color.Black.copy(alpha = 0.6f))
                                        ) {
                                            Icon(Icons.Default.Close, contentDescription = "Verwijder foto", tint = Color.White, modifier = Modifier.size(16.dp))
                                        }
                                    }
                                }

                                Text(
                                    text = "Sleep de 4 gele hoeken strak om de 12 kaarten en tik op Auto-scan.",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = Color.Gray
                                )

                                // Auto-scan Offline AI knop
                                Button(
                                    onClick = { runScanWithBitmap(bmp, autoDetectBounds = false) },
                                    enabled = !isScanningAI,
                                    modifier = Modifier.fillMaxWidth().height(46.dp),
                                    shape = RoundedCornerShape(12.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = RoyalPurple)
                                ) {
                                    if (isScanningAI) {
                                        CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp, color = Color.White)
                                        Spacer(Modifier.width(8.dp))
                                        Text("Offline AI scant 12 kaarten...", fontWeight = FontWeight.Bold)
                                    } else {
                                        Icon(Icons.Default.AutoAwesome, null, modifier = Modifier.size(18.dp))
                                        Spacer(Modifier.width(6.dp))
                                        Text("Auto-scan met Offline AI", fontWeight = FontWeight.Bold)
                                    }
                                }

                                aiStatusMessage?.let { msg ->
                                    Text(msg, style = MaterialTheme.typography.bodySmall, color = RoyalPurple)
                                }

                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.SpaceBetween
                                ) {
                                    Text("🧠 Leer mijn kaarten bij opslaan", style = MaterialTheme.typography.bodySmall)
                                    Switch(checked = learnFromThisPhoto, onCheckedChange = { learnFromThisPhoto = it })
                                }
                            } else {
                                Text(
                                    text = "Maak recht van boven een foto van je 12 kaarten en tik op 'Auto-scan met Offline AI' (100% privé & op je toestel). Na 1–2 potjes herkent de AI jouw kaarten steeds beter!",
                                    style = MaterialTheme.typography.bodySmall,
                                    color = MaterialTheme.colorScheme.onSurface.copy(alpha = 0.7f)
                                )
                            }

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text(
                                    text = if (learnedCount == 0) "Offline AI: kleurherkenning (leert automatisch)" else "Offline AI: $learnedCount kaartvoorbeelden geleerd",
                                    style = MaterialTheme.typography.labelSmall,
                                    color = Color.Gray
                                )
                                if (learnedCount > 0) {
                                    TextButton(onClick = { showResetAIDialog = true }, contentPadding = PaddingValues(horizontal = 6.dp)) {
                                        Text("Reset", color = MaterialTheme.colorScheme.error, fontSize = 11.sp)
                                    }
                                }
                            }
                        }
                    }
                }

                // 2. Stempel-palet
                item {
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.fillMaxWidth().padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("1. Kies kaart • 2. Tik op vakje", style = MaterialTheme.typography.labelMedium, color = Color.Gray)
                                AssistChip(
                                    onClick = { isLandscapeGrid = !isLandscapeGrid },
                                    label = { Text(if (isLandscapeGrid) "4×3 hok" else "3×4 hok", fontSize = 11.sp) },
                                    leadingIcon = { Icon(Icons.Default.RotateRight, null, modifier = Modifier.size(14.dp)) }
                                )
                            }

                            KippenCardCell.palette.chunked(5).forEach { rowItems ->
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    rowItems.forEach { item ->
                                        val isSel = selectedStamp == item
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .clip(RoundedCornerShape(10.dp))
                                                .background(if (isSel) item.tint else MaterialTheme.colorScheme.surface)
                                                .clickable { selectedStamp = item }
                                                .padding(vertical = 7.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                                Text(
                                                    text = if (item == KippenCardCell.EMPTY) "⌫" else item.emoji,
                                                    fontSize = if (item == KippenCardCell.EI3) 11.sp else 16.sp,
                                                    maxLines = 1
                                                )
                                                Text(
                                                    text = item.shortLabel,
                                                    fontSize = 10.sp,
                                                    fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium,
                                                    color = if (isSel) Color.White else MaterialTheme.colorScheme.onSurface,
                                                    maxLines = 1
                                                )
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 3. Het 4×3 / 3×4 Kippenhok-raster
                item {
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.fillMaxWidth().padding(12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("Kippenhok ($filledCount/12)", fontWeight = FontWeight.Bold)
                                Text("Totaal: ${evaluation.breakdown.total} pt", fontWeight = FontWeight.ExtraBold, fontSize = 18.sp, color = AccentOrange)
                            }

                            for (r in 0 until rows) {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                    for (c in 0 until cols) {
                                        val idx = r * cols + c
                                        val card = cells[idx]
                                        val badge = evaluation.badges[idx]
                                        Box(
                                            modifier = Modifier
                                                .weight(1f)
                                                .height(66.dp)
                                                .clip(RoundedCornerShape(10.dp))
                                                .background(
                                                    if (card == KippenCardCell.EMPTY) MaterialTheme.colorScheme.surface
                                                    else card.tint.copy(alpha = 0.16f)
                                                )
                                                .border(
                                                    BorderStroke(
                                                        1.5.dp,
                                                        if (card == KippenCardCell.EMPTY) Color.Gray.copy(alpha = 0.25f) else card.tint.copy(alpha = 0.7f)
                                                    ),
                                                    RoundedCornerShape(10.dp)
                                                )
                                                .clickable {
                                                    cells[idx] = if (cells[idx] == selectedStamp) KippenCardCell.EMPTY else selectedStamp
                                                }
                                        ) {
                                            Column(
                                                modifier = Modifier.fillMaxSize(),
                                                horizontalAlignment = Alignment.CenterHorizontally,
                                                verticalArrangement = Arrangement.Center
                                            ) {
                                                Text(
                                                    text = if (card == KippenCardCell.EMPTY) "+" else card.emoji,
                                                    fontSize = if (card == KippenCardCell.EI3) 14.sp else 22.sp,
                                                    color = if (card == KippenCardCell.EMPTY) Color.Gray.copy(alpha = 0.45f) else Color.Unspecified,
                                                    textAlign = TextAlign.Center
                                                )
                                                Text(
                                                    text = if (card == KippenCardCell.EMPTY) "Leeg" else card.shortLabel,
                                                    fontSize = 10.sp,
                                                    fontWeight = FontWeight.SemiBold,
                                                    color = if (card == KippenCardCell.EMPTY) Color.Gray else MaterialTheme.colorScheme.onSurface
                                                )
                                            }

                                            if (badge != null) {
                                                Box(
                                                    modifier = Modifier
                                                        .align(Alignment.TopEnd)
                                                        .padding(3.dp)
                                                        .clip(RoundedCornerShape(6.dp))
                                                        .background(badge.second)
                                                        .padding(horizontal = 4.dp, vertical = 1.dp)
                                                ) {
                                                    Text(badge.first, fontSize = 9.sp, fontWeight = FontWeight.Black, color = Color.White)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 4. Uitsplitsing
                item {
                    val b = evaluation.breakdown
                    val netSick = (b.ziekeKipMetArts * 6) - (b.ziekeKipZonderArts * 2)
                    Card(
                        shape = RoundedCornerShape(14.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                    ) {
                        Column(modifier = Modifier.fillMaxWidth().padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                            Text("Automatische berekening", style = MaterialTheme.typography.labelMedium, color = Color.Gray)
                            BreakdownLine("🐔 Hennen (${if (b.henGroups.isEmpty()) "geen" else b.henGroups.joinToString("+")})", "+${b.henTotal} pt", AccentOrange)
                            BreakdownLine("🐥 Kuiken-paren (${b.kuikenParen}×5)", "+${b.kuikenParen * 5} pt", Color(0xFFD4A017))
                            BreakdownLine("🐓 Hanen uniek (${b.hanenGeldig}×4)", "+${b.hanenGeldig * 4} pt", AccentOrange)
                            BreakdownLine("🥚 Eieren (${b.eieren}) + 🪺 Kloek (${b.kloekEieren})", "+${b.eieren + b.kloekEieren} pt", PrimaryBlue)
                            BreakdownLine(
                                "🤒 Ziek (${b.ziekeKipZonderArts}×-2) • 👩‍⚕️ Arts (${b.ziekeKipMetArts}×6)",
                                "${if (netSick >= 0) "+" else ""}$netSick pt",
                                if (netSick < 0) Color.Red else SuccessGreen
                            )
                        }
                    }
                }
            }
        }
    }

    if (showResetAIDialog) {
        AlertDialog(
            onDismissRequest = { showResetAIDialog = false },
            title = { Text("Offline AI-geheugen wissen?", fontWeight = FontWeight.Bold) },
            text = { Text("Alle lokaal geleerde kaartvoorbeelden worden gewist. De basis kleurherkenning blijft werken.") },
            confirmButton = {
                TextButton(onClick = {
                    offlineAI.resetLearnedData()
                    learnedCount = 0
                    aiStatusMessage = "AI-geheugen gewist."
                    showResetAIDialog = false
                }) { Text("Wissen", color = MaterialTheme.colorScheme.error) }
            },
            dismissButton = {
                TextButton(onClick = { showResetAIDialog = false }) { Text("Annuleer") }
            }
        )
    }
}

@Composable
private fun CornerDragHandle(
    pxX: Float,
    pxY: Float,
    onDrag: (Float, Float) -> Unit
) {
    val handleHalfPx = 28
    Box(
        modifier = Modifier
            .offset { IntOffset(pxX.roundToInt() - handleHalfPx, pxY.roundToInt() - handleHalfPx) }
            .size(22.dp)
            .clip(CircleShape)
            .background(Color(0xFFFFD54F))
            .border(BorderStroke(2.dp, Color.Black.copy(alpha = 0.7f)), CircleShape)
            .pointerInput(Unit) {
                detectDragGestures { change, dragAmount ->
                    change.consume()
                    onDrag(dragAmount.x, dragAmount.y)
                }
            }
    )
}

@Composable
private fun BreakdownLine(label: String, value: String, color: Color) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(label, style = MaterialTheme.typography.bodySmall)
        Text(value, style = MaterialTheme.typography.bodySmall, fontWeight = FontWeight.Bold, color = color)
    }
}
