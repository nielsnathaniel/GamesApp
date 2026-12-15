import Foundation
import UIKit
import Vision
import CoreImage

// MARK: - 100% Offline AI Kaartherkenner voor Kippen Schikken (Apple Vision Neural Engine + Kleurheuristiek)

final class KippenOfflineAI {
    static let shared = KippenOfflineAI()

    private struct StoredSample: Codable {
        let cardRawValue: String
        let archivedFeaturePrint: Data
        let avgR: Double
        let avgG: Double
        let avgB: Double
    }

    private var samples: [StoredSample] = []
    private var cachedObservations: [(card: KippenCardType, obs: VNFeaturePrintObservation, rgb: (Double, Double, Double))] = []

    private var storageURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent("kippen_schikken_offline_ai_v1.json")
    }

    var learnedSampleCount: Int {
        cachedObservations.count
    }

    var learnedCardTypesCount: Int {
        Set(cachedObservations.map { $0.card }).count
    }

    private init() {
        loadSamples()
    }

    func resetLearnedData() {
        samples.removeAll()
        cachedObservations.removeAll()
        try? FileManager.default.removeItem(at: storageURL)
    }

    // MARK: - Foto opsplitsen in 12 kaart-uitsnedes (4×3 of 3×4 met optionele randmarge)

    func sliceGrid(image: UIImage, rows: Int, cols: Int, insetFraction: CGFloat = 0.04) -> [UIImage] {
        let normalized = image.normalizedUpOrientation()
        guard let cg = normalized.cgImage else { return [] }

        let totalW = CGFloat(cg.width)
        let totalH = CGFloat(cg.height)
        let marginX = totalW * insetFraction
        let marginY = totalH * insetFraction
        let usableW = max(1, totalW - marginX * 2)
        let usableH = max(1, totalH - marginY * 2)

        let cellW = usableW / CGFloat(cols)
        let cellH = usableH / CGFloat(rows)

        // Binnen elk vakje iets naar binnen snijden (8%) zodat tafelranden tussen kaarten wegvallen
        let padX = cellW * 0.08
        let padY = cellH * 0.08

        var crops: [UIImage] = []
        for r in 0..<rows {
            for c in 0..<cols {
                let rect = CGRect(
                    x: marginX + CGFloat(c) * cellW + padX,
                    y: marginY + CGFloat(r) * cellH + padY,
                    width: max(8, cellW - padX * 2),
                    height: max(8, cellH - padY * 2)
                ).integral
                if let croppedCG = cg.cropping(to: rect) {
                    crops.append(UIImage(cgImage: croppedCG))
                } else {
                    crops.append(normalized)
                }
            }
        }
        return crops
    }

    // MARK: - Zelflerend opslaan vanuit een gecontroleerde 4×3 foto

    func learnFromGrid(image: UIImage, cells: [KippenCardType], rows: Int, cols: Int, insetFraction: CGFloat = 0.04) {
        let crops = sliceGrid(image: image, rows: rows, cols: cols, insetFraction: insetFraction)
        guard crops.count == cells.count else { return }

        var addedAny = false
        for (idx, card) in cells.enumerated() where card != .empty {
            guard let cg = crops[idx].cgImage,
                  let fp = computeFeaturePrint(for: cg),
                  let data = try? NSKeyedArchiver.archivedData(withRootObject: fp, requiringSecureCoding: true)
            else { continue }

            let rgb = averageRGB(cgImage: cg)
            let newSample = StoredSample(
                cardRawValue: card.rawValue,
                archivedFeaturePrint: data,
                avgR: rgb.0,
                avgG: rgb.1,
                avgB: rgb.2
            )

            // Maximaal 6 recente voorbeelden per kaartsoort bewaren zodat het supersnel en fris blijft
            let existingIndices = samples.indices.filter { samples[$0].cardRawValue == card.rawValue }
            if existingIndices.count >= 6, let oldest = existingIndices.first {
                samples.remove(at: oldest)
            }
            samples.append(newSample)
            addedAny = true
        }

        if addedAny {
            saveSamples()
            rebuildCache()
        }
    }

    // MARK: - 12 kaarten herkennen (Apple Vision Neural Engine + kleurheuristiek fallback)

    func predictGrid(image: UIImage, rows: Int, cols: Int, insetFraction: CGFloat = 0.04) -> (cells: [KippenCardType], usedNeuralMemory: Bool) {
        let crops = sliceGrid(image: image, rows: rows, cols: cols, insetFraction: insetFraction)
        guard crops.count == rows * cols else {
            return (Array(repeating: .empty, count: rows * cols), false)
        }

        let hasLearnedModel = cachedObservations.count >= 3
        var results: [KippenCardType] = []

        for crop in crops {
            guard let cg = crop.cgImage else {
                results.append(.hen)
                continue
            }

            if hasLearnedModel, let fp = computeFeaturePrint(for: cg) {
                let rgb = averageRGB(cgImage: cg)
                if let best = bestMatchFromLearned(featurePrint: fp, rgb: rgb) {
                    results.append(best)
                    continue
                }
            }

            // Fallback (voordat kaarten zijn geleerd): kleur- & regioheuristiek op de officiële 999 Games kaarten
            results.append(classifyByColorHeuristics(cgImage: cg))
        }

        return (results, hasLearnedModel)
    }

    // MARK: - Apple Vision Neural Engine Feature Print

    private func computeFeaturePrint(for cgImage: CGImage) -> VNFeaturePrintObservation? {
        let request = VNGenerateImageFeaturePrintRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
            return request.results?.first as? VNFeaturePrintObservation
        } catch {
            return nil
        }
    }

    private func bestMatchFromLearned(
        featurePrint: VNFeaturePrintObservation,
        rgb: (Double, Double, Double)
    ) -> KippenCardType? {
        var bestCard: KippenCardType?
        var bestScore: Double = .greatestFiniteMagnitude

        // Groepeer gemiddelde + beste afstand per kaartsoort
        var scoresByCard: [KippenCardType: [Double]] = [:]
        for item in cachedObservations {
            var dist: Float = 999
            do {
                try featurePrint.computeDistance(&dist, to: item.obs)
            } catch {
                continue
            }
            let colorDiff = sqrt(
                pow(rgb.0 - item.rgb.0, 2) +
                pow(rgb.1 - item.rgb.1, 2) +
                pow(rgb.2 - item.rgb.2, 2)
            )
            // Vision Neural Engine afstand is leidend, kleurverschil helpt bij eieren vs kuikens
            let combined = Double(dist) + colorDiff * 0.25
            scoresByCard[item.card, default: []].append(combined)
        }

        for (card, distances) in scoresByCard {
            let sorted = distances.sorted()
            // Neem gemiddelde van de 2 dichtstbijzijnde matches (stabieler tegen schittering)
            let topK = sorted.prefix(2)
            let avg = topK.reduce(0, +) / Double(topK.count)
            if avg < bestScore {
                bestScore = avg
                bestCard = card
            }
        }
        return bestCard
    }

    // MARK: - Ingebouwde Kleur- & Regioheuristiek (voor eerste gebruik vóór kalibratie)

    private func classifyByColorHeuristics(cgImage: CGImage) -> KippenCardType {
        // Resample naar 24×24 RGBA voor razendsnelle analyse
        let w = 24
        let h = 24
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return .hen }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        var yellowPixels = 0
        var cyanLightPixels = 0
        var pinkPurplePixels = 0
        var whitePixels = 0
        var whiteCenterPixels = 0
        var darkBluePixels = 0
        var redAccentPixels = 0
        var warmStrawBottomPixels = 0
        var darkBrownMidPixels = 0

        for y in 0..<h {
            for x in 0..<w {
                let off = (y * w + x) * 4
                let r = Double(pixels[off]) / 255.0
                let g = Double(pixels[off + 1]) / 255.0
                let b = Double(pixels[off + 2]) / 255.0

                let maxC = max(r, g, b)
                let minC = min(r, g, b)
                let delta = maxC - minC
                let sat = maxC > 0 ? delta / maxC : 0
                let val = maxC

                var hue: Double = 0
                if delta > 0.001 {
                    if maxC == r {
                        hue = 60.0 * (((g - b) / delta).truncatingRemainder(dividingBy: 6.0))
                    } else if maxC == g {
                        hue = 60.0 * (((b - r) / delta) + 2.0)
                    } else {
                        hue = 60.0 * (((r - g) / delta) + 4.0)
                    }
                    if hue < 0 { hue += 360.0 }
                }

                let inCenter = x >= 5 && x <= 18 && y >= 5 && y <= 18
                let inBottom = y >= 14

                if val > 0.72 && sat < 0.24 {
                    whitePixels += 1
                    if inCenter { whiteCenterPixels += 1 }
                }
                if hue >= 36 && hue <= 66 && sat > 0.42 && val > 0.52 {
                    yellowPixels += 1
                }
                if hue >= 155 && hue <= 220 && sat > 0.14 && val > 0.45 {
                    cyanLightPixels += 1
                }
                if (hue >= 285 || hue <= 12) && sat > 0.25 && val > 0.35 && val < 0.85 {
                    if hue >= 285 || (hue <= 12 && r > 0.55 && b > 0.35) {
                        pinkPurplePixels += 1
                    } else if r > 0.55 && g < 0.32 {
                        redAccentPixels += 1
                    }
                }
                if hue >= 205 && hue <= 255 && sat > 0.28 && val < 0.52 {
                    darkBluePixels += 1
                }
                if inBottom && hue >= 24 && hue <= 52 && sat > 0.30 && val > 0.38 {
                    warmStrawBottomPixels += 1
                }
                if inCenter && hue >= 12 && hue <= 38 && val < 0.42 {
                    darkBrownMidPixels += 1
                }
            }
        }

        // 1. Lichtblauwe/mint achtergrond = Zieke kip (met roze/paars) of Dierenarts (meer wit/blauw)
        if cyanLightPixels >= 42 {
            if pinkPurplePixels >= 16 {
                return .ziekeKip
            }
            return .dierenarts
        }

        // 2. Veel felgeel = Kuiken
        if yellowPixels >= 34 {
            return .kuiken
        }

        // 3. Donkerblauw + rood accent = Haan
        if darkBluePixels >= 16 || (darkBluePixels >= 8 && redAccentPixels >= 8) {
            return .haan
        }

        // 4. Stro-nest onderin + wit = Eieren (1, 2 of 3 afhankelijk van wit-oppervlak) of donkere Kloek
        if warmStrawBottomPixels >= 28 {
            if whiteCenterPixels >= 48 { return .ei3 }
            if whiteCenterPixels >= 26 { return .ei2 }
            if whiteCenterPixels >= 10 { return .ei1 }
            if darkBrownMidPixels >= 20 { return .kloek }
        }

        // 5. Veel wit in het midden op hout = Hen
        if whiteCenterPixels >= 18 || whitePixels >= 36 {
            return .hen
        }

        return .kloek
    }

    private func averageRGB(cgImage: CGImage) -> (Double, Double, Double) {
        let w = 8
        let h = 8
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return (0.5, 0.5, 0.5) }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        var rSum = 0.0, gSum = 0.0, bSum = 0.0
        let n = Double(w * h)
        for i in stride(from: 0, to: pixels.count, by: 4) {
            rSum += Double(pixels[i]) / 255.0
            gSum += Double(pixels[i + 1]) / 255.0
            bSum += Double(pixels[i + 2]) / 255.0
        }
        return (rSum / n, gSum / n, bSum / n)
    }

    // MARK: - Persistence

    private func loadSamples() {
        guard let data = try? Data(contentsOf: storageURL),
              let decoded = try? JSONDecoder().decode([StoredSample].self, from: data)
        else { return }
        samples = decoded
        rebuildCache()
    }

    private func saveSamples() {
        if let data = try? JSONEncoder().encode(samples) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    private func rebuildCache() {
        cachedObservations = samples.compactMap { s in
            guard let card = KippenCardType(rawValue: s.cardRawValue),
                  let obs = try? NSKeyedUnarchiver.unarchivedObject(ofClass: VNFeaturePrintObservation.self, from: s.archivedFeaturePrint)
            else { return nil }
            return (card, obs, (s.avgR, s.avgG, s.avgB))
        }
    }
}

private extension UIImage {
    func normalizedUpOrientation() -> UIImage {
        if imageOrientation == .up { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let normalized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return normalized ?? self
    }
}
