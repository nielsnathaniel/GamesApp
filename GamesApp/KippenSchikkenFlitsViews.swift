import SwiftUI

// MARK: - Kippen Schikken (999 Games — 2-4 spelers, hoogste score wint)

enum KippenSchikkenModus: String, CaseIterable, Identifiable {
    case enkelPotje = "1 Potje"
    case meerdereRondes = "Meerdere rondes"
    var id: String { rawValue }
}

struct KippenSchikkenSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 3
    @State private var spelers: [String] = Array(repeating: "", count: 4)
    @State private var modus: KippenSchikkenModus = .enkelPotje
    @State private var aantalRondes: Int = 3
    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let raw = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(i + 1)" : raw
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                playerCountSection
                modusSection
                playersSection
                rulesButton
                startButton
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Kippen Schikken")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
        .sheet(isPresented: $showRulesSheet) { KippenSchikkenRulesSheet() }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "KippenSchikken") != nil {
                Image("KippenSchikken")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("🐔").font(.system(size: 36))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Kippen Schikken").font(.largeTitle).fontWeight(.bold)
                Text("Orde in het kippenhok • Hoogste score wint").font(.caption).foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (2 tot 4)").font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers").font(.caption).fontWeight(.semibold).foregroundColor(.orange)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                ForEach(2...4, id: \.self) { n in
                    Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                        Text("\(n)")
                            .font(.headline).fontWeight(.bold)
                            .foregroundColor(aantalSpelers == n ? .white : .orange)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(aantalSpelers == n ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var modusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Speelwijze").font(.headline).padding(.horizontal)

            Picker("Speelwijze", selection: $modus) {
                ForEach(KippenSchikkenModus.allCases) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            if modus == .meerdereRondes {
                HStack {
                    Text("Aantal rondes:").font(.subheadline).foregroundColor(.secondary)
                    Spacer()
                    ForEach([2, 3, 5], id: \.self) { r in
                        Button(action: { HapticManager.shared.light(); aantalRondes = r }) {
                            Text("\(r)")
                                .font(.subheadline).fontWeight(.bold)
                                .foregroundColor(aantalRondes == r ? .white : .orange)
                                .padding(.horizontal, 14).padding(.vertical, 6)
                                .background(aantalRondes == r ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                .cornerRadius(8)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers, aantalSpelersBinding: $aantalSpelers, tintColor: .orange)
            HStack {
                Text("Spelersnamen").font(.headline)
                Spacer()
                Button(action: { showStartspelerKiezer = true }) {
                    Label("Wie begint?", systemImage: "die.face.5.fill").font(.caption).fontWeight(.semibold).foregroundColor(.orange)
                }
            }.padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<aantalSpelers, id: \.self) { i in
                    PlayerNameInputField(
                        placeholder: "Naam Speler \(i + 1)",
                        text: $spelers[i],
                        suggestions: scoreManager.savedPlayerNames,
                        submitLabel: i < aantalSpelers - 1 ? .next : .done
                    )
                    .padding(.horizontal)
                }
            }
        }
    }

    private var rulesButton: some View {
        Button(action: { showRulesSheet = true }) {
            HStack {
                Image(systemName: "book.fill").foregroundColor(.orange)
                Text("Spelregels Kippen Schikken bekijken").font(.subheadline).fontWeight(.semibold).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }

    private var startButton: some View {
        NavigationLink(
            destination: KippenSchikkenGameView(
                spelers: activePlayerNames,
                doelRondes: modus == .enkelPotje ? 1 : aantalRondes
            )
        ) {
            HStack {
                Image(systemName: "play.fill")
                Text("Start Kippen Schikken")
            }
            .font(.headline).fontWeight(.bold).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding()
            .background(LinearGradient(colors: [.orange, .yellow.opacity(0.9)], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
            .padding(.horizontal)
        }
    }
}

struct KippenHokScore {
    var henGroepen: [Int] = []          // 1=1, 2=3, 3=6, 4=10, 5=15, 6+=21
    var kuikenParen: Int = 0            // × 5 pt
    var hanenGeldig: Int = 0            // × 4 pt
    var eieren: Int = 0                 // × 1 pt
    var kloekEieren: Int = 0            // × 1 pt
    var ziekeKipZonderArts: Int = 0     // × -2 pt
    var ziekeKipMetArts: Int = 0        // × +6 pt

    static func henGroepPunten(_ aantal: Int) -> Int {
        switch aantal {
        case 1: return 1
        case 2: return 3
        case 3: return 6
        case 4: return 10
        case 5: return 15
        case 6...: return 21
        default: return 0
        }
    }

    var henTotaal: Int {
        henGroepen.reduce(0) { $0 + Self.henGroepPunten($1) }
    }

    var totaal: Int {
        henTotaal
            + (kuikenParen * 5)
            + (hanenGeldig * 4)
            + eieren
            + kloekEieren
            - (ziekeKipZonderArts * 2)
            + (ziekeKipMetArts * 6)
    }
}

struct KippenSchikkenGameView: View {
    let spelers: [String]
    let doelRondes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    private let soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared

    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var hokScores: [KippenHokScore]
    @State private var gebruikCategorieen: Bool = true
    @State private var directeRondePunten: [Int]
    @State private var progressie: [RoundScoreDataPoint] = []
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetAlert: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var scannerPlayerIdx: Int? = nil

    init(spelers: [String], doelRondes: Int = 1) {
        self.spelers = spelers
        self.doelRondes = max(1, doelRondes)
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _hokScores = State(initialValue: Array(repeating: KippenHokScore(), count: spelers.count))
        _directeRondePunten = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private func huidigeRondeScore(for idx: Int) -> Int {
        if gebruikCategorieen {
            return hokScores[safe: idx]?.totaal ?? 0
        } else {
            return directeRondePunten[safe: idx] ?? 0
        }
    }

    private func previewTotaal(for idx: Int) -> Int {
        (totaalScores[safe: idx] ?? 0) + huidigeRondeScore(for: idx)
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], previewTotaal(for: $0)) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                kippenHeaderCard
                ForEach(spelers.indices, id: \.self) { idx in
                    kippenPlayerCard(idx: idx)
                }
                kippenActionButton
            }
            .padding(.top)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Kippen Schikken")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.fill")
                    }
                    Button(action: { showResetAlert = true }) {
                        Image(systemName: "arrow.counterclockwise")
                    }
                }
            }
        }
        .onAppear {
            if progressie.isEmpty {
                progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
            }
            restoreDraftIfNeeded()
        }
        .alert("Spel opnieuw starten?", isPresented: $showResetAlert) {
            Button("Reset", role: .destructive) { resetGame() }
            Button("Annuleer", role: .cancel) {}
        }
        .sheet(isPresented: $showRulesSheet) { KippenSchikkenRulesSheet() }
        .sheet(isPresented: Binding(
            get: { scannerPlayerIdx != nil },
            set: { if !$0 { scannerPlayerIdx = nil } }
        )) {
            if let idx = scannerPlayerIdx, idx < spelers.count {
                KippenHokScannerSheet(playerName: spelers[idx]) { calculatedHok in
                    hokScores[idx] = calculatedHok
                    directeRondePunten[idx] = calculatedHok.totaal
                    gebruikCategorieen = true
                    saveActiveSession()
                }
            }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Kippen Schikken",
                winnaarNaam: winnaarNaam,
                spelersNamen: ranked.map { $0.name },
                scores: ranked.map { $0.score },
                isLowestScoreWins: false,
                scoreProgression: progressie,
                onReset: { resetGame(); showWinnaarView = false }
            )
        }
    }

    private var kippenHeaderCard: some View {
        let titleText = doelRondes == 1 ? "Kippenhok Eindtelling" : "Ronde \(huidigeRonde) van \(doelRondes)"
        let leaderName = ranked.first?.name ?? "-"
        let leaderScore = ranked.first?.score ?? 0
        return HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(titleText)
                    .font(.title3).fontWeight(.bold)
                Text("Leider: \(leaderName) (\(leaderScore) pt)")
                    .font(.caption).foregroundColor(.orange)
            }
            Spacer()
            Picker("Invoer", selection: $gebruikCategorieen) {
                Text("Snel").tag(false)
                Text("Per hok").tag(true)
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func kippenPlayerCard(idx: Int) -> some View {
        let rondePt = huidigeRondeScore(for: idx)
        let totaalPt = previewTotaal(for: idx)
        let rondeLabel = rondePt >= 0 ? "+\(rondePt)" : "\(rondePt)"
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(spelers[idx])
                    .font(.headline)
                Spacer()
                Button(action: {
                    hapticManager.light()
                    scannerPlayerIdx = idx
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "camera.viewfinder")
                        Text("4×3 Hok")
                    }
                    .font(.caption).fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.orange)
                    .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                if doelRondes > 1 {
                    Text("Ronde: \(rondeLabel)")
                        .font(.caption).fontWeight(.semibold)
                        .foregroundColor(.orange)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(Capsule())
                }
                Text("\(totaalPt) pt")
                    .font(.title3).fontWeight(.heavy)
                    .foregroundColor(.primary)
            }

            if gebruikCategorieen {
                kippenOfficialHokBreakdown(idx: idx)
            } else {
                HStack(spacing: 8) {
                    quickDeltaButton("-5", color: .red) { directeRondePunten[idx] -= 5; saveActiveSession() }
                    quickDeltaButton("-1", color: .red.opacity(0.85)) { directeRondePunten[idx] -= 1; saveActiveSession() }
                    Spacer()
                    Text("\(directeRondePunten[idx])")
                        .font(.title2).fontWeight(.heavy)
                        .frame(minWidth: 44)
                    Spacer()
                    quickDeltaButton("+1", color: .orange) { directeRondePunten[idx] += 1; saveActiveSession() }
                    quickDeltaButton("+3", color: .orange) { directeRondePunten[idx] += 3; saveActiveSession() }
                    quickDeltaButton("+5", color: .green) { directeRondePunten[idx] += 5; saveActiveSession() }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func kippenOfficialHokBreakdown(idx: Int) -> some View {
        let hok = hokScores[idx]
        return VStack(alignment: .leading, spacing: 10) {
            // 1. Hen-groepen (1=1, 2=3, 3=6, 4=10, 5=15, 6+=21)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("🐔 Hen-groepen (↔ ↕)")
                        .font(.subheadline).fontWeight(.semibold)
                    Spacer()
                    Text("+\(hok.henTotaal) pt")
                        .font(.subheadline).fontWeight(.bold)
                        .foregroundColor(hok.henTotaal > 0 ? .orange : .secondary)
                }

                HStack(spacing: 6) {
                    ForEach([1, 2, 3, 4, 5, 6], id: \.self) { size in
                        let label = size == 6 ? "6+" : "\(size)"
                        let pts = KippenHokScore.henGroepPunten(size)
                        Button(action: {
                            hapticManager.light()
                            hokScores[idx].henGroepen.append(size)
                            saveActiveSession()
                        }) {
                            VStack(spacing: 1) {
                                Text(label)
                                    .font(.caption).fontWeight(.bold)
                                Text("+\(pts)")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundColor(.orange)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(Color.orange.opacity(0.12))
                            .foregroundColor(.primary)
                            .cornerRadius(8)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !hok.henGroepen.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(Array(hok.henGroepen.enumerated()), id: \.offset) { gIdx, size in
                                let label = size >= 6 ? "6+ hennen" : (size == 1 ? "1 hen" : "\(size) hennen")
                                let pts = KippenHokScore.henGroepPunten(size)
                                Button(action: {
                                    hapticManager.light()
                                    hokScores[idx].henGroepen.remove(at: gIdx)
                                    saveActiveSession()
                                }) {
                                    HStack(spacing: 4) {
                                        Text("\(label) (+\(pts))")
                                            .font(.caption2).fontWeight(.semibold)
                                        Image(systemName: "xmark.circle.fill")
                                            .font(.system(size: 11))
                                    }
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Color.orange)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }

            Divider()

            // 2. Kuikens (+5 per paar)
            kippenMultiplierRow(
                title: "🐥 Kuiken-paren",
                subtitle: "+5 pt per paar (↔ ↕)",
                count: $hokScores[idx].kuikenParen,
                pointsPerUnit: 5,
                tint: .yellow
            )

            // 3. Hanen (+4 alleen in rij & kolom)
            kippenMultiplierRow(
                title: "🐓 Hanen (uniek rij & kolom)",
                subtitle: "+4 pt elk • bij 2+ = 0 pt",
                count: $hokScores[idx].hanenGeldig,
                pointsPerUnit: 4,
                tint: .orange
            )

            // 4. Eieren (+1 per ei)
            kippenMultiplierRow(
                title: "🥚 Eieren",
                subtitle: "+1 pt per afgebeeld ei",
                count: $hokScores[idx].eieren,
                pointsPerUnit: 1,
                tint: .blue
            )

            // 5. Kloek (+1 per aangrenzend ei)
            kippenMultiplierRow(
                title: "🪺 Kloek-eieren (↔ ↕)",
                subtitle: "+1 pt per ei naast kloek",
                count: $hokScores[idx].kloekEieren,
                pointsPerUnit: 1,
                tint: .brown
            )

            // 6. Zieke kippen zonder dierenarts (-2 pt)
            kippenMultiplierRow(
                title: "🤒 Zieke kip (zonder arts)",
                subtitle: "-2 pt per zieke kip",
                count: $hokScores[idx].ziekeKipZonderArts,
                pointsPerUnit: -2,
                tint: .red
            )

            // 7. Zieke kippen mét dierenarts (+6 pt)
            kippenMultiplierRow(
                title: "👩‍⚕️ Zieke kip (met arts ↔ ↕)",
                subtitle: "+6 pt elk • arts zelf = 0 pt",
                count: $hokScores[idx].ziekeKipMetArts,
                pointsPerUnit: 6,
                tint: .green
            )
        }
    }

    private func kippenMultiplierRow(
        title: String,
        subtitle: String,
        count: Binding<Int>,
        pointsPerUnit: Int,
        tint: Color
    ) -> some View {
        let total = count.wrappedValue * pointsPerUnit
        let ptsText = total == 0 ? "0 pt" : (total > 0 ? "+\(total) pt" : "\(total) pt")
        return HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline).fontWeight(.medium)
                Text(subtitle).font(.caption2).foregroundColor(.secondary)
            }
            Spacer()
            Text(ptsText)
                .font(.caption).fontWeight(.bold)
                .foregroundColor(total == 0 ? .secondary : tint)
                .frame(minWidth: 46, alignment: .trailing)

            Button(action: {
                hapticManager.light()
                count.wrappedValue = max(0, count.wrappedValue - 1)
                saveActiveSession()
            }) {
                Image(systemName: "minus").font(.caption.bold()).foregroundColor(.white)
                    .frame(width: 28, height: 28).background(Color.gray.opacity(0.6)).clipShape(Circle())
            }
            .buttonStyle(.plain)

            Text("\(count.wrappedValue)")
                .font(.subheadline).fontWeight(.heavy)
                .frame(minWidth: 20)

            Button(action: {
                hapticManager.light()
                count.wrappedValue += 1
                saveActiveSession()
            }) {
                Image(systemName: "plus").font(.caption.bold()).foregroundColor(.white)
                    .frame(width: 28, height: 28).background(tint).clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var kippenActionButton: some View {
        let btnTitle = huidigeRonde >= doelRondes
            ? "Eindscore Opslaan & Winnaar 🏆"
            : "Ronde \(huidigeRonde) Opslaan ➔ Ronde \(huidigeRonde + 1)"
        return Button(action: { commitRoundOrFinish() }) {
            Text(btnTitle)
                .font(.headline).fontWeight(.bold).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding()
                .background(LinearGradient(colors: [.orange, .yellow.opacity(0.9)], startPoint: .leading, endPoint: .trailing))
                .cornerRadius(14)
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    private func commitRoundOrFinish() {
        for i in spelers.indices {
            totaalScores[i] += huidigeRondeScore(for: i)
            progressie.append(RoundScoreDataPoint(round: huidigeRonde, playerName: spelers[i], cumulativeScore: totaalScores[i]))
        }
        hokScores = Array(repeating: KippenHokScore(), count: spelers.count)
        directeRondePunten = Array(repeating: 0, count: spelers.count)

        if huidigeRonde >= doelRondes {
            let finalRanked = spelers.indices.map { (name: spelers[$0], score: totaalScores[$0]) }.sorted { $0.score > $1.score }
            winnaarNaam = finalRanked.first?.name ?? spelers.first ?? "Speler 1"
            soundManager.playFanfare()
            hapticManager.playVictoryHaptic()
            scoreManager.saveGame(gameName: "Kippen Schikken", playerScores: finalRanked, winnerName: winnaarNaam, scoreProgression: progressie)
            ActiveGameManager.shared.clearActiveGame()
            showWinnaarView = true
        } else {
            huidigeRonde += 1
            soundManager.playTick()
            hapticManager.success()
            saveActiveSession()
        }
    }

    private func quickDeltaButton(_ label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: { hapticManager.light(); action() }) {
            Text(label)
                .font(.caption).fontWeight(.bold).foregroundColor(.white)
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(color)
                .cornerRadius(8)
        }
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        hokScores = Array(repeating: KippenHokScore(), count: spelers.count)
        directeRondePunten = Array(repeating: 0, count: spelers.count)
        progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Kippen Schikken",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde)/\(doelRondes) • Leider: \(ranked.first?.name ?? "-")",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "doelRondes": "\(doelRondes)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ","),
                "directeRondePunten": directeRondePunten.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession, draft.gameName == "Kippen Schikken", draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") { huidigeRonde = r }
        if let t = draft.stateData["totaalScores"]?.split(separator: ",").compactMap({ Int($0) }), t.count == spelers.count { totaalScores = t }
        if let d = draft.stateData["directeRondePunten"]?.split(separator: ",").compactMap({ Int($0) }), d.count == spelers.count { directeRondePunten = d }
    }
}

struct KippenSchikkenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Einde & algemene regel") {
                    Text("• Het spel eindigt zodra alle 12 kaarten in elk kippenhok open liggen.")
                    Text("• Alleen horizontaal en verticaal aangrenzend telt — diagonaal telt NOOIT mee!")
                    Text("• De speler met de meeste punten wint (bij gelijkspel gedeelde overwinning).")
                }
                Section("🐔 Hen (groepen naast elkaar)") {
                    Text("• 1 hen = 1 pt • 2 hennen = 3 pt • 3 hennen = 6 pt")
                    Text("• 4 hennen = 10 pt • 5 hennen = 15 pt • 6+ hennen = 21 pt")
                    Text("• Meerdere groepen in je hok tel je afzonderlijk.")
                }
                Section("🐥 Kuiken (+5 pt per paar)") {
                    Text("• 2 kuikens horizontaal of verticaal naast elkaar = +5 punten.")
                    Text("• Alleenstaand kuiken = 0 pt (3 op rij = 1 paar = 5 pt + 1 los = 0 pt).")
                    Text("• Elk kuiken mag maar voor 1 paar geteld worden.")
                }
                Section("🐓 Haan (+4 pt of 0 pt)") {
                    Text("• +4 punten als er in dezelfde rij én kolom geen andere haan ligt.")
                    Text("• Liggen er 2 of meer hanen in dezelfde rij of kolom? Dan scoren al die hanen 0 punten!")
                }
                Section("🥚 Eieren & 🪺 Kloek") {
                    Text("• Eieren: mogen overal liggen, 1 punt per afgebeeld ei (1, 2 of 3 pt).")
                    Text("• Kloek: +1 punt voor elk ei op horizontaal/verticaal aangrenzende kaarten.")
                }
                Section("🤒 Zieke kip & 👩‍⚕️ Dierenarts") {
                    Text("• Zieke kip zonder aangrenzende dierenarts = -2 punten.")
                    Text("• Zieke kip mét horizontaal/verticaal aangrenzende dierenarts = +6 punten!")
                    Text("• Dierenarts zelf = 0 pt. 1 dierenarts geneest meerdere aangrenzende zieke kippen (extra artsen bij 1 kip geven geen extra punten).")
                }
            }
            .navigationTitle("Kippen Schikken Regels")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sluit") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Flits (999 Games — 3-6 spelers, eerste bij 3 punten wint)

struct FlitsSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var doelPunten: Int = 3
    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let raw = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(i + 1)" : raw
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                playerCountSection
                doelSection
                playersSection
                rulesButton
                startButton
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Flits")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
        .sheet(isPresented: $showRulesSheet) { FlitsRulesSheet() }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "Flits") != nil {
                Image("Flits")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("⚡").font(.system(size: 36))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Flits").font(.largeTitle).fontWeight(.bold)
                Text("Hoger of ster in kleur • Eerste bij \(doelPunten) pt wint").font(.caption).foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (3 tot 6)").font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers").font(.caption).fontWeight(.semibold).foregroundColor(.purple)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                ForEach(2...6, id: \.self) { n in
                    Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                        Text("\(n)")
                            .font(.headline).fontWeight(.bold)
                            .foregroundColor(aantalSpelers == n ? .white : .purple)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(aantalSpelers == n ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var doelSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Doelpunten om te winnen").font(.headline)
                Spacer()
                Text("Officieel: 3 punten").font(.caption).foregroundColor(.secondary)
            }
            .padding(.horizontal)

            HStack(spacing: 10) {
                ForEach([3, 5, 7], id: \.self) { target in
                    Button(action: { HapticManager.shared.light(); doelPunten = target }) {
                        VStack(spacing: 2) {
                            Text("\(target) ★")
                                .font(.headline).fontWeight(.bold)
                            Text(target == 3 ? "Officieel" : "Langer")
                                .font(.caption2)
                        }
                        .foregroundColor(doelPunten == target ? .white : .purple)
                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                        .background(doelPunten == target ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers, aantalSpelersBinding: $aantalSpelers, tintColor: .purple)
            HStack {
                Text("Spelersnamen").font(.headline)
                Spacer()
                Button(action: { showStartspelerKiezer = true }) {
                    Label("Wie begint?", systemImage: "die.face.5.fill").font(.caption).fontWeight(.semibold).foregroundColor(.purple)
                }
            }.padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<aantalSpelers, id: \.self) { i in
                    PlayerNameInputField(
                        placeholder: "Naam Speler \(i + 1)",
                        text: $spelers[i],
                        suggestions: scoreManager.savedPlayerNames,
                        submitLabel: i < aantalSpelers - 1 ? .next : .done
                    )
                    .padding(.horizontal)
                }
            }
        }
    }

    private var rulesButton: some View {
        Button(action: { showRulesSheet = true }) {
            HStack {
                Image(systemName: "book.fill").foregroundColor(.purple)
                Text("Spelregels Flits bekijken").font(.subheadline).fontWeight(.semibold).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }

    private var startButton: some View {
        NavigationLink(destination: FlitsGameView(spelers: activePlayerNames, doelPunten: doelPunten)) {
            HStack {
                Image(systemName: "bolt.fill")
                Text("Start Flits")
            }
            .font(.headline).fontWeight(.bold).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding()
            .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
            .padding(.horizontal)
        }
    }
}

struct FlitsRoundEntry: Identifiable {
    let id: Int
    let winnaarIdx: Int
    let reden: String
}

struct FlitsGameView: View {
    let spelers: [String]
    let doelPunten: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    private let soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared

    @State private var punten: [Int]
    @State private var rondeLog: [FlitsRoundEntry] = []
    @State private var geselecteerdeReden: String = "Hand leeg"
    @State private var progressie: [RoundScoreDataPoint] = []
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetAlert: Bool = false
    @State private var showRulesSheet: Bool = false

    init(spelers: [String], doelPunten: Int = 3) {
        self.spelers = spelers
        self.doelPunten = max(1, doelPunten)
        _punten = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], punten[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                flitsHeaderCard
                ForEach(spelers.indices, id: \.self) { idx in
                    flitsPlayerCard(idx: idx)
                }
                if !rondeLog.isEmpty {
                    flitsLogSection
                    Button(action: { finishGameEarly() }) {
                        Text("Spel nu afronden & opslaan")
                            .font(.footnote).fontWeight(.semibold).foregroundColor(.purple)
                    }
                    .padding(.bottom, 20)
                }
            }
            .padding(.top)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Flits")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    Button(action: { showRulesSheet = true }) { Image(systemName: "book.fill") }
                    Button(action: { showResetAlert = true }) { Image(systemName: "arrow.counterclockwise") }
                }
            }
        }
        .onAppear {
            if progressie.isEmpty {
                progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
            }
            restoreDraftIfNeeded()
        }
        .alert("Spel opnieuw starten?", isPresented: $showResetAlert) {
            Button("Reset", role: .destructive) { resetGame() }
            Button("Annuleer", role: .cancel) {}
        }
        .sheet(isPresented: $showRulesSheet) { FlitsRulesSheet() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Flits",
                winnaarNaam: winnaarNaam,
                spelersNamen: ranked.map { $0.name },
                scores: ranked.map { $0.score },
                isLowestScoreWins: false,
                scoreProgression: progressie,
                onReset: { resetGame(); showWinnaarView = false }
            )
        }
    }

    private var flitsHeaderCard: some View {
        VStack(spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ronde \(rondeLog.count + 1) • Doel: \(doelPunten) ★")
                        .font(.title3).fontWeight(.bold)
                    Text("Tik op de winnaar van de ronde (+1 punt)")
                        .font(.caption).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "bolt.fill")
                    .font(.title2)
                    .foregroundColor(.yellow)
            }

            Picker("Reden", selection: $geselecteerdeReden) {
                Text("🃏 Hand leeg").tag("Hand leeg")
                Text("✋ Laatste over").tag("Laatste over")
            }
            .pickerStyle(.segmented)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func flitsPlayerCard(idx: Int) -> some View {
        let score = punten[safe: idx] ?? 0
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(spelers[idx])
                    .font(.headline)

                HStack(spacing: 4) {
                    ForEach(0..<doelPunten, id: \.self) { starIdx in
                        Image(systemName: starIdx < score ? "star.fill" : "star")
                            .font(.system(size: 16))
                            .foregroundColor(starIdx < score ? .yellow : .gray.opacity(0.35))
                    }
                    Text("\(score)/\(doelPunten)")
                        .font(.caption).fontWeight(.bold)
                        .foregroundColor(.secondary)
                        .padding(.leading, 4)
                }
            }

            Spacer()

            if score > 0 {
                Button(action: {
                    hapticManager.light()
                    punten[idx] = max(0, punten[idx] - 1)
                    saveActiveSession()
                }) {
                    Image(systemName: "minus")
                        .font(.caption.bold()).foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.8))
                        .clipShape(Circle())
                }
            }

            Button(action: { awardRoundPoint(to: idx) }) {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                    Text("+1")
                }
                .font(.headline).fontWeight(.bold).foregroundColor(.white)
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                .cornerRadius(12)
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private var flitsLogSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Rondelogboek").font(.headline)
                Spacer()
                Button(action: { undoLastRound() }) {
                    Label("Ongedaan maken", systemImage: "arrow.uturn.backward")
                        .font(.caption).fontWeight(.semibold).foregroundColor(.red)
                }
            }
            ForEach(Array(rondeLog.reversed())) { item in
                HStack {
                    Text("Ronde \(item.id)")
                        .font(.caption).fontWeight(.bold).foregroundColor(.purple)
                    Text(spelers[safe: item.winnaarIdx] ?? "-")
                        .font(.subheadline).fontWeight(.semibold)
                    Spacer()
                    Text(item.reden)
                        .font(.caption2).foregroundColor(.secondary)
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func awardRoundPoint(to idx: Int) {
        punten[idx] += 1
        let rondeNr = rondeLog.count + 1
        rondeLog.append(FlitsRoundEntry(id: rondeNr, winnaarIdx: idx, reden: geselecteerdeReden))
        for i in spelers.indices {
            progressie.append(RoundScoreDataPoint(round: rondeNr, playerName: spelers[i], cumulativeScore: punten[i]))
        }

        if punten[idx] >= doelPunten {
            winnaarNaam = spelers[idx]
            soundManager.playFanfare()
            hapticManager.playVictoryHaptic()
            let detailed = spelers.indices.map { (name: spelers[$0], score: punten[$0]) }
            scoreManager.saveGame(gameName: "Flits", playerScores: detailed, winnerName: winnaarNaam, scoreProgression: progressie)
            ActiveGameManager.shared.clearActiveGame()
            showWinnaarView = true
        } else {
            soundManager.playTick()
            hapticManager.success()
            saveActiveSession()
        }
    }

    private func undoLastRound() {
        guard let last = rondeLog.popLast() else { return }
        hapticManager.light()
        if last.winnaarIdx < punten.count {
            punten[last.winnaarIdx] = max(0, punten[last.winnaarIdx] - 1)
        }
        progressie.removeAll { $0.round == last.id }
        saveActiveSession()
    }

    private func finishGameEarly() {
        winnaarNaam = ranked.first?.name ?? spelers.first ?? "Speler 1"
        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()
        let detailed = spelers.indices.map { (name: spelers[$0], score: punten[$0]) }
        scoreManager.saveGame(gameName: "Flits", playerScores: detailed, winnerName: winnaarNaam, scoreProgression: progressie)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        punten = Array(repeating: 0, count: spelers.count)
        rondeLog.removeAll()
        progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Flits",
            playerNames: spelers,
            currentRound: rondeLog.count + 1,
            summary: "Ronde \(rondeLog.count + 1) • Leider: \(ranked.first?.name ?? "-") (\(ranked.first?.score ?? 0)/\(doelPunten) ★)",
            state: [
                "doelPunten": "\(doelPunten)",
                "punten": punten.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession, draft.gameName == "Flits", draft.playerNames == spelers else { return }
        if let p = draft.stateData["punten"]?.split(separator: ",").compactMap({ Int($0) }), p.count == spelers.count { punten = p }
    }
}

struct FlitsRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Doel van het spel") {
                    Text("Speel zo snel mogelijk al je kaarten uit óf blijf als laatste over in een ronde. Wie als eerste 3 punten scoort, wint Flits!")
                }
                Section("Kaarten spelen") {
                    Text("• 3 tot 6 spelers • ca. 15 minuten • vanaf 7 jaar.")
                    Text("• Speel 1 kaart met een HOGERE waarde dan de bovenste kaart op de aflegstapel.")
                    Text("• OF speel een kaart met een STER in dezelfde kleur als de vorige kaart (waarde mag dan ook lager zijn!).")
                    Text("• Jokers hebben alle kleuren sterren en mogen bijna altijd gespeeld worden.")
                    Text("• Kun of wil je niet spelen? Dan pas je voor de rest van deze ronde.")
                }
                Section("Puntentelling") {
                    Text("• De speler die als laatste overblijft OF zijn laatste kaart uitspeelt, krijgt 1 punt.")
                    Text("• Eerste speler met 3 punten wint het spel!")
                }
            }
            .navigationTitle("Flits Regels")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sluit") { dismiss() }
                }
            }
        }
    }
}
