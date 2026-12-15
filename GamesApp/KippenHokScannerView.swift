import SwiftUI
import PhotosUI
import UIKit

// MARK: - Kippen Schikken 4×3 / 3×4 Visuele Kippenhok-Rekenaar (100% Offline)

enum KippenCardType: String, CaseIterable, Identifiable, Equatable {
    case empty = "Leeg"
    case hen = "Hen"
    case kuiken = "Kuiken"
    case haan = "Haan"
    case ei1 = "1 Ei"
    case ei2 = "2 Eieren"
    case ei3 = "3 Eieren"
    case kloek = "Kloek"
    case ziekeKip = "Zieke kip"
    case dierenarts = "Dierenarts"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .empty: return "+"
        case .hen: return "🐔"
        case .kuiken: return "🐥"
        case .haan: return "🐓"
        case .ei1: return "🥚"
        case .ei2: return "🥚🥚"
        case .ei3: return "🥚🥚🥚"
        case .kloek: return "🪺"
        case .ziekeKip: return "🤒"
        case .dierenarts: return "👩‍⚕️"
        }
    }

    var shortLabel: String {
        switch self {
        case .empty: return "Wis"
        case .hen: return "Hen"
        case .kuiken: return "Kuiken"
        case .haan: return "Haan"
        case .ei1: return "1 Ei"
        case .ei2: return "2 Ei"
        case .ei3: return "3 Ei"
        case .kloek: return "Kloek"
        case .ziekeKip: return "Ziek"
        case .dierenarts: return "Arts"
        }
    }

    var eggValue: Int {
        switch self {
        case .ei1: return 1
        case .ei2: return 2
        case .ei3: return 3
        default: return 0
        }
    }

    var tint: Color {
        switch self {
        case .empty: return .gray
        case .hen: return .orange
        case .kuiken: return .yellow
        case .haan: return .red
        case .ei1, .ei2, .ei3: return .blue
        case .kloek: return .brown
        case .ziekeKip: return .pink
        case .dierenarts: return .green
        }
    }

    static var paletteItems: [KippenCardType] {
        [.hen, .kuiken, .haan, .ei1, .ei2, .ei3, .kloek, .ziekeKip, .dierenarts, .empty]
    }
}

struct KippenGridEvaluation {
    let hokScore: KippenHokScore
    let cellBadges: [Int: (text: String, color: Color)] // index -> badge op vakje
}

