import SwiftUI
import PhotosUI
import UIKit

// MARK: - 100% Offline Crokinole Bord-Scanner (Concentrische Ringen 15/10/5 + Offline Schijfdetectie)

struct CrokinoleScanResult {
    let wit20: Int
    let wit15: Int
    let wit10: Int
    let wit5: Int
    let zwart20: Int
    let zwart15: Int
    let zwart10: Int
    let zwart5: Int

    var witTotaal: Int { wit20 * 20 + wit15 * 15 + wit10 * 10 + wit5 * 5 }
    var zwartTotaal: Int { zwart20 * 20 + zwart15 * 15 + zwart10 * 10 + zwart5 * 5 }
    var differential: Int { abs(witTotaal - zwartTotaal) }
}

struct CrokinoleDetectedDisc: Identifiable, Equatable {
    let id: UUID
    var x: CGFloat // genormaliseerd [0...1] op de foto
    var y: CGFloat // genormaliseerd [0...1] op de foto
    var isWit: Bool

    init(id: UUID = UUID(), x: CGFloat, y: CGFloat, isWit: Bool) {
        self.id = id
        self.x = x
        self.y = y
        self.isWit = isWit
    }
}

enum CrokinoleOfflineDetector {
    /// Officiële NCA Crokinole verhoudingen (binnenste 15-ring = 1/3 R, 10-ring = 2/3 R, 5-ring = R)
    static func ringPoints(
        discX: CGFloat,
        discY: CGFloat,
        centerX: CGFloat,
        centerY: CGFloat,
        radiusX: CGFloat,
        radiusY: CGFloat
    ) -> Int {
        guard radiusX > 0.01, radiusY > 0.01 else { return 0 }
        let dx = (discX - centerX) / radiusX
        let dy = (discY - centerY) / radiusY
        let normDist = sqrt(dx * dx + dy * dy)
        if normDist > 1.0 { return 0 }
        if normDist <= 0.333 { return 15 }
        if normDist <= 0.667 { return 10 }
        return 5
    }

    /// Detecteert schijven (Team Wit = licht/warm-wit vs Team Zwart = donker/gekleurd) binnen de bordcirkel
    static func detectDiscs(
        in image: UIImage,
        centerX: CGFloat,
        centerY: CGFloat,
        radiusNormOfMinDim: CGFloat
    ) -> [CrokinoleDetectedDisc] {
        let normalized = image.crokinoleNormalizedUp()
        guard let cg = normalized.cgImage else { return [] }

        // Resample naar werkformaat met behoud van beeldverhouding (langste zijde = 180px voor razendsnelle offline scan)
        let srcW = CGFloat(cg.width)
        let srcH = CGFloat(cg.height)
        let scale = 180.0 / max(srcW, srcH)
        let w = max(40, Int(round(srcW * scale)))
        let h = max(40, Int(round(srcH * scale)))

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
        ) else { return [] }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        let minDim = CGFloat(min(w, h))
        let rPx = radiusNormOfMinDim * minDim
        let cxPx = centerX * CGFloat(w)
        let cyPx = centerY * CGFloat(h)
        guard rPx >= 18 else { return [] }

        // 1. Schat de gemiddelde houtkleur & helderheid van het speelbord (mediaan-benadering binnen r ∈ [0.12..0.95])
        var rVals: [Double] = []
        var gVals: [Double] = []
        var bVals: [Double] = []
        var lVals: [Double] = []

