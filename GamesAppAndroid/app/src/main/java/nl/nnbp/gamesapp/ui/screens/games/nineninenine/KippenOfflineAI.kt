package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color as AndroidColor
import android.graphics.RectF
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

// 100% Offline AI kaartherkenner voor Kippen Schikken op Android
// Met automatische kaart-kader detectie + onafhankelijk 4-hoeken uitsnijden + zelflerende feature-matching + gekalibreerde HSV herkenning

@Serializable
private data class StoredKippenSample(
    val cardName: String,
    val vector: List<Float>
)

internal class KippenOfflineAI private constructor(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("kippen_offline_ai_v2", Context.MODE_PRIVATE)
    private val json = Json { ignoreUnknownKeys = true }
    private val samples = mutableListOf<StoredKippenSample>()

    init {
        loadSamples()
    }

    val learnedSampleCount: Int
        get() = samples.size

    val learnedCardTypesCount: Int
        get() = samples.map { it.cardName }.distinct().size

    fun sampleCount(card: KippenCardCell): Int =
        samples.count { it.cardName == card.name }

    fun resetCard(card: KippenCardCell) {
        samples.removeAll { it.cardName == card.name }
        saveSamples()
    }

    fun learnSingleCard(bitmap: Bitmap, card: KippenCardCell): Boolean {
        if (card == KippenCardCell.EMPTY) return false
        val b = detectAutoBounds(bitmap)
        val x = (bitmap.width * b.left).toInt().coerceIn(0, max(0, bitmap.width - 4))
        val y = (bitmap.height * b.top).toInt().coerceIn(0, max(0, bitmap.height - 4))
        val w = max(4, (bitmap.width * b.width()).toInt().coerceAtMost(bitmap.width - x))
        val h = max(4, (bitmap.height * b.height()).toInt().coerceAtMost(bitmap.height - y))
        val cropped = Bitmap.createBitmap(bitmap, x, y, w, h)
        val vec = extractFeatureVector(cropped)
        val existingIndices = samples.indices.filter { samples[it].cardName == card.name }
        if (existingIndices.size >= 10) {
            samples.removeAt(existingIndices.first())
        }
        samples.add(StoredKippenSample(cardName = card.name, vector = vec))
        saveSamples()
        return true
    }

    fun resetLearnedData() {
        samples.clear()
        prefs.edit().remove("samples_json").apply()
    }

    // Detecteert automatisch het buitenkader [0..1] rond de kaarten tegen de tafel-achtergrond
    fun detectAutoBounds(bitmap: Bitmap): RectF {
        val w = 48
        val h = 64
        val small = Bitmap.createScaledBitmap(bitmap, w, h, true)

        // Schat achtergrondkleur van de tafel uit de 4 randstroken
        var bgR = 0f
        var bgG = 0f
        var bgB = 0f
        var bgCount = 0
        for (x in 0 until w) {
            for (y in listOf(0, 1, h - 2, h - 1)) {
                val p = small.getPixel(x, y)
                bgR += AndroidColor.red(p)
                bgG += AndroidColor.green(p)
                bgB += AndroidColor.blue(p)
                bgCount++
            }
        }
        bgR /= max(1, bgCount)
        bgG /= max(1, bgCount)
        bgB /= max(1, bgCount)

        val rowCounts = IntArray(h)
        val colCounts = IntArray(w)
        for (y in 2 until h - 2) {
            for (x in 2 until w - 2) {
                val p = small.getPixel(x, y)
                val dr = abs(AndroidColor.red(p) - bgR)
                val dg = abs(AndroidColor.green(p) - bgG)
                val db = abs(AndroidColor.blue(p) - bgB)
                // Kaart-pixel wijkt duidelijk af van de achtergrondkleur van de tafel
                if (dr + dg + db > 105f) {
                    rowCounts[y]++
                    colCounts[x]++
                }
            }
        }

        val minRowHits = (w * 0.18f).toInt()
        val minColHits = (h * 0.18f).toInt()
        val topIdx = (2 until h - 2).firstOrNull { rowCounts[it] >= minRowHits } ?: 6
        val botIdx = (h - 3 downTo 2).firstOrNull { rowCounts[it] >= minRowHits } ?: (h - 7)
        val leftIdx = (2 until w - 2).firstOrNull { colCounts[it] >= minColHits } ?: 3
        val rightIdx = (w - 3 downTo 2).firstOrNull { colCounts[it] >= minColHits } ?: (w - 4)

        val left = (leftIdx.toFloat() / w).coerceIn(0.02f, 0.35f)
        val right = ((rightIdx + 1).toFloat() / w).coerceIn(left + 0.30f, 0.98f)
        val top = (topIdx.toFloat() / h).coerceIn(0.02f, 0.40f)
        val bottom = ((botIdx + 1).toFloat() / h).coerceIn(top + 0.30f, 0.98f)
        return RectF(left, top, right, bottom)
    }

    fun sliceGrid(bitmap: Bitmap, rows: Int, cols: Int, bounds: RectF): List<Bitmap> {
        val totalW = bitmap.width
        val totalH = bitmap.height
        val startX = (totalW * bounds.left).toInt().coerceIn(0, max(0, totalW - 4))
        val startY = (totalH * bounds.top).toInt().coerceIn(0, max(0, totalH - 4))
        val usableW = max(4, (totalW * bounds.width()).toInt().coerceAtMost(totalW - startX))
        val usableH = max(4, (totalH * bounds.height()).toInt().coerceAtMost(totalH - startY))
        val cellW = usableW / cols
        val cellH = usableH / rows
        val padX = (cellW * 0.08f).toInt()
        val padY = (cellH * 0.06f).toInt()

        val result = mutableListOf<Bitmap>()
        for (r in 0 until rows) {
            for (c in 0 until cols) {
                val x = (startX + c * cellW + padX).coerceIn(0, max(0, totalW - 2))
                val y = (startY + r * cellH + padY).coerceIn(0, max(0, totalH - 2))
                val w = max(2, min(cellW - padX * 2, totalW - x))
                val h = max(2, min(cellH - padY * 2, totalH - y))
                result.add(Bitmap.createBitmap(bitmap, x, y, w, h))
            }
        }
        return result
    }

    fun learnFromGrid(bitmap: Bitmap, cells: List<KippenCardCell>, rows: Int, cols: Int, bounds: RectF) {
        val crops = sliceGrid(bitmap, rows, cols, bounds)
        if (crops.size != cells.size) return

        var added = false
        for (i in cells.indices) {
            val card = cells[i]
            if (card == KippenCardCell.EMPTY) continue
            val vec = extractFeatureVector(crops[i])
            val existingIndices = samples.indices.filter { samples[it].cardName == card.name }
            if (existingIndices.size >= 10) {
                samples.removeAt(existingIndices.first())
            }
            samples.add(StoredKippenSample(cardName = card.name, vector = vec))
            added = true
        }
        if (added) saveSamples()
    }

    fun predictGrid(bitmap: Bitmap, rows: Int, cols: Int, bounds: RectF): Pair<List<KippenCardCell>, Boolean> {
        val crops = sliceGrid(bitmap, rows, cols, bounds)
        if (crops.size != rows * cols) {
            return List(rows * cols) { KippenCardCell.EMPTY } to false
        }
        val hasLearned = samples.size >= 3
        val hasFullCatalog = learnedCardTypesCount >= 5
        val maxDist = if (hasFullCatalog) 3.4f else 2.2f
        val predicted = crops.map { crop ->
            if (hasLearned) {
                val vec = extractFeatureVector(crop)
                val match = bestMatchWithDistance(vec)
                if (match != null && match.second < maxDist) match.first else classifyByColorHeuristics(crop)
            } else {
                classifyByColorHeuristics(crop)
            }
        }
        return predicted to hasLearned
    }

    private fun bestMatchWithDistance(query: List<Float>): Pair<KippenCardCell, Float>? {
        val byCard = mutableMapOf<KippenCardCell, MutableList<Float>>()
        for (s in samples) {
            val card = runCatching { KippenCardCell.valueOf(s.cardName) }.getOrNull() ?: continue
            val dist = l2Distance(query, s.vector)
            byCard.getOrPut(card) { mutableListOf() }.add(dist)
        }
        var bestCard: KippenCardCell? = null
        var bestDist = Float.MAX_VALUE
        for ((card, dists) in byCard) {
            val topK = dists.sorted().take(2)
            val avg = topK.sum() / topK.size
            if (avg < bestDist) {
                bestDist = avg
                bestCard = card
            }
        }
        return bestCard?.let { it to bestDist }
    }

    private fun extractFeatureVector(crop: Bitmap): List<Float> {
        val small = Bitmap.createScaledBitmap(crop, 6, 8, true)
        val features = ArrayList<Float>(164)
        for (y in 0 until 8) {
            for (x in 0 until 6) {
                val p = small.getPixel(x, y)
                features.add(AndroidColor.red(p) / 255f)
                features.add(AndroidColor.green(p) / 255f)
                features.add(AndroidColor.blue(p) / 255f)
            }
        }

        val med = Bitmap.createScaledBitmap(crop, 16, 20, true)
        val hueBins = FloatArray(12)
        val satBins = FloatArray(4)
        val valBins = FloatArray(4)
        val hsv = FloatArray(3)
        val totalPixels = 320f
        for (y in 0 until 20) {
            for (x in 0 until 16) {
                AndroidColor.colorToHSV(med.getPixel(x, y), hsv)
                val hBin = ((hsv[0] / 30f).toInt()).coerceIn(0, 11)
                val sBin = ((hsv[1] * 4f).toInt()).coerceIn(0, 3)
                val vBin = ((hsv[2] * 4f).toInt()).coerceIn(0, 3)
                hueBins[hBin] += 1f / totalPixels
                satBins[sBin] += 1f / totalPixels
                valBins[vBin] += 1f / totalPixels
            }
        }
        hueBins.forEach { features.add(it * 2.5f) }
        satBins.forEach { features.add(it * 1.5f) }
        valBins.forEach { features.add(it * 1.5f) }
        return features
    }

    private fun l2Distance(a: List<Float>, b: List<Float>): Float {
        val len = min(a.size, b.size)
        var sum = 0f
        for (i in 0 until len) {
            val d = a[i] - b[i]
            sum += d * d
        }
        return sqrt(sum)
    }

    // Op echte 999 Games Kippen Schikken kaarten gekalibreerde HSV-classificator
    private fun classifyByColorHeuristics(crop: Bitmap): KippenCardCell {
        val w = 24
        val h = 32
        val scaled = Bitmap.createScaledBitmap(crop, w, h, true)
        val hsv = FloatArray(3)

        var grass = 0
        var yellow = 0
        var pink = 0
        var cyan = 0
        var darkBlue = 0
        var red = 0
        var orangeNest = 0
        var whiteMid = 0
        var darkBrownMid = 0
        var brightGlare = 0

        for (y in 0 until h) {
            for (x in 0 until w) {
                val p = scaled.getPixel(x, y)
                val r = AndroidColor.red(p) / 255f
                AndroidColor.colorToHSV(p, hsv)
                val hue = hsv[0]
                val sat = hsv[1]
                val value = hsv[2]

                val inMid = x in 4..19 && y in 6..23
                val inLower = y in 15..26

                if (y >= 17 && hue in 65f..140f && sat > 0.35f && value > 0.30f) grass++
                if (inMid && hue in 42f..64f && sat > 0.52f && value > 0.65f) yellow++
                if (hue in 305f..358f && sat > 0.22f && value > 0.45f) pink++
                if (hue in 165f..215f && sat > 0.14f && value > 0.55f) cyan++
                if (inMid && hue in 200f..255f && sat > 0.28f && value < 0.55f) darkBlue++
                if (hue <= 18f && sat > 0.50f && value > 0.40f && r > 0.55f) red++
                if (inLower && hue in 20f..45f && sat > 0.50f && value > 0.48f) orangeNest++
                if (inMid && value > 0.76f && sat < 0.25f) whiteMid++
                if (inMid && hue in 8f..35f && sat > 0.22f && value < 0.42f) darkBrownMid++
                if (value > 0.90f && sat < 0.28f) brightGlare++
            }
        }

        if (grass >= 28) return KippenCardCell.DIERENARTS
        if (pink >= 15 || (cyan >= 30 && red >= 25)) return KippenCardCell.ZIEKE_KIP
        if (yellow >= 28) return KippenCardCell.KUIKEN
        if (darkBlue >= 14) return KippenCardCell.HAAN
        if (red >= 14 && whiteMid < 10 && brightGlare < 25) return KippenCardCell.KLOEK
        if (brightGlare >= 55 || whiteMid >= 65) return KippenCardCell.EI3
        if (whiteMid >= 42) return KippenCardCell.EI2
        if (orangeNest >= 120 && whiteMid >= 12 && red < 12) return KippenCardCell.EI1
        if (whiteMid >= 8 || red >= 5) return KippenCardCell.HEN
        return if (darkBrownMid >= 10) KippenCardCell.KLOEK else KippenCardCell.HEN
    }

    private fun loadSamples() {
        val raw = prefs.getString("samples_json", null) ?: return
        runCatching {
            val decoded = json.decodeFromString<List<StoredKippenSample>>(raw)
            samples.clear()
            samples.addAll(decoded)
        }
    }

    private fun saveSamples() {
        runCatching {
            val raw = json.encodeToString(samples.toList())
            prefs.edit().putString("samples_json", raw).apply()
        }
    }

    companion object {
        @Volatile
        private var INSTANCE: KippenOfflineAI? = null

        fun getInstance(context: Context): KippenOfflineAI {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: KippenOfflineAI(context).also { INSTANCE = it }
            }
        }
    }
}
