import SwiftUI

// ============================================================================
// MARK: - 1. JANKEN (999 Games — 2–6 spelers, laagste score wint!)
// ============================================================================

enum JankenPlayMode: String, CaseIterable, Identifiable {
    case jankPunten = "Jank-punten"
    case kaartWaarden = "Kaartwaarden"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

enum JankenPlayerPhase: Int, CaseIterable {
    case hand = 0
    case open = 1
    case blind = 2
    case veilig = 3

    var label: String {
        switch self {
        case .hand: return "Hand"
        case .open: return "3 Open"
        case .blind: return "3 Gedekt"
        case .veilig: return "Veilig ✓"
        }
    }

    var color: Color {
        switch self {
        case .hand: return .blue
        case .open: return .orange
        case .blind: return .purple
        case .veilig: return .green
        }
    }

    var next: JankenPlayerPhase {
        JankenPlayerPhase(rawValue: (rawValue + 1) % 4) ?? .hand
    }
}

struct JankenRoundRecord: Identifiable {
    let id: Int
    let deltas: [Int]
    let loserIndex: Int?
}

struct JankenSetupView: View {
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var playMode: JankenPlayMode = .jankPunten
    @State private var strafLimiet: Int = 3 // 0 = vrij spelen
    @State private var showRulesSheet: Bool = false

