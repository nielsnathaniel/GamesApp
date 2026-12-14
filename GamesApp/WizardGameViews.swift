import SwiftUI

// MARK: - Wizard Setup & Game View (Slagen voorspellen: +20 + 10*slag, fout: -10*|verschil|)

struct WizardSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let raw = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(i + 1)" : raw
        }
    }

    private var maxRondes: Int {
        60 / max(1, aantalSpelers)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerSection
                playerCountSection
                infoBanner
                playersSection
                rulesButton
                startButton
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Wizard")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
        .sheet(isPresented: $showRulesSheet) { WizardRulesSheet() }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "Wizard") != nil {
                Image("Wizard")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("🧙‍♂️").font(.system(size: 36))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Wizard").font(.largeTitle).fontWeight(.bold)
                Text("Voorspel exact je slagen • \(maxRondes) rondes").font(.caption).foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (3 tot 6)").font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers • \(maxRondes) rondes").font(.caption).fontWeight(.semibold).foregroundColor(.indigo)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(3...6, id: \.self) { n in
                    Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                        Text("\(n)")
                            .font(.headline).fontWeight(.bold)
                            .foregroundColor(aantalSpelers == n ? .white : .indigo)
                            .frame(maxWidth: .infinity).padding(.vertical, 10)
                            .background(aantalSpelers == n ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var infoBanner: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Officiële Wizard puntentelling").font(.caption).fontWeight(.bold).foregroundColor(.indigo)
            Text("• Exact goed voorspeld: +20 punten + 10 per behaalde slag\n• Verkeerd voorspeld: -10 punten per slag verschil")
                .font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.indigo.opacity(0.09))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers, aantalSpelersBinding: $aantalSpelers, tintColor: .indigo)
            HStack {
                Text("Spelersnamen").font(.headline)
                Spacer()
                Button(action: { showStartspelerKiezer = true }) {
                    Label("Wie begint?", systemImage: "die.face.5.fill").font(.caption).fontWeight(.semibold).foregroundColor(.indigo)
                }
            }.padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<aantalSpelers, id: \.self) { i in
                    PlayerNameInputField(placeholder: "Naam Speler \(i + 1)", text: $spelers[i], suggestions: scoreManager.savedPlayerNames, submitLabel: i < aantalSpelers - 1 ? .next : .done)
                        .padding(.horizontal)
                }
            }
        }
    }

    private var rulesButton: some View {
        Button(action: { showRulesSheet = true }) {
            HStack {
                Image(systemName: "book.closed.fill").foregroundColor(.indigo)
                Text("Wizard Spelregels & Puntentelling").font(.subheadline).fontWeight(.semibold).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            .padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12)
        }.padding(.horizontal)
    }

    private var startButton: some View {
        NavigationLink(destination: WizardGameView(spelers: activePlayerNames)) {
            HStack {
                Image(systemName: "play.fill")
                Text("Start Wizard").fontWeight(.bold)
            }
            .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding()
            .background(LinearGradient(colors: [.indigo, .blue], startPoint: .leading, endPoint: .trailing))
            .cornerRadius(14)
        }.padding(.horizontal).padding(.bottom, 20)
    }
}

