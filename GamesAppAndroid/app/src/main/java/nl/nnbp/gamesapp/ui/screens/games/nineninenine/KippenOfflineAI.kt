package nl.nnbp.gamesapp.ui.screens.games.nineninenine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color as AndroidColor
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

// 100% Offline AI kaartherkenner voor Kippen Schikken (multi-zone RGB + HSV feature matching + kleurheuristiek)

@Serializable
private data class StoredKippenSample(
    val cardName: String,
    val vector: List<Float>
)

internal class KippenOfflineAI private constructor(context: Context) {
    private val prefs = context.applicationContext.getSharedPreferences("kippen_offline_ai_v1", Context.MODE_PRIVATE)
    private val json = Json { ignoreUnknownKeys = true }
    private val samples = mutableListOf<StoredKippenSample>()

    init {
        loadSamples()
    }

    val learnedSampleCount: Int
        get() = samples.size

    fun resetLearnedData() {
        samples.clear()
        prefs.edit().remove("samples_json").apply()
    }

    fun sliceGrid(bitmap: Bitmap, rows: Int, cols: Int, insetFraction: Float = 0.04f): List<Bitmap> {
        val totalW = bitmap.width
        val totalH = bitmap.height
        val marginX = (totalW * insetFraction).toInt()
        val marginY = (totalH * insetFraction).toInt()
        val usableW = max(1, totalW - marginX * 2)
        val usableH = max(1, totalH - marginY * 2)
        val cellW = usableW / cols
        val cellH = usableH / rows
        val padX = (cellW * 0.08f).toInt()
        val padY = (cellH * 0.08f).toInt()

        val result = mutableListOf<Bitmap>()
        for (r in 0 until rows) {
            for (c in 0 until cols) {
                val x = (marginX + c * cellW + padX).coerceIn(0, max(0, totalW - 2))
                val y = (marginY + r * cellH + padY).coerceIn(0, max(0, totalH - 2))
                val w = max(2, min(cellW - padX * 2, totalW - x))
                val h = max(2, min(cellH - padY * 2, totalH - y))
                result.add(Bitmap.createBitmap(bitmap, x, y, w, h))
            }
        }
        return result
    }

    fun learnFromGrid(bitmap: Bitmap, cells: List<KippenCardCell>, rows: Int, cols: Int, insetFraction: Float = 0.04f) {
        val crops = sliceGrid(bitmap, rows, cols, insetFraction)
        if (crops.size != cells.size) return

        var added = false
        for (i in cells.indices) {
            val card = cells[i]
            if (card == KippenCardCell.EMPTY) continue
            val vec = extractFeatureVector(crops[i])
            val existingIndices = samples.indices.filter { samples[it].cardName == card.name }
            if (existingIndices.size >= 6) {
                samples.removeAt(existingIndices.first())
            }
            samples.add(StoredKippenSample(cardName = card.name, vector = vec))
            added = true
        }
        if (added) saveSamples()
    }

    fun predictGrid(bitmap: Bitmap, rows: Int, cols: Int, insetFraction: Float = 0.04f): Pair<List<KippenCardCell>, Boolean> {
        val crops = sliceGrid(bitmap, rows, cols, insetFraction)
        if (crops.size != rows * cols) {
            return List(rows * cols) { KippenCardCell.EMPTY } to false
        }
        val hasLearned = samples.size >= 3
        val predicted = crops.map { crop ->
            if (hasLearned) {
                val vec = extractFeatureVector(crop)
                bestMatchFromLearned(vec) ?: classifyByColorHeuristics(crop)
            } else {
                classifyByColorHeuristics(crop)
            }
        }
        return predicted to hasLearned
    }

    private fun bestMatchFromLearned(query: List<Float>): KippenCardCell? {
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
        return bestCard
    }

