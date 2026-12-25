import SwiftUI

// ============================================================================
// MARK: - 1. JOKEREN (Klassiek Nederlands Jokeren / Rummy)
// ============================================================================

enum JokerenPlayMode: String, CaseIterable, Identifiable {
    case perRonde = "Per Ronde"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

enum JokerenEndMode: String, CaseIterable, Identifiable {
    case limiet = "Strafpuntenlimiet"
    case rondes = "Aantal rondes"
    case vrij = "Vrij spelen"
    var id: String { rawValue }
}

enum ClassicCardInputMode: String, CaseIterable, Identifiable {
    case kaarten = "Kaarten-teller"
    case direct = "Directe punten"
    var id: String { rawValue }
}

struct JokerenRoundRecord: Identifiable {
    let id: Int
    let roundScores: [Int]
    let outPlayerIndex: Int?
    let doubledHandOut: Bool
}

struct JokerenSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var playMode: JokerenPlayMode = .perRonde
    @State private var endMode: JokerenEndMode = .limiet
    @State private var strafLimiet: Int = 100
    @State private var doelRondes: Int = 7
    @State private var aasWaarde: Int = 15
    @State private var jokerWaarde: Int = 25
    @State private var showRulesSheet: Bool = false

    private let limietOpties = [100, 150, 200, 250]
    private let rondeOpties = [5, 7, 10]
    private let aasOpties = [10, 11, 15]
    private let jokerOpties = [25, 50]

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let trimmed = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Speler \(i + 1)" : trimmed
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                // Header
                VStack(spacing: 8) {
                    if UIImage(named: "Jokeren") != nil {
                        Image("Jokeren")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "suit.club.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.green)
                    }
                    Text("Jokeren")
                        .font(.largeTitle.bold())
                    Text("Klassiek kaartspel • Laagste strafscore wint")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                // Speelmodus
                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(JokerenPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                if playMode == .perRonde {
                    // Einde van het spel
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Einde van het spel").font(.headline)
                        Picker("Einde", selection: $endMode) {
                            ForEach(JokerenEndMode.allCases) { m in
                                Text(m.rawValue).tag(m)
                            }
                        }
                        .pickerStyle(.segmented)

                        if endMode == .limiet {
                            HStack(spacing: 8) {
                                ForEach(limietOpties, id: \.self) { opt in
                                    Button(action: { HapticManager.shared.light(); strafLimiet = opt }) {
                                        Text("\(opt) pt")
                                            .font(.subheadline.bold())
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(strafLimiet == opt ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                            .foregroundColor(strafLimiet == opt ? .white : .primary)
                                            .cornerRadius(10)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            Text("Spel eindigt zodra iemand \(strafLimiet) strafpunten bereikt. De speler met de laagste score wint.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else if endMode == .rondes {
                            HStack(spacing: 8) {
                                ForEach(rondeOpties, id: \.self) { opt in
                                    Button(action: { HapticManager.shared.light(); doelRondes = opt }) {
                                        Text("\(opt) rondes")
                                            .font(.subheadline.bold())
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(doelRondes == opt ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                            .foregroundColor(doelRondes == opt ? .white : .primary)
                                            .cornerRadius(10)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)

                    // Kaartwaarden (huisregels)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Kaartwaarden (huisregels)").font(.headline)
                        HStack {
                            Text("Aas waarde:")
                                .font(.subheadline)
                            Spacer()
                            ForEach(aasOpties, id: \.self) { v in
                                Button(action: { HapticManager.shared.light(); aasWaarde = v }) {
                                    Text("\(v) pt")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(aasWaarde == v ? Color.green : Color.gray.opacity(0.16))
                                        .foregroundColor(aasWaarde == v ? .white : .primary)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        HStack {
                            Text("Joker waarde:")
                                .font(.subheadline)
                            Spacer()
                            ForEach(jokerOpties, id: \.self) { v in
                                Button(action: { HapticManager.shared.light(); jokerWaarde = v }) {
                                    Text("\(v) pt")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(jokerWaarde == v ? Color.green : Color.gray.opacity(0.16))
                                        .foregroundColor(jokerWaarde == v ? .white : .primary)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text("2 t/m 10 = eigen waarde • Boer/Vrouw/Heer = 10 pt")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }

                // Aantal spelers
                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 8) {
                        ForEach(2...6, id: \.self) { n in
                            Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)

                // Spelers invoeren
                VStack(alignment: .leading, spacing: 10) {
                    Text("Spelers").font(.headline)
                    SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers)
                    ForEach(0..<aantalSpelers, id: \.self) { idx in
                        TextField("Speler \(idx + 1)", text: $spelers[idx])
                            .textFieldStyle(.roundedBorder)
                    }
                }
                .padding(.horizontal)

                // Spelregels knop
                Button(action: { showRulesSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill").foregroundColor(.green)
                        Text("Spelregels & Puntentelling Jokeren").font(.subheadline.bold()).foregroundColor(.primary)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                // Startknop
                Group {
                    if playMode == .snelleEindscore {
                        NavigationLink(
                            destination: SnelleEindscoreGameView(
                                gameName: "Jokeren",
                                spelers: activePlayerNames,
                                isLowestScoreWins: true
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Snelle Eindscore", color: .green)
                        }
                    } else {
                        NavigationLink(
                            destination: JokerenGameView(
                                spelers: activePlayerNames,
                                endMode: endMode,
                                strafLimiet: strafLimiet,
                                doelRondes: doelRondes,
                                aasWaarde: aasWaarde,
                                jokerWaarde: jokerWaarde
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Jokeren", color: .green)
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Jokeren")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { JokerenRulesSheet() }
    }
}

struct JokerenGameView: View {
    let spelers: [String]
    let endMode: JokerenEndMode
    let strafLimiet: Int
    let doelRondes: Int
    let aasWaarde: Int
    let jokerWaarde: Int

    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var roundPoints: [Int]
    @State private var cardLogs: [[String]]
    @State private var outPlayerIndex: Int? = nil
    @State private var doubledHandOut: Bool = false
    @State private var selectedPlayerIdx: Int = 0
    @State private var inputMode: ClassicCardInputMode = .kaarten
    @State private var rondeHistorie: [JokerenRoundRecord] = []

    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(
        spelers: [String],
        endMode: JokerenEndMode = .limiet,
        strafLimiet: Int = 100,
        doelRondes: Int = 7,
        aasWaarde: Int = 15,
        jokerWaarde: Int = 25
    ) {
        self.spelers = spelers
        self.endMode = endMode
        self.strafLimiet = strafLimiet
        self.doelRondes = doelRondes
        self.aasWaarde = aasWaarde
        self.jokerWaarde = jokerWaarde
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _roundPoints = State(initialValue: Array(repeating: 0, count: spelers.count))
        _cardLogs = State(initialValue: Array(repeating: [], count: spelers.count))
    }

    private func effectiveRoundScore(for idx: Int) -> Int {
        if outPlayerIndex == idx { return 0 }
        let base = max(0, roundPoints[idx])
        return doubledHandOut ? base * 2 : base
    }

    private var livePlayerScores: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[$0]) }
    }

    private var subtitleText: String {
        switch endMode {
        case .limiet: return "Limiet: \(strafLimiet) pt • Laagste score wint"
        case .rondes: return "Ronde \(huidigeRonde) van \(doelRondes) • Laagste score wint"
        case .vrij: return "Vrij spelen • Laagste score wint"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Header banner
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ronde \(huidigeRonde)").font(.title2.bold())
                        Text(subtitleText).font(.caption).foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(action: beëindigSpelNu) {
                        Text("Beëindig")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.14))
                            .foregroundColor(.red)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal)

                LiveGameLeadIndicatorView(playerScores: livePlayerScores, isLowestScoreWins: true)
                    .padding(.horizontal)

                // In 1x uit (x2 bonus)
                Toggle(isOn: $doubledHandOut) {
                    HStack(spacing: 8) {
                        Image(systemName: "bolt.circle.fill").foregroundColor(.orange)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("In één keer uit (×2 strafpunten)")
                                .font(.subheadline.bold())
                            Text("Strafpunten van alle andere spelers tellen dubbel")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .tint(.orange)
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .padding(.horizontal)

                // Spelersstrip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(spelers.indices, id: \.self) { idx in
                            let isSelected = selectedPlayerIdx == idx
                            let eff = effectiveRoundScore(for: idx)
                            let isOut = outPlayerIndex == idx
                            Button(action: {
                                HapticManager.shared.light()
                                selectedPlayerIdx = idx
                            }) {
                                VStack(spacing: 4) {
                                    HStack(spacing: 4) {
                                        Text(spelers[idx])
                                            .font(.subheadline.bold())
                                            .lineLimit(1)
                                        if isOut {
                                            Text("UIT").font(.caption2.bold())
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 1)
                                                .background(Color.green)
                                                .foregroundColor(.white)
                                                .cornerRadius(4)
                                        }
                                    }
                                    Text("\(totaalScores[idx]) pt")
                                        .font(.title3.bold())
                                        .foregroundColor(isSelected ? .white : .primary)
                                    Text(isOut ? "0 pt (uit)" : "+\(eff) pt")
                                        .font(.caption.bold())
                                        .foregroundColor(isSelected ? .white.opacity(0.9) : (isOut ? .green : .orange))
                                }
                                .frame(minWidth: 102)
                                .padding(.vertical, 10)
                                .padding(.horizontal, 12)
                                .background(isSelected ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(isSelected ? Color.green : Color.gray.opacity(0.2), lineWidth: 1.5)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                // Invoermodus picker
                Picker("Invoer", selection: $inputMode) {
                    ForEach(ClassicCardInputMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Geselecteerde speler invoerkaart
                if spelers.indices.contains(selectedPlayerIdx) {
                    playerEntryCard(for: selectedPlayerIdx)
                }

                // Ronde opslaan knop
                Button(action: rondRondeAf) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Ronde \(huidigeRonde) opslaan")
                            .fontWeight(.bold)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.green)
                    .cornerRadius(14)
                    .shadow(color: Color.green.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Jokeren")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.circle").foregroundColor(.green)
                    }
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(.green)
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Image(systemName: "pencil.circle").foregroundColor(.green)
                    }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { JokerenRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Jokeren Stand Wijzigen",
                isLowestScoreWins: true
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Jokeren",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: true,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    @ViewBuilder
    private func playerEntryCard(for idx: Int) -> some View {
        let isOut = outPlayerIndex == idx
        let eff = effectiveRoundScore(for: idx)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelers[idx]).font(.title3.bold())
                    Text(isOut ? "Uitgegaan deze ronde! (0 strafpunten)" : "Strafpunten deze ronde: +\(eff) pt\(doubledHandOut ? " (×2)" : "")")
                        .font(.caption)
                        .foregroundColor(isOut ? .green : .secondary)
                }
                Spacer()
                Button(action: {
                    HapticManager.shared.medium()
                    if outPlayerIndex == idx {
                        outPlayerIndex = nil
                    } else {
                        outPlayerIndex = idx
                        roundPoints[idx] = 0
                        cardLogs[idx] = []
                    }
                }) {
                    Label(isOut ? "Uit! ✓" : "Uit (0 pt)", systemImage: isOut ? "checkmark.circle.fill" : "flag.checkered")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isOut ? Color.green : Color.green.opacity(0.15))
                        .foregroundColor(isOut ? .white : .green)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }

            if !isOut {
                if inputMode == .kaarten {
                    // Snelle kaartenknoppen
                    let cardButtons: [(label: String, value: Int, color: Color)] = [
                        ("2", 2, .blue), ("3", 3, .blue), ("4", 4, .blue), ("5", 5, .blue), ("6", 6, .blue),
                        ("7", 7, .blue), ("8", 8, .blue), ("9", 9, .blue), ("10", 10, .indigo),
                        ("B/V/H (+10)", 10, .purple), ("Aas (+\(aasWaarde))", aasWaarde, .orange), ("🃏 Joker (+\(jokerWaarde))", jokerWaarde, .red)
                    ]

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(cardButtons, id: \.label) { btn in
                            Button(action: {
                                HapticManager.shared.light()
                                roundPoints[idx] += btn.value
                                cardLogs[idx].append(btn.label.components(separatedBy: " ").first ?? btn.label)
                            }) {
                                Text(btn.label)
                                    .font(.subheadline.bold())
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(btn.color.opacity(0.14))
                                    .foregroundColor(btn.color)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !cardLogs[idx].isEmpty {
                        HStack {
                            Text("Geteld: \(cardLogs[idx].joined(separator: ", "))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                            Spacer()
                            Button("Wis") {
                                HapticManager.shared.light()
                                roundPoints[idx] = 0
                                cardLogs[idx] = []
                            }
                            .font(.caption.bold())
                            .foregroundColor(.red)
                        }
                    }
                } else {
                    // Directe invoer
                    HStack(spacing: 8) {
                        ForEach([-10, -5, -1, 1, 5, 10, 25], id: \.self) { delta in
                            Button(action: {
                                HapticManager.shared.light()
                                roundPoints[idx] = max(0, roundPoints[idx] + delta)
                            }) {
                                Text(delta > 0 ? "+\(delta)" : "\(delta)")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(delta < 0 ? Color.red.opacity(0.14) : Color.green.opacity(0.14))
                                    .foregroundColor(delta < 0 ? .red : .green)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        Text("Strafpunten hand:")
                            .font(.subheadline)
                        Spacer()
                        TextField("0", value: $roundPoints[idx], format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }

            // Volgende speler snelknop
            if spelers.count > 1 {
                HStack {
                    Spacer()
                    Button(action: {
                        HapticManager.shared.light()
                        selectedPlayerIdx = (idx + 1) % spelers.count
                    }) {
                        Label("Volgende speler (\(spelers[(idx + 1) % spelers.count]))", systemImage: "arrow.right.circle.fill")
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private func rondRondeAf() {
        HapticManager.shared.medium()
        let scoresThisRound = spelers.indices.map { effectiveRoundScore(for: $0) }
        for i in spelers.indices {
            totaalScores[i] += scoresThisRound[i]
        }
        rondeHistorie.append(
            JokerenRoundRecord(
                id: huidigeRonde,
                roundScores: scoresThisRound,
                outPlayerIndex: outPlayerIndex,
                doubledHandOut: doubledHandOut
            )
        )

        let reachedLimit = (endMode == .limiet) && (totaalScores.max() ?? 0) >= strafLimiet
        let reachedRounds = (endMode == .rondes) && huidigeRonde >= doelRondes

        if reachedLimit || reachedRounds {
            beëindigSpelNu()
            return
        }

        huidigeRonde += 1
        roundPoints = Array(repeating: 0, count: spelers.count)
        cardLogs = Array(repeating: [], count: spelers.count)
        outPlayerIndex = nil
        doubledHandOut = false
        selectedPlayerIdx = 0
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = rondeHistorie.popLast() else { return }
        for i in spelers.indices where last.roundScores.indices.contains(i) {
            totaalScores[i] = max(0, totaalScores[i] - last.roundScores[i])
        }
        huidigeRonde = max(1, huidigeRonde - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func beëindigSpelNu() {
        let bestScore = totaalScores.min() ?? 0
        let winIdx = totaalScores.firstIndex(of: bestScore) ?? 0
        winnaarNaam = spelers[winIdx]
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
        scoreManager.saveGame(
            gameName: "Jokeren",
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
        roundPoints = Array(repeating: 0, count: spelers.count)
        cardLogs = Array(repeating: [], count: spelers.count)
        outPlayerIndex = nil
        doubledHandOut = false
        rondeHistorie = []
        selectedPlayerIdx = 0
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts: [RoundScoreDataPoint] = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in rondeHistorie {
            for i in spelers.indices {
                running[i] += rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.min(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        let leaderScore = totaalScores.indices.contains(bestIdx) ? totaalScores[bestIdx] : 0
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Jokeren",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde) • Leider: \(leader) (\(leaderScore) pt)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "endMode": endMode.rawValue,
                "strafLimiet": "\(strafLimiet)",
                "doelRondes": "\(doelRondes)",
                "aasWaarde": "\(aasWaarde)",
                "jokerWaarde": "\(jokerWaarde)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Jokeren",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") {
            huidigeRonde = max(1, r)
        }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count {
                totaalScores = parsed
            }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if rondeHistorie.isEmpty {
                    Text("Nog geen afgeronde rondes.").foregroundColor(.secondary)
                } else {
                    ForEach(rondeHistorie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Ronde \(rec.id)").font(.headline)
                                if rec.doubledHandOut {
                                    Text("×2 in 1× uit")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.orange.opacity(0.2))
                                        .foregroundColor(.orange)
                                        .cornerRadius(6)
                                }
                            }
                            ForEach(spelers.indices, id: \.self) { i in
                                HStack {
                                    Text(spelers[i])
                                    if rec.outPlayerIndex == i {
                                        Text("(Uit!)").font(.caption).foregroundColor(.green)
                                    }
                                    Spacer()
                                    Text("+\(rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0) pt")
                                        .font(.subheadline.bold())
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    Section {
                        Button(role: .destructive, action: {
                            undoLastRound()
                            showHistorySheet = false
                        }) {
                            Label("Laatste ronde ongedaan maken", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
            }
            .navigationTitle("Rondehistorie Jokeren")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sluit") { showHistorySheet = false }
                }
            }
        }
    }
}

struct JokerenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Doel van het spel") {
                    Text("Speel al je kaarten weg door setjes (3 of 4 dezelfde waarde) of straatjes (3+ opeenvolgende kaarten van dezelfde kleur) op tafel te leggen. Wie als eerste uit is krijgt 0 strafpunten!")
                }
                Section("Puntentelling overgebleven handkaarten") {
                    Text("• 2 t/m 10: eigen kaartwaarde (2–10 pt)")
                    Text("• Boer, Vrouw, Heer: 10 punten")
                    Text("• Aas: 15 punten (of 10/11 pt naar keuze)")
                    Text("• Joker: 25 punten (of 50 pt naar keuze)")
                    Text("• In één keer uit: strafpunten van andere spelers tellen dubbel (×2)!")
                }
                Section("Winnaar") {
                    Text("Zodra een speler de afgesproken limiet (bijv. 100 pt) bereikt — of na het afgesproken aantal rondes — wint de speler met de laagste totaalscore.")
                }
            }
            .navigationTitle("Spelregels Jokeren")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}

// ============================================================================
// MARK: - 2. AMERIKAANS JOKEREN (Contract Jokeren — 7 of 10 Rondes)
// ============================================================================

enum AmerikaansJokerenVariant: String, CaseIterable, Identifiable {
    case zevenRondes = "7 Rondes (Klassiek)"
    case tienRondes = "10 Rondes (Uitgebreid)"
    case vrij = "Vrij spelen"
    var id: String { rawValue }

    var contracts: [String] {
        switch self {
        case .zevenRondes:
            return [
                "2× drietal",
                "1× drietal + 1× straat van 4",
                "2× straat van 4",
                "3× drietal",
                "2× drietal + 1× straat van 4",
                "1× drietal + 2× straat van 4",
                "3× straat van 4 (of straat van 7)"
            ]
        case .tienRondes:
            return [
                "2× drietal",
                "1× drietal + 1× straat van 4",
                "2× straat van 4",
                "3× drietal",
                "2× drietal + 1× straat van 4",
                "1× drietal + 2× straat van 4",
                "3× straat van 4",
                "1× viertal + 1× straat van 4",
                "2× viertal",
                "1× straat van 7 (in één keer uit)"
            ]
        case .vrij:
            return []
        }
    }
}

struct AmerikaansJokerenRoundRecord: Identifiable {
    let id: Int
    let contract: String
    let roundScores: [Int]
    let outPlayerIndex: Int?
}

struct AmerikaansJokerenSetupView: View {
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 8)
    @State private var playMode: JokerenPlayMode = .perRonde
    @State private var variant: AmerikaansJokerenVariant = .zevenRondes
    @State private var jokerWaarde: Int = 25
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let trimmed = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Speler \(i + 1)" : trimmed
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    if UIImage(named: "AmerikaansJokeren") != nil {
                        Image("AmerikaansJokeren")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "star.circle.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.indigo)
                    }
                    Text("Amerikaans Jokeren")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                    Text("Vaste ronde-opdrachten • Laagste strafscore wint")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(JokerenPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                if playMode == .perRonde {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ronde-opdrachten (Contracten)").font(.headline)
                        ForEach(AmerikaansJokerenVariant.allCases) { v in
                            Button(action: { HapticManager.shared.light(); variant = v }) {
                                HStack {
                                    Image(systemName: variant == v ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(variant == v ? .indigo : .secondary)
                                    Text(v.rawValue).font(.subheadline.bold())
                                    Spacer()
                                }
                                .padding(10)
                                .background(variant == v ? Color.indigo.opacity(0.14) : Color(UIColor.tertiarySystemGroupedBackground))
                                .foregroundColor(.primary)
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }

                        HStack {
                            Text("Joker waarde:")
                                .font(.subheadline)
                            Spacer()
                            ForEach([25, 50], id: \.self) { val in
                                Button(action: { HapticManager.shared.light(); jokerWaarde = val }) {
                                    Text("\(val) pt")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(jokerWaarde == val ? Color.indigo : Color.gray.opacity(0.16))
                                        .foregroundColor(jokerWaarde == val ? .white : .primary)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text("2–9 = 5 pt • 10/B/V/H = 10 pt • Aas = 15 pt • 2 (wild) = 20 pt")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }

                // Aantal spelers
                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 6) {
                        ForEach(2...8, id: \.self) { n in
                            Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                Text("\(n)")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)

                // Spelers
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
                        Image(systemName: "book.fill").foregroundColor(.indigo)
                        Text("Spelregels & Contracten Amerikaans Jokeren").font(.subheadline.bold()).foregroundColor(.primary)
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
                                gameName: "Amerikaans Jokeren",
                                spelers: activePlayerNames,
                                isLowestScoreWins: true
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Snelle Eindscore", color: .indigo)
                        }
                    } else {
                        NavigationLink(
                            destination: AmerikaansJokerenGameView(
                                spelers: activePlayerNames,
                                variant: variant,
                                jokerWaarde: jokerWaarde
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Amerikaans Jokeren", color: .indigo)
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Amerikaans Jokeren")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { AmerikaansJokerenRulesSheet(variant: variant) }
    }
}

struct AmerikaansJokerenGameView: View {
    let spelers: [String]
    let variant: AmerikaansJokerenVariant
    let jokerWaarde: Int

    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var roundPoints: [Int]
    @State private var cardLogs: [[String]]
    @State private var outPlayerIndex: Int? = nil
    @State private var selectedPlayerIdx: Int = 0
    @State private var inputMode: ClassicCardInputMode = .kaarten
    @State private var rondeHistorie: [AmerikaansJokerenRoundRecord] = []

    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(
        spelers: [String],
        variant: AmerikaansJokerenVariant = .zevenRondes,
        jokerWaarde: Int = 25
    ) {
        self.spelers = spelers
        self.variant = variant
        self.jokerWaarde = jokerWaarde
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _roundPoints = State(initialValue: Array(repeating: 0, count: spelers.count))
        _cardLogs = State(initialValue: Array(repeating: [], count: spelers.count))
    }

    private var currentContract: String {
        let list = variant.contracts
        guard !list.isEmpty else { return "Vrije ronde" }
        let idx = min(max(0, huidigeRonde - 1), list.count - 1)
        return list[idx]
    }

    private var totalRoundsLabel: String {
        variant.contracts.isEmpty ? "Ronde \(huidigeRonde)" : "Ronde \(huidigeRonde) van \(variant.contracts.count)"
    }

    private var livePlayerScores: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[$0]) }
    }

    private func effectiveRoundScore(for idx: Int) -> Int {
        if outPlayerIndex == idx { return 0 }
        return roundPoints[idx]
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Ronde & Contract Banner
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(totalRoundsLabel).font(.title2.bold())
                            Text("Laagste totaalscore wint").font(.caption).foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: beëindigSpelNu) {
                            Text("Beëindig")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.red.opacity(0.14))
                                .foregroundColor(.red)
                                .cornerRadius(8)
                        }
                    }

                    if !variant.contracts.isEmpty {
                        HStack(spacing: 10) {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                            VStack(alignment: .leading, spacing: 1) {
                                Text("Opdracht deze ronde:")
                                    .font(.caption.bold())
                                    .foregroundColor(.white.opacity(0.85))
                                Text(currentContract)
                                    .font(.headline.bold())
                                    .foregroundColor(.white)
                            }
                            Spacer()
                            Button(action: { showRulesSheet = true }) {
                                Text("Alle rondes")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(Color.white.opacity(0.2))
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                        }
                        .padding(12)
                        .background(
                            LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .leading, endPoint: .trailing)
                        )
                        .cornerRadius(14)
                    }
                }
                .padding(.horizontal)

                LiveGameLeadIndicatorView(playerScores: livePlayerScores, isLowestScoreWins: true)
                    .padding(.horizontal)

                // Spelersstrip
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(spelers.indices, id: \.self) { idx in
                            let isSelected = selectedPlayerIdx == idx
                            let eff = effectiveRoundScore(for: idx)
                            let isOut = outPlayerIndex == idx
                            Button(action: {
                                HapticManager.shared.light()
                                selectedPlayerIdx = idx
                            }) {
                                VStack(spacing: 4) {
                                    HStack(spacing: 4) {
                                        Text(spelers[idx]).font(.subheadline.bold()).lineLimit(1)
                                        if isOut {
                                            Text("UIT").font(.caption2.bold())
                                                .padding(.horizontal, 4)
                                                .padding(.vertical, 1)
                                                .background(Color.green)
                                                .foregroundColor(.white)
                                                .cornerRadius(4)
                                        }
                                    }
                                    Text("\(totaalScores[idx]) pt").font(.title3.bold())
                                    Text(isOut ? "0 pt (uit)" : (eff >= 0 ? "+\(eff) pt" : "\(eff) pt"))
                                        .font(.caption.bold())
                                        .foregroundColor(isSelected ? .white.opacity(0.9) : (isOut ? .green : .orange))
                                }
                                .frame(minWidth: 102)
                                .padding(.vertical, 10)
                                .padding(.horizontal, 12)
                                .background(isSelected ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 14)
                                        .stroke(isSelected ? Color.indigo : Color.gray.opacity(0.2), lineWidth: 1.5)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                Picker("Invoer", selection: $inputMode) {
                    ForEach(ClassicCardInputMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if spelers.indices.contains(selectedPlayerIdx) {
                    playerEntryCard(for: selectedPlayerIdx)
                }

                Button(action: rondRondeAf) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text(variant.contracts.count == huidigeRonde ? "Laatste ronde opslaan & Winnaar" : "Ronde \(huidigeRonde) opslaan")
                            .fontWeight(.bold)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.indigo)
                    .cornerRadius(14)
                    .shadow(color: Color.indigo.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Amerikaans Jokeren")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.circle").foregroundColor(.indigo)
                    }
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(.indigo)
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Image(systemName: "pencil.circle").foregroundColor(.indigo)
                    }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { AmerikaansJokerenRulesSheet(variant: variant) }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Amerikaans Jokeren Stand",
                isLowestScoreWins: true
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Amerikaans Jokeren",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: true,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    @ViewBuilder
    private func playerEntryCard(for idx: Int) -> some View {
        let isOut = outPlayerIndex == idx
        let eff = effectiveRoundScore(for: idx)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelers[idx]).font(.title3.bold())
                    Text(isOut ? "Uitgegaan! (0 strafpunten)" : "Strafpunten deze ronde: \(eff >= 0 ? "+\(eff)" : "\(eff)") pt")
                        .font(.caption)
                        .foregroundColor(isOut ? .green : .secondary)
                }
                Spacer()
                Button(action: {
                    HapticManager.shared.medium()
                    if outPlayerIndex == idx {
                        outPlayerIndex = nil
                    } else {
                        outPlayerIndex = idx
                        roundPoints[idx] = 0
                        cardLogs[idx] = []
                    }
                }) {
                    Label(isOut ? "Uit! ✓" : "Uit (0 pt)", systemImage: isOut ? "checkmark.circle.fill" : "flag.checkered")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isOut ? Color.green : Color.green.opacity(0.15))
                        .foregroundColor(isOut ? .white : .green)
                        .cornerRadius(10)
                }
                .buttonStyle(.plain)
            }

            if !isOut {
                if inputMode == .kaarten {
                    let buttons: [(label: String, sub: String, value: Int, color: Color)] = [
                        ("3 t/m 9", "+5 pt", 5, .blue),
                        ("10 / B / V / H", "+10 pt", 10, .indigo),
                        ("Aas", "+15 pt", 15, .orange),
                        ("2 (Wild)", "+20 pt", 20, .purple),
                        ("🃏 Joker", "+\(jokerWaarde) pt", jokerWaarde, .red),
                        ("Niet uitgelegd", "+50 pt", 50, .pink)
                    ]

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(buttons, id: \.label) { btn in
                            Button(action: {
                                HapticManager.shared.light()
                                roundPoints[idx] += btn.value
                                cardLogs[idx].append("\(btn.label) (\(btn.sub))")
                            }) {
                                VStack(spacing: 2) {
                                    Text(btn.label).font(.subheadline.bold())
                                    Text(btn.sub).font(.caption).opacity(0.85)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(btn.color.opacity(0.14))
                                .foregroundColor(btn.color)
                                .cornerRadius(12)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !cardLogs[idx].isEmpty {
                        HStack {
                            Text("Geteld (\(cardLogs[idx].count)x): \(cardLogs[idx].suffix(4).joined(separator: ", "))")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                            Spacer()
                            Button("Wis") {
                                HapticManager.shared.light()
                                roundPoints[idx] = 0
                                cardLogs[idx] = []
                            }
                            .font(.caption.bold())
                            .foregroundColor(.red)
                        }
                    }
                } else {
                    HStack(spacing: 6) {
                        ForEach([-25, -10, -5, 5, 10, 25, 50], id: \.self) { delta in
                            Button(action: {
                                HapticManager.shared.light()
                                roundPoints[idx] += delta
                            }) {
                                Text(delta > 0 ? "+\(delta)" : "\(delta)")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(delta < 0 ? Color.red.opacity(0.14) : Color.indigo.opacity(0.14))
                                    .foregroundColor(delta < 0 ? .red : .indigo)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    HStack {
                        Text("Rondescore:")
                            .font(.subheadline)
                        Spacer()
                        TextField("0", value: $roundPoints[idx], format: .number)
                            .keyboardType(.numbersAndPunctuation)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 90)
                            .textFieldStyle(.roundedBorder)
                    }
                }
            }

            if spelers.count > 1 {
                HStack {
                    Spacer()
                    Button(action: {
                        HapticManager.shared.light()
                        selectedPlayerIdx = (idx + 1) % spelers.count
                    }) {
                        Label("Volgende speler (\(spelers[(idx + 1) % spelers.count]))", systemImage: "arrow.right.circle.fill")
                            .font(.caption.bold())
                            .foregroundColor(.indigo)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private func rondRondeAf() {
        HapticManager.shared.medium()
        let scoresThisRound = spelers.indices.map { effectiveRoundScore(for: $0) }
        for i in spelers.indices {
            totaalScores[i] += scoresThisRound[i]
        }
        rondeHistorie.append(
            AmerikaansJokerenRoundRecord(
                id: huidigeRonde,
                contract: currentContract,
                roundScores: scoresThisRound,
                outPlayerIndex: outPlayerIndex
            )
        )

        if !variant.contracts.isEmpty && huidigeRonde >= variant.contracts.count {
            beëindigSpelNu()
            return
        }

        huidigeRonde += 1
        roundPoints = Array(repeating: 0, count: spelers.count)
        cardLogs = Array(repeating: [], count: spelers.count)
        outPlayerIndex = nil
        selectedPlayerIdx = 0
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = rondeHistorie.popLast() else { return }
        for i in spelers.indices where last.roundScores.indices.contains(i) {
            totaalScores[i] -= last.roundScores[i]
        }
        huidigeRonde = max(1, huidigeRonde - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func beëindigSpelNu() {
        let bestScore = totaalScores.min() ?? 0
        let winIdx = totaalScores.firstIndex(of: bestScore) ?? 0
        winnaarNaam = spelers[winIdx]
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
        scoreManager.saveGame(
            gameName: "Amerikaans Jokeren",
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
        roundPoints = Array(repeating: 0, count: spelers.count)
        cardLogs = Array(repeating: [], count: spelers.count)
        outPlayerIndex = nil
        rondeHistorie = []
        selectedPlayerIdx = 0
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts: [RoundScoreDataPoint] = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in rondeHistorie {
            for i in spelers.indices {
                running[i] += rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.min(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        let leaderScore = totaalScores.indices.contains(bestIdx) ? totaalScores[bestIdx] : 0
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Amerikaans Jokeren",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "\(totalRoundsLabel) • \(currentContract) • Leider: \(leader) (\(leaderScore) pt)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "variant": variant.rawValue,
                "jokerWaarde": "\(jokerWaarde)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Amerikaans Jokeren",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") {
            huidigeRonde = max(1, r)
        }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count {
                totaalScores = parsed
            }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if rondeHistorie.isEmpty {
                    Text("Nog geen afgeronde rondes.").foregroundColor(.secondary)
                } else {
                    ForEach(rondeHistorie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ronde \(rec.id) — \(rec.contract)").font(.headline)
                            ForEach(spelers.indices, id: \.self) { i in
                                HStack {
                                    Text(spelers[i])
                                    if rec.outPlayerIndex == i {
                                        Text("(Uit!)").font(.caption).foregroundColor(.green)
                                    }
                                    Spacer()
                                    let val = rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0
                                    Text(val >= 0 ? "+\(val) pt" : "\(val) pt").font(.subheadline.bold())
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    Section {
                        Button(role: .destructive, action: {
                            undoLastRound()
                            showHistorySheet = false
                        }) {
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

struct AmerikaansJokerenRulesSheet: View {
    let variant: AmerikaansJokerenVariant
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Hoe werkt Amerikaans Jokeren?") {
                    Text("In elke ronde moet iedere speler eerst de verplichte ronde-opdracht (contract) op tafel leggen voordat je mag bijleggen. Zodra iemand al zijn kaarten kwijt is, tellen alle overige spelers de strafpunten van hun handkaarten op.")
                }
                if !variant.contracts.isEmpty {
                    Section("Ronde-opdrachten (\(variant.rawValue))") {
                        ForEach(Array(variant.contracts.enumerated()), id: \.offset) { idx, c in
                            Text("Ronde \(idx + 1): \(c)")
                        }
                    }
                }
                Section("Puntentelling handkaarten") {
                    Text("• 3 t/m 9: 5 punten")
                    Text("• 10, Boer, Vrouw, Heer: 10 punten")
                    Text("• Aas: 15 punten")
                    Text("• 2 (Wildcard): 20 punten")
                    Text("• Joker: 25 punten (of 50 pt naar keuze)")
                    Text("• Na alle rondes wint de speler met de laagste totaalscore!")
                }
            }
            .navigationTitle("Amerikaans Jokeren")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}

// ============================================================================
// MARK: - 3. SCHOPPENVROUWEN (Hartenjagen / Schoppenvrouw — Anders dan Duizenden!)
// ============================================================================

enum SchoppenvrouwenVariant: String, CaseIterable, Identifiable {
    case nederlands15 = "Nederlands (15 pt/ronde)"
    case hearts26 = "52 Kaarten / Hearts (26 pt/ronde)"
    var id: String { rawValue }

    var maxHearts: Int { self == .nederlands15 ? 8 : 13 }
    var queenSpadesPoints: Int { self == .nederlands15 ? 5 : 13 }
    var hasJackOfClubs: Bool { self == .nederlands15 }
    var jackOfClubsPoints: Int { self == .nederlands15 ? 2 : 0 }
    var roundTotalPoints: Int { self == .nederlands15 ? 15 : 26 }
    var defaultLimit: Int { self == .nederlands15 ? 50 : 100 }
}

struct SchoppenvrouwenRoundRecord: Identifiable {
    let id: Int
    let roundScores: [Int]
    let marsPlayerIndex: Int?
}

struct SchoppenvrouwenSetupView: View {
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var playMode: JokerenPlayMode = .perRonde
    @State private var variant: SchoppenvrouwenVariant = .nederlands15
    @State private var strafLimiet: Int = 50
    @State private var gebruikLimiet: Bool = true
    @State private var showRulesSheet: Bool = false

    private let limietOpties = [50, 75, 100, 150]

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let trimmed = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Speler \(i + 1)" : trimmed
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    if UIImage(named: "Schoppenvrouwen") != nil {
                        Image("Schoppenvrouwen")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "suit.spade.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.purple)
                    }
                    Text("Schoppenvrouwen")
                        .font(.largeTitle.bold())
                    Text("Ontwijk ♠V, ♥ en ♣B • Laagste score wint")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(JokerenPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                if playMode == .perRonde {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Variant & Puntentelling").font(.headline)
                        ForEach(SchoppenvrouwenVariant.allCases) { v in
                            Button(action: {
                                HapticManager.shared.light()
                                variant = v
                                strafLimiet = v.defaultLimit
                            }) {
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: variant == v ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(variant == v ? .purple : .secondary)
                                        .padding(.top, 2)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(v.rawValue).font(.subheadline.bold())
                                        Text(v == .nederlands15
                                             ? "32 kaarten (7 t/m A): 8× ♥ (1 pt) + ♠V (5 pt) + ♣B (2 pt) = 15 pt/ronde"
                                             : "52 kaarten (2 t/m A): 13× ♥ (1 pt) + ♠V (13 pt) = 26 pt/ronde")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    Spacer()
                                }
                                .padding(10)
                                .background(variant == v ? Color.purple.opacity(0.14) : Color(UIColor.tertiarySystemGroupedBackground))
                                .foregroundColor(.primary)
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }

                        Toggle("Eindig bij strafpuntenlimiet", isOn: $gebruikLimiet)
                            .tint(.purple)

                        if gebruikLimiet {
                            HStack(spacing: 8) {
                                ForEach(limietOpties, id: \.self) { opt in
                                    Button(action: { HapticManager.shared.light(); strafLimiet = opt }) {
                                        Text("\(opt) pt")
                                            .font(.subheadline.bold())
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 9)
                                            .background(strafLimiet == opt ? Color.purple : Color(UIColor.tertiarySystemGroupedBackground))
                                            .foregroundColor(strafLimiet == opt ? .white : .primary)
                                            .cornerRadius(9)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .padding(.horizontal)
                }

                // Aantal spelers
                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 8) {
                        ForEach(3...6, id: \.self) { n in
                            Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal)

                // Spelers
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
                        Image(systemName: "book.fill").foregroundColor(.purple)
                        Text("Spelregels & Puntentelling Schoppenvrouwen").font(.subheadline.bold()).foregroundColor(.primary)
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
                                gameName: "Schoppenvrouwen",
                                spelers: activePlayerNames,
                                isLowestScoreWins: true
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Snelle Eindscore", color: .purple)
                        }
                    } else {
                        NavigationLink(
                            destination: SchoppenvrouwenGameView(
                                spelers: activePlayerNames,
                                variant: variant,
                                gebruikLimiet: gebruikLimiet,
                                strafLimiet: strafLimiet
                            )
                        ) {
                            classicStartButtonLabel(title: "Start Schoppenvrouwen", color: .purple)
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Schoppenvrouwen")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { SchoppenvrouwenRulesSheet() }
    }
}

struct SchoppenvrouwenGameView: View {
    let spelers: [String]
    let variant: SchoppenvrouwenVariant
    let gebruikLimiet: Bool
    let strafLimiet: Int

    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var heartsCount: [Int]
    @State private var queenSpadesHolder: Int? = nil
    @State private var jackClubsHolder: Int? = nil
    @State private var marsPlayerIndex: Int? = nil
    @State private var directMode: Bool = false
    @State private var directRoundPoints: [Int]
    @State private var rondeHistorie: [SchoppenvrouwenRoundRecord] = []

    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(
        spelers: [String],
        variant: SchoppenvrouwenVariant = .nederlands15,
        gebruikLimiet: Bool = true,
        strafLimiet: Int = 50
    ) {
        self.spelers = spelers
        self.variant = variant
        self.gebruikLimiet = gebruikLimiet
        self.strafLimiet = strafLimiet
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _heartsCount = State(initialValue: Array(repeating: 0, count: spelers.count))
        _directRoundPoints = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var passDirectionText: String {
        switch (huidigeRonde - 1) % 4 {
        case 0: return "⬅️ Doorgeven: naar links"
        case 1: return "➡️ Doorgeven: naar rechts"
        case 2: return "↕️ Doorgeven: naar overkant"
        default: return "✋ Deze ronde: niet doorgeven"
        }
    }

    private var totalHeartsAssigned: Int {
        heartsCount.reduce(0, +)
    }

    private var totalPointsAssigned: Int {
        if marsPlayerIndex != nil { return variant.roundTotalPoints }
        if directMode { return directRoundPoints.reduce(0, +) }
        let qPts = queenSpadesHolder != nil ? variant.queenSpadesPoints : 0
        let jPts = (variant.hasJackOfClubs && jackClubsHolder != nil) ? variant.jackOfClubsPoints : 0
        return totalHeartsAssigned + qPts + jPts
    }

    private func roundScore(for idx: Int) -> Int {
        if let mars = marsPlayerIndex {
            return idx == mars ? 0 : variant.roundTotalPoints
        }
        if directMode {
            return max(0, directRoundPoints[idx])
        }
        var pts = heartsCount[idx]
        if queenSpadesHolder == idx { pts += variant.queenSpadesPoints }
        if variant.hasJackOfClubs && jackClubsHolder == idx { pts += variant.jackOfClubsPoints }
        return pts
    }

    private var livePlayerScores: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[$0]) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ronde \(huidigeRonde)").font(.title2.bold())
                        Text(gebruikLimiet ? "Limiet: \(strafLimiet) pt • Laagste score wint" : "Vrij spelen • Laagste score wint")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    Button(action: beëindigSpelNu) {
                        Text("Beëindig")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.red.opacity(0.14))
                            .foregroundColor(.red)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal)

                // Doorgeef-richting + Live Verdeling Check
                HStack {
                    Text(passDirectionText)
                        .font(.caption.bold())
                        .foregroundColor(.purple)
                    Spacer()
                    let exact = totalPointsAssigned == variant.roundTotalPoints
                    Text(marsPlayerIndex != nil ? "🌙 Mars actief!" : "\(totalPointsAssigned) / \(variant.roundTotalPoints) pt \(exact ? "✓" : "")")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background((exact || marsPlayerIndex != nil) ? Color.green.opacity(0.16) : Color.orange.opacity(0.16))
                        .foregroundColor((exact || marsPlayerIndex != nil) ? .green : .orange)
                        .cornerRadius(8)
                }
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .padding(.horizontal)

                LiveGameLeadIndicatorView(playerScores: livePlayerScores, isLowestScoreWins: true)
                    .padding(.horizontal)

                // Kaarten-teller vs Direct
                Picker("Invoer", selection: $directMode) {
                    Text("Kaarten (♠V / ♥)").tag(false)
                    Text("Directe punten").tag(true)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Spelerskaarten
                VStack(spacing: 10) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        schoppenPlayerRow(idx: idx)
                    }
                }
                .padding(.horizontal)

                // Ronde opslaan
                Button(action: rondRondeAf) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Ronde \(huidigeRonde) opslaan")
                            .fontWeight(.bold)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color.purple)
                    .cornerRadius(14)
                    .shadow(color: Color.purple.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Schoppenvrouwen")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.circle").foregroundColor(.purple)
                    }
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(.purple)
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Image(systemName: "pencil.circle").foregroundColor(.purple)
                    }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { SchoppenvrouwenRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Schoppenvrouwen Stand",
                isLowestScoreWins: true
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Schoppenvrouwen",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: true,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    @ViewBuilder
    private func schoppenPlayerRow(idx: Int) -> some View {
        let rScore = roundScore(for: idx)
        let isMars = marsPlayerIndex == idx
        let hasQueen = queenSpadesHolder == idx
        let hasJack = jackClubsHolder == idx

        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelers[idx]).font(.headline)
                    Text("Totaal: \(totaalScores[idx]) pt → wordt \(totaalScores[idx] + rScore) pt")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(isMars ? "🌙 MARS (0 pt)" : "+\(rScore) pt")
                    .font(.headline.bold())
                    .foregroundColor(isMars ? .green : (rScore > 0 ? .red : .secondary))
            }

            if !directMode {
                HStack(spacing: 8) {
                    // Schoppen Vrouw toggle
                    Button(action: {
                        HapticManager.shared.medium()
                        marsPlayerIndex = nil
                        queenSpadesHolder = (queenSpadesHolder == idx) ? nil : idx
                    }) {
                        Text("♠V +\(variant.queenSpadesPoints)")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(hasQueen ? Color.purple : Color.purple.opacity(0.12))
                            .foregroundColor(hasQueen ? .white : .purple)
                            .cornerRadius(9)
                    }
                    .buttonStyle(.plain)

                    // Klaver Boer toggle (NL 15-pt variant)
                    if variant.hasJackOfClubs {
                        Button(action: {
                            HapticManager.shared.light()
                            marsPlayerIndex = nil
                            jackClubsHolder = (jackClubsHolder == idx) ? nil : idx
                        }) {
                            Text("♣B +2")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(hasJack ? Color.indigo : Color.indigo.opacity(0.12))
                                .foregroundColor(hasJack ? .white : .indigo)
                                .cornerRadius(9)
                        }
                        .buttonStyle(.plain)
                    }

                    // Harten teller
                    HStack(spacing: 6) {
                        Button(action: {
                            HapticManager.shared.light()
                            marsPlayerIndex = nil
                            if heartsCount[idx] > 0 { heartsCount[idx] -= 1 }
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(.red.opacity(0.8))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)

                        Text("♥ \(heartsCount[idx])")
                            .font(.subheadline.bold())
                            .frame(minWidth: 34)

                        Button(action: {
                            HapticManager.shared.light()
                            marsPlayerIndex = nil
                            if totalHeartsAssigned < variant.maxHearts {
                                heartsCount[idx] += 1
                            }
                        }) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(totalHeartsAssigned < variant.maxHearts ? .red : .gray.opacity(0.4))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red.opacity(0.08))
                    .cornerRadius(9)

                    Spacer()

                    // Mars knop
                    Button(action: {
                        HapticManager.shared.medium()
                        if marsPlayerIndex == idx {
                            marsPlayerIndex = nil
                        } else {
                            marsPlayerIndex = idx
                            queenSpadesHolder = nil
                            jackClubsHolder = nil
                            heartsCount = Array(repeating: 0, count: spelers.count)
                        }
                    }) {
                        Text("🌙 Mars")
                            .font(.caption.bold())
                            .padding(.horizontal, 9)
                            .padding(.vertical, 8)
                            .background(isMars ? Color.green : Color.orange.opacity(0.15))
                            .foregroundColor(isMars ? .white : .orange)
                            .cornerRadius(9)
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(spacing: 8) {
                    ForEach([-5, -1, 1, 2, 5], id: \.self) { delta in
                        Button(action: {
                            HapticManager.shared.light()
                            marsPlayerIndex = nil
                            directRoundPoints[idx] = max(0, directRoundPoints[idx] + delta)
                        }) {
                            Text(delta > 0 ? "+\(delta)" : "\(delta)")
                                .font(.caption.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(delta < 0 ? Color.red.opacity(0.12) : Color.purple.opacity(0.14))
                                .foregroundColor(delta < 0 ? .red : .purple)
                                .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }

    private func rondRondeAf() {
        HapticManager.shared.medium()
        let scoresThisRound = spelers.indices.map { roundScore(for: $0) }
        for i in spelers.indices {
            totaalScores[i] += scoresThisRound[i]
        }
        rondeHistorie.append(
            SchoppenvrouwenRoundRecord(
                id: huidigeRonde,
                roundScores: scoresThisRound,
                marsPlayerIndex: marsPlayerIndex
            )
        )

        if gebruikLimiet && (totaalScores.max() ?? 0) >= strafLimiet {
            beëindigSpelNu()
            return
        }

        huidigeRonde += 1
        heartsCount = Array(repeating: 0, count: spelers.count)
        directRoundPoints = Array(repeating: 0, count: spelers.count)
        queenSpadesHolder = nil
        jackClubsHolder = nil
        marsPlayerIndex = nil
        saveDraft()
    }

    private func undoLastRound() {
        guard let last = rondeHistorie.popLast() else { return }
        for i in spelers.indices where last.roundScores.indices.contains(i) {
            totaalScores[i] = max(0, totaalScores[i] - last.roundScores[i])
        }
        huidigeRonde = max(1, huidigeRonde - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func beëindigSpelNu() {
        let bestScore = totaalScores.min() ?? 0
        let winIdx = totaalScores.firstIndex(of: bestScore) ?? 0
        winnaarNaam = spelers[winIdx]
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }
        scoreManager.saveGame(
            gameName: "Schoppenvrouwen",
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
        heartsCount = Array(repeating: 0, count: spelers.count)
        directRoundPoints = Array(repeating: 0, count: spelers.count)
        queenSpadesHolder = nil
        jackClubsHolder = nil
        marsPlayerIndex = nil
        rondeHistorie = []
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts: [RoundScoreDataPoint] = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in rondeHistorie {
            for i in spelers.indices {
                running[i] += rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.min(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        let leaderScore = totaalScores.indices.contains(bestIdx) ? totaalScores[bestIdx] : 0
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Schoppenvrouwen",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde) • Leider: \(leader) (\(leaderScore) pt)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "variant": variant.rawValue,
                "gebruikLimiet": gebruikLimiet ? "1" : "0",
                "strafLimiet": "\(strafLimiet)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Schoppenvrouwen",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") {
            huidigeRonde = max(1, r)
        }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count {
                totaalScores = parsed
            }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if rondeHistorie.isEmpty {
                    Text("Nog geen afgeronde rondes.").foregroundColor(.secondary)
                } else {
                    ForEach(rondeHistorie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("Ronde \(rec.id)").font(.headline)
                                if let m = rec.marsPlayerIndex, spelers.indices.contains(m) {
                                    Text("🌙 Mars door \(spelers[m])")
                                        .font(.caption2.bold())
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.green.opacity(0.2))
                                        .foregroundColor(.green)
                                        .cornerRadius(6)
                                }
                            }
                            ForEach(spelers.indices, id: \.self) { i in
                                HStack {
                                    Text(spelers[i])
                                    Spacer()
                                    Text("+\(rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0) pt")
                                        .font(.subheadline.bold())
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    Section {
                        Button(role: .destructive, action: {
                            undoLastRound()
                            showHistorySheet = false
                        }) {
                            Label("Laatste ronde ongedaan maken", systemImage: "arrow.uturn.backward")
                        }
                    }
                }
            }
            .navigationTitle("Rondehistorie Schoppenvrouwen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { showHistorySheet = false } }
            }
        }
    }
}

struct SchoppenvrouwenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Doel van het spel") {
                    Text("Schoppenvrouwen (ook bekend als Hartenjagen / Hearts) is een slagenspel waarbij je juist GEEN strafkaarten wilt halen. Let op: anders dan Duizenden wint hier de speler met de LAAGSTE score!")
                }
                Section("Nederlandse variant (32 kaarten — 15 pt/ronde)") {
                    Text("• Elke Hartenkaart (♥): 1 strafpunt (8 kaarten)")
                    Text("• Schoppen Vrouw (♠V): 5 strafpunten")
                    Text("• Klaver Boer (♣B): 2 strafpunten")
                    Text("• Totaal: 15 strafpunten per ronde. Einde meestal bij 50 punten.")
                }
                Section("52-kaarten variant / Hearts (26 pt/ronde)") {
                    Text("• Elke Hartenkaart (♥): 1 strafpunt (13 kaarten)")
                    Text("• Schoppen Vrouw (♠V): 13 strafpunten")
                    Text("• Totaal: 26 strafpunten per ronde. Einde meestal bij 100 punten.")
                }
                Section("🌙 Mars halen (Shoot the Moon)") {
                    Text("Haalt één speler álle strafkaarten in een ronde? Dan krijgt die speler 0 strafpunten en krijgen alle andere spelers +15 (of +26) strafpunten!")
                }
            }
            .navigationTitle("Spelregels Schoppenvrouwen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}

// MARK: - Shared Start Button Helper

private func classicStartButtonLabel(title: String, color: Color) -> some View {
    HStack {
        Image(systemName: "play.fill")
        Text(title).fontWeight(.bold)
    }
    .font(.headline)
    .foregroundColor(.white)
    .frame(maxWidth: .infinity)
    .padding(.vertical, 15)
    .background(color)
    .cornerRadius(14)
    .shadow(color: color.opacity(0.3), radius: 5, x: 0, y: 3)
}
