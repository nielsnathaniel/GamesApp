package nl.nnbp.gamesapp.ui.screens.games.crockinole

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color as AndroidColor
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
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
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathEffect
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
import nl.nnbp.gamesapp.ui.theme.SuccessGreen
import java.util.UUID
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sqrt

// MARK: - Crokinole Scan Result & Offline Detector

data class CrokinoleScanResult(
    val wit20: Int,
    val wit15: Int,
    val wit10: Int,
    val wit5: Int,
    val zwart20: Int,
    val zwart15: Int,
    val zwart10: Int,
    val zwart5: Int
) {
    val witTotaal: Int get() = wit20 * 20 + wit15 * 15 + wit10 * 10 + wit5 * 5
    val zwartTotaal: Int get() = zwart20 * 20 + zwart15 * 15 + zwart10 * 10 + zwart5 * 5
    val verschil: Int get() = abs(witTotaal - zwartTotaal)
}

enum class CrokinoleDiscColor { WIT, ZWART }

data class CrokinoleDetectedDisc(
    val id: String = UUID.randomUUID().toString(),
    val xNorm: Float,
    val yNorm: Float,
    val color: CrokinoleDiscColor
)

object CrokinoleOfflineDetector {

    /**
     * Officiële NCA Crokinole ringverhoudingen ten opzichte van de buitenste 5-puntenlijn (straal R):
     * - 15 pt: r <= 1/3 * R
     * - 10 pt: 1/3 * R < r <= 2/3 * R
     * -  5 pt: 2/3 * R < r <= 1.0 * R
     * -  0 pt: daarbuiten (goot)
     */
    fun pointsFor(
        xNorm: Float,
        yNorm: Float,
        centerX: Float,
        centerY: Float,
        boardRadiusFraction: Float,
        imgAspect: Float
    ): Int {
        val w = if (imgAspect >= 1f) imgAspect else 1f
        val h = if (imgAspect >= 1f) 1f else (1f / max(0.2f, imgAspect))
        val minSide = min(w, h)
        val rOuter = boardRadiusFraction * minSide
        if (rOuter <= 0.001f) return 0

        val dx = (xNorm - centerX) * w
        val dy = (yNorm - centerY) * h
        val dist = hypot(dx, dy)
        val ratio = dist / rOuter

        return when {
            ratio <= 0.333f -> 15
            ratio <= 0.667f -> 10
            ratio <= 1.000f -> 5
            else -> 0
        }
    }

    fun summarize(
        discs: List<CrokinoleDetectedDisc>,
        wit20: Int,
        zwart20: Int,
        centerX: Float,
        centerY: Float,
        boardRadiusFraction: Float,
        imgAspect: Float
    ): CrokinoleScanResult {
        var w15 = 0; var w10 = 0; var w5 = 0
        var z15 = 0; var z10 = 0; var z5 = 0

        for (disc in discs) {
            val pts = pointsFor(
                disc.xNorm, disc.yNorm,
                centerX, centerY, boardRadiusFraction, imgAspect
            )
            if (disc.color == CrokinoleDiscColor.WIT) {
                when (pts) {
                    15 -> w15++
                    10 -> w10++
                    5 -> w5++
                }
            } else {
                when (pts) {
                    15 -> z15++
                    10 -> z10++
                    5 -> z5++
                }
            }
        }

        return CrokinoleScanResult(
            wit20 = wit20, wit15 = w15, wit10 = w10, wit5 = w5,
            zwart20 = zwart20, zwart15 = z15, zwart10 = z10, zwart5 = z5
        )
    }