enum KippenHokCalculator {
    static func evaluate(cells: [KippenCardType], rows: Int, cols: Int) -> KippenGridEvaluation {
        let count = rows * cols
        guard cells.count == count else {
            return KippenGridEvaluation(hokScore: KippenHokScore(), cellBadges: [:])
        }

        func idx(_ r: Int, _ c: Int) -> Int { r * cols + c }
        func neighbors(_ r: Int, _ c: Int) -> [(Int, Int)] {
            var res: [(Int, Int)] = []
            if r > 0 { res.append((r - 1, c)) }
            if r + 1 < rows { res.append((r + 1, c)) }
            if c > 0 { res.append((r, c - 1)) }
            if c + 1 < cols { res.append((r, c + 1)) }
            return res
        }

        var badges: [Int: (String, Color)] = [:]

        // 1. Hennen: BFS verbonden componenten (horizontaal/verticaal)
        var visitedHen = Array(repeating: false, count: count)
        var henGroepen: [Int] = []
        for r in 0..<rows {
            for c in 0..<cols {
                let start = idx(r, c)
                if cells[start] == .hen && !visitedHen[start] {
                    var queue: [(Int, Int)] = [(r, c)]
                    visitedHen[start] = true
                    var component: [Int] = []
                    while !queue.isEmpty {
                        let (cr, cc) = queue.removeFirst()
                        let ci = idx(cr, cc)
                        component.append(ci)
                        for (nr, nc) in neighbors(cr, cc) {
                            let ni = idx(nr, nc)
                            if cells[ni] == .hen && !visitedHen[ni] {
                                visitedHen[ni] = true
                                queue.append((nr, nc))
                            }
                        }
                    }
                    let size = component.count
                    henGroepen.append(size)
                    let pts = KippenHokScore.henGroepPunten(size)
                    for member in component {
                        badges[member] = ("grp \(pts)", .orange)
                    }
                }
            }
        }

        // 2. Kuikens: Exacte maximum bipartiete matching (schaakbordkleuring op 2D grid!)
        var leftNodes: [Int] = []
        var adj: [Int: [Int]] = [:]
        for r in 0..<rows {
            for c in 0..<cols {
                let u = idx(r, c)
                if cells[u] == .kuiken && (r + c) % 2 == 0 {
                    leftNodes.append(u)
                    var edges: [Int] = []
                    for (nr, nc) in neighbors(r, c) {
                        let v = idx(nr, nc)
                        if cells[v] == .kuiken {
                            edges.append(v)
                        }
                    }
                    adj[u] = edges
                }
            }
        }

        var matchRight: [Int: Int] = [:] // rightNode -> leftNode
        func dfsMatch(_ u: Int, _ visited: inout Set<Int>) -> Bool {
            for v in adj[u] ?? [] {
                if visited.contains(v) { continue }
                visited.insert(v)
                if matchRight[v] == nil || dfsMatch(matchRight[v]!, &visited) {
                    matchRight[v] = u
                    return true
                }
            }
            return false
        }

        var kuikenParen = 0
        for u in leftNodes {
            var visited = Set<Int>()
            if dfsMatch(u, &visited) {
                kuikenParen += 1
            }
        }

        var matchedKuikens = Set<Int>()
        for (rightNode, leftNode) in matchRight {
            matchedKuikens.insert(rightNode)
            matchedKuikens.insert(leftNode)
        }
        for i in 0..<count where cells[i] == .kuiken {
            if matchedKuikens.contains(i) {
                badges[i] = ("paar", .green)
            } else {
                badges[i] = ("0 pt", .gray)
            }
        }

        // 3. Hanen: uniek in zowel rij als kolom
        var rowRoosters = Array(repeating: 0, count: rows)
        var colRoosters = Array(repeating: 0, count: cols)
        for r in 0..<rows {
            for c in 0..<cols {
                if cells[idx(r, c)] == .haan {
                    rowRoosters[r] += 1
                    colRoosters[c] += 1
                }
            }
        }
        var hanenGeldig = 0
        for r in 0..<rows {
            for c in 0..<cols {
                let i = idx(r, c)
                if cells[i] == .haan {
                    if rowRoosters[r] == 1 && colRoosters[c] == 1 {
                        hanenGeldig += 1
                        badges[i] = ("+4", .green)
                    } else {
                        badges[i] = ("0", .red)
                    }
                }
            }
        }

        // 4. Eieren
        var eieren = 0
        for i in 0..<count {
            let val = cells[i].eggValue
            if val > 0 {
                eieren += val
                badges[i] = ("+\(val)", .blue)
            }
        }

        // 5. Kloek: +1 per afgebeeld ei op horizontaal/verticaal aangrenzende kaarten
        var kloekEieren = 0
        for r in 0..<rows {
            for c in 0..<cols {
                let i = idx(r, c)
                if cells[i] == .kloek {
                    let adjEggs = neighbors(r, c).reduce(0) { acc, pos in
                        acc + cells[idx(pos.0, pos.1)].eggValue
                    }
                    kloekEieren += adjEggs
                    badges[i] = (adjEggs > 0 ? "+\(adjEggs)" : "0", adjEggs > 0 ? .brown : .gray)
                }
            }
        }

        // 6. Zieke kip & Dierenarts
        var ziekeZonder = 0
        var ziekeMet = 0
        for r in 0..<rows {
            for c in 0..<cols {
                let i = idx(r, c)
                if cells[i] == .ziekeKip {
                    let hasVet = neighbors(r, c).contains { pos in
                        cells[idx(pos.0, pos.1)] == .dierenarts
                    }
                    if hasVet {
                        ziekeMet += 1
                        badges[i] = ("+6", .green)
                    } else {
                        ziekeZonder += 1
                        badges[i] = ("-2", .red)
                    }
                } else if cells[i] == .dierenarts {
                    badges[i] = ("0", .teal)
                }
            }
        }

        let score = KippenHokScore(
            henGroepen: henGroepen,
            kuikenParen: kuikenParen,
            hanenGeldig: hanenGeldig,
            eieren: eieren,
            kloekEieren: kloekEieren,
            ziekeKipZonderArts: ziekeZonder,
            ziekeKipMetArts: ziekeMet
        )
        return KippenGridEvaluation(hokScore: score, cellBadges: badges)
    }
}

// MARK: - Camera Sheet Wrapper (UIImagePickerController)

