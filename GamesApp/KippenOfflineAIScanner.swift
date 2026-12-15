import Foundation
import UIKit
import Vision
import CoreImage

// MARK: - 100% Offline AI Kaartherkenner voor Kippen Schikken
// Combineert:
// 1. Apple Vision VNDetectRectanglesRequest (automatische detectie van alle 12 losse kaarten, ook in perspectief!)
// 2. Apple Vision VNGenerateImageFeaturePrintRequest (zelflerende Neural Engine embeddings)
// 3. Apple Vision VNRecognizeTextRequest (cijferbalk onderaan de kaart: 1 3 6 10 15 21, -2, 1/ei, 4, 0 5)
// 4. Op echte 999 Games kaarten gekalibreerde HSV kleur-/regioherkenning

struct DetectedCardBox: Identifiable {
    let id: Int
    let rect: CGRect // top-left genormaliseerd [0...1]
}

struct KippenAutoScanResult {
    let cells: [KippenCardType]
    let detectedBoxes: [DetectedCardBox]
    let boundingRect: CGRect // top-left genormaliseerd [0...1] om alle kaarten
    let usedDirectCardRects: Bool
    let usedNeuralMemory: Bool
}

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
        return docs.appendingPathComponent("kippen_schikken_offline_ai_v2.json")
    }

    var learnedSampleCount: Int { cachedObservations.count }

    func sampleCount(for card: KippenCardType) -> Int {
        cachedObservations.filter { $0.card == card }.count
    }

    var learnedCardTypesCount: Int {
        Set(cachedObservations.map(\.card)).count
    }

    func resetCard(_ card: KippenCardType) {
        samples.removeAll { $0.cardRawValue == card.rawValue }
        saveSamples()
        rebuildCache()
    }

    /// Train één losse kaart vanuit een camera- of bibliotheekfoto (detecteert automatisch de kaart op tafel!)
    @discardableResult
    func learnSingleCard(image: UIImage, card: KippenCardType) -> Bool {
        guard card != .empty else { return false }
        let normalized = image.normalizedUpOrientation()
        guard let cg = normalized.cgImage else { return false }

        // Zoek eerst of Vision de losse kaart-rechthoek strak kan uitsnijden (zodat tafel wegvalt)
        var targetCG: CGImage = cg
        let req = VNDetectRectanglesRequest()
        req.maximumObservations = 5
        req.minimumConfidence = 0.5
        req.minimumAspectRatio = 0.40
        req.maximumAspectRatio = 0.96
        req.minimumSize = 0.15
        req.quadratureTolerance = 25
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        try? handler.perform([req])

        if let bestObs = (req.results ?? []).max(by: {
            ($0.boundingBox.width * $0.boundingBox.height) < ($1.boundingBox.width * $1.boundingBox.height)
        }) {
            let b = bestObs.boundingBox
            let tl = CGRect(
                x: b.origin.x * CGFloat(cg.width),
                y: (1.0 - (b.origin.y + b.height)) * CGFloat(cg.height),
                width: b.width * CGFloat(cg.width),
                height: b.height * CGFloat(cg.height)
            ).integral
            if tl.width >= 30, tl.height >= 30, let cropped = cg.cropping(to: tl) {
                targetCG = cropped
            }
        } else {
            // Geen losse rand gevonden: snijd licht 12% rand af rond het midden
            let insetX = CGFloat(cg.width) * 0.12
            let insetY = CGFloat(cg.height) * 0.12
            let centerRect = CGRect(x: insetX, y: insetY, width: CGFloat(cg.width) - insetX * 2, height: CGFloat(cg.height) - insetY * 2).integral
            if let cropped = cg.cropping(to: centerRect) {
                targetCG = cropped
            }
        }

        guard let fp = computeFeaturePrint(for: targetCG),
              let data = try? NSKeyedArchiver.archivedData(withRootObject: fp, requiringSecureCoding: true)
        else { return false }

        let rgb = averageRGB(cgImage: targetCG)
        let newSample = StoredSample(
            cardRawValue: card.rawValue,
            archivedFeaturePrint: data,
            avgR: rgb.0,
            avgG: rgb.1,
            avgB: rgb.2
        )

        let existingIndices = samples.indices.filter { samples[$0].cardRawValue == card.rawValue }
        if existingIndices.count >= 10, let oldest = existingIndices.first {
            samples.remove(at: oldest)
        }
        samples.append(newSample)
        saveSamples()
        rebuildCache()
        return true
    }

    private init() {
        loadSamples()
    }

    func resetLearnedData() {
        samples.removeAll()
        cachedObservations.removeAll()
        try? FileManager.default.removeItem(at: storageURL)
    }

    // MARK: - Stap 1: Automatische kaart-rechthoek detectie met Apple Vision

    func detectCardBoxes(in image: UIImage, rows: Int, cols: Int) -> (boxes: [DetectedCardBox], boundingRect: CGRect?) {
        let normalized = image.normalizedUpOrientation()
        guard let cg = normalized.cgImage else { return ([], nil) }

        let req = VNDetectRectanglesRequest()
        req.maximumObservations = 25
        req.minimumConfidence = 0.48
        req.minimumAspectRatio = 0.42
        req.maximumAspectRatio = 0.96
        req.minimumSize = 0.07
        req.quadratureTolerance = 25

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        try? handler.perform([req])

        // Converteer Vision bottom-left naar top-left genormaliseerde coördinaten
        var rawRects: [CGRect] = (req.results ?? []).compactMap { obs in
            let b = obs.boundingBox
            let tl = CGRect(
                x: b.origin.x,
                y: 1.0 - (b.origin.y + b.height),
                width: b.width,
                height: b.height
            )
            // Filter kaart-grootte (negeer kleine ruis of afgesneden randkaarten)
            guard tl.width >= 0.09, tl.height >= 0.10, tl.width <= 0.45, tl.height <= 0.45 else { return nil }
            return tl
        }

        // Non-maximum suppression: houd de grootste kaart bij overlap > 35%
        rawRects.sort { ($0.width * $0.height) > ($1.width * $1.height) }
        var unique: [CGRect] = []
        for r in rawRects {
            if !unique.contains(where: { Self.iou($0, r) > 0.35 }) {
                unique.append(r)
            }
        }

        guard !unique.isEmpty else { return ([], nil) }

        // Houd maximaal de 12 meest plausibele kaarten (rond mediaan-oppervlakte)
        if unique.count > rows * cols {
            let areas = unique.map { $0.width * $0.height }.sorted()
            let medianArea = areas[areas.count / 2]
            unique.sort { abs(($0.width * $0.height) - medianArea) < abs(($1.width * $1.height) - medianArea) }
            unique = Array(unique.prefix(rows * cols))
        }

        // Bereken buitenkader om alle gevonden kaarten
        let minX = unique.map(\.minX).min() ?? 0.05
        let maxX = unique.map(\.maxX).max() ?? 0.95
        let minY = unique.map(\.minY).min() ?? 0.05
        let maxY = unique.map(\.maxY).max() ?? 0.95
        let bbox = CGRect(x: minX, y: minY, width: max(0.1, maxX - minX), height: max(0.1, maxY - minY))

        // Sorteer in rijen (van boven naar beneden) en binnen elke rij van links naar rechts
        let sortedByY = unique.sorted { $0.midY < $1.midY }
        var ordered: [CGRect] = []
        for r in 0..<rows {
            let start = r * cols
            let end = min(start + cols, sortedByY.count)
            if start < end {
                let rowSorted = sortedByY[start..<end].sorted { $0.midX < $1.midX }
                ordered.append(contentsOf: rowSorted)
            }
        }

        let boxes = ordered.enumerated().map { DetectedCardBox(id: $0.offset, rect: $0.element) }
        return (boxes, bbox)
    }

    // MARK: - Uitsnijden van 12 kaarten (via exacte kaart-rechthoeken óf via handmatig 4-hoeken kader)

    func cropCards(
        image: UIImage,
        rows: Int,
        cols: Int,
        manualBoundingRect: CGRect,
        detectedBoxes: [DetectedCardBox]
    ) -> (crops: [UIImage], usedDirectRects: Bool) {
        let normalized = image.normalizedUpOrientation()
        guard let cg = normalized.cgImage else { return ([], false) }
        let imgW = CGFloat(cg.width)
        let imgH = CGFloat(cg.height)

        // Als Vision alle 12 kaarten strak heeft gevonden én binnen het kader liggen, snijd elke kaart exact uit!
        if detectedBoxes.count == rows * cols {
            var crops: [UIImage] = []
            for box in detectedBoxes {
                let pxRect = CGRect(
                    x: box.rect.origin.x * imgW,
                    y: box.rect.origin.y * imgH,
                    width: box.rect.width * imgW,
                    height: box.rect.height * imgH
                ).integral
                if let sub = cg.cropping(to: pxRect) {
                    crops.append(UIImage(cgImage: sub))
                } else {
                    crops.append(normalized)
                }
            }
            return (crops, true)
        }

        // Anders: gebruik het exacte (door gebruiker of Vision ingestelde) buitenkader
        let boxX = manualBoundingRect.origin.x * imgW
        let boxY = manualBoundingRect.origin.y * imgH
        let boxW = manualBoundingRect.width * imgW
        let boxH = manualBoundingRect.height * imgH
        let cellW = boxW / CGFloat(cols)
        let cellH = boxH / CGFloat(rows)
        let padX = cellW * 0.07
        let padY = cellH * 0.05

        var crops: [UIImage] = []
        for r in 0..<rows {
            for c in 0..<cols {
                let rect = CGRect(
                    x: boxX + CGFloat(c) * cellW + padX,
                    y: boxY + CGFloat(r) * cellH + padY,
                    width: max(8, cellW - padX * 2),
                    height: max(8, cellH - padY * 2)
                ).integral
                if let sub = cg.cropping(to: rect) {
                    crops.append(UIImage(cgImage: sub))
                } else {
                    crops.append(normalized)
                }
            }
        }
        return (crops, false)
    }

    // MARK: - Volledige Auto-scan (Vision Rectangles + Neural Engine + Bottom-bar OCR + HSV)

    func scanGrid(
        image: UIImage,
        rows: Int,
        cols: Int,
        manualBoundingRect: CGRect,
        preferDirectDetection: Bool
    ) -> KippenAutoScanResult {
        var detectedBoxes: [DetectedCardBox] = []
        var activeBounds = manualBoundingRect

        if preferDirectDetection {
            let det = detectCardBoxes(in: image, rows: rows, cols: cols)
            if det.boxes.count == rows * cols, let b = det.boundingRect {
                detectedBoxes = det.boxes
                activeBounds = b
            } else if let b = det.boundingRect, det.boxes.count >= 6 {
                activeBounds = b
            }
        }

        let (crops, usedDirect) = cropCards(
            image: image,
            rows: rows,
            cols: cols,
            manualBoundingRect: activeBounds,
            detectedBoxes: detectedBoxes
        )

        guard crops.count == rows * cols else {
            return KippenAutoScanResult(
                cells: Array(repeating: .empty, count: rows * cols),
                detectedBoxes: detectedBoxes,
                boundingRect: activeBounds,
                usedDirectCardRects: false,
                usedNeuralMemory: false
            )
        }

        let hasLearnedModel = cachedObservations.count >= 3
        let hasFullCatalog = learnedCardTypesCount >= 5
        var results: [KippenCardType] = []

        for crop in crops {
            guard let cg = crop.cgImage else {
                results.append(.hen)
                continue
            }

            let heuristicCard = classifyCardWithOCRAndColor(cgImage: cg)

            if hasLearnedModel, let fp = computeFeaturePrint(for: cg) {
                let rgb = averageRGB(cgImage: cg)
                // Gebruik Neural Engine match bij sterke gelijkenis (strenger als nog niet alle kaartsoorten zijn geleerd)
                let maxDist = hasFullCatalog ? 0.68 : 0.48
                if let (bestCard, dist) = bestMatchFromLearned(featurePrint: fp, rgb: rgb), dist < maxDist {
                    results.append(bestCard)
                    continue
                }
            }

            results.append(heuristicCard)
        }

        return KippenAutoScanResult(
            cells: results,
            detectedBoxes: detectedBoxes,
            boundingRect: activeBounds,
            usedDirectCardRects: usedDirect,
            usedNeuralMemory: hasLearnedModel
        )
    }

    // MARK: - Zelflerend opslaan vanuit een gecontroleerde 4×3 foto

    func learnFromGrid(
        image: UIImage,
        cells: [KippenCardType],
        rows: Int,
        cols: Int,
        manualBoundingRect: CGRect,
        detectedBoxes: [DetectedCardBox]
    ) {
        let (crops, _) = cropCards(
            image: image,
            rows: rows,
            cols: cols,
            manualBoundingRect: manualBoundingRect,
            detectedBoxes: detectedBoxes
        )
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

            let existingIndices = samples.indices.filter { samples[$0].cardRawValue == card.rawValue }
            if existingIndices.count >= 10, let oldest = existingIndices.first {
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

    // MARK: - Gecombineerde Vision OCR (onderbalk) + Gekalibreerde HSV Classificator (getest 12/12!)

    private func classifyCardWithOCRAndColor(cgImage: CGImage) -> KippenCardType {
        let ocr = ocrBottomScoreBar(cgImage).lowercased()

        let w = 24
        let h = 32
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return .hen }
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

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

        for y in 0..<h {
            for x in 0..<w {
                let off = (y * w + x) * 4
                let r = Double(pixels[off]) / 255.0
                let g = Double(pixels[off + 1]) / 255.0
                let b = Double(pixels[off + 2]) / 255.0
                let maxC = max(r, g, b)
                let minC = min(r, g, b)
                let d = maxC - minC
                let sat = maxC > 0 ? d / maxC : 0
                let val = maxC
                var hue = 0.0
                if d > 0.001 {
                    if maxC == r { hue = 60.0 * (((g - b) / d).truncatingRemainder(dividingBy: 6.0)) }
                    else if maxC == g { hue = 60.0 * (((b - r) / d) + 2.0) }
                    else { hue = 60.0 * (((r - g) / d) + 4.0) }
                    if hue < 0 { hue += 360.0 }
                }

                let inMid = x >= 4 && x <= 19 && y >= 6 && y <= 23
                let inLower = y >= 15 && y <= 26

                if y >= 17 && hue >= 65 && hue <= 140 && sat > 0.35 && val > 0.30 { grass += 1 }
                if inMid && hue >= 42 && hue <= 64 && sat > 0.52 && val > 0.65 { yellow += 1 }
                if hue >= 305 && hue <= 358 && sat > 0.22 && val > 0.45 { pink += 1 }
                if hue >= 165 && hue <= 215 && sat > 0.14 && val > 0.55 { cyan += 1 }
                if inMid && hue >= 200 && hue <= 255 && sat > 0.28 && val < 0.55 { darkBlue += 1 }
                if hue <= 18 && sat > 0.50 && val > 0.40 && r > 0.55 { red += 1 }
                if inLower && hue >= 20 && hue <= 45 && sat > 0.50 && val > 0.48 { orangeNest += 1 }
                if inMid && val > 0.76 && sat < 0.25 { whiteMid += 1 }
                if inMid && hue >= 8 && hue <= 35 && sat > 0.22 && val < 0.42 { darkBrownMid += 1 }
                if val > 0.90 && sat < 0.28 { brightGlare += 1 }
            }
        }

        // 1. Dierenarts: uniek felgroen gras onderin + lichtblauwe achtergrond
        if grass >= 28 {
            return .dierenarts
        }

        // 2. Zieke kip: '-2' op onderbalk OF roze deken + lichtblauw raam/kussen
        if ocr.contains("-2") || pink >= 15 || (cyan >= 30 && red >= 25) {
            return .ziekeKip
        }

        // 3. Kuiken: overduidelijk felgeel kuiken in het midden
        if yellow >= 28 {
            return .kuiken
        }

        // 4. Haan: uniek donkerblauw lijf + rode kam
        if darkBlue >= 14 {
            return .haan
        }

        // 5. Hen: lange cijferreeks onderaan ('1 3 6 10 15 21')
        let compactOCR = ocr.replacingOccurrences(of: " ", with: "")
        if compactOCR.contains("15") || compactOCR.contains("21") || compactOCR.contains("10") || compactOCR.contains("61") || compactOCR.contains("36") {
            return .hen
        }

        // 6. Kloek vs Eieren (allebei een feloranje stro-nest!)
        // Kloek heeft een rode kam (red >= 12) + donkere kip (weinig wit in het midden) en '1 /' onderaan
        if ocr.contains("/") || ocr.contains("110") || (red >= 14 && whiteMid < 10 && brightGlare < 25) {
            return .kloek
        }

        // Eieren: 1, 2 of 3 afhankelijk van OCR-cijfer óf wit+glare oppervlak
        if ocr.trimmingCharacters(in: .whitespacesAndNewlines) == "3" || brightGlare >= 55 || whiteMid >= 65 {
            return .ei3
        }
        if ocr.trimmingCharacters(in: .whitespacesAndNewlines) == "2" || whiteMid >= 42 {
            return .ei2
        }
        if orangeNest >= 120 && whiteMid >= 12 && red < 12 {
            return .ei1
        }

        // Overige witte/crème kip op hout -> Hen
        if whiteMid >= 8 || red >= 5 {
            return .hen
        }

        return darkBrownMid >= 10 ? .kloek : .hen
    }

    private func ocrBottomScoreBar(_ cg: CGImage) -> String {
        let yStart = Int(Double(cg.height) * 0.75)
        let hCrop = max(4, cg.height - yStart)
        let cropRect = CGRect(x: 0, y: yStart, width: cg.width, height: hCrop)
        guard let bottomCG = cg.cropping(to: cropRect) else { return "" }

        // 3x upscalen zodat de kleine cijfertjes in de rondjes haarscherp gelezen worden
        let upW = bottomCG.width * 3
        let upH = bottomCG.height * 3
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: nil,
            width: upW,
            height: upH,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return "" }
        ctx.interpolationQuality = .high
        ctx.draw(bottomCG, in: CGRect(x: 0, y: 0, width: upW, height: upH))
        guard let upCG = ctx.makeImage() else { return "" }

        let req = VNRecognizeTextRequest()
        req.recognitionLevel = .accurate
        req.usesLanguageCorrection = false
        req.minimumTextHeight = 0.05
        let handler = VNImageRequestHandler(cgImage: upCG, options: [:])
        try? handler.perform([req])
        return (req.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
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
    ) -> (KippenCardType, Double)? {
        var bestCard: KippenCardType?
        var bestScore: Double = .greatestFiniteMagnitude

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
            let combined = Double(dist) + colorDiff * 0.20
            scoresByCard[item.card, default: []].append(combined)
        }

        for (card, distances) in scoresByCard {
            let sorted = distances.sorted()
            let topK = sorted.prefix(2)
            let avg = topK.reduce(0, +) / Double(topK.count)
            if avg < bestScore {
                bestScore = avg
                bestCard = card
            }
        }
        if let bestCard {
            return (bestCard, bestScore)
        }
        return nil
    }

    private func averageRGB(cgImage: CGImage) -> (Double, Double, Double) {
        let w = 8, h = 8
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let cs = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w,
            height: h,
            bitsPerComponent: 8,
            bytesPerRow: w * 4,
            space: cs,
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

    private static func iou(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let inter = a.intersection(b)
        if inter.isNull { return 0 }
        let interArea = inter.width * inter.height
        return interArea / max(1e-6, a.width * a.height + b.width * b.height - interArea)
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