    private let limietOpties: [(Int, String)] = [(3, "3× janken"), (5, "5× janken"), (7, "7× janken"), (0, "Vrij")]

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let t = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Speler \(i + 1)" : t
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    if UIImage(named: "Janken") != nil {
                        Image("Janken")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.pink)
                    }
                    Text("Janken")
                        .font(.largeTitle.bold())
                    Text("999 Games • Wie als laatste overblijft jankt! Minste strafpunten wint")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Scoremodus").font(.headline)
                    Picker("Scoremodus", selection: $playMode) {
                        ForEach(JankenPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(modeExplanation)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 8) {
                        ForEach(2...6, id: \.self) { n in
                            Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.pink : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)

                if playMode == .jankPunten {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Eindlimiet (jank-punten)").font(.headline)
                        HStack(spacing: 8) {
                            ForEach(limietOpties, id: \.0) { opt in
                                Button(action: { HapticManager.shared.light(); strafLimiet = opt.0 }) {
                                    Text(opt.1)
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(strafLimiet == opt.0 ? Color.pink : Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(strafLimiet == opt.0 ? .white : .primary)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Spelers").font(.headline)
                    SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers)
                    ForEach(0..<aantalSpelers, id: \.self) { idx in
                        TextField("Speler \(idx + 1)", text: $spelers[idx])
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.horizontal)

                Button(action: { showRulesSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill").foregroundColor(.pink)
                        Text("Spelregels Janken (999 Games)").font(.subheadline.bold()).foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                Group {
                    if playMode == .snelleEindscore {
                        NavigationLink(
                            destination: SnelleEindscoreGameView(
                                gameName: "Janken",
                                spelers: activePlayerNames,
                                isLowestScoreWins: true
                            )
                        ) {
                            jankenStartButton("Start Snelle Eindscore")
                        }
                    } else {
                        NavigationLink(
                            destination: JankenGameView(
                                spelers: activePlayerNames,
                                isCardValueMode: playMode == .kaartWaarden,
                                strafLimiet: playMode == .jankPunten ? strafLimiet : 0
                            )
                        ) {
                            jankenStartButton("Start Janken! 😭")
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Janken")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { JankenRulesSheet() }
    }

    private var modeExplanation: String {
        switch playMode {
        case .jankPunten:
            return "Officiële variant: per potje krijgt alleen de laatste overgebleven speler (de verliezer) +1 jank-punt. Minste jank-punten wint!"
        case .kaartWaarden:
            return "Huisregel: tel de waarden van overgebleven kaarten op als strafpunten. Laagste totaal wint."
        case .snelleEindscore:
            return "Vul direct aan het einde de eindscores in (laagste score wint)."
        }
    }

    private func jankenStartButton(_ title: String) -> some View {
        HStack {
            Image(systemName: "play.fill")
            Text(title).fontWeight(.bold)
        }
        .font(.headline)
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(Color.pink)
        .cornerRadius(14)
        .shadow(color: Color.pink.opacity(0.35), radius: 5, x: 0, y: 3)
    }
}

struct JankenGameView: View {
    let spelers: [String]
    let isCardValueMode: Bool
    let strafLimiet: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var spelerFases: [JankenPlayerPhase]
    @State private var rondeInvoer: [String]
    @State private var historie: [JankenRoundRecord] = []

    @State private var showRulesSheet: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], isCardValueMode: Bool = false, strafLimiet: Int = 3) {
        self.spelers = spelers
        self.isCardValueMode = isCardValueMode
        self.strafLimiet = strafLimiet
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _spelerFases = State(initialValue: Array(repeating: .hand, count: spelers.count))
        _rondeInvoer = State(initialValue: Array(repeating: "", count: spelers.count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ronde \(huidigeRonde)").font(.title2.bold())
                        Text(strafLimiet > 0 ? "Eindigt bij \(strafLimiet) jank-punten • Laagste wint" : "Vrij spelen • Minste strafpunten wint")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(action: finishGameNow) {
                        Label("Afronden", systemImage: "flag.checkered")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.pink.opacity(0.15))
                            .foregroundColor(.pink)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal)

                // Live lead indicator
                let pairs = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
                if totaalScores.contains(where: { $0 > 0 }) {
                    LiveGameLeadIndicatorView(playerScores: pairs, isLowestScoreWins: true)
                        .padding(.horizontal)
                }

                // Speler-kaarten + fase-tracker + snelle actie
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Spelers & Kaartfase").font(.headline)
                        Spacer()
                        Text("Tik op fase om door te schuiven")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    ForEach(spelers.indices, id: \.self) { idx in
                        VStack(spacing: 10) {
                            HStack(spacing: 10) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(spelers[idx]).font(.headline)
                                    Text(isCardValueMode
                                         ? "\(totaalScores[idx]) strafpunten"
                                         : (totaalScores[idx] == 1 ? "1× gejankt 😭" : "\(totaalScores[idx])× gejankt"))
                                        .font(.caption.bold())
                                        .foregroundColor(totaalScores[idx] == 0 ? .green : .pink)
                                }
                                Spacer()

                                Button(action: {
                                    HapticManager.shared.light()
                                    spelerFases[idx] = spelerFases[idx].next
                                }) {
                                    Text(spelerFases[idx].label)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(spelerFases[idx].color.opacity(0.16))
                                        .foregroundColor(spelerFases[idx].color)
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)

                                if !isCardValueMode {
                                    Button(action: { recordLoser(idx) }) {
                                        Text("😭 Jankt! +1")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(Color.pink)
                                            .foregroundColor(.white)
                                            .cornerRadius(10)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if isCardValueMode {
                                HStack {
                                    Text("Strafpunten deze ronde:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    TextField("0", text: $rondeInvoer[idx])
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.center)
                                        .frame(width: 78)
                                        .padding(.vertical, 6)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }

                    if isCardValueMode {
                        Button(action: commitCardValueRound) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Ronde \(huidigeRonde) opslaan").fontWeight(.bold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.pink)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        }
                    }
                }
                .padding(.horizontal)

                // Handige geheugensteun
                VStack(alignment: .leading, spacing: 6) {
                    Text("Snelle spelregels").font(.subheadline.bold()).foregroundColor(.pink)
                    Text("• Speel hoger of gelijk aan de aflegstapel (meerdere gelijke tegelijk mag!).")
                    Text("• 5 = Lager of gelijk! De volgende speler moet 5 of lager spelen.")
                    Text("• 4 gelijke op een rij = aflegstapel uit het spel + nog een beurt.")
                    Text("• Hand leeg → 3 open kaarten → 3 blinde kaarten. Laatste overgebleven speler jankt!")
                }
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(14)
                .padding(.horizontal)
            }
            .padding(.vertical, 12)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Janken")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) { Image(systemName: "book.circle").foregroundColor(.pink) }
                    Button(action: { showHistorySheet = true }) { Image(systemName: "clock.arrow.circlepath").foregroundColor(.pink) }
                    Button(action: { showPuntenWijzigenSheet = true }) { Image(systemName: "pencil.circle").foregroundColor(.pink) }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { JankenRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Janken Stand aanpassen",
                isLowestScoreWins: true
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Janken",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: true,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    private func recordLoser(_ loserIdx: Int) {
        HapticManager.shared.medium()
        var deltas = Array(repeating: 0, count: spelers.count)
        deltas[loserIdx] = 1
        totaalScores[loserIdx] += 1
        historie.append(JankenRoundRecord(id: huidigeRonde, deltas: deltas, loserIndex: loserIdx))
        spelerFases = Array(repeating: .hand, count: spelers.count)

        if strafLimiet > 0 && totaalScores[loserIdx] >= strafLimiet {
            finishGameNow()
            return
        }
        huidigeRonde += 1
        saveDraft()
    }

    private func commitCardValueRound() {
        HapticManager.shared.medium()
        let deltas = spelers.indices.map { Int(rondeInvoer[$0].trimmingCharacters(in: .whitespaces)) ?? 0 }
        for i in spelers.indices {
            totaalScores[i] += deltas[i]
        }
        historie.append(JankenRoundRecord(id: huidigeRonde, deltas: deltas, loserIndex: nil))
        rondeInvoer = Array(repeating: "", count: spelers.count)
        spelerFases = Array(repeating: .hand, count: spelers.count)
        huidigeRonde += 1
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = historie.popLast() else { return }
        for i in spelers.indices where i < last.deltas.count {
            totaalScores[i] = max(0, totaalScores[i] - last.deltas[i])
        }
        huidigeRonde = max(1, huidigeRonde - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func finishGameNow() {
        let minScore = totaalScores.min() ?? 0
        let winIdx = totaalScores.firstIndex(of: minScore) ?? 0
        winnaarNaam = spelers[winIdx]
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
        scoreManager.saveGame(
            gameName: "Janken",
            playerScores: detailed,
            winnerName: winnaarNaam,
            scoreProgression: scoreProgression
        )
        ActiveGameManager.shared.clearActiveGame()
        HapticManager.shared.success()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        spelerFases = Array(repeating: .hand, count: spelers.count)
        rondeInvoer = Array(repeating: "", count: spelers.count)
        historie = []
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in historie {
            for i in spelers.indices {
                running[i] += rec.deltas[i]
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.min(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Janken",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde) • Leider (laagste): \(leader) (\(totaalScores[bestIdx]))",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "isCardValueMode": isCardValueMode ? "1" : "0",
                "strafLimiet": "\(strafLimiet)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Janken",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") { huidigeRonde = max(1, r) }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count { totaalScores = parsed }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if historie.isEmpty {
                    Text("Nog geen afgeronde rondes.").foregroundColor(.secondary)
                } else {
                    ForEach(historie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 4) {
                            if let lIdx = rec.loserIndex, spelers.indices.contains(lIdx) {
                                Text("Ronde \(rec.id): 😭 \(spelers[lIdx]) jankt (+1)").font(.headline)
                            } else {
                                Text("Ronde \(rec.id)").font(.headline)
                                Text(spelers.indices.map { "\(spelers[$0]): +\(rec.deltas[$0])" }.joined(separator: " • "))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    Section {
                        Button(role: .destructive) {
                            undoLastRound()
                            showHistorySheet = false
                        } label: {
                            Label("Laatste ronde ongedaan maken", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
            }
            .navigationTitle("Rondehistorie")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { showHistorySheet = false } }
            }
        }
    }
}

struct JankenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Janken (999 Games)").font(.title2.bold())
                    Text("Een razendsnel kaartspel voor 2–6 spelers zonder winnaar — er is maar één verliezer (degene die jankt)!").foregroundColor(.secondary)
                    Group {
                        Text("📦 Voorbereiding").font(.headline)
                        Text("Elke speler krijgt 3 gedekte kaarten voor zich, 3 open kaarten daarbovenop en 3 handkaarten. Voor de start mag je handkaarten ruilen met je 3 open kaarten.")
                        Text("🃏 Beurtverloop").font(.headline)
                        Text("Speel een kaart die gelijk of hoger is dan de bovenste kaart van de aflegstapel (meerdere gelijke tegelijk mag!). Vul aan tot 3 handkaarten zolang de trekstapel niet leeg is. Kun je niet? Dan moet je de hele aflegstapel op handen nemen!")
                        Text("✨ Speciale regels").font(.headline)
                        Text("• De 5 (omkeerkaart): na een 5 moet de volgende speler een kaart van 5 of LAGER spelen.\n• 4 gelijke op een rij: de hele aflegstapel gaat uit het spel en je mag direct nog een keer!\n• Fases: pas als trekstapel én hand leeg zijn speel je je 3 open kaarten, en daarna blind één voor één je 3 gedekte kaarten.")
                        Text("🏆 Puntentelling").font(.headline)
                        Text("Wie als laatste nog kaarten over heeft verliest de ronde ('jankt') en krijgt +1 jank-punt. Over meerdere rondes wint de speler met de MINSTE jank-punten!")
                    }
                }
                .padding()
            }
            .navigationTitle("Spelregels Janken")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}

// ============================================================================
// MARK: - 2. BEVERCLAN (999 Games — 2–6 spelers, HOOGSTE score wint!)
// ============================================================================

enum BeverclanPlayMode: String, CaseIterable, Identifiable {
    case beverburcht = "Beverburcht & Bonus"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

struct BeverclanRoundRecord: Identifiable {
    let id: Int
    let points: [Int]
    let bonuses: [String]
}

struct BeverclanScoreResult {
    let cardSum: Int
    let bonus: Int
    let bonusLabel: String?
    let isInstantWin: Bool
    var total: Int { cardSum + bonus }
}

func evaluateBeverclanLodge(_ cards: [Int?]) -> BeverclanScoreResult {
    let values = cards.compactMap { $0 }
    let sum = values.reduce(0, +)
    var counts: [Int: Int] = [:]
    for v in values { counts[v, default: 0] += 1 }
    let maxSame = counts.values.max() ?? 0
    if maxSame >= 5 {
        return BeverclanScoreResult(cardSum: sum, bonus: 0, bonusLabel: "5 gelijke! 🎉 DIRECTE WINST!", isInstantWin: true)
    } else if maxSame == 4 {
        return BeverclanScoreResult(cardSum: sum, bonus: 25, bonusLabel: "4 gelijke (+25 pt)", isInstantWin: false)
    } else if maxSame == 3 {
        return BeverclanScoreResult(cardSum: sum, bonus: 15, bonusLabel: "3 gelijke (+15 pt)", isInstantWin: false)
    }
    return BeverclanScoreResult(cardSum: sum, bonus: 0, bonusLabel: nil, isInstantWin: false)
}

struct BeverclanSetupView: View {
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var playMode: BeverclanPlayMode = .beverburcht
    @State private var doelRondes: Int = 4
    @State private var customRondes: Bool = false
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let t = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? "Speler \(i + 1)" : t
        }
    }

    private var effectiveRondes: Int {
        customRondes ? doelRondes : (aantalSpelers == 2 ? 4 : aantalSpelers)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    if UIImage(named: "Beverclan") != nil {
                        Image("Beverclan")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "pawprint.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.brown)
                    }
                    Text("Beverclan")
                        .font(.largeTitle.bold())
                    Text("999 Games • Bouw de sterkste 5-kaarten beverburcht • Hoogste score wint!")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(BeverclanPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 8) {
                        ForEach(2...6, id: \.self) { n in
                            Button(action: {
                                HapticManager.shared.light()
                                aantalSpelers = n
                                if !customRondes { doelRondes = (n == 2 ? 4 : n) }
                            }) {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.brown : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)

                if playMode == .beverburcht {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Aantal rondes").font(.headline)
                            Spacer()
                            Text("Officieel: \(aantalSpelers == 2 ? 4 : aantalSpelers) rondes")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Stepper(value: Binding(
                            get: { effectiveRondes },
                            set: { doelRondes = $0; customRondes = true }
                        ), in: 1...12) {
                            Text("\(effectiveRondes) rondes spelen")
                                .font(.subheadline.bold())
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Spelers").font(.headline)
                    SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers)
                    ForEach(0..<aantalSpelers, id: \.self) { idx in
                        TextField("Speler \(idx + 1)", text: $spelers[idx])
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.horizontal)

                Button(action: { showRulesSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill").foregroundColor(.brown)
                        Text("Spelregels & Setbonussen Beverclan").font(.subheadline.bold()).foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                Group {
                    if playMode == .snelleEindscore {
                        NavigationLink(
                            destination: SnelleEindscoreGameView(
                                gameName: "Beverclan",
                                spelers: activePlayerNames,
                                isLowestScoreWins: false
                            )
                        ) {
                            beverStartButton("Start Snelle Eindscore")
                        }
                    } else {
                        NavigationLink(
                            destination: BeverclanGameView(
                                spelers: activePlayerNames,
                                doelRondes: effectiveRondes
                            )
                        ) {
                            beverStartButton("Bouw de Beverburcht! 🦫")
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Beverclan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { BeverclanRulesSheet() }
    }

    private func beverStartButton(_ title: String) -> some View {
        HStack {
            Image(systemName: "play.fill")
            Text(title).fontWeight(.bold)
        }
        .font(.headline)
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(Color.brown)
        .cornerRadius(14)
        .shadow(color: Color.brown.opacity(0.35), radius: 5, x: 0, y: 3)
    }
}

struct BeverclanGameView: View {
    let spelers: [String]
    let doelRondes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var useLodgeCalculator: Bool = true
    @State private var lodges: [[Int?]] // 5 slots per speler: [0,1] boven, [2,3,4] onder
    @State private var activeSlot: (player: Int, slot: Int)? = nil
    @State private var directInputs: [String]
    @State private var historie: [BeverclanRoundRecord] = []

    @State private var showRulesSheet: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], doelRondes: Int = 4) {
        self.spelers = spelers
        self.doelRondes = doelRondes
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _lodges = State(initialValue: Array(repeating: Array(repeating: nil, count: 5), count: spelers.count))
        _directInputs = State(initialValue: Array(repeating: "", count: spelers.count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ronde \(huidigeRonde) van \(doelRondes)").font(.title2.bold())
                        Text("Hoogste totaal wint • 3 gelijke +15 • 4 gelijke +25 • 5 = Winst!")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(action: { finishGameNow(forcedWinner: nil) }) {
                        Label("Afronden", systemImage: "flag.checkered")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.brown.opacity(0.15))
                            .foregroundColor(.brown)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal)

                // Live lead indicator (HOOGSTE wint!)
                let pairs = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
                if totaalScores.contains(where: { $0 > 0 }) {
                    LiveGameLeadIndicatorView(playerScores: pairs, isLowestScoreWins: false)
                        .padding(.horizontal)
                }

                // Schakelaar: 5-kaarten burcht vs Directe punten
                Picker("Invoermodus", selection: $useLodgeCalculator) {
                    Text("🦫 5-Kaarten Burcht").tag(true)
                    Text("⚡️ Directe Punten").tag(false)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Spelers invoer
                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { pIdx in
                        let eval = evaluateBeverclanLodge(lodges[pIdx])
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(spelers[pIdx]).font(.headline)
                                    Text("Totaal: \(totaalScores[pIdx]) pt")
                                        .font(.caption.bold())
                                        .foregroundColor(.brown)
                                }
                                Spacer()
                                if useLodgeCalculator {
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("+\(eval.total) pt")
                                            .font(.headline)
                                            .foregroundColor(eval.isInstantWin ? .green : .primary)
                                        if let bLabel = eval.bonusLabel {
                                            Text(bLabel)
                                                .font(.caption2.bold())
                                                .foregroundColor(eval.isInstantWin ? .green : .orange)
                                        }
                                    }
                                }
                            }

                            if useLodgeCalculator {
                                // Piramide: 2 boven, 3 onder
                                VStack(spacing: 8) {
                                    HStack(spacing: 10) {
                                        lodgeSlotButton(player: pIdx, slot: 0)
                                        lodgeSlotButton(player: pIdx, slot: 1)
                                    }
                                    HStack(spacing: 10) {
                                        lodgeSlotButton(player: pIdx, slot: 2)
                                        lodgeSlotButton(player: pIdx, slot: 3)
                                        lodgeSlotButton(player: pIdx, slot: 4)
                                    }
                                }
                                .frame(maxWidth: .infinity)

                                // Compact 0..9 keypad wanneer een slot van deze speler actief is
                                if let active = activeSlot, active.player == pIdx {
                                    VStack(spacing: 6) {
                                        HStack {
                                            Text("Kies kaartwaarde (0–9) voor vak \(active.slot + 1):")
                                                .font(.caption2.bold())
                                                .foregroundColor(.brown)
                                            Spacer()
                                            Button("Wis") {
                                                lodges[pIdx][active.slot] = nil
                                            }
                                            .font(.caption2.bold())
                                            .foregroundColor(.red)
                                        }
                                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                                            ForEach(0...9, id: \.self) { val in
                                                Button(action: {
                                                    HapticManager.shared.light()
                                                    lodges[pIdx][active.slot] = val
                                                    // Automatisch naar volgende lege slot springen
                                                    if active.slot < 4 {
                                                        activeSlot = (pIdx, active.slot + 1)
                                                    } else {
                                                        activeSlot = nil
                                                    }
                                                }) {
                                                    Text("\(val)")
                                                        .font(.headline)
                                                        .frame(maxWidth: .infinity)
                                                        .padding(.vertical, 8)
                                                        .background(Color.brown.opacity(0.15))
                                                        .foregroundColor(.primary)
                                                        .cornerRadius(8)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                    .padding(10)
                                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                                    .cornerRadius(10)
                                }

                                if eval.isInstantWin {
                                    Button(action: {
                                        totaalScores[pIdx] += eval.total
                                        finishGameNow(forcedWinner: spelers[pIdx])
                                    }) {
                                        HStack {
                                            Image(systemName: "crown.fill")
                                            Text("5 Gelijke! \(spelers[pIdx]) wint DIRECT het hele spel!")
                                                .fontWeight(.bold)
                                        }
                                        .font(.caption)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color.green)
                                        .foregroundColor(.white)
                                        .cornerRadius(10)
                                    }
                                }
                            } else {
                                HStack {
                                    Text("Punten deze ronde (incl. bonus):")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Spacer()
                                    TextField("0", text: $directInputs[pIdx])
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.center)
                                        .frame(width: 82)
                                        .padding(.vertical, 6)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }
                }
                .padding(.horizontal)

                // Ronde opslaan knop
                Button(action: commitRound) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text(huidigeRonde >= doelRondes ? "Ronde \(huidigeRonde) opslaan & Eindstand 🏆" : "Ronde \(huidigeRonde) opslaan")
                            .fontWeight(.bold)
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.brown)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 12)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Beverclan")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) { Image(systemName: "book.circle").foregroundColor(.brown) }
                    Button(action: { showHistorySheet = true }) { Image(systemName: "clock.arrow.circlepath").foregroundColor(.brown) }
                    Button(action: { showPuntenWijzigenSheet = true }) { Image(systemName: "pencil.circle").foregroundColor(.brown) }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { BeverclanRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Beverclan Stand aanpassen",
                isLowestScoreWins: false
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Beverclan",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: false,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    private func lodgeSlotButton(player: Int, slot: Int) -> some View {
        let isSelected = activeSlot?.player == player && activeSlot?.slot == slot
        let val = lodges[player][slot]
        return Button(action: {
            HapticManager.shared.light()
            activeSlot = isSelected ? nil : (player, slot)
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(val != nil ? Color.brown.opacity(0.18) : Color(UIColor.tertiarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(isSelected ? Color.orange : Color.brown.opacity(0.35), lineWidth: isSelected ? 2.5 : 1)
                    )
                if let v = val {
                    Text("\(v)").font(.title3.bold()).foregroundColor(.primary)
                } else {
                    Text("?").font(.subheadline).foregroundColor(.secondary)
                }
            }
            .frame(width: 58, height: 48)
        }
        .buttonStyle(.plain)
    }

    private func commitRound() {
        HapticManager.shared.medium()
        var roundPts: [Int] = []
        var roundBonuses: [String] = []
        var instantWinner: String? = nil

        for i in spelers.indices {
            if useLodgeCalculator {
                let eval = evaluateBeverclanLodge(lodges[i])
                roundPts.append(eval.total)
                roundBonuses.append(eval.bonusLabel ?? "")
                if eval.isInstantWin { instantWinner = spelers[i] }
            } else {
                let pts = Int(directInputs[i].trimmingCharacters(in: .whitespaces)) ?? 0
                roundPts.append(pts)
                roundBonuses.append("")
            }
            totaalScores[i] += roundPts[i]
        }

        historie.append(BeverclanRoundRecord(id: huidigeRonde, points: roundPts, bonuses: roundBonuses))
        lodges = Array(repeating: Array(repeating: nil, count: 5), count: spelers.count)
        directInputs = Array(repeating: "", count: spelers.count)
        activeSlot = nil

        if let winner = instantWinner {
            finishGameNow(forcedWinner: winner)
            return
        }
        if huidigeRonde >= doelRondes {
            finishGameNow(forcedWinner: nil)
            return
        }
        huidigeRonde += 1
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = historie.popLast() else { return }
        for i in spelers.indices where i < last.points.count {
            totaalScores[i] = max(0, totaalScores[i] - last.points[i])
        }
        huidigeRonde = max(1, huidigeRonde - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func finishGameNow(forcedWinner: String?) {
        if let w = forcedWinner {
            winnaarNaam = w
        } else {
            let maxScore = totaalScores.max() ?? 0
            let winIdx = totaalScores.firstIndex(of: maxScore) ?? 0
            winnaarNaam = spelers[winIdx]
        }
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
        scoreManager.saveGame(
            gameName: "Beverclan",
            playerScores: detailed,
            winnerName: winnaarNaam,
            scoreProgression: scoreProgression
        )
        ActiveGameManager.shared.clearActiveGame()
        HapticManager.shared.success()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        lodges = Array(repeating: Array(repeating: nil, count: 5), count: spelers.count)
        directInputs = Array(repeating: "", count: spelers.count)
        historie = []
        activeSlot = nil
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in historie {
            for i in spelers.indices {
                running[i] += rec.points[i]
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.max(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Beverclan",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde)/\(doelRondes) • Leider: \(leader) (\(totaalScores[bestIdx]) pt)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "doelRondes": "\(doelRondes)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Beverclan",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") { huidigeRonde = max(1, r) }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count { totaalScores = parsed }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if historie.isEmpty {
                    Text("Nog geen afgeronde rondes.").foregroundColor(.secondary)
                } else {
                    ForEach(historie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ronde \(rec.id)").font(.headline)
                            Text(spelers.indices.map { i in
                                let b = rec.bonuses[i].isEmpty ? "" : " (\(rec.bonuses[i]))"
                                return "\(spelers[i]): +\(rec.points[i])\(b)"
                            }.joined(separator: " • "))
                            .font(.caption)
                            .foregroundColor(.secondary)
                        }
                    }
                    Section {
                        Button(role: .destructive) {
                            undoLastRound()
                            showHistorySheet = false
                        } label: {
                            Label("Laatste ronde ongedaan maken", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
            }
            .navigationTitle("Rondehistorie")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { showHistorySheet = false } }
            }
        }
    }
}

struct BeverclanRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Beverclan (999 Games)").font(.title2.bold())
                    Text("De grote broer van Beverbende! Let op: bij Beverclan wint juist de HOOGSTE score!").foregroundColor(.secondary)
                    Group {
                        Text("🦫 De Beverburcht").font(.headline)
                        Text("Elke speler heeft 5 gedekte kaarten in een piramide (3 onder, 2 boven) en mag er bij aanvang 2 bekijken. Via trekken, ruilen en speciale actiekaarten bouw je aan een zo waardevol mogelijke burcht.")
                        Text("🪵 Actiekaarten").font(.headline)
                        Text("Gebruik speciale kaarten om kaarten te bekijken, te wisselen met tegenstanders of je hele burcht te beschermen.")
                        Text("🏆 Puntentelling & Setbonussen").font(.headline)
                        Text("• Som van alle 5 kaarten (waarden 0 t/m 9)\n• 3 gelijke kaarten = +15 bonuspunten\n• 4 gelijke kaarten = +25 bonuspunten\n• 5 gelijke kaarten = DIRECTE WINST van het hele spel!\n\nOfficieel speel je evenveel rondes als er spelers zijn (bij 2 spelers: 4 rondes).")
                    }
                }
                .padding()
            }
            .navigationTitle("Spelregels Beverclan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}

// ============================================================================
// MARK: - 3. CODENAMES (White Goblin Games — Team Rood vs Team Blauw)
// ============================================================================

enum CodenamesTileType: Int, Codable {
    case red = 0
    case blue = 1
    case neutral = 2
    case assassin = 3

    var color: Color {
        switch self {
        case .red: return Color(red: 0.85, green: 0.19, blue: 0.22)
        case .blue: return Color(red: 0.14, green: 0.44, blue: 0.85)
        case .neutral: return Color(red: 0.80, green: 0.72, blue: 0.56)
        case .assassin: return Color(red: 0.13, green: 0.14, blue: 0.17)
        }
    }

    var label: String {
        switch self {
        case .red: return "R"
        case .blue: return "B"
        case .neutral: return "•"
        case .assassin: return "☠️"
        }
    }
}

enum CodenamesPlayMode: String, CaseIterable, Identifiable {
    case sleutelkaart = "Sleutelkaart & Scorebord"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

struct CodenamesRoundRecord: Identifiable {
    let id: Int
    let winnerIsRed: Bool
    let reason: String
}

struct CodenamesSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var teamRedName: String = "Team Rood"
    @State private var teamBlueName: String = "Team Blauw"
    @State private var redPlayers: [String] = []
    @State private var bluePlayers: [String] = []
    @State private var activeAssignRed: Bool = true
    @State private var showNewPlayerAlert: Bool = false
    @State private var newPlayerInput: String = ""

    @State private var playMode: CodenamesPlayMode = .sleutelkaart
    @State private var doelWins: Int = 2 // 0 = vrij
    @State private var timerSeconds: Int = 90 // 0 = uit
    @State private var showRulesSheet: Bool = false

    private let doelOpties: [(Int, String)] = [(1, "1 Potje"), (2, "Best of 3"), (3, "Best of 5"), (0, "Vrij")]
    private let timerOpties: [(Int, String)] = [(0, "Uit"), (60, "60s"), (90, "90s"), (120, "120s")]

    private var cleanRed: String {
        let t = teamRedName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "Team Rood" : t
    }
    private var cleanBlue: String {
        let t = teamBlueName.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "Team Blauw" : t
    }
    private var quickScoreRedLabel: String {
        redPlayers.isEmpty ? cleanRed : "\(cleanRed) (\(redPlayers.joined(separator: ", ")))"
    }
    private var quickScoreBlueLabel: String {
        bluePlayers.isEmpty ? cleanBlue : "\(cleanBlue) (\(bluePlayers.joined(separator: ", ")))"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    if UIImage(named: "Codenames") != nil {
                        Image("Codenames")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "magnifyingglass.circle.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.red)
                    }
                    Text("Codenames")
                        .font(.largeTitle.bold())
                    Text("White Goblin Games • 5×5 Sleutelkaart, zandloper & teamscorebord")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(CodenamesPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                // Bestaande spelers toewijzen aan Team Rood of Team Blauw
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Spelers kiezen").font(.headline)
                        Spacer()
                        Button(action: {
                            newPlayerInput = ""
                            showNewPlayerAlert = true
                        }) {
                            Label("Nieuwe speler", systemImage: "plus.circle.fill")
                                .font(.caption.bold())
                                .foregroundColor(activeAssignRed ? .red : .blue)
                        }
                    }

                    // 1-tik bestemming kiezen
                    HStack(spacing: 8) {
                        Button(action: { HapticManager.shared.light(); activeAssignRed = true }) {
                            HStack(spacing: 6) {
                                Circle().fill(Color.white).frame(width: 8, height: 8)
                                Text("Voeg toe aan \(cleanRed)")
                                    .font(.caption.bold())
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(activeAssignRed ? Color.red : Color.red.opacity(0.14))
                            .foregroundColor(activeAssignRed ? .white : .red)
                            .cornerRadius(10)
                        }
                        .buttonStyle(.plain)

                        Button(action: { HapticManager.shared.light(); activeAssignRed = false }) {
                            HStack(spacing: 6) {
                                Circle().fill(Color.white).frame(width: 8, height: 8)
                                Text("Voeg toe aan \(cleanBlue)")
                                    .font(.caption.bold())
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(!activeAssignRed ? Color.blue : Color.blue.opacity(0.14))
                            .foregroundColor(!activeAssignRed ? .white : .blue)
                            .cornerRadius(10)
                        }
                        .buttonStyle(.plain)
                    }

                    if scoreManager.savedPlayerNames.isEmpty {
                        Text("Nog geen opgeslagen spelers. Tik op '+ Nieuwe speler' om spelers toe te voegen.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(scoreManager.savedPlayerNames, id: \.self) { name in
                                    let inRed = redPlayers.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame })
                                    let inBlue = bluePlayers.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame })
                                    Button(action: { togglePlayer(name) }) {
                                        HStack(spacing: 5) {
                                            if inRed {
                                                Text("R")
                                                    .font(.system(size: 9, weight: .black))
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(Color.red)
                                                    .foregroundColor(.white)
                                                    .clipShape(Capsule())
                                            } else if inBlue {
                                                Text("B")
                                                    .font(.system(size: 9, weight: .black))
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 2)
                                                    .background(Color.blue)
                                                    .foregroundColor(.white)
                                                    .clipShape(Capsule())
                                            } else {
                                                Image(systemName: "person.fill")
                                                    .font(.system(size: 10))
                                                    .foregroundColor(.secondary)
                                            }
                                            Text(name)
                                                .font(.caption.bold())
                                                .foregroundColor(inRed ? .red : (inBlue ? .blue : .primary))
                                        }
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 7)
                                        .background(
                                            inRed ? Color.red.opacity(0.14)
                                            : (inBlue ? Color.blue.opacity(0.14) : Color(UIColor.secondarySystemGroupedBackground))
                                        )
                                        .cornerRadius(18)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18)
                                                .stroke(inRed ? Color.red : (inBlue ? Color.blue : Color.gray.opacity(0.25)), lineWidth: (inRed || inBlue) ? 1.5 : 1)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }

                    // Snelle acties: Teams schudden & Tafelschikking
                    let totalAssigned = redPlayers.count + bluePlayers.count
                    let seated = scoreManager.fetchTafelschikking()
                    if totalAssigned >= 2 || seated.count >= 2 {
                        HStack(spacing: 8) {
                            if totalAssigned >= 2 {
                                Button(action: shuffleAssignedTeams) {
                                    Label("Verdeel willekeurig", systemImage: "shuffle")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(.primary)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                            if seated.count >= 2 {
                                Button(action: { applyTafelschikking(seated) }) {
                                    Label("Uit Tafelschikking", systemImage: "person.3.sequence.fill")
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.green.opacity(0.14))
                                        .foregroundColor(.green)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal)

                // Teamkaarten met naam + gekozen spelers
                VStack(spacing: 12) {
                    teamEditorCard(
                        title: "Team Rood",
                        nameBinding: $teamRedName,
                        players: $redPlayers,
                        color: .red,
                        isActiveTarget: activeAssignRed,
                        onSelectTarget: { activeAssignRed = true }
                    )
                    teamEditorCard(
                        title: "Team Blauw",
                        nameBinding: $teamBlueName,
                        players: $bluePlayers,
                        color: .blue,
                        isActiveTarget: !activeAssignRed,
                        onSelectTarget: { activeAssignRed = false }
                    )
                }
                .padding(.horizontal)

                if playMode == .sleutelkaart {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Wedstrijdformaat").font(.headline)
                        HStack(spacing: 8) {
                            ForEach(doelOpties, id: \.0) { opt in
                                Button(action: { HapticManager.shared.light(); doelWins = opt.0 }) {
                                    Text(opt.1)
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(doelWins == opt.0 ? Color.red : Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(doelWins == opt.0 ? .white : .primary)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Zandloper / Beurttimer").font(.headline)
                        HStack(spacing: 8) {
                            ForEach(timerOpties, id: \.0) { opt in
                                Button(action: { HapticManager.shared.light(); timerSeconds = opt.0 }) {
                                    Text(opt.1)
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(timerSeconds == opt.0 ? Color.blue : Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(timerSeconds == opt.0 ? .white : .primary)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                Button(action: { showRulesSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill").foregroundColor(.red)
                        Text("Spelregels Codenames").font(.subheadline.bold()).foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                Group {
                    if playMode == .snelleEindscore {
                        NavigationLink(
                            destination: SnelleEindscoreGameView(
                                gameName: "Codenames",
                                spelers: [quickScoreRedLabel, quickScoreBlueLabel],
                                isLowestScoreWins: false
                            )
                        ) {
                            codenamesStartButton("Start Snelle Eindscore")
                        }
                    } else {
                        NavigationLink(
                            destination: CodenamesGameView(
                                teamRedName: cleanRed,
                                teamBlueName: cleanBlue,
                                redPlayers: redPlayers,
                                bluePlayers: bluePlayers,
                                doelWins: doelWins,
                                timerSeconds: timerSeconds
                            )
                        ) {
                            codenamesStartButton("Genereer Sleutelkaart 🕵️")
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Codenames")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { scoreManager.refresh() }
        .sheet(isPresented: $showRulesSheet) { CodenamesRulesSheet() }
        .alert("Nieuwe Speler Toevoegen", isPresented: $showNewPlayerAlert) {
            TextField("Naam speler", text: $newPlayerInput)
            Button("Voeg toe") {
                let trimmed = newPlayerInput.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    scoreManager.savePlayerName(trimmed)
                    if activeAssignRed {
                        bluePlayers.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
                        if !redPlayers.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                            redPlayers.append(trimmed)
                        }
                    } else {
                        redPlayers.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
                        if !bluePlayers.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
                            bluePlayers.append(trimmed)
                        }
                    }
                    newPlayerInput = ""
                }
            }
            Button("Annuleer", role: .cancel) {}
        }
    }

    private func togglePlayer(_ name: String) {
        HapticManager.shared.light()
        if activeAssignRed {
            if let idx = redPlayers.firstIndex(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                redPlayers.remove(at: idx)
            } else {
                bluePlayers.removeAll { $0.caseInsensitiveCompare(name) == .orderedSame }
                redPlayers.append(name)
            }
        } else {
            if let idx = bluePlayers.firstIndex(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                bluePlayers.remove(at: idx)
            } else {
                redPlayers.removeAll { $0.caseInsensitiveCompare(name) == .orderedSame }
                bluePlayers.append(name)
            }
        }
    }

    private func shuffleAssignedTeams() {
        HapticManager.shared.medium()
        let all = (redPlayers + bluePlayers).shuffled()
        let half = (all.count + 1) / 2
        redPlayers = Array(all.prefix(half))
        bluePlayers = Array(all.dropFirst(half))
    }

    private func applyTafelschikking(_ seated: [String]) {
        HapticManager.shared.light()
        redPlayers = seated.enumerated().compactMap { $0.offset % 2 == 0 ? $0.element : nil }
        bluePlayers = seated.enumerated().compactMap { $0.offset % 2 == 1 ? $0.element : nil }
    }

    private func teamEditorCard(
        title: String,
        nameBinding: Binding<String>,
        players: Binding<[String]>,
        color: Color,
        isActiveTarget: Bool,
        onSelectTarget: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 12, height: 12)
                TextField(title, text: nameBinding)
                    .font(.headline)
                Spacer()
                Text("\(players.wrappedValue.count) spelers")
                    .font(.caption.bold())
                    .foregroundColor(color)
            }

            if players.wrappedValue.isEmpty {
                Button(action: onSelectTarget) {
                    Text("Tik hierboven op spelers om ze in \(title) te zetten")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(players.wrappedValue, id: \.self) { p in
                            HStack(spacing: 4) {
                                Text(p).font(.caption.bold())
                                Button(action: {
                                    HapticManager.shared.light()
                                    players.wrappedValue.removeAll { $0 == p }
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundColor(color.opacity(0.8))
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(color.opacity(0.14))
                            .foregroundColor(color)
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(color.opacity(isActiveTarget ? 0.65 : 0.25), lineWidth: isActiveTarget ? 2 : 1)
        )
    }

    private func codenamesStartButton(_ title: String) -> some View {
        HStack {
            Image(systemName: "play.fill")
            Text(title).fontWeight(.bold)
        }
        .font(.headline)
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(
            LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)
        )
        .cornerRadius(14)
        .shadow(color: Color.blue.opacity(0.28), radius: 5, x: 0, y: 3)
    }
}

struct CodenamesGameView: View {
    let teamRedName: String
    let teamBlueName: String
    let redPlayers: [String]
    let bluePlayers: [String]
    let doelWins: Int
    let timerSeconds: Int

    init(
        teamRedName: String,
        teamBlueName: String,
        redPlayers: [String] = [],
        bluePlayers: [String] = [],
        doelWins: Int = 2,
        timerSeconds: Int = 90
    ) {
        self.teamRedName = teamRedName
        self.teamBlueName = teamBlueName
        self.redPlayers = redPlayers
        self.bluePlayers = bluePlayers
        self.doelWins = doelWins
        self.timerSeconds = timerSeconds
    }

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var redWins: Int = 0
    @State private var blueWins: Int = 0
    @State private var huidigPotje: Int = 1

    @State private var startTeamIsRed: Bool = Bool.random()
    @State private var boardTypes: [CodenamesTileType] = []
    @State private var revealed: [Bool] = Array(repeating: false, count: 25)
    @State private var showKeyColors: Bool = true

    @State private var remainingTime: Int = 90
    @State private var timerRunning: Bool = false
    @State private var timerCancellable = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    @State private var showAssassinDialog: Bool = false
    @State private var historie: [CodenamesRoundRecord] = []
    @State private var showRulesSheet: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    private var spelers: [String] { [teamRedName, teamBlueName] }
    private var totaalScores: [Int] { [redWins, blueWins] }

    private var redRemaining: Int {
        boardTypes.indices.filter { boardTypes[$0] == .red && !revealed[$0] }.count
    }
    private var blueRemaining: Int {
        boardTypes.indices.filter { boardTypes[$0] == .blue && !revealed[$0] }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Team Scorebord
                HStack(spacing: 12) {
                    teamScoreCard(name: teamRedName, players: redPlayers, wins: redWins, remaining: redRemaining, isStart: startTeamIsRed, color: .red)
                    teamScoreCard(name: teamBlueName, players: bluePlayers, wins: blueWins, remaining: blueRemaining, isStart: !startTeamIsRed, color: .blue)
                }
                .padding(.horizontal)

                // Start-team + privacy schakelaar
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(startTeamIsRed ? Color.red : Color.blue)
                            .frame(width: 10, height: 10)
                        Text("Potje \(huidigPotje) • \(startTeamIsRed ? teamRedName : teamBlueName) begint (9)")
                            .font(.caption.bold())
                    }
                    Spacer()
                    Button(action: {
                        HapticManager.shared.light()
                        showKeyColors.toggle()
                    }) {
                        Label(showKeyColors ? "Verberg" : "Toon", systemImage: showKeyColors ? "eye.slash.fill" : "eye.fill")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(showKeyColors ? Color.orange.opacity(0.18) : Color.green.opacity(0.18))
                            .foregroundColor(showKeyColors ? .orange : .green)
                            .clipShape(Capsule())
                    }
                }
                .padding(.horizontal)

                // 5x5 Spelleider Sleutelkaart
                VStack(spacing: 8) {
                    let cols = Array(repeating: GridItem(.flexible(), spacing: 8), count: 5)
                    LazyVGrid(columns: cols, spacing: 8) {
                        ForEach(0..<25, id: \.self) { idx in
                            let tileType = boardTypes.indices.contains(idx) ? boardTypes[idx] : .neutral
                            let isRev = revealed[idx]
                            let visibleColor: Color = (showKeyColors || isRev) ? tileType.color : Color(UIColor.tertiarySystemGroupedBackground)
                            Button(action: { tapTile(idx) }) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(visibleColor.opacity(isRev ? 0.35 : 0.95))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(isRev ? Color.white.opacity(0.6) : Color.black.opacity(0.12), lineWidth: isRev ? 2 : 1)
                                        )
                                    if isRev {
                                        Image(systemName: tileType == .assassin ? "xmark.octagon.fill" : "checkmark")
                                            .font(.title3.bold())
                                            .foregroundColor(tileType == .neutral ? .primary : tileType.color)
                                    } else if showKeyColors {
                                        Text(tileType.label)
                                            .font(.headline.bold())
                                            .foregroundColor(tileType == .neutral ? .black.opacity(0.65) : .white)
                                    } else {
                                        Text("\(idx + 1)")
                                            .font(.caption.bold())
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .aspectRatio(1, contentMode: .fit)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack {
                        Text("Tik een vakje aan zodra het geraden is")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(action: { generateNewKeyCard(flipStarter: false) }) {
                            Label("Nieuwe kaart", systemImage: "shuffle")
                                .font(.caption.bold())
                                .foregroundColor(.blue)
                        }
                    }
                }
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(startTeamIsRed ? Color.red.opacity(0.55) : Color.blue.opacity(0.55), lineWidth: 2.5)
                )
                .padding(.horizontal)

                // Optionele Zandloper / Beurttimer
                if timerSeconds > 0 {
                    HStack(spacing: 12) {
                        Image(systemName: "hourglass")
                            .font(.title3)
                            .foregroundColor(remainingTime <= 10 ? .red : .orange)
                        Text(formatTime(remainingTime))
                            .font(.title2.monospacedDigit().bold())
                            .foregroundColor(remainingTime <= 10 ? .red : .primary)
                        Spacer()
                        Button(action: {
                            HapticManager.shared.light()
                            if remainingTime == 0 { remainingTime = timerSeconds }
                            timerRunning.toggle()
                        }) {
                            Label(timerRunning ? "Pauze" : "Start", systemImage: timerRunning ? "pause.fill" : "play.fill")
                                .font(.caption.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(timerRunning ? Color.orange : Color.green)
                                .foregroundColor(.white)
                                .clipShape(Capsule())
                        }
                        Button(action: {
                            HapticManager.shared.light()
                            timerRunning = false
                            remainingTime = timerSeconds
                        }) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption.bold())
                                .padding(8)
                                .background(Color(UIColor.tertiarySystemGroupedBackground))
                                .clipShape(Circle())
                        }
                    }
                    .padding(12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }

                // Handmatige potje-winnaar knoppen
                VStack(alignment: .leading, spacing: 8) {
                    Text("Potje afronden").font(.headline)
                    HStack(spacing: 10) {
                        Button(action: { awardRoundWin(redWon: true, reason: "Alle rode agenten gevonden") }) {
                            VStack(spacing: 3) {
                                Text("🏆 \(teamRedName)")
                                    .font(.subheadline.bold())
                                Text("Wint potje (+1)")
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)

                        Button(action: { awardRoundWin(redWon: false, reason: "Alle blauwe agenten gevonden") }) {
                            VStack(spacing: 3) {
                                Text("🏆 \(teamBlueName)")
                                    .font(.subheadline.bold())
                                Text("Wint potje (+1)")
                                    .font(.caption2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }

                    Button(action: finishMatchNow) {
                        Label("Wedstrijd beëindigen & Uitslag opslaan", systemImage: "flag.checkered")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .foregroundColor(.primary)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 12)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Codenames")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) { Image(systemName: "book.circle").foregroundColor(.red) }
                    Button(action: { showHistorySheet = true }) { Image(systemName: "clock.arrow.circlepath").foregroundColor(.red) }
                    Button(action: { showPuntenWijzigenSheet = true }) { Image(systemName: "pencil.circle").foregroundColor(.red) }
                }
            }
        }
        .onReceive(timerCancellable) { _ in
            guard timerRunning else { return }
            if remainingTime > 0 {
                remainingTime -= 1
                if remainingTime == 0 {
                    timerRunning = false
                    HapticManager.shared.error()
                }
            }
        }
        .onAppear {
            if boardTypes.isEmpty {
                remainingTime = max(0, timerSeconds)
                generateNewKeyCard(flipStarter: false)
            }
            restoreDraftIfMatching()
            saveDraft()
        }
        .confirmationDialog("☠️ De Huurmoordenaar is geraakt!", isPresented: $showAssassinDialog, titleVisibility: .visible) {
            Button("\(teamRedName) raakte de huurmoordenaar → \(teamBlueName) wint!") {
                awardRoundWin(redWon: false, reason: "\(teamRedName) raakte de Huurmoordenaar ☠️")
            }
            Button("\(teamBlueName) raakte de huurmoordenaar → \(teamRedName) wint!") {
                awardRoundWin(redWon: true, reason: "\(teamBlueName) raakte de Huurmoordenaar ☠️")
            }
            Button("Annuleren (per ongeluk getikt)", role: .cancel) {
                if let aIdx = boardTypes.firstIndex(of: .assassin) {
                    revealed[aIdx] = false
                }
            }
        } message: {
            Text("Welk team heeft het zwarte huurmoordenaar-woord gekozen? De tegenstander wint dit potje direct!")
        }
        .sheet(isPresented: $showRulesSheet) { CodenamesRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Codenames Stand aanpassen",
                isLowestScoreWins: false
            ) { nieuweScores in
                if nieuweScores.count == 2 {
                    redWins = nieuweScores[0]
                    blueWins = nieuweScores[1]
                    saveDraft()
                }
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Codenames",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: false,
                scoreProgression: scoreProgression,
                onReset: { resetMatch() }
            )
        }
    }

    private func teamScoreCard(name: String, players: [String], wins: Int, remaining: Int, isStart: Bool, color: Color) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Text(name).font(.subheadline.bold()).lineLimit(1)
                if isStart {
                    Text("START")
                        .font(.system(size: 8, weight: .black))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(color)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }
            }
            if !players.isEmpty {
                Text(players.joined(separator: ", "))
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
            }
            Text("\(wins)")
                .font(.system(size: 34, weight: .black))
                .foregroundColor(color)
            Text("\(remaining) agenten over")
                .font(.caption.bold())
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.10))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(color.opacity(0.4), lineWidth: 1.5)
        )
    }

    private func generateNewKeyCard(flipStarter: Bool) {
        if flipStarter { startTeamIsRed.toggle() }
        var deck: [CodenamesTileType] = []
        deck.append(contentsOf: Array(repeating: .red, count: startTeamIsRed ? 9 : 8))
        deck.append(contentsOf: Array(repeating: .blue, count: startTeamIsRed ? 8 : 9))
        deck.append(contentsOf: Array(repeating: .neutral, count: 7))
        deck.append(.assassin)
        boardTypes = deck.shuffled()
        revealed = Array(repeating: false, count: 25)
        timerRunning = false
        remainingTime = timerSeconds
        HapticManager.shared.light()
    }

    private func tapTile(_ idx: Int) {
        guard boardTypes.indices.contains(idx) else { return }
        HapticManager.shared.light()
        revealed[idx].toggle()
        if revealed[idx] {
            let type = boardTypes[idx]
            if type == .assassin {
                HapticManager.shared.error()
                showAssassinDialog = true
            } else if redRemaining == 0 {
                awardRoundWin(redWon: true, reason: "Alle rode agenten gevonden!")
            } else if blueRemaining == 0 {
                awardRoundWin(redWon: false, reason: "Alle blauwe agenten gevonden!")
            }
        }
    }

    private func awardRoundWin(redWon: Bool, reason: String) {
        HapticManager.shared.success()
        if redWon { redWins += 1 } else { blueWins += 1 }
        historie.append(CodenamesRoundRecord(id: huidigPotje, winnerIsRed: redWon, reason: reason))

        if doelWins > 0 && (redWins >= doelWins || blueWins >= doelWins) {
            finishMatchNow()
            return
        }
        huidigPotje += 1
        generateNewKeyCard(flipStarter: true)
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = historie.popLast() else { return }
        if last.winnerIsRed { redWins = max(0, redWins - 1) } else { blueWins = max(0, blueWins - 1) }
        huidigPotje = max(1, huidigPotje - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func finishMatchNow() {
        timerRunning = false
        let redWon = redWins >= blueWins
        let winningPlayers = redWon ? redPlayers : bluePlayers
        let baseWinner = redWon ? teamRedName : teamBlueName
        winnaarNaam = winningPlayers.isEmpty ? baseWinner : "\(baseWinner) (\(winningPlayers.joined(separator: " & ")))"

        if !redPlayers.isEmpty || !bluePlayers.isEmpty {
            let finalRedPlayers = redPlayers.isEmpty ? [teamRedName] : redPlayers
            let finalBluePlayers = bluePlayers.isEmpty ? [teamBlueName] : bluePlayers
            scoreManager.saveTeamGame(
                gameName: "Codenames",
                teams: [
                    (teamName: teamRedName, playerNames: finalRedPlayers, score: redWins, isWinner: redWon),
                    (teamName: teamBlueName, playerNames: finalBluePlayers, score: blueWins, isWinner: !redWon)
                ],
                scoreProgression: scoreProgression
            )
        } else {
            let detailed = [
                (name: teamRedName, score: redWins),
                (name: teamBlueName, score: blueWins)
            ]
            scoreManager.saveGame(
                gameName: "Codenames",
                playerScores: detailed,
                winnerName: baseWinner,
                scoreProgression: scoreProgression
            )
        }
        ActiveGameManager.shared.clearActiveGame()
        HapticManager.shared.success()
        showWinnaarView = true
    }

    private func resetMatch() {
        redWins = 0
        blueWins = 0
        huidigPotje = 1
        historie = []
        showWinnaarView = false
        generateNewKeyCard(flipStarter: true)
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var r = 0, b = 0
        for rec in historie {
            if rec.winnerIsRed { r += 1 } else { b += 1 }
            pts.append(RoundScoreDataPoint(round: rec.id, playerName: teamRedName, cumulativeScore: r))
            pts.append(RoundScoreDataPoint(round: rec.id, playerName: teamBlueName, cumulativeScore: b))
        }
        return pts
    }

    private func formatTime(_ sec: Int) -> String {
        String(format: "%d:%02d", sec / 60, sec % 60)
    }

    private func saveDraft() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Codenames",
            playerNames: spelers,
            currentRound: huidigPotje,
            summary: "\(teamRedName) \(redWins) – \(blueWins) \(teamBlueName) • Potje \(huidigPotje)",
            state: [
                "huidigPotje": "\(huidigPotje)",
                "doelWins": "\(doelWins)",
                "timerSeconds": "\(timerSeconds)",
                "totaalScores": "\(redWins),\(blueWins)",
                "redPlayers": redPlayers.joined(separator: "|"),
                "bluePlayers": bluePlayers.joined(separator: "|")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Codenames",
              draft.playerNames == spelers else { return }
        if let p = Int(draft.stateData["huidigPotje"] ?? "") { huidigPotje = max(1, p) }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == 2 {
                redWins = parsed[0]
                blueWins = parsed[1]
            }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if historie.isEmpty {
                    Text("Nog geen afgeronde potjes.").foregroundColor(.secondary)
                } else {
                    ForEach(historie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Potje \(rec.id): \(rec.winnerIsRed ? "🔴 \(teamRedName)" : "🔵 \(teamBlueName)") wint")
                                .font(.headline)
                            Text(rec.reason)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    Section {
                        Button(role: .destructive) {
                            undoLastRound()
                            showHistorySheet = false
                        } label: {
                            Label("Laatste potje ongedaan maken", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
            }
            .navigationTitle("Potjeshistorie")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { showHistorySheet = false } }
            }
        }
    }
}

struct CodenamesRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Codenames").font(.title2.bold())
                    Text("Twee geheime spionageteams (Rood vs Blauw) proberen als eerste al hun eigen agenten op een 5×5 woordraster te vinden.").foregroundColor(.secondary)
                    Group {
                        Text("🕵️ Sleutelkaart").font(.headline)
                        Text("Alleen de twee spelleiders (Spymasters) zien de 5×5 sleutelkaart. Het beginnende team moet 9 agenten vinden, het andere team 8. Daarnaast zijn er 7 neutrale omstanders en 1 zwarte Huurmoordenaar.")
                        Text("🗣️ Hints geven").font(.headline)
                        Text("De spelleider geeft een hint van exact ÉÉN woord + ÉÉN getal (bijv. 'Oceaan 3'). Het team mag maximaal dit getal + 1 woorden aanwijzen.")
                        Text("☠️ Einde van het potje").font(.headline)
                        Text("• Eigen kleur geraakt? Ga door of stop vrijwillig.\n• Neutraal of andere kleur? Beurt direct voorbij.\n• Zwarte Huurmoordenaar aangewezen? Jouw team verliest het potje ONMIDDELLIJK!\n• Alle eigen agenten gevonden? Jouw team wint!")
                    }
                }
                .padding()
            }
            .navigationTitle("Spelregels Codenames")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}