        for y in 0..<h {
            for x in 0..<w {
                let dx = CGFloat(x) - cxPx
                let dy = CGFloat(y) - cyPx
                let dist = sqrt(dx * dx + dy * dy) / rPx
                if dist >= 0.14 && dist <= 0.94 {
                    let off = (y * w + x) * 4
                    let rv = Double(pixels[off]) / 255.0
                    let gv = Double(pixels[off + 1]) / 255.0
                    let bv = Double(pixels[off + 2]) / 255.0
                    let lum = 0.299 * rv + 0.587 * gv + 0.114 * bv
                    rVals.append(rv)
                    gVals.append(gv)
                    bVals.append(bv)
                    lVals.append(lum)
                }
            }
        }
        guard !lVals.isEmpty else { return [] }
        rVals.sort(); gVals.sort(); bVals.sort(); lVals.sort()
        let midIdx = lVals.count / 2
        let woodR = rVals[midIdx]
        let woodG = gVals[midIdx]
        let woodB = bVals[midIdx]
        let woodLum = lVals[midIdx]

        // 2. Zoek afwijkende pixels (donkere schijven, heel lichte witte schijven, of felgekleurde schijven)
        // Classificeer elke pixel: 0 = bordhout, 1 = licht/wit, 2 = donker/gekleurd
        var mask = [UInt8](repeating: 0, count: w * h)
        for y in 0..<h {
            for x in 0..<w {
                let dx = CGFloat(x) - cxPx
                let dy = CGFloat(y) - cyPx
                let dist = sqrt(dx * dx + dy * dy) / rPx
                // Sla het 20-gat in het midden (r < 0.095) en buiten de 5-ring (r > 0.99) over
                if dist < 0.095 || dist > 0.99 { continue }

                let off = (y * w + x) * 4
                let rv = Double(pixels[off]) / 255.0
                let gv = Double(pixels[off + 1]) / 255.0
                let bv = Double(pixels[off + 2]) / 255.0
                let lum = 0.299 * rv + 0.587 * gv + 0.114 * bv
                let maxC = max(rv, gv, bv)
                let minC = min(rv, gv, bv)
                let sat = maxC > 0 ? (maxC - minC) / maxC : 0
                let colorDiff = abs(rv - woodR) + abs(gv - woodG) + abs(bv - woodB)

                // Donkere schijf (zwart / donkerblauw / donkerrood) óf felgekleurde schijf t.o.v. hout
                if (woodLum - lum) > 0.22 && colorDiff > 0.42 {
                    mask[y * w + x] = 2
                } else if sat > 0.45 && colorDiff > 0.45 && lum < woodLum + 0.08 {
                    mask[y * w + x] = 2
                } else if (lum - woodLum) > 0.14 && sat < 0.22 && lum > 0.72 {
                    // Heldere witte/ivoren schijf op hout
                    mask[y * w + x] = 1
                }
            }
        }

        // 3. Connected Components (BFS) om losse ronde schijf-blobs te vinden
        // Een echte Crokinole-schijf heeft straal ~0.048 * R -> oppervlakte ~pi*(0.048*rPx)^2
        let expectedDiscRadius = max(2.2, 0.048 * rPx)
        let expectedArea = Double.pi * Double(expectedDiscRadius * expectedDiscRadius)
        let minBlobPixels = max(6, Int(expectedArea * 0.35))
        let maxBlobPixels = max(60, Int(expectedArea * 4.5))

        var visited = [Bool](repeating: false, count: w * h)
        var found: [CrokinoleDetectedDisc] = []