    /**
     * 100% offline schijfdetector op basis van mediaan houtkleur-subtractie & BFS blob-detectie.
     */
    fun detectDiscs(
        bitmap: Bitmap,
        centerX: Float,
        centerY: Float,
        boardRadiusFraction: Float
    ): List<CrokinoleDetectedDisc> {
        val maxDim = 320
        val scale = min(1f, maxDim.toFloat() / max(bitmap.width, bitmap.height).toFloat())
        val w = max(40, (bitmap.width * scale).roundToInt())
        val h = max(40, (bitmap.height * scale).roundToInt())
        val small = Bitmap.createScaledBitmap(bitmap, w, h, true)

        val pixels = IntArray(w * h)
        small.getPixels(pixels, 0, w, 0, 0, w, h)

        val cx = centerX * w
        val cy = centerY * h
        val rBoard = boardRadiusFraction * min(w, h)
        if (rBoard < 16f) return emptyList()

        // 1. Bepaal de mediaan houtkleur van het speelveld
        val sampleR = ArrayList<Int>(1024)
        val sampleG = ArrayList<Int>(1024)
        val sampleB = ArrayList<Int>(1024)

        val step = max(1, (rBoard / 28f).toInt())
        val yMin = max(0, (cy - rBoard).toInt())
        val yMax = min(h - 1, (cy + rBoard).toInt())
        val xMin = max(0, (cx - rBoard).toInt())
        val xMax = min(w - 1, (cx + rBoard).toInt())

        var y = yMin
        while (y <= yMax) {
            var x = xMin
            while (x <= xMax) {
                val dist = hypot(x - cx, y - cy)
                if (dist >= rBoard * 0.09f && dist <= rBoard * 0.96f) {
                    val p = pixels[y * w + x]
                    sampleR.add(AndroidColor.red(p))
                    sampleG.add(AndroidColor.green(p))
                    sampleB.add(AndroidColor.blue(p))
                }
                x += step
            }
            y += step
        }

        if (sampleR.isEmpty()) return emptyList()
        sampleR.sort(); sampleG.sort(); sampleB.sort()
        val woodR = sampleR[sampleR.size / 2].toFloat()
        val woodG = sampleG[sampleG.size / 2].toFloat()
        val woodB = sampleB[sampleB.size / 2].toFloat()
        val woodLuma = 0.299f * woodR + 0.587f * woodG + 0.114f * woodB

        // 2. Voorgrondmasker voor schijven (duidelijk afwijkend van hout)
        val mask = BooleanArray(w * h)
        val colorThresholdSq = 46f * 46f

        for (py in yMin..yMax) {
            for (px in xMin..xMax) {
                val dist = hypot(px - cx, py - cy)
                if (dist < rBoard * 0.07f || dist > rBoard * 0.99f) continue
                val p = pixels[py * w + px]
                val dr = AndroidColor.red(p) - woodR
                val dg = AndroidColor.green(p) - woodG
                val db = AndroidColor.blue(p) - woodB
                val distSq = dr * dr + dg * dg + db * db
                if (distSq > colorThresholdSq) {
                    mask[py * w + px] = true
                }
            }
        }

        // 3. BFS connected components (schijf-diameter ~ 6%..12% van rBoard)
        val visited = BooleanArray(w * h)
        val expectedRadius = rBoard * 0.048f
        val minArea = max(10, (Math.PI * expectedRadius * expectedRadius * 0.35).toInt())
        val maxArea = max(45, (Math.PI * expectedRadius * expectedRadius * 4.2).toInt())

        val queueX = IntArray(w * h)
        val queueY = IntArray(w * h)
        val candidates = ArrayList<CrokinoleDetectedDisc>()

        for (sy in yMin..yMax) {
            for (sx in xMin..xMax) {
                val startIdx = sy * w + sx
                if (!mask[startIdx] || visited[startIdx]) continue

                var head = 0
                var tail = 0
                queueX[tail] = sx
                queueY[tail] = sy
                tail++
                visited[startIdx] = true

                var count = 0
                var sumX = 0f
                var sumY = 0f
                var minBx = sx; var maxBx = sx
                var minBy = sy; var maxBy = sy
                var sumLuma = 0f

                while (head < tail) {
                    val curX = queueX[head]
                    val curY = queueY[head]
                    head++

                    count++
                    sumX += curX
                    sumY += curY
                    if (curX < minBx) minBx = curX
                    if (curX > maxBx) maxBx = curX
                    if (curY < minBy) minBy = curY
                    if (curY > maxBy) maxBy = curY

                    val p = pixels[curY * w + curX]
                    sumLuma += 0.299f * AndroidColor.red(p) +
                        0.587f * AndroidColor.green(p) +
                        0.114f * AndroidColor.blue(p)

                    val neighbors = arrayOf(
                        intArrayOf(curX + 1, curY),
                        intArrayOf(curX - 1, curY),
                        intArrayOf(curX, curY + 1),
                        intArrayOf(curX, curY - 1)
                    )
                    for (n in neighbors) {
                        val nx = n[0]
                        val ny = n[1]
                        if (nx in xMin..xMax && ny in yMin..yMax) {
                            val nIdx = ny * w + nx
                            if (mask[nIdx] && !visited[nIdx]) {
                                visited[nIdx] = true
                                queueX[tail] = nx
                                queueY[tail] = ny
                                tail++
                            }
                        }
                    }
                }

                if (count < minArea || count > maxArea) continue

                val bw = (maxBx - minBx + 1).toFloat()
                val bh = (maxBy - minBy + 1).toFloat()
                val aspect = max(bw, bh) / max(1f, min(bw, bh))
                if (aspect > 1.9f) continue

                val fillRatio = count.toFloat() / (bw * bh)
                if (fillRatio < 0.35f) continue

                val avgX = sumX / count
                val avgY = sumY / count
                val avgLuma = sumLuma / count

                // Voorkom dubbele pins op dezelfde schijf
                val minSep = rBoard * 0.075f
                val isDuplicate = candidates.any { existing ->
                    hypot(existing.xNorm * w - avgX, existing.yNorm * h - avgY) < minSep
                }
                if (isDuplicate) continue

                // Classificeer licht (Wit) vs donker (Zwart) t.o.v. het hout
                val color = if (avgLuma >= woodLuma - 12f) {
                    CrokinoleDiscColor.WIT
                } else {
                    CrokinoleDiscColor.ZWART
                }

                candidates.add(
                    CrokinoleDetectedDisc(
                        xNorm = (avgX / w).coerceIn(0.02f, 0.98f),
                        yNorm = (avgY / h).coerceIn(0.02f, 0.98f),
                        color = color
                    )
                )
            }
        }

        return candidates.take(24)
    }
}