struct WizardGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    private let soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared

    private var maxRondes: Int { 60 / max(1, spelers.count) }

    @State private var huidigeRonde: Int = 1
    @State private var faseBieden: Bool = true
    @State private var biedingen: [Int]
    @State private var behaald: [Int]
    @State private var totaalScores: [Int]
    @State private var progressie: [RoundScoreDataPoint] = []
    @State private var showRulesSheet: Bool = false
    @State private var showResetAlert: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _biedingen = State(initialValue: Array(repeating: 0, count: spelers.count))
        _behaald = State(initialValue: Array(repeating: 0, count: spelers.count))
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var totaalGeboden: Int { biedingen.reduce(0, +) }
    private var totaalBehaald: Int { behaald.reduce(0, +) }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerCard
                phaseSwitcher
                playersInputSection
                actionButtonSection
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Wizard")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: { showRulesSheet = true }) { Image(systemName: "book.closed.fill") }
                Button(action: { showResetAlert = true }) { Image(systemName: "arrow.counterclockwise") }
            }
        }
        .onAppear {
            restoreDraftIfNeeded()
            if progressie.isEmpty {
                progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
            }
        }
        .alert("Wizard opnieuw starten?", isPresented: $showResetAlert) {
            Button("Annuleren", role: .cancel) {}
            Button("Opnieuw", role: .destructive) { resetGame() }
        }
        .sheet(isPresented: $showRulesSheet) { WizardRulesSheet() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Wizard",
                winnaarNaam: winnaarNaam,
                spelersNamen: ranked.map { $0.name },
                scores: ranked.map { $0.score },
                isLowestScoreWins: false,
                scoreProgression: progressie,
                onReset: { resetGame(); showWinnaarView = false }
            )
        }
    }

    private var headerCard: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RONDE \(huidigeRonde) VAN \(maxRondes) • \(huidigeRonde) KAARTEN")
                        .font(.caption2).fontWeight(.bold).foregroundColor(.indigo)
                    Text(faseBieden ? "Stap 1: Slagen Voorspellen" : "Stap 2: Behaalde Slagen Invullen")
                        .font(.headline).fontWeight(.heavy)
                }
                Spacer()
                Text(faseBieden ? "Bod: \(totaalGeboden)/\(huidigeRonde)" : "Slagen: \(totaalBehaald)/\(huidigeRonde)")
                    .font(.caption).fontWeight(.heavy)
                    .foregroundColor((!faseBieden && totaalBehaald != huidigeRonde) ? .orange : .indigo)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Color.indigo.opacity(0.12)).clipShape(Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(ranked.enumerated()), id: \.offset) { rank, item in
                        Text("\(rank == 0 ? "🧙‍♂️" : "#\(rank + 1)") \(item.name): \(item.score)")
                            .font(.caption2).fontWeight(.bold)
                            .padding(.horizontal, 10).padding(.vertical, 5)
                            .background(rank == 0 ? Color.indigo.opacity(0.16) : Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(16).padding(.horizontal)
    }

    private var phaseSwitcher: some View {
        Picker("Fase", selection: $faseBieden) {
            Text("1. Voorspellen").tag(true)
            Text("2. Behaalde slagen").tag(false)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    private var playersInputSection: some View {
        VStack(spacing: 10) {
            ForEach(spelers.indices, id: \.self) { idx in
                let bid = biedingen[safe: idx] ?? 0
                let won = behaald[safe: idx] ?? 0
                let roundDelta = (bid == won) ? (20 + 10 * won) : (-10 * abs(bid - won))

                HStack {
                    PlayerAvatarView(name: spelers[idx], size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(spelers[idx]).font(.subheadline).fontWeight(.bold)
                        if faseBieden {
                            Text("Totaal: \(totaalScores[safe: idx] ?? 0) pt").font(.caption2).foregroundColor(.secondary)
                        } else {
                            Text("Bod: \(bid) • Ronde: \(roundDelta >= 0 ? "+\(roundDelta)" : "\(roundDelta)") pt")
                                .font(.caption2)
                                .foregroundColor(roundDelta >= 0 ? .green : .red)
                        }
                    }
                    Spacer()

                    HStack(spacing: 10) {
                        Button(action: {
                            hapticManager.light()
                            if faseBieden {
                                biedingen[idx] = max(0, biedingen[idx] - 1)
                            } else {
                                behaald[idx] = max(0, behaald[idx] - 1)
                            }
                            saveActiveSession()
                        }) {
                            Image(systemName: "minus").font(.caption.bold()).foregroundColor(.white)
                                .frame(width: 32, height: 32).background(Color.red.opacity(0.85)).clipShape(Circle())
                        }

                        Text("\(faseBieden ? bid : won)")
                            .font(.title3).fontWeight(.heavy).frame(minWidth: 26)

                        Button(action: {
                            hapticManager.light()
                            if faseBieden {
                                biedingen[idx] = min(huidigeRonde, biedingen[idx] + 1)
                            } else {
                                behaald[idx] = min(huidigeRonde, behaald[idx] + 1)
                            }
                            saveActiveSession()
                        }) {
                            Image(systemName: "plus").font(.caption.bold()).foregroundColor(.white)
                                .frame(width: 32, height: 32).background(Color.indigo).clipShape(Circle())
                        }
                    }
                }
                .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
            }
        }
        .padding(.horizontal)
    }

    private var actionButtonSection: some View {
        VStack(spacing: 10) {
            if faseBieden {
                Button(action: {
                    hapticManager.medium()
                    faseBieden = false
                    saveActiveSession()
                }) {
                    Text("Biedingen bevestigen ➔ Slagen invullen")
                        .font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding()
                        .background(Color.indigo).cornerRadius(14)
                }
            } else {
                Button(action: { completeRound() }) {
                    Text(huidigeRonde >= maxRondes ? "Laatste Ronde Afronden 🏆" : "Ronde \(huidigeRonde) Opslaan ➔ Ronde \(huidigeRonde + 1)")
                        .font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding()
                        .background(LinearGradient(colors: [.indigo, .blue], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(14)
                }
            }

            if huidigeRonde > 1 {
                Button(action: { finishGame() }) {
                    Text("Spel eerder afronden & opslaan")
                        .font(.footnote).fontWeight(.semibold).foregroundColor(.indigo)
                }
            }
        }
        .padding(.horizontal).padding(.bottom, 20)
    }

    private func completeRound() {
        for i in spelers.indices {
            let diff = abs(biedingen[i] - behaald[i])
            let delta = (diff == 0) ? (20 + 10 * behaald[i]) : (-10 * diff)
            totaalScores[i] += delta
            progressie.append(RoundScoreDataPoint(round: huidigeRonde, playerName: spelers[i], cumulativeScore: totaalScores[i]))
        }
        biedingen = Array(repeating: 0, count: spelers.count)
        behaald = Array(repeating: 0, count: spelers.count)
        faseBieden = true

        if huidigeRonde >= maxRondes {
            finishGame()
        } else {
            huidigeRonde += 1
            soundManager.playTick()
            hapticManager.success()
            saveActiveSession()
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalScores[safe: $0] ?? 0) }
        scoreManager.saveGame(gameName: "Wizard", playerScores: detailed, winnerName: winnaarNaam, scoreProgression: progressie)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        faseBieden = true
        biedingen = Array(repeating: 0, count: spelers.count)
        behaald = Array(repeating: 0, count: spelers.count)
        totaalScores = Array(repeating: 0, count: spelers.count)
        progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Wizard",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde)/\(maxRondes) • Leider: \(ranked.first?.name ?? "-")",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "faseBieden": faseBieden ? "1" : "0",
                "biedingen": biedingen.map(String.init).joined(separator: ","),
                "behaald": behaald.map(String.init).joined(separator: ","),
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession, draft.gameName == "Wizard", draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") { huidigeRonde = r }
        faseBieden = (draft.stateData["faseBieden"] ?? "1") == "1"
        if let b = draft.stateData["biedingen"]?.split(separator: ",").compactMap({ Int($0) }), b.count == spelers.count { biedingen = b }
        if let g = draft.stateData["behaald"]?.split(separator: ",").compactMap({ Int($0) }), g.count == spelers.count { behaald = g }
        if let t = draft.stateData["totaalScores"]?.split(separator: ",").compactMap({ Int($0) }), t.count == spelers.count { totaalScores = t }
    }
}

struct WizardRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Spelverloop")) {
                    Text("In ronde 1 krijgt iedereen 1 kaart, in ronde 2 twee kaarten, enz. (60 ÷ aantal spelers rondes). De bovenste kaart bepaalt troef.").font(.footnote)
                }
                Section(header: Text("Voorspellen & Scoren")) {
                    Text("• Voorspel vóór het spelen exact hoeveel slagen je gaat halen.\n• Precies goed: +20 punten + 10 punten per gehaalde slag (0 goed = +20 pt!).\n• Fout: -10 punten per slag verschil.").font(.footnote)
                }
                Section(header: Text("Speciale kaarten")) {
                    Text("• Wizard (Tovenaar): wint altijd de slag (eerste gespeelde Wizard wint).\n• Nar (Jester): verliest altijd de slag (tenzij alleen Narren worden gespeeld).").font(.footnote)
                }
            }
            .navigationTitle("Wizard Regels")
            .toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Sluiten") { dismiss() } } }
        }
    }
}