        for y in 0..<h {
            for x in 0..<w {
                let startIdx = y * w + x
                let kind = mask[startIdx]
                if kind == 0 || visited[startIdx] { continue }

                var queue: [(Int, Int)] = [(x, y)]
                visited[startIdx] = true
                var sumX = 0.0, sumY = 0.0
                var minX = x, maxX = x, minY = y, maxY = y
                var count = 0

                while !queue.isEmpty {
                    let (cx, cy) = queue.removeFirst()
                    sumX += Double(cx)
                    sumY += Double(cy)
                    minX = min(minX, cx); maxX = max(maxX, cx)
                    minY = min(minY, cy); maxY = max(maxY, cy)
                    count += 1

                    let dirs = [(-1, 0), (1, 0), (0, -1), (0, 1)]
                    for (ddx, ddy) in dirs {
                        let nx = cx + ddx, ny = cy + ddy
                        if nx >= 0, nx < w, ny >= 0, ny < h {
                            let ni = ny * w + nx
                            if !visited[ni] && mask[ni] == kind {
                                visited[ni] = true
                                queue.append((nx, ny))
                            }
                        }
                    }
                }

                // Filter op schijfgrootte en min of meer ronde vorm (negeer dunne lijnsegmenten en kleine pinnen!)
                let bw = max(1, maxX - minX + 1)
                let bh = max(1, maxY - minY + 1)
                let aspect = Double(min(bw, bh)) / Double(max(bw, bh))

                if count >= minBlobPixels && count <= maxBlobPixels && aspect >= 0.45 {
                    let normX = CGFloat(sumX / Double(count)) / CGFloat(w)
                    let normY = CGFloat(sumY / Double(count)) / CGFloat(h)
                    // Dedupliceer te dicht op elkaar liggende detecties
                    let minSep = (expectedDiscRadius * 1.35) / minDim
                    let tooClose = found.contains { d in
                        let ddx = (d.x - normX) * CGFloat(w) / minDim
                        let ddy = (d.y - normY) * CGFloat(h) / minDim
                        return sqrt(ddx * ddx + ddy * ddy) < minSep
                    }
                    if !tooClose {
                        found.append(CrokinoleDetectedDisc(x: normX, y: normY, isWit: kind == 1))
                    }
                }
            }
        }

        // Maximaal 24 schijven op een Crokinole-bord
        return Array(found.prefix(24))
    }
}

// MARK: - Interactieve Crokinole Bord-Scanner Sheet

struct CrokinoleBoardScannerSheet: View {
    let teamWitNaam: String
    let teamZwartNaam: String
    let initialWit20: Int
    let initialZwart20: Int
    let onApplyResult: (CrokinoleScanResult) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var boardPhoto: UIImage? = nil
    @State private var showCamera: Bool = false
    @State private var photoPickerItem: PhotosPickerItem? = nil

    // Concentrische bord-uitlijning (middelpunt op 20-gat + buitenste 5-ring straal als fractie van kortste zijde)
    @State private var centerX: CGFloat = 0.50
    @State private var centerY: CGFloat = 0.50
    @State private var radiusFraction: CGFloat = 0.42
    @State private var isAdjustingBoard: Bool = false

    // Gedetecteerde / aangetikte schijven op de foto
    @State private var discs: [CrokinoleDetectedDisc] = []
    @State private var activePlacementIsWit: Bool = true
    @State private var isScanning: Bool = false
    @State private var statusText: String? = nil

    // 20-gaten (tijdens ronde uit midden gehaald)
    @State private var wit20: Int = 0
    @State private var zwart20: Int = 0

    init(
        teamWitNaam: String,
        teamZwartNaam: String,
        initialWit20: Int = 0,
        initialZwart20: Int = 0,
        onApplyResult: @escaping (CrokinoleScanResult) -> Void
    ) {
        self.teamWitNaam = teamWitNaam
        self.teamZwartNaam = teamZwartNaam
        self.initialWit20 = initialWit20
        self.initialZwart20 = initialZwart20
        self.onApplyResult = onApplyResult
        _wit20 = State(initialValue: initialWit20)
        _zwart20 = State(initialValue: initialZwart20)
    }

    private func radiusXY(for image: UIImage?) -> (rx: CGFloat, ry: CGFloat) {
        let w = max(1, image?.size.width ?? 1)
        let h = max(1, image?.size.height ?? 1)
        let minSide = min(w, h)
        let rPx = radiusFraction * minSide
        return (rPx / w, rPx / h)
    }