    private fun extractFeatureVector(crop: Bitmap): List<Float> {
        // 1. 6x6 RGB spatial layout (108 waarden)
        val small = Bitmap.createScaledBitmap(crop, 6, 6, true)
        val features = ArrayList<Float>(128)
        for (y in 0 until 6) {
            for (x in 0 until 6) {
                val p = small.getPixel(x, y)
                features.add(AndroidColor.red(p) / 255f)
                features.add(AndroidColor.green(p) / 255f)
                features.add(AndroidColor.blue(p) / 255f)
            }
        }

        // 2. 12-bin Hue histogram + 8-bin Saturation/Value profiel op 16x16 (20 waarden)
        val med = Bitmap.createScaledBitmap(crop, 16, 16, true)
        val hueBins = FloatArray(12)
        val satBins = FloatArray(4)
        val valBins = FloatArray(4)
        val hsv = FloatArray(3)
        val totalPixels = 256f
        for (y in 0 until 16) {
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

    // Ingebouwde HSV kleur- & regioheuristiek voor eerste gebruik vóór training
    private fun classifyByColorHeuristics(crop: Bitmap): KippenCardCell {
        val w = 24
        val h = 24
        val scaled = Bitmap.createScaledBitmap(crop, w, h, true)
        val hsv = FloatArray(3)

        var yellowPixels = 0
        var cyanLightPixels = 0
        var pinkPurplePixels = 0
        var whitePixels = 0
        var whiteCenterPixels = 0
        var darkBluePixels = 0
        var redAccentPixels = 0
        var warmStrawBottomPixels = 0
        var darkBrownMidPixels = 0

        for (y in 0 until h) {
            for (x in 0 until w) {
                val p = scaled.getPixel(x, y)
                val r = AndroidColor.red(p) / 255f
                val g = AndroidColor.green(p) / 255f
                val b = AndroidColor.blue(p) / 255f
                AndroidColor.colorToHSV(p, hsv)
                val hue = hsv[0]
                val sat = hsv[1]
                val value = hsv[2]

                val inCenter = x in 5..18 && y in 5..18
                val inBottom = y >= 14

                if (value > 0.72f && sat < 0.24f) {
                    whitePixels++
                    if (inCenter) whiteCenterPixels++
                }
                if (hue in 36f..66f && sat > 0.42f && value > 0.52f) yellowPixels++
                if (hue in 155f..220f && sat > 0.14f && value > 0.45f) cyanLightPixels++
                if ((hue >= 285f || hue <= 12f) && sat > 0.25f && value in 0.35f..0.85f) {
                    if (hue >= 285f || (hue <= 12f && r > 0.55f && b > 0.35f)) {
                        pinkPurplePixels++
                    } else if (r > 0.55f && g < 0.32f) {
                        redAccentPixels++
                    }
                }
                if (hue in 205f..255f && sat > 0.28f && value < 0.52f) darkBluePixels++
                if (inBottom && hue in 24f..52f && sat > 0.30f && value > 0.38f) warmStrawBottomPixels++
                if (inCenter && hue in 12f..38f && value < 0.42f) darkBrownMidPixels++
            }
        }

        if (cyanLightPixels >= 42) {
            return if (pinkPurplePixels >= 16) KippenCardCell.ZIEKE_KIP else KippenCardCell.DIERENARTS
        }
        if (yellowPixels >= 34) return KippenCardCell.KUIKEN
        if (darkBluePixels >= 16 || (darkBluePixels >= 8 && redAccentPixels >= 8)) return KippenCardCell.HAAN
        if (warmStrawBottomPixels >= 28) {
            if (whiteCenterPixels >= 48) return KippenCardCell.EI3
            if (whiteCenterPixels >= 26) return KippenCardCell.EI2
            if (whiteCenterPixels >= 10) return KippenCardCell.EI1
            if (darkBrownMidPixels >= 20) return KippenCardCell.KLOEK
        }
        if (whiteCenterPixels >= 18 || whitePixels >= 36) return KippenCardCell.HEN
        return KippenCardCell.KLOEK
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