private fun decodeCrokinoleBitmap(context: Context, uri: Uri): Bitmap? {
    return try {
        val raw = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val source = ImageDecoder.createSource(context.contentResolver, uri)
            ImageDecoder.decodeBitmap(source) { decoder, _, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.isMutableRequired = true
            }
        } else {
            context.contentResolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream)
            }
        } ?: return null

        val maxSide = 1280
        if (raw.width <= maxSide && raw.height <= maxSide) {
            raw
        } else {
            val scale = maxSide.toFloat() / max(raw.width, raw.height).toFloat()
            Bitmap.createScaledBitmap(
                raw,
                max(1, (raw.width * scale).roundToInt()),
                max(1, (raw.height * scale).roundToInt()),
                true
            )
        }
    } catch (_: Exception) {
        null
    }
}

// MARK: - Fullscreen Compose Dialog

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CrokinoleBoardScannerDialog(
    teamWitNaam: String,
    teamZwartNaam: String,
    initialWit20: Int = 0,
    initialZwart20: Int = 0,
    onDismiss: () -> Unit,
    onApplyResult: (CrokinoleScanResult) -> Unit
) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()

    var selectedBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var centerX by remember { mutableFloatStateOf(0.50f) }
    var centerY by remember { mutableFloatStateOf(0.50f) }
    var boardRadiusFraction by remember { mutableFloatStateOf(0.42f) }

    var discs by remember { mutableStateOf<List<CrokinoleDetectedDisc>>(emptyList()) }
    var placementColor by remember { mutableStateOf(CrokinoleDiscColor.WIT) }
    var wit20 by remember { mutableIntStateOf(initialWit20) }
    var zwart20 by remember { mutableIntStateOf(initialZwart20) }

    var isScanning by remember { mutableStateOf(false) }
    var statusText by remember {
        mutableStateOf("Maak een foto recht boven het Crokinole-bord of kies uit je galerij.")
    }

    val imgAspect = remember(selectedBitmap) {
        val bmp = selectedBitmap
        if (bmp != null && bmp.height > 0) {
            (bmp.width.toFloat() / bmp.height.toFloat()).coerceIn(0.45f, 2.2f)
        } else {
            1f
        }
    }

    val liveSummary = remember(discs, wit20, zwart20, centerX, centerY, boardRadiusFraction, imgAspect) {
        CrokinoleOfflineDetector.summarize(
            discs = discs,
            wit20 = wit20,
            zwart20 = zwart20,
            centerX = centerX,
            centerY = centerY,
            boardRadiusFraction = boardRadiusFraction,
            imgAspect = imgAspect
        )
    }

    fun runAutoScan(bitmap: Bitmap) {
        isScanning = true
        statusText = "Schijven detecteren op het bord..."
        scope.launch {
            val found = withContext(Dispatchers.Default) {
                CrokinoleOfflineDetector.detectDiscs(
                    bitmap = bitmap,
                    centerX = centerX,
                    centerY = centerY,
                    boardRadiusFraction = boardRadiusFraction
                )
            }
            discs = found
            isScanning = false
            statusText = if (found.isEmpty()) {
                "Geen schijven automatisch gevonden. Lijn de ringen uit of tik zelf op het bord om schijven te plaatsen."
            } else {
                "${found.size} schijf/schijven herkend! Tik op een pin om kleur te wisselen (Wit → Zwart → Wis) of tik op het bord om toe te voegen."
            }
        }
    }

    val cameraLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.TakePicturePreview()
    ) { bmp ->
        if (bmp != null) {
            selectedBitmap = bmp
            centerX = 0.50f
            centerY = 0.50f
            boardRadiusFraction = 0.42f
            runAutoScan(bmp)
        }
    }

    val galleryLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.GetContent()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                val bmp = withContext(Dispatchers.IO) { decodeCrokinoleBitmap(context, uri) }
                if (bmp != null) {
                    selectedBitmap = bmp
                    centerX = 0.50f
                    centerY = 0.50f
                    boardRadiusFraction = 0.42f
                    runAutoScan(bmp)
                }
            }
        }
    }

    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(usePlatformDefaultWidth = false)
    ) {
        Scaffold(
            topBar = {
                TopAppBar(
                    title = {
                        Column {
                            Text("Crokinole Bord-Scanner", fontWeight = FontWeight.Bold, fontSize = 18.sp)
                            Text("100% offline • 15 / 10 / 5 ringdetectie", fontSize = 11.sp, color = Color.Gray)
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
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // Camera & Galerij knoppen
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Button(
                        onClick = { cameraLauncher.launch(null) },
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(Icons.Default.CameraAlt, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Camera", fontWeight = FontWeight.Bold)
                    }
                    FilledTonalButton(
                        onClick = { galleryLauncher.launch("image/*") },
                        modifier = Modifier.weight(1f),
                        shape = RoundedCornerShape(12.dp)
                    ) {
                        Icon(Icons.Default.PhotoLibrary, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(modifier = Modifier.width(6.dp))
                        Text("Galerij", fontWeight = FontWeight.Bold)
                    }
                }

                // Statusbanner
                Surface(
                    color = PrimaryBlue.copy(alpha = 0.10f),
                    shape = RoundedCornerShape(10.dp),
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Row(
                        modifier = Modifier.padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        if (isScanning) {
                            CircularProgressIndicator(modifier = Modifier.size(16.dp), strokeWidth = 2.dp)
                        } else {
                            Icon(
                                Icons.Default.AutoAwesome,
                                contentDescription = null,
                                tint = PrimaryBlue,
                                modifier = Modifier.size(16.dp)
                            )
                        }
                        Text(
                            text = statusText,
                            style = MaterialTheme.typography.bodySmall
                        )
                    }
                }

                // Bord-foto + interactieve ringen & schijven overlay
                val bmp = selectedBitmap
                if (bmp != null) {
                    var boxSize by remember { mutableStateOf(IntSize.Zero) }

                    Box(
                        modifier = Modifier.fillMaxWidth(),
                        contentAlignment = Alignment.Center
                    ) {
                        Box(
                            modifier = Modifier
                                .heightIn(max = 360.dp)
                                .aspectRatio(imgAspect)
                                .clip(RoundedCornerShape(14.dp))
                                .border(1.5.dp, Color.Gray.copy(alpha = 0.35f), RoundedCornerShape(14.dp))
                                .onSizeChanged { boxSize = it }
                                .pointerInput(discs, placementColor, boxSize) {
                                    detectTapGestures { offset ->
                                        if (boxSize.width <= 0 || boxSize.height <= 0) return@detectTapGestures
                                        val tapX = (offset.x / boxSize.width).coerceIn(0.02f, 0.98f)
                                        val tapY = (offset.y / boxSize.height).coerceIn(0.02f, 0.98f)

                                        // Check of we dicht bij een bestaande schijf tikken
                                        val hitThresholdPx = 28.dp.toPx()
                                        val hitIdx = discs.indexOfFirst { d ->
                                            val dx = d.xNorm * boxSize.width - offset.x
                                            val dy = d.yNorm * boxSize.height - offset.y
                                            hypot(dx, dy) <= hitThresholdPx
                                        }

                                        discs = if (hitIdx >= 0) {
                                            val target = discs[hitIdx]
                                            if (target.color == CrokinoleDiscColor.WIT) {
                                                discs.toMutableList().apply {
                                                    set(hitIdx, target.copy(color = CrokinoleDiscColor.ZWART))
                                                }
                                            } else {
                                                discs.toMutableList().apply { removeAt(hitIdx) }
                                            }
                                        } else {
                                            discs + CrokinoleDetectedDisc(
                                                xNorm = tapX,
                                                yNorm = tapY,
                                                color = placementColor
                                            )
                                        }
                                    }
                                }
                        ) {
                            Image(
                                bitmap = bmp.asImageBitmap(),
                                contentDescription = "Crokinole bord",
                                contentScale = ContentScale.Fit,
                                modifier = Modifier.fillMaxSize()
                            )

                            // Concentrische 5 / 10 / 15 ringen
                            Canvas(modifier = Modifier.fillMaxSize()) {
                                val cxPx = centerX * size.width
                                val cyPx = centerY * size.height
                                val rOuter = boardRadiusFraction * min(size.width, size.height)
                                val rMid = rOuter * 0.667f
                                val rInner = rOuter * 0.333f

                                // 5-punten buitenring (geel)
                                drawCircle(
                                    color = Color(0xFFFFD600),
                                    radius = rOuter,
                                    center = Offset(cxPx, cyPx),
                                    style = Stroke(width = 3.dp.toPx())
                                )
                                // 10-punten middenring (cyaan gestippeld)
                                drawCircle(
                                    color = Color(0xFF00E5FF),
                                    radius = rMid,
                                    center = Offset(cxPx, cyPx),
                                    style = Stroke(
                                        width = 2.5.dp.toPx(),
                                        pathEffect = PathEffect.dashPathEffect(floatArrayOf(14f, 10f), 0f)
                                    )
                                )
                                // 15-punten binnenring (groen)
                                drawCircle(
                                    color = Color(0xFF00E676),
                                    radius = rInner,
                                    center = Offset(cxPx, cyPx),
                                    style = Stroke(width = 2.5.dp.toPx())
                                )
                            }

                            // Schijven pins
                            if (boxSize.width > 0 && boxSize.height > 0) {
                                discs.forEach { disc ->
                                    val pts = CrokinoleOfflineDetector.pointsFor(
                                        disc.xNorm, disc.yNorm,
                                        centerX, centerY, boardRadiusFraction, imgAspect
                                    )
                                    val px = (disc.xNorm * boxSize.width).roundToInt()
                                    val py = (disc.yNorm * boxSize.height).roundToInt()
                                    val isWit = disc.color == CrokinoleDiscColor.WIT

                                    Box(
                                        modifier = Modifier
                                            .offset { IntOffset(px - 14.dp.roundToPx(), py - 14.dp.roundToPx()) }
                                            .size(28.dp)
                                            .clip(CircleShape)
                                            .background(if (isWit) Color.White else Color(0xFF1F1F1F))
                                            .border(
                                                width = 2.5.dp,
                                                color = if (isWit) PrimaryBlue else AccentOrange,
                                                shape = CircleShape
                                            ),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Text(
                                            text = "$pts",
                                            fontSize = 10.sp,
                                            fontWeight = FontWeight.Black,
                                            color = if (isWit) Color.Black else Color.White
                                        )
                                    }
                                }

                                // Versleepbaar rood '+' handvat voor het 20-gat
                                val handleX = (centerX * boxSize.width).roundToInt()
                                val handleY = (centerY * boxSize.height).roundToInt()
                                Box(
                                    modifier = Modifier
                                        .offset { IntOffset(handleX - 18.dp.roundToPx(), handleY - 18.dp.roundToPx()) }
                                        .size(36.dp)
                                        .clip(CircleShape)
                                        .background(Color.Red.copy(alpha = 0.82f))
                                        .border(2.dp, Color.White, CircleShape)
                                        .pointerInput(boxSize) {
                                            detectDragGestures { change, dragAmount ->
                                                change.consume()
                                                if (boxSize.width > 0 && boxSize.height > 0) {
                                                    centerX = (centerX + dragAmount.x / boxSize.width).coerceIn(0.15f, 0.85f)
                                                    centerY = (centerY + dragAmount.y / boxSize.height).coerceIn(0.15f, 0.85f)
                                                }
                                            }
                                        },
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text("+", color = Color.White, fontWeight = FontWeight.Black, fontSize = 18.sp)
                                }
                            }
                        }
                    }

                    // Uitlijn- & Detectie-instellingen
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
                                Text("Bord-grootte (gele 5-lijn)", fontWeight = FontWeight.SemiBold, fontSize = 13.sp)
                                Text("${(boardRadiusFraction * 200).roundToInt()}%", fontSize = 12.sp, color = Color.Gray)
                            }
                            Slider(
                                value = boardRadiusFraction,
                                onValueChange = { boardRadiusFraction = it },
                                valueRange = 0.22f..0.50f
                            )

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(8.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text("Tik voegt toe:", fontSize = 12.sp, fontWeight = FontWeight.Medium)
                                FilterChip(
                                    selected = placementColor == CrokinoleDiscColor.WIT,
                                    onClick = { placementColor = CrokinoleDiscColor.WIT },
                                    label = { Text("Wit") }
                                )
                                FilterChip(
                                    selected = placementColor == CrokinoleDiscColor.ZWART,
                                    onClick = { placementColor = CrokinoleDiscColor.ZWART },
                                    label = { Text("Zwart") }
                                )
                            }

                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                FilledTonalButton(
                                    onClick = { runAutoScan(bmp) },
                                    modifier = Modifier.weight(1f),
                                    shape = RoundedCornerShape(10.dp)
                                ) {
                                    Icon(Icons.Default.Search, contentDescription = null, modifier = Modifier.size(16.dp))
                                    Spacer(modifier = Modifier.width(6.dp))
                                    Text("Auto-scan schijven", fontSize = 12.sp, fontWeight = FontWeight.Bold)
                                }
                                OutlinedButton(
                                    onClick = { discs = emptyList() },
                                    shape = RoundedCornerShape(10.dp)
                                ) {
                                    Text("Wis pins", fontSize = 12.sp)
                                }
                            }
                        }
                    }
                } else {
                    // Lege placeholder
                    Card(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(170.dp),
                        shape = RoundedCornerShape(16.dp),
                        colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = 0.6f))
                    ) {
                        Column(
                            modifier = Modifier
                                .fillMaxSize()
                                .padding(16.dp),
                            verticalArrangement = Arrangement.Center,
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Icon(
                                Icons.Default.CenterFocusWeak,
                                contentDescription = null,
                                tint = PrimaryBlue,
                                modifier = Modifier.size(44.dp)
                            )
                            Spacer(modifier = Modifier.height(8.dp))
                            Text(
                                "Sleep het rode '+' op het 20-gat, pas de gele ring aan op de 5-lijn en de app telt direct alle schijven.",
                                style = MaterialTheme.typography.bodySmall,
                                textAlign = TextAlign.Center,
                                color = Color.Gray
                            )
                        }
                    }
                }

                // 20-punten gat tellers (want 20's worden tijdens de ronde van het bord gehaald)
                Card(
                    shape = RoundedCornerShape(14.dp),
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant)
                ) {
                    Column(
                        modifier = Modifier.padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Text("20-punten schijven (uit het midden-gat)", fontWeight = FontWeight.Bold, fontSize = 13.sp)
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.spacedBy(12.dp)
                        ) {
                            CrokinoleTwentyCounter(
                                label = teamWitNaam,
                                count = wit20,
                                accent = PrimaryBlue,
                                modifier = Modifier.weight(1f),
                                onMinus = { if (wit20 > 0) wit20-- },
                                onPlus = { wit20++ }
                            )
                            CrokinoleTwentyCounter(
                                label = teamZwartNaam,
                                count = zwart20,
                                accent = AccentOrange,
                                modifier = Modifier.weight(1f),
                                onMinus = { if (zwart20 > 0) zwart20-- },
                                onPlus = { zwart20++ }
                            )
                        }
                    }
                }

                // Live score-overzicht + officieel differentieel
                Card(
                    shape = RoundedCornerShape(14.dp),
                    border = BorderStroke(1.5.dp, PrimaryBlue.copy(alpha = 0.35f))
                ) {
                    Column(
                        modifier = Modifier.padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text("$teamWitNaam: ${liveSummary.witTotaal} pt", fontWeight = FontWeight.Bold, color = PrimaryBlue)
                            Text(
                                "20:${liveSummary.wit20}  15:${liveSummary.wit15}  10:${liveSummary.wit10}  5:${liveSummary.wit5}",
                                fontSize = 11.sp,
                                color = Color.Gray
                            )
                        }
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween
                        ) {
                            Text("$teamZwartNaam: ${liveSummary.zwartTotaal} pt", fontWeight = FontWeight.Bold, color = AccentOrange)
                            Text(
                                "20:${liveSummary.zwart20}  15:${liveSummary.zwart15}  10:${liveSummary.zwart10}  5:${liveSummary.zwart5}",
                                fontSize = 11.sp,
                                color = Color.Gray
                            )
                        }
                        HorizontalDivider()
                        val diffLabel = when {
                            liveSummary.witTotaal > liveSummary.zwartTotaal ->
                                "Differentieel: +${liveSummary.verschil} pt voor $teamWitNaam"
                            liveSummary.zwartTotaal > liveSummary.witTotaal ->
                                "Differentieel: +${liveSummary.verschil} pt voor $teamZwartNaam"
                            else -> "Gelijkspel (+0 pt)"
                        }
                        Text(
                            text = diffLabel,
                            fontWeight = FontWeight.Bold,
                            color = SuccessGreen,
                            fontSize = 13.sp
                        )
                    }
                }

                // Toepassen knop
                Button(
                    onClick = {
                        onApplyResult(liveSummary)
                        onDismiss()
                    },
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(52.dp),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Icon(Icons.Default.CheckCircle, contentDescription = null)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Rondescore overnemen", fontWeight = FontWeight.Bold)
                }
            }
        }
    }
}

@Composable
private fun CrokinoleTwentyCounter(
    label: String,
    count: Int,
    accent: Color,
    modifier: Modifier = Modifier,
    onMinus: () -> Unit,
    onPlus: () -> Unit
) {
    Column(
        modifier = modifier
            .clip(RoundedCornerShape(10.dp))
            .background(MaterialTheme.colorScheme.surface)
            .padding(8.dp),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(label, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = accent, maxLines = 1)
        Spacer(modifier = Modifier.height(4.dp))
        Row(
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            FilledTonalButton(
                onClick = onMinus,
                modifier = Modifier.size(30.dp),
                contentPadding = PaddingValues(0.dp),
                shape = CircleShape
            ) {
                Text("-", fontWeight = FontWeight.Bold)
            }
            Text("$count", fontWeight = FontWeight.Black, fontSize = 16.sp)
            FilledTonalButton(
                onClick = onPlus,
                modifier = Modifier.size(30.dp),
                contentPadding = PaddingValues(0.dp),
                shape = CircleShape
            ) {
                Text("+", fontWeight = FontWeight.Bold)
            }
        }
        Text("${count * 20} pt", fontSize = 11.sp, color = Color.Gray)
    }
}