    private var computedResult: CrokinoleScanResult {
        let (rx, ry) = radiusXY(for: boardPhoto)
        var w15 = 0, w10 = 0, w5 = 0
        var z15 = 0, z10 = 0, z5 = 0
        for d in discs {
            let pts = CrokinoleOfflineDetector.ringPoints(
                discX: d.x,
                discY: d.y,
                centerX: centerX,
                centerY: centerY,
                radiusX: rx,
                radiusY: ry
            )
            if d.isWit {
                if pts == 15 { w15 += 1 } else if pts == 10 { w10 += 1 } else if pts == 5 { w5 += 1 }
            } else {
                if pts == 15 { z15 += 1 } else if pts == 10 { z10 += 1 } else if pts == 5 { z5 += 1 }
            }
        }
        return CrokinoleScanResult(
            wit20: wit20, wit15: w15, wit10: w10, wit5: w5,
            zwart20: zwart20, zwart15: z15, zwart10: z10, zwart5: z5
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    photoAndBoardSection
                    twentyCountersCard
                    liveScoreSummaryCard
                    applyButton
                }
                .padding(.vertical, 12)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Crokinole Bord-Scanner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    if !discs.isEmpty {
                        Button("Wis schijven") {
                            HapticManager.shared.light()
                            discs.removeAll()
                        }
                        .font(.subheadline)
                        .foregroundColor(.red)
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                KippenCameraPicker { img in
                    handleNewPhoto(img)
                }
            }
            .onChange(of: photoPickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            handleNewPhoto(img)
                        }
                    }
                }
            }
        }
    }

    private var photoAndBoardSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button(action: {
                    HapticManager.shared.light()
                    showCamera = true
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.fill")
                        Text(boardPhoto == nil ? "Maak foto van bord" : "Nieuwe foto")
                    }
                    .font(.subheadline).fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.blue)
                    .cornerRadius(12)
                }

                PhotosPicker(selection: $photoPickerItem, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle")
                        Text("Bibliotheek")
                    }
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(.blue)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color.blue.opacity(0.14))
                    .cornerRadius(12)
                }
            }

            if let img = boardPhoto {
                let imgAspect = max(0.5, img.size.width / max(1, img.size.height))
                let (rx, ry) = radiusXY(for: img)

                HStack {
                    Spacer(minLength: 0)
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .overlay {
                            GeometryReader { geo in
                                let w = geo.size.width
                                let h = geo.size.height
                                let minSide = min(w, h)
                                let rPx = radiusFraction * minSide
                                let cx = centerX * w
                                let cy = centerY * h

                                ZStack {
                                    // Tap op de foto om een schijf toe te voegen (in schijven-modus)
                                    Color.clear
                                        .contentShape(Rectangle())
                                        .onTapGesture { loc in
                                            guard !isAdjustingBoard else { return }
                                            let nx = loc.x / w
                                            let ny = loc.y / h
                                            let pts = CrokinoleOfflineDetector.ringPoints(
                                                discX: nx, discY: ny,
                                                centerX: centerX, centerY: centerY,
                                                radiusX: rx, radiusY: ry
                                            )
                                            if pts > 0 {
                                                HapticManager.shared.light()
                                                discs.append(CrokinoleDetectedDisc(x: nx, y: ny, isWit: activePlacementIsWit))
                                            }
                                        }

                                    // 3 officiële concentrische Crokinole-ringen: 5 (100%), 10 (66.7%), 15 (33.3%)
                                    Circle()
                                        .stroke(Color.yellow.opacity(0.95), lineWidth: 2.2)
                                        .frame(width: rPx * 2, height: rPx * 2)
                                        .position(x: cx, y: cy)
                                        .allowsHitTesting(false)

                                    Circle()
                                        .stroke(Color.cyan.opacity(0.85), style: StrokeStyle(lineWidth: 1.8, dash: [6, 4]))
                                        .frame(width: rPx * 2 * 0.667, height: rPx * 2 * 0.667)
                                        .position(x: cx, y: cy)
                                        .allowsHitTesting(false)

                                    Circle()
                                        .stroke(Color.green.opacity(0.9), lineWidth: 2)
                                        .frame(width: rPx * 2 * 0.333, height: rPx * 2 * 0.333)
                                        .position(x: cx, y: cy)
                                        .allowsHitTesting(false)

                                    // Ring labels (5, 10, 15) bovenaan elke ring
                                    Text("5")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 5).padding(.vertical, 1)
                                        .background(Color.yellow)
                                        .clipShape(Capsule())
                                        .position(x: cx, y: cy - rPx * 0.85)
                                        .allowsHitTesting(false)

                                    Text("10")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 5).padding(.vertical, 1)
                                        .background(Color.cyan)
                                        .clipShape(Capsule())
                                        .position(x: cx, y: cy - rPx * 0.50)
                                        .allowsHitTesting(false)

                                    Text("15")
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundColor(.black)
                                        .padding(.horizontal, 5).padding(.vertical, 1)
                                        .background(Color.green)
                                        .clipShape(Capsule())
                                        .position(x: cx, y: cy - rPx * 0.21)
                                        .allowsHitTesting(false)

                                    // Gedetecteerde / geplaatste schijven
                                    ForEach(discs) { disc in
                                        let pts = CrokinoleOfflineDetector.ringPoints(
                                            discX: disc.x, discY: disc.y,
                                            centerX: centerX, centerY: centerY,
                                            radiusX: rx, radiusY: ry
                                        )
                                        Button(action: {
                                            HapticManager.shared.light()
                                            cycleDisc(disc.id)
                                        }) {
                                            ZStack {
                                                Circle()
                                                    .fill(disc.isWit ? Color.white : Color(red: 0.12, green: 0.12, blue: 0.15))
                                                    .frame(width: 26, height: 26)
                                                    .overlay(
                                                        Circle().stroke(
                                                            disc.isWit ? Color.blue : Color.orange,
                                                            lineWidth: 2.5
                                                        )
                                                    )
                                                    .shadow(radius: 3)
                                                Text("\(pts)")
                                                    .font(.system(size: 10, weight: .black))
                                                    .foregroundColor(disc.isWit ? .black : .white)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                        .position(x: disc.x * w, y: disc.y * h)
                                    }

                                    // Middelpunt-handvat (sleep op het 20-gat!)
                                    ZStack {
                                        Circle()
                                            .fill(isAdjustingBoard ? Color.red : Color.red.opacity(0.65))
                                            .frame(width: isAdjustingBoard ? 26 : 16, height: isAdjustingBoard ? 26 : 16)
                                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                                        Image(systemName: "plus")
                                            .font(.system(size: isAdjustingBoard ? 12 : 8, weight: .black))
                                            .foregroundColor(.white)
                                    }
                                    .position(x: cx, y: cy)
                                    .gesture(
                                        DragGesture(minimumDistance: 0)
                                            .onChanged { val in
                                                centerX = min(0.85, max(0.15, val.location.x / w))
                                                centerY = min(0.85, max(0.15, val.location.y / h))
                                            }
                                    )
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .aspectRatio(imgAspect, contentMode: .fit)
                        .frame(maxHeight: 360)
                    Spacer(minLength: 0)
                }

                // Bord-grootte slider + Auto-scan knop
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Bord-grootte")
                            .font(.caption2).fontWeight(.semibold).foregroundColor(.secondary)
                        Slider(value: $radiusFraction, in: 0.22...0.50)
                            .tint(.blue)
                        Text("\(Int(radiusFraction * 200))%")
                            .font(.caption2).foregroundColor(.secondary)
                            .frame(width: 34, alignment: .trailing)
                    }

                    HStack(spacing: 8) {
                        Button(action: { runAutoScan(image: img) }) {
                            HStack(spacing: 6) {
                                if isScanning {
                                    ProgressView().tint(.white).scaleEffect(0.8)
                                } else {
                                    Image(systemName: "sparkles")
                                }
                                Text(isScanning ? "Scannen..." : "Auto-scan schijven")
                            }
                            .font(.subheadline).fontWeight(.bold)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(LinearGradient(colors: [.purple, .blue], startPoint: .leading, endPoint: .trailing))
                            .cornerRadius(12)
                        }
                        .disabled(isScanning)

                        Button(action: {
                            HapticManager.shared.light()
                            isAdjustingBoard.toggle()
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: isAdjustingBoard ? "checkmark" : "scope")
                                Text(isAdjustingBoard ? "Klaar" : "Ringen")
                            }
                            .font(.caption).fontWeight(.bold)
                            .foregroundColor(isAdjustingBoard ? .white : .blue)
                            .padding(.horizontal, 12).padding(.vertical, 10)
                            .background(isAdjustingBoard ? Color.green : Color.blue.opacity(0.14))
                            .cornerRadius(12)
                        }
                    }

                    // Schijf-plaatsing kleurkeuze (voor tikken op de foto)
                    if !isAdjustingBoard {
                        HStack(spacing: 8) {
                            Text("Tik op bord plaatst:")
                                .font(.caption2).foregroundColor(.secondary)
                            Spacer()
                            Button(action: { activePlacementIsWit = true }) {
                                HStack(spacing: 4) {
                                    Circle().fill(Color.white).frame(width: 12, height: 12)
                                        .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                                    Text(teamWitNaam).lineLimit(1)
                                }
                                .font(.caption2).fontWeight(.bold)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(activePlacementIsWit ? Color.blue : Color(UIColor.tertiarySystemGroupedBackground))
                                .foregroundColor(activePlacementIsWit ? .white : .primary)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            Button(action: { activePlacementIsWit = false }) {
                                HStack(spacing: 4) {
                                    Circle().fill(Color.black).frame(width: 12, height: 12)
                                        .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                                    Text(teamZwartNaam).lineLimit(1)
                                }
                                .font(.caption2).fontWeight(.bold)
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(!activePlacementIsWit ? Color.orange : Color(UIColor.tertiarySystemGroupedBackground))
                                .foregroundColor(!activePlacementIsWit ? .white : .primary)
                                .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Text(statusText ?? "Sleep het rode middelpunt (+) op het 20-gat, stel de gele buitenring in op de 5-lijn en tik op 'Auto-scan schijven'. Tik op een schijf om te wisselen (Wit → Zwart → Wis).")
                        .font(.caption2)
                        .foregroundColor(statusText != nil ? .purple : .secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                Text("Maak recht van boven een foto van het Crokinole-bord. Leg het rode middelpunt op het 20-gat en de gele buitenrand op de 5-punten lijn — de Offline AI herkent de schijven en berekent direct 15, 10 & 5 punten!")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private var twentyCountersCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("20-punten schijven (uit het middengat)")
                .font(.caption).fontWeight(.bold).foregroundColor(.secondary)

            HStack(spacing: 12) {
                twentyStepper(name: teamWitNaam, isWit: true, count: $wit20)
                twentyStepper(name: teamZwartNaam, isWit: false, count: $zwart20)
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func twentyStepper(name: String, isWit: Bool, count: Binding<Int>) -> some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Circle()
                    .fill(isWit ? Color.white : Color.black)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                Text(name)
                    .font(.caption).fontWeight(.bold)
                    .lineLimit(1)
            }
            HStack(spacing: 10) {
                Button(action: {
                    HapticManager.shared.light()
                    count.wrappedValue = max(0, count.wrappedValue - 1)
                }) {
                    Image(systemName: "minus")
                        .font(.caption.bold()).foregroundColor(.white)
                        .frame(width: 28, height: 28).background(Color.gray.opacity(0.65)).clipShape(Circle())
                }
                .buttonStyle(.plain)

                Text("\(count.wrappedValue)×20")
                    .font(.subheadline).fontWeight(.heavy)
                    .frame(minWidth: 44)

                Button(action: {
                    HapticManager.shared.light()
                    count.wrappedValue += 1
                }) {
                    Image(systemName: "plus")
                        .font(.caption.bold()).foregroundColor(.white)
                        .frame(width: 28, height: 28).background(isWit ? Color.blue : Color.orange).clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(10)
        .background(Color(UIColor.tertiarySystemGroupedBackground))
        .cornerRadius(12)
    }

    private var liveScoreSummaryCard: some View {
        let res = computedResult
        let winnerText: String = {
            if res.witTotaal > res.zwartTotaal { return "\(teamWitNaam) wint ronde met +\(res.differential) pt!" }
            if res.zwartTotaal > res.witTotaal { return "\(teamZwartNaam) wint ronde met +\(res.differential) pt!" }
            return "Gelijkspel (0 pt verschil)"
        }()

        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Berekende rondescore")
                    .font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                Spacer()
                Text(winnerText)
                    .font(.caption).fontWeight(.heavy)
                    .foregroundColor(.green)
            }

            HStack {
                Text("⚪ \(teamWitNaam): \(res.wit20)×20 • \(res.wit15)×15 • \(res.wit10)×10 • \(res.wit5)×5")
                Spacer()
                Text("\(res.witTotaal) pt").fontWeight(.heavy).foregroundColor(.blue)
            }
            HStack {
                Text("⚫ \(teamZwartNaam): \(res.zwart20)×20 • \(res.zwart15)×15 • \(res.zwart10)×10 • \(res.zwart5)×5")
                Spacer()
                Text("\(res.zwartTotaal) pt").fontWeight(.heavy).foregroundColor(.orange)
            }
        }
        .font(.caption)
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private var applyButton: some View {
        let res = computedResult
        return Button(action: {
            HapticManager.shared.success()
            onApplyResult(res)
            dismiss()
        }) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text("Rondescore overnemen (\(res.witTotaal) – \(res.zwartTotaal))")
            }
            .font(.headline).fontWeight(.bold).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding()
            .background(LinearGradient(colors: [.blue, .green], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }

    private func handleNewPhoto(_ image: UIImage) {
        boardPhoto = image
        centerX = 0.50
        centerY = 0.50
        radiusFraction = 0.42
        discs = []
        statusText = "Leg eerst het rode + op het 20-gat & de gele cirkel op de 5-rand, en tik dan op 'Auto-scan schijven'!"
    }

    private func runAutoScan(image: UIImage) {
        HapticManager.shared.medium()
        isScanning = true
        statusText = nil
        let cx = centerX, cy = centerY, rf = radiusFraction
        DispatchQueue.global(qos: .userInitiated).async {
            let detected = CrokinoleOfflineDetector.detectDiscs(
                in: image,
                centerX: cx,
                centerY: cy,
                radiusNormOfMinDim: rf
            )
            DispatchQueue.main.async {
                discs = detected
                isScanning = false
                HapticManager.shared.success()
                statusText = detected.isEmpty
                    ? "Geen duidelijke schijven gevonden — tik gewoon op het bord om schijven aan te tikken!"
                    : "✨ \(detected.count) schijven gevonden! Tik op een schijf om Wit/Zwart/Wis te wisselen, of tik op het bord om een schijf toe te voegen."
            }
        }
    }

    private func cycleDisc(_ id: UUID) {
        guard let idx = discs.firstIndex(where: { $0.id == id }) else { return }
        if discs[idx].isWit {
            discs[idx].isWit = false
        } else {
            discs.remove(at: idx)
        }
    }
}

private extension UIImage {
    func crokinoleNormalizedUp() -> UIImage {
        if imageOrientation == .up { return self }
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        draw(in: CGRect(origin: .zero, size: size))
        let out = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return out ?? self
    }
}
