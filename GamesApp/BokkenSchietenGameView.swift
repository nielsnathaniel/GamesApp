import SwiftUI

struct BokkenSchietenRondeRecord: Identifiable {
    let id = UUID()
    let ronde: Int
    let geitenLimiet: Int
    let geitenPerSpeler: [Int]
    let puntenPerSpeler: [Int]
}

struct BokkenSchietenGameView: View {
    let spelers: [String]
    let doelRondes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var huidigeRonde: Int = 1
    @State private var geitenLimiet: Int = 0
    @State private var heuvelKaarten: [Int] = [0, 0, 0, 0]
    @State private var geitenDezeRonde: [Int]
    @State private var totaleScores: [Int]
    @State private var geschiedenis: [BokkenSchietenRondeRecord] = []

    // UI States
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetDialog: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false

    private var isPerSpel: Bool {
        doelRondes == 1
    }

    init(spelers: [String], doelRondes: Int = 4) {
        self.spelers = spelers
        self.doelRondes = doelRondes
        _geitenDezeRonde = State(initialValue: Array(repeating: 0, count: spelers.count))
        _totaleScores = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header Card: Ronde & Geitenlimiet
                heuvelHeaderCard

                // Spelers Kaarten: Geiten invoer & Bok indicator
                spelersGeitenSection

                // Tussenstand / Score overzicht
                tussenstandSection

                // Volgende Ronde / Voltooi Knop
                Button(action: {
                    if huidigeRonde >= doelRondes {
                        voltooiSpel()
                    } else {
                        voltooiRonde()
                    }
                }) {
                    HStack {
                        Image(systemName: huidigeRonde >= doelRondes ? "flag.checkered" : "arrow.right.circle.fill")
                        Text(huidigeRonde >= doelRondes ? "Spel Afronden" : "Ronde \(huidigeRonde) Voltooien")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(12)
                    .shadow(color: Color.green.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Bokken Schieten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { showRulesSheet = true }) {
                        Label("Spelregels", systemImage: "questionmark.circle")
                    }
                    if !isPerSpel {
                        Button(action: { showPuntenWijzigenSheet = true }) {
                            Label("Tussenstand Wijzigen", systemImage: "pencil")
                        }
                    }
                    Button(role: .destructive, action: { showResetDialog = true }) {
                        Label("Spel Resetten", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.green)
                }
            }
        }
        .onAppear {
            restoreDraftIfNeeded()
            saveActiveSession()
        }
        .alert("Spel opnieuw beginnen?", isPresented: $showResetDialog) {
            Button("Annuleer", role: .cancel) {}
            Button("Reset Spel", role: .destructive) {
                resetGame()
            }
        } message: {
            Text("Alle rondes en scores worden gewist.")
        }
        .sheet(isPresented: $showRulesSheet) {
            BokkenSchietenRulesSheet()
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaleScores,
                titel: "Tussenstand Aanpassen",
                subtitel: "Pas de totale scores handmatig aan.",
                isLowestScoreWins: false
            ) { nieuweScores in
                for i in 0..<spelers.count {
                    if i < nieuweScores.count {
                        totaleScores[i] = nieuweScores[i]
                    }
                }
                saveActiveSession()
            }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Bokken Schieten",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaleScores,
                isLowestScoreWins: false,
                onReset: {
                    resetGame()
                    showWinnaarView = false
                }
            )
        }
    }

    // MARK: - Heuvel Header Card
    private var heuvelHeaderCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isPerSpel ? "LOS SPEL • DICHTST BIJ LIMIET WINT" : "RONDE \(huidigeRonde) VAN \(doelRondes)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)

                    Text("De Geitenheuvel")
                        .font(.title2)
                        .fontWeight(.bold)
                }

                Spacer()

                // Limiet badge
                VStack(alignment: .trailing, spacing: 1) {
                    Text("GEITENLIMIET")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        Text("🏔️")
                        Text("\(geitenLimiet)")
                            .font(.title)
                            .fontWeight(.heavy)
                            .foregroundColor(.green)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.green.opacity(0.12))
                .cornerRadius(10)
            }

            Divider()

            // Heuvelkaarten bouwer (4 losse heuvelkaarten in een ruim 2x2 grid met grote knoppen)
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Heuvelkaarten (Slag 1 t/m 4)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Som = \(heuvelKaarten.reduce(0, +))")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }

                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10)
                    ],
                    spacing: 10
                ) {
                    ForEach(0..<4, id: \.self) { idx in
                        VStack(spacing: 8) {
                            Text("Heuvelkaart \(idx + 1)")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)

                            HStack(spacing: 8) {
                                Button(action: {
                                    if heuvelKaarten[idx] > 0 {
                                        heuvelKaarten[idx] -= 1
                                        hapticManager.playTickHaptic()
                                        updateLimietFromKaarten()
                                    }
                                }) {
                                    Image(systemName: "minus")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(heuvelKaarten[idx] > 0 ? .primary : .secondary.opacity(0.4))
                                        .frame(width: 44, height: 44)
                                        .background(Color(UIColor.tertiarySystemFill))
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                                .disabled(heuvelKaarten[idx] <= 0)

                                Text("\(heuvelKaarten[idx])")
                                    .font(.title2)
                                    .fontWeight(.heavy)
                                    .monospacedDigit()
                                    .frame(maxWidth: .infinity)

                                Button(action: {
                                    if heuvelKaarten[idx] < 20 {
                                        heuvelKaarten[idx] += 1
                                        hapticManager.playTickHaptic()
                                        updateLimietFromKaarten()
                                    }
                                }) {
                                    Image(systemName: "plus")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 44, height: 44)
                                        .background(Color.green)
                                        .cornerRadius(12)
                                }
                                .buttonStyle(.plain)
                                .disabled(heuvelKaarten[idx] >= 20)
                            }
                        }
                        .padding(10)
                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Spelers Geiten Invoer
    private var spelersGeitenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Geiten per Speler (uit 8 slagen)")
                    .font(.headline)
                Spacer()
                Text("Limiet: \(geitenLimiet)")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.green)
            }
            .padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<spelers.count, id: \.self) { index in
                    spelerGeitenCard(index: index)
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func spelerGeitenCard(index: Int) -> some View {
        let geiten = geitenDezeRonde[safe: index] ?? 0
        let heeftBokGeschoten = geitenLimiet > 0 && geiten > geitenLimiet

        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelers[safe: index] ?? "Speler \(index + 1)")
                        .font(.headline)
                        .foregroundColor(.primary)

                    if heeftBokGeschoten {
                        Text("💥 BOK GESCHOTEN! (+0 pt)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    } else if geiten > 0 && geitenLimiet == 0 {
                        Text("🏔️ Vul eerst de heuvelkaarten in")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                    } else if geiten > 0 {
                        if isPerSpel {
                            let verschil = geitenLimiet - geiten
                            Text(verschil == 0 ? "🎯 Exact op de limiet!" : "🟢 \(verschil) onder limiet")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.green)
                        } else {
                            Text("🟢 Binnen limiet (+\(geiten) pt)")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.green)
                        }
                    } else {
                        Text("Nog geen geiten ingevoerd")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Geiten Teller
                HStack(spacing: 4) {
                    Text("🐐")
                    Text("\(geiten)")
                        .font(.title)
                        .fontWeight(.heavy)
                        .foregroundColor(heeftBokGeschoten ? .red : .primary)
                }
            }

            // Knoppen balk (-5, -1 in rood; +1, +5 in groen)
            HStack(spacing: 8) {
                Button(action: {
                    if geitenDezeRonde[index] >= 5 {
                        geitenDezeRonde[index] -= 5
                        hapticManager.playImpact(.light)
                        saveActiveSession()
                    } else if geitenDezeRonde[index] > 0 {
                        geitenDezeRonde[index] = 0
                        hapticManager.playImpact(.light)
                        saveActiveSession()
                    }
                }) {
                    Text("-5")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(Color.red.opacity(geiten > 0 ? 0.85 : 0.35))
                        .cornerRadius(8)
                }
                .disabled(geiten <= 0)

                Button(action: {
                    if geitenDezeRonde[index] > 0 {
                        geitenDezeRonde[index] -= 1
                        hapticManager.playImpact(.light)
                        saveActiveSession()
                    }
                }) {
                    Text("-1")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(Color.red.opacity(geiten > 0 ? 1.0 : 0.35))
                        .cornerRadius(8)
                }
                .disabled(geiten <= 0)

                Spacer()

                Button(action: {
                    geitenDezeRonde[index] += 1
                    hapticManager.playImpact(.medium)
                    if geitenLimiet > 0 && geitenDezeRonde[index] == geitenLimiet + 1 {
                        soundManager.playBuzzer()
                    } else {
                        soundManager.playTick()
                    }
                    saveActiveSession()
                }) {
                    Text("+1")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(Color.green)
                        .cornerRadius(8)
                }

                Button(action: {
                    geitenDezeRonde[index] += 5
                    hapticManager.playImpact(.heavy)
                    if geitenLimiet > 0 && geitenDezeRonde[index] > geitenLimiet {
                        soundManager.playBuzzer()
                    } else {
                        soundManager.playTick()
                    }
                    saveActiveSession()
                }) {
                    Text("+5")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 38)
                        .background(Color.green.opacity(0.85))
                        .cornerRadius(8)
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(heeftBokGeschoten ? Color.red.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Tussenstand Section
    private var tussenstandSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(isPerSpel ? "Stand (dichtst bij limiet)" : "Totale Stand")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 6) {
                let liveScores: [Int] = isPerSpel
                    ? spelers.indices.map { i in
                        let g = geitenDezeRonde[safe: i] ?? 0
                        return (geitenLimiet > 0 && g <= geitenLimiet) ? g : 0
                    }
                    : totaleScores

                let sortedIndices = spelers.indices.sorted { liveScores[$0] > liveScores[$1] }
                ForEach(sortedIndices.indices, id: \.self) { rank in
                    let pIdx = sortedIndices[rank]
                    let score = liveScores[safe: pIdx] ?? 0
                    let geiten = geitenDezeRonde[safe: pIdx] ?? 0
                    let isBok = isPerSpel && geitenLimiet > 0 && geiten > geitenLimiet

                    HStack {
                        Text("\(rank + 1).")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(rank == 0 && score > 0 ? .green : .secondary)
                            .frame(width: 24)

                        Text(spelers[safe: pIdx] ?? "")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        if rank == 0 && score > 0 {
                            Text("👑")
                                .font(.caption)
                        }

                        Spacer()

                        if isPerSpel {
                            if isBok {
                                Text("💥 Bok (0)")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.red)
                            } else if geitenLimiet > 0 && score > 0 {
                                let verschil = geitenLimiet - score
                                Text(verschil == 0 ? "\(score) 🐐 (exact!)" : "\(score) 🐐 (-\(verschil))")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(rank == 0 ? .green : .primary)
                            } else {
                                Text("\(score) 🐐")
                                    .font(.subheadline)
                                    .fontWeight(.bold)
                                    .foregroundColor(.secondary)
                            }
                        } else {
                            Text("\(score) pt")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(rank == 0 ? .green : .primary)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Acties
    private func updateLimietFromKaarten() {
        geitenLimiet = heuvelKaarten.reduce(0, +)
        saveActiveSession()
    }

    private func voltooiRonde() {
        // Bereken ronde punten
        var rondePunten: [Int] = []
        var iemandBok = false
        for i in 0..<spelers.count {
            let geiten = geitenDezeRonde[safe: i] ?? 0
            if geiten <= geitenLimiet {
                totaleScores[i] += geiten
                rondePunten.append(geiten)
            } else {
                rondePunten.append(0)
                iemandBok = true
            }
        }

        if iemandBok {
            soundManager.playBuzzer()
        } else {
            soundManager.playSuccess()
        }

        geschiedenis.append(
            BokkenSchietenRondeRecord(
                ronde: huidigeRonde,
                geitenLimiet: geitenLimiet,
                geitenPerSpeler: geitenDezeRonde,
                puntenPerSpeler: rondePunten
            )
        )

        huidigeRonde += 1
        geitenDezeRonde = Array(repeating: 0, count: spelers.count)
        heuvelKaarten = [0, 0, 0, 0]
        geitenLimiet = 0

        hapticManager.playImpact(.heavy)
        saveActiveSession()
    }

    private func voltooiSpel() {
        // Laatste ronde (of het enige spel) berekenen
        for i in 0..<spelers.count {
            let geiten = geitenDezeRonde[safe: i] ?? 0
            let geldigeScore = (geitenLimiet > 0 && geiten <= geitenLimiet) ? geiten : 0
            if isPerSpel {
                totaleScores[i] = geldigeScore
            } else {
                totaleScores[i] += geldigeScore
            }
        }

        let maxScore = totaleScores.max() ?? 0
        let winIndex = totaleScores.firstIndex(of: maxScore) ?? 0
        winnaarNaam = spelers[safe: winIndex] ?? "Speler 1"

        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()

        // Opslaan in ScoreManager
        let detailed = spelers.indices.map { i in
            (name: spelers[i], score: totaleScores[safe: i] ?? 0)
        }
        scoreManager.saveGame(gameName: "Bokken Schieten", playerScores: detailed, winnerName: winnaarNaam)

        showWinnaarView = true
    }

    private var winnaarScoresSummary: [PlayerScore] {
        spelers.indices.map { i in
            PlayerScore(
                playerName: spelers[i],
                score: totaleScores[safe: i] ?? 0,
                isWinner: spelers[i] == winnaarNaam
            )
        }
    }

    private func resetGame() {
        huidigeRonde = 1
        geitenLimiet = 0
        heuvelKaarten = [0, 0, 0, 0]
        geitenDezeRonde = Array(repeating: 0, count: spelers.count)
        totaleScores = Array(repeating: 0, count: spelers.count)
        geschiedenis = []
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Bokken Schieten",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: isPerSpel ? "Los spel • Limiet: \(geitenLimiet)" : "Ronde \(huidigeRonde)/\(doelRondes) • Limiet: \(geitenLimiet)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "doelRondes": "\(doelRondes)",
                "geitenLimiet": "\(geitenLimiet)",
                "heuvelKaarten": heuvelKaarten.map { String($0) }.joined(separator: ","),
                "totaleScores": totaleScores.map { String($0) }.joined(separator: ","),
                "geitenDezeRonde": geitenDezeRonde.map { String($0) }.joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Bokken Schieten",
              draft.playerNames == spelers else { return }

        if let r = draft.stateData["huidigeRonde"], let rInt = Int(r) {
            huidigeRonde = rInt
        }
        if let hk = draft.stateData["heuvelKaarten"] {
            let items = hk.split(separator: ",").compactMap { Int($0) }
            if items.count == 4 {
                heuvelKaarten = items
                geitenLimiet = items.reduce(0, +)
            }
        }
        if let lim = draft.stateData["geitenLimiet"], let limInt = Int(lim) {
            geitenLimiet = limInt
        }
        if let tot = draft.stateData["totaleScores"] {
            let items = tot.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                totaleScores = items
            }
        }
        if let g = draft.stateData["geitenDezeRonde"] {
            let items = g.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                geitenDezeRonde = items
            }
        }
    }
}