struct KippenCameraPicker: UIViewControllerRepresentable {
    let onImagePicked: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: KippenCameraPicker
        init(parent: KippenCameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImagePicked(img)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Interactieve Kippenhok Rekenaar Sheet

struct KippenHokScannerSheet: View {
    let playerName: String
    let onApplyScore: (KippenHokScore) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isLandscapeGrid: Bool = true // true = 4 kolommen × 3 rijen, false = 3 kolommen × 4 rijen
    @State private var cells: [KippenCardType] = Array(repeating: .empty, count: 12)
    @State private var selectedStamp: KippenCardType = .hen
    @State private var referencePhoto: UIImage? = nil
    @State private var showCamera: Bool = false
    @State private var photoPickerItem: PhotosPickerItem? = nil
    @State private var showLargePhoto: Bool = false
    @State private var cropInset: CGFloat = 0.04
    @State private var isScanningAI: Bool = false
    @State private var aiStatusMessage: String? = nil
    @State private var learnFromThisPhoto: Bool = true
    @State private var learnedCount: Int = KippenOfflineAI.shared.learnedSampleCount
    @State private var showResetAIAlert: Bool = false

    private var rows: Int { isLandscapeGrid ? 3 : 4 }
    private var cols: Int { isLandscapeGrid ? 4 : 3 }

    private var evaluation: KippenGridEvaluation {
        KippenHokCalculator.evaluate(cells: cells, rows: rows, cols: cols)
    }

    private var filledCount: Int {
        cells.filter { $0 != .empty }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    photoReferenceSection
                    stampPaletteSection
                    gridSection
                    scoreBreakdownCard
                    applyButton
                }
                .padding(.vertical, 12)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Kippenhok: \(playerName)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluit") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        HapticManager.shared.light()
                        cells = Array(repeating: .empty, count: 12)
                    }) {
                        Text("Wis")
                            .font(.subheadline)
                            .foregroundColor(.red)
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                KippenCameraPicker { image in
                    referencePhoto = image
                    aiStatusMessage = nil
                }
            }
            .onChange(of: photoPickerItem) { _, newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        await MainActor.run {
                            referencePhoto = img
                            aiStatusMessage = nil
                        }
                    }
                }
            }
            .alert("Offline AI-geheugen wissen?", isPresented: $showResetAIAlert) {
                Button("Wissen", role: .destructive) {
                    KippenOfflineAI.shared.resetLearnedData()
                    learnedCount = 0
                    aiStatusMessage = "AI-geheugen gewist."
                }
                Button("Annuleer", role: .cancel) {}
            } message: {
                Text("Alle lokaal geleerde kaartvoorbeelden worden gewist. De basis kleurherkenning blijft werken.")
            }
        }
    }

    // 1. Foto-spiekbeeld (Camera + Fotobibliotheek — 100% offline, blijft op toestel)
    private var photoReferenceSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button(action: {
                    HapticManager.shared.light()
                    showCamera = true
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "camera.fill")
                        Text(referencePhoto == nil ? "Maak foto van hok" : "Nieuwe foto")
                    }
                    .font(.subheadline).fontWeight(.bold)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(Color.orange)
                    .cornerRadius(12)
                }

                PhotosPicker(selection: $photoPickerItem, matching: .images) {
                    HStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle")
                        Text("Bibliotheek")
                    }
                    .font(.subheadline).fontWeight(.semibold)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.orange.opacity(0.14))
                    .cornerRadius(12)
                }
            }

            if let img = referencePhoto {
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: showLargePhoto ? 320 : 210)
                        .overlay {
                            // 4x3 / 3x4 uitlijn-raster over de foto zodat je exact ziet wat de Offline AI uitsnijdt
                            GeometryReader { geo in
                                let insetX = geo.size.width * cropInset
                                let insetY = geo.size.height * cropInset
                                let gridW = max(1, geo.size.width - insetX * 2)
                                let gridH = max(1, geo.size.height - insetY * 2)
                                ZStack(alignment: .topLeading) {
                                    // Buitenkader
                                    Rectangle()
                                        .stroke(Color.yellow.opacity(0.9), lineWidth: 2)
                                        .frame(width: gridW, height: gridH)
                                        .offset(x: insetX, y: insetY)

                                    // Verticale lijnen
                                    ForEach(1..<cols, id: \.self) { c in
                                        Rectangle()
                                            .fill(Color.yellow.opacity(0.65))
                                            .frame(width: 1.2, height: gridH)
                                            .offset(x: insetX + gridW * CGFloat(c) / CGFloat(cols), y: insetY)
                                    }

                                    // Horizontale lijnen
                                    ForEach(1..<rows, id: \.self) { r in
                                        Rectangle()
                                            .fill(Color.yellow.opacity(0.65))
                                            .frame(width: gridW, height: 1.2)
                                            .offset(x: insetX, y: insetY + gridH * CGFloat(r) / CGFloat(rows))
                                    }
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                showLargePhoto.toggle()
                            }
                        }

                    HStack(spacing: 6) {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) { showLargePhoto.toggle() }
                        }) {
                            Image(systemName: showLargePhoto ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(7)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                        Button(action: {
                            referencePhoto = nil
                            aiStatusMessage = nil
                        }) {
                            Image(systemName: "xmark")
                                .font(.caption.bold())
                                .foregroundColor(.white)
                                .padding(7)
                                .background(Color.black.opacity(0.6))
                                .clipShape(Circle())
                        }
                    }
                    .padding(8)
                }

                // Randmarge schuifregelaar + Auto-scan Offline AI knop
                VStack(spacing: 8) {
                    HStack(spacing: 8) {
                        Text("Kader")
                            .font(.caption2).fontWeight(.semibold).foregroundColor(.secondary)
                        Slider(value: $cropInset, in: 0.0...0.22)
                            .tint(.orange)
                        Text("\(Int(cropInset * 100))%")
                            .font(.caption2).foregroundColor(.secondary)
                            .frame(width: 30, alignment: .trailing)
                    }

                    Button(action: { runOfflineAIScan(image: img) }) {
                        HStack(spacing: 8) {
                            if isScanningAI {
                                ProgressView()
                                    .tint(.white)
                                    .scaleEffect(0.85)
                            } else {
                                Image(systemName: "sparkles")
                            }
                            Text(isScanningAI ? "Offline AI scant 12 kaarten..." : "Auto-scan met Offline AI")
                        }
                        .font(.subheadline).fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(
                            LinearGradient(
                                colors: [Color.purple, Color.indigo],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(12)
                    }
                    .disabled(isScanningAI)

                    if let msg = aiStatusMessage {
                        Text(msg)
                            .font(.caption2)
                            .foregroundColor(.purple)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack {
                        Toggle(isOn: $learnFromThisPhoto) {
                            Label("Leer mijn kaarten bij opslaan", systemImage: "brain.head.profile")
                                .font(.caption)
                        }
                        .tint(.purple)
                    }
                }
            } else {
                Text("Maak recht van boven een foto van je 12 kaarten en tik op 'Auto-scan met Offline AI' (100% privé & op je iPhone). Na 1–2 potjes herkent de AI jouw echte kaarten steeds beter!")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Offline AI statusbalk
            HStack {
                Image(systemName: "cpu")
                    .font(.caption2)
                    .foregroundColor(.purple)
                Text(learnedCount == 0
                     ? "Offline AI: basis kleurherkenning (leert automatisch van je eerste foto)"
                     : "Offline AI (Vision Neural Engine): \(learnedCount) kaartvoorbeelden geleerd")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Spacer()
                if learnedCount > 0 {
                    Button("Reset") { showResetAIAlert = true }
                        .font(.caption2).fontWeight(.semibold).foregroundColor(.red)
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func runOfflineAIScan(image: UIImage) {
        HapticManager.shared.medium()
        isScanningAI = true
        aiStatusMessage = nil
        let targetRows = rows
        let targetCols = cols
        let inset = cropInset
        DispatchQueue.global(qos: .userInitiated).async {
            let result = KippenOfflineAI.shared.predictGrid(
                image: image,
                rows: targetRows,
                cols: targetCols,
                insetFraction: inset
            )
            DispatchQueue.main.async {
                cells = result.cells
                isScanningAI = false
                HapticManager.shared.success()
                aiStatusMessage = result.usedNeuralMemory
                    ? "✨ 12 kaarten herkend met jouw geleerde Offline Vision AI! Tik eventuele foutjes bij."
                    : "✨ 12 kaarten ingeschat met kleurherkenning. Corrigeer eventuele vakjes & sla op zodat de Offline AI jouw kaarten leert!"
            }
        }
    }

    // 2. Stempel-palet om vakjes razendsnel te vullen
    private var stampPaletteSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("1. Kies kaart • 2. Tik op vakje")
                    .font(.caption).fontWeight(.bold).foregroundColor(.secondary)
                Spacer()
                Button(action: {
                    HapticManager.shared.light()
                    isLandscapeGrid.toggle()
                }) {
                    Label(isLandscapeGrid ? "4×3 hok" : "3×4 hok", systemImage: "rotate.right")
                        .font(.caption).fontWeight(.bold)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(Color.blue.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(KippenCardType.paletteItems) { item in
                    let isSel = selectedStamp == item
                    Button(action: {
                        HapticManager.shared.light()
                        selectedStamp = item
                    }) {
                        VStack(spacing: 2) {
                            Text(item == .empty ? "⌫" : item.emoji)
                                .font(.system(size: item == .ei3 ? 13 : 18))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(item.shortLabel)
                                .font(.system(size: 10, weight: isSel ? .bold : .medium))
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .background(isSel ? item.tint : Color(UIColor.tertiarySystemGroupedBackground))
                        .foregroundColor(isSel ? .white : .primary)
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isSel ? item.tint : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    // 3. Het 4×3 / 3×4 Kippenhok-raster met live scorebadges
    private var gridSection: some View {
        let eval = evaluation
        return VStack(spacing: 8) {
            HStack {
                Text("Jouw kippenhok (\(filledCount)/12 kaarten)")
                    .font(.subheadline).fontWeight(.bold)
                Spacer()
                Text("Totaal: \(eval.hokScore.totaal) pt")
                    .font(.headline).fontWeight(.heavy)
                    .foregroundColor(.orange)
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: cols), spacing: 8) {
                ForEach(0..<12, id: \.self) { index in
                    let card = cells[index]
                    let badge = eval.cellBadges[index]
                    Button(action: {
                        HapticManager.shared.light()
                        if cells[index] == selectedStamp {
                            cells[index] = .empty
                        } else {
                            cells[index] = selectedStamp
                        }
                    }) {
                        ZStack(alignment: .topTrailing) {
                            VStack(spacing: 3) {
                                Text(card == .empty ? "+" : card.emoji)
                                    .font(.system(size: card == .ei3 ? 17 : (card == .empty ? 22 : 26)))
                                    .foregroundColor(card == .empty ? .secondary.opacity(0.45) : .primary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                Text(card == .empty ? "Leeg" : card.shortLabel)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(card == .empty ? .secondary.opacity(0.6) : .primary)
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 68)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(card == .empty ? Color(UIColor.tertiarySystemGroupedBackground) : card.tint.opacity(0.16))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(card == .empty ? Color.gray.opacity(0.25) : card.tint.opacity(0.65), lineWidth: 1.5)
                            )

                            if let badge {
                                Text(badge.text)
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(badge.color)
                                    .clipShape(Capsule())
                                    .padding(4)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    // 4. Live uitsplitsing
    private var scoreBreakdownCard: some View {
        let s = evaluation.hokScore
        return VStack(alignment: .leading, spacing: 6) {
            Text("Automatische berekening")
                .font(.caption).fontWeight(.bold).foregroundColor(.secondary)

            HStack {
                Text("🐔 Hennen (\(s.henGroepen.isEmpty ? "geen" : s.henGroepen.map { "\($0)" }.joined(separator: "+")))")
                Spacer()
                Text("+\(s.henTotaal) pt").fontWeight(.bold).foregroundColor(.orange)
            }
            HStack {
                Text("🐥 Kuiken-paren (\(s.kuikenParen)×5)")
                Spacer()
                Text("+\(s.kuikenParen * 5) pt").fontWeight(.bold).foregroundColor(.yellow)
            }
            HStack {
                Text("🐓 Hanen uniek (\(s.hanenGeldig)×4)")
                Spacer()
                Text("+\(s.hanenGeldig * 4) pt").fontWeight(.bold).foregroundColor(.orange)
            }
            HStack {
                Text("🥚 Eieren (\(s.eieren)) + 🪺 Kloek (\(s.kloekEieren))")
                Spacer()
                Text("+\(s.eieren + s.kloekEieren) pt").fontWeight(.bold).foregroundColor(.blue)
            }
            HStack {
                Text("🤒 Ziek zonder arts (\(s.ziekeKipZonderArts)×-2) • 👩‍⚕️ met arts (\(s.ziekeKipMetArts)×6)")
                Spacer()
                let netSick = (s.ziekeKipMetArts * 6) - (s.ziekeKipZonderArts * 2)
                Text("\(netSick >= 0 ? "+" : "")\(netSick) pt")
                    .fontWeight(.bold)
                    .foregroundColor(netSick < 0 ? .red : .green)
            }
        }
        .font(.caption)
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    // 5. Overnemen knop (leert ook direct van de gecontroleerde foto als vinkje aan staat!)
    private var applyButton: some View {
        let s = evaluation.hokScore
        return Button(action: {
            if let img = referencePhoto, learnFromThisPhoto, filledCount > 0 {
                let currentCells = cells
                let r = rows
                let c = cols
                let inset = cropInset
                DispatchQueue.global(qos: .utility).async {
                    KippenOfflineAI.shared.learnFromGrid(image: img, cells: currentCells, rows: r, cols: c, insetFraction: inset)
                }
            }
            HapticManager.shared.success()
            onApplyScore(s)
            dismiss()
        }) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text("Score overnemen (\(s.totaal) pt)")
            }
            .font(.headline).fontWeight(.bold).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding()
            .background(LinearGradient(colors: [.orange, .green], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }
}
