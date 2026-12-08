import SwiftUI

struct LamaCadabraRondeRecord: Identifiable {
    let id = UUID()
    let ronde: Int
    let deltaPerSpeler: [Int]
}

struct LamaCadabraGameView: View {
    let spelers: [String]
    let verliesLimiet: Int
    let startFiches: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var huidigeRonde: Int = 1
    // Unieke kaarten geselecteerd per speler deze ronde: waarden 1..6 en 10 (Lama)
    @State private var geselecteerdeKaarten: [Set<Int>]
    // Wie heeft het blauwe magische fiche aan het einde van deze ronde? (-1 = niemand)
    @State private var magischFicheSpelerIndex: Int = -1
    // Extra fiches tijdens de ronde doorgegeven/gewonnen/ingeleverd (kan negatief zijn, bijv. -1 of -10 bij lege hand)
    @State private var extraFichesDelta: [Int]
    // Cumulatieve totaalscore (minpunten) per speler
    @State private var totaleScores: [Int]
    @State private var geschiedenis: [LamaCadabraRondeRecord] = []

    // UI States
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetDialog: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false

    private let kaartOpties: [(waarde: Int, label: String)] = [
        (1, "1"), (2, "2"), (3, "3"), (4, "4"), (5, "5"), (6, "6"), (10, "🦙")
    ]

    init(spelers: [String], verliesLimiet: Int = 40, startFiches: Int = 3) {
        self.spelers = spelers
        self.verliesLimiet = verliesLimiet
        self.startFiches = startFiches
        _geselecteerdeKaarten = State(initialValue: Array(repeating: Set<Int>(), count: spelers.count))
        _extraFichesDelta = State(initialValue: Array(repeating: 0, count: spelers.count))
        _totaleScores = State(initialValue: Array(repeating: startFiches, count: spelers.count))
    }

    private func rondeDelta(voor index: Int) -> Int {
        let kaartenSom = (geselecteerdeKaarten[safe: index] ?? []).reduce(0, +)
        let magisch = (magischFicheSpelerIndex == index) ? 10 : 0
        let extra = extraFichesDelta[safe: index] ?? 0
        return kaartenSom + magisch + extra
    }

    private func nieuwTotaal(voor index: Int) -> Int {
        let basis = totaleScores[safe: index] ?? 0
        return max(0, basis + rondeDelta(voor: index))
    }

    private var iemandBereiktLimiet: Bool {
        spelers.indices.contains { nieuwTotaal(voor: $0) >= verliesLimiet }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header Card
                headerCard

                // Spelerskaarten met unieke kaart-kiezer (1-6, Lama, Magisch fiche & fiches inleveren/doorgeven)
                spelersSection

                // Tussenstand (Minste minpunten wint)
                tussenstandSection

                // Geschiedenis
                if !geschiedenis.isEmpty {
                    geschiedenisSection
                }

                // Ronde Voltooien / Spel Afronden Knop
                Button(action: {
                    if iemandBereiktLimiet {
                        voltooiSpel()
                    } else {
                        voltooiRonde()
                    }
                }) {
                    HStack {
                        Image(systemName: iemandBereiktLimiet ? "flag.checkered" : "arrow.right.circle.fill")
                        Text(iemandBereiktLimiet ? "Spel Afronden (Limiet bereikt!)" : "Ronde \(huidigeRonde) Voltooien")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(iemandBereiktLimiet ? Color.red : Color.pink)
                    .cornerRadius(12)
                    .shadow(color: (iemandBereiktLimiet ? Color.red : Color.pink).opacity(0.35), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Lama Cadabra")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { showRulesSheet = true }) {
                        Label("Spelregels", systemImage: "questionmark.circle")
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Label("Tussenstand Wijzigen", systemImage: "pencil")
                    }
                    Button(action: { voltooiSpel() }) {
                        Label("Spel Nu Afronden", systemImage: "flag.checkered")
                    }
                    Button(role: .destructive, action: { showResetDialog = true }) {
                        Label("Spel Resetten", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.pink)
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
            Text("Alle rondes en fiches worden teruggezet naar het begin.")
        }
        .sheet(isPresented: $showRulesSheet) {
            LamaCadabraRulesSheet()
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaleScores,
                titel: "Tussenstand Aanpassen",
                subtitel: "Pas de totale minpunten (fiches) handmatig aan.",
                isLowestScoreWins: true
            ) { nieuweScores in
                for i in 0..<spelers.count {
                    if i < nieuweScores.count {
                        totaleScores[i] = max(0, nieuweScores[i])
                    }
                }
                saveActiveSession()
            }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Lama Cadabra",
                winnaarNaam: winnaarNaam,
                spelersNamen: gesorteerdeSpelersVoorWinnaar.map { $0.name },
                scores: gesorteerdeSpelersVoorWinnaar.map { $0.score },
                isLowestScoreWins: true,
                onReset: {
                    resetGame()
                    showWinnaarView = false
                }
            )
        }
    }

    private var gesorteerdeSpelersVoorWinnaar: [(name: String, score: Int)] {
        spelers.indices
            .map { (name: spelers[$0], score: totaleScores[safe: $0] ?? 0) }
            .sorted { $0.score < $1.score }
    }

    // MARK: - Header Card
    private var headerCard: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("RONDE \(huidigeRonde) • L.A.M.A. CADABRA")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.pink)

                    Text("Minpunten & Fiches")
                        .font(.title2)
                        .fontWeight(.bold)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 1) {
                    Text("EINDLIMIET")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        Text("🦙")
                        Text("\(verliesLimiet) pt")
                            .font(.title3)
                            .fontWeight(.heavy)
                            .foregroundColor(.pink)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.pink.opacity(0.12))
                .cornerRadius(10)
            }

            Text("Tik per speler de unieke overgebleven handkaarten aan (dubbele waarden tellen maar 1×!). Hand leeg? Lever een wit (-1) of zwart (-10) fiche in.")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Spelers Section
    private var spelersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Kaarten & Fiches Deze Ronde")
                    .font(.headline)
                Spacer()
                Text("Minste punten wint")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.pink)
            }
            .padding(.horizontal)

            VStack(spacing: 12) {
                ForEach(0..<spelers.count, id: \.self) { index in
                    spelerCard(index: index)
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func spelerCard(index: Int) -> some View {
        let kaarten = geselecteerdeKaarten[safe: index] ?? []
        let heeftMagisch = magischFicheSpelerIndex == index
        let extra = extraFichesDelta[safe: index] ?? 0
        let delta = rondeDelta(voor: index)
        let totaal = nieuwTotaal(voor: index)
        let isLimiet = totaal >= verliesLimiet
        let zwarteFiches = totaal / 10
        let witteFiches = totaal % 10

        VStack(spacing: 10) {
            // Speler header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelers[safe: index] ?? "Speler \(index + 1)")
                        .font(.headline)

                    if isLimiet {
                        Text("💀 LIMIET BEREIKT! (\(totaal) ≥ \(verliesLimiet) pt)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    } else if kaarten.isEmpty && !heeftMagisch {
                        Text("🎩 Hand leeg! Lever 1 fiche in (-1 of -10)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                    } else {
                        Text("Fiches na ronde: ⚫ \(zwarteFiches)×10  ⚪ \(witteFiches)×1")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(delta > 0 ? "+\(delta)" : "\(delta)")
                        .font(.title2)
                        .fontWeight(.heavy)
                        .monospacedDigit()
                        .foregroundColor(isLimiet ? .red : (delta < 0 ? .green : (delta == 0 ? .secondary : .pink)))
                    Text("Totaal: \(totaal) pt")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(isLimiet ? .red : .primary)
                }
            }

            // Voortgangsbalk naar limiet
            let progress = min(1.0, Double(totaal) / Double(max(1, verliesLimiet)))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(UIColor.tertiarySystemFill))
                        .frame(height: 6)
                    Capsule()
                        .fill(isLimiet ? Color.red : (progress > 0.75 ? Color.orange : Color.pink))
                        .frame(width: geo.size.width * progress, height: 6)
                }
            }
            .frame(height: 6)

            // Unieke kaarten toggle balk (1 t/m 6 en Lama)
            HStack(spacing: 6) {
                ForEach(kaartOpties, id: \.waarde) { optie in
                    let isSelected = kaarten.contains(optie.waarde)
                    Button(action: {
                        toggleKaart(spelerIndex: index, waarde: optie.waarde)
                    }) {
                        Text(optie.label)
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(isSelected ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 38)
                            .background(isSelected ? (optie.waarde == 10 ? Color.purple : Color.pink) : Color(UIColor.tertiarySystemGroupedBackground))
                            .cornerRadius(8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Color.clear : Color.pink.opacity(0.2), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Magisch fiche & fiche-aanpassing (-10, -1, +1, +10)
            HStack(spacing: 6) {
                // Blauwe Magisch Fiche toggle (+10)
                Button(action: {
                    if magischFicheSpelerIndex == index {
                        magischFicheSpelerIndex = -1
                    } else {
                        magischFicheSpelerIndex = index
                    }
                    hapticManager.playTickHaptic()
                    if nieuwTotaal(voor: index) >= verliesLimiet {
                        soundManager.playBuzzer()
                    } else {
                        soundManager.playTick()
                    }
                    saveActiveSession()
                }) {
                    HStack(spacing: 3) {
                        Text("✨")
                        Text(heeftMagisch ? "Magisch +10" : "Magisch")
                            .font(.caption)
                            .fontWeight(.bold)
                            .lineLimit(1)
                    }
                    .foregroundColor(heeftMagisch ? .white : .blue)
                    .padding(.horizontal, 10)
                    .frame(height: 34)
                    .background(heeftMagisch ? Color.blue : Color.blue.opacity(0.14))
                    .cornerRadius(8)
                }
                .buttonStyle(.plain)

                Spacer()

                // Fiches inleveren / doorgeven (-10, -1 in groen/rood en +1)
                Button(action: {
                    pasExtraFichesAan(spelerIndex: index, delta: -10)
                }) {
                    Text("-10")
                        .font(.caption).fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 34)
                        .background(Color.green.opacity(totaal >= 10 || extra > 0 ? 0.9 : 0.3))
                        .cornerRadius(8)
                }
                .disabled(totaal <= 0)

                Button(action: {
                    pasExtraFichesAan(spelerIndex: index, delta: -1)
                }) {
                    Text("-1")
                        .font(.caption).fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 34)
                        .background(Color.green.opacity(totaal > 0 ? 1.0 : 0.3))
                        .cornerRadius(8)
                }
                .disabled(totaal <= 0)

                Button(action: {
                    pasExtraFichesAan(spelerIndex: index, delta: 1)
                }) {
                    Text("+1")
                        .font(.caption).fontWeight(.bold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 9)
                        .frame(height: 34)
                        .background(Color.red.opacity(0.85))
                        .cornerRadius(8)
                }

                if extra != 0 {
                    Button(action: {
                        extraFichesDelta[index] = 0
                        hapticManager.playTickHaptic()
                        saveActiveSession()
                    }) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .frame(width: 28, height: 34)
                            .background(Color(UIColor.tertiarySystemFill))
                            .cornerRadius(8)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isLimiet ? Color.red.opacity(0.6) : (heeftMagisch ? Color.blue.opacity(0.4) : Color.clear), lineWidth: 1.5)
        )
    }

    // MARK: - Tussenstand Section
    private var tussenstandSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tussenstand (Minste wint)")
                    .font(.headline)
                Spacer()
                Text("Limiet: \(verliesLimiet) pt")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.pink)
            }
            .padding(.horizontal)

            let sortedIndices = spelers.indices.sorted { nieuwTotaal(voor: $0) < nieuwTotaal(voor: $1) }

            VStack(spacing: 6) {
                ForEach(sortedIndices.indices, id: \.self) { rank in
                    let pIdx = sortedIndices[rank]
                    let tot = nieuwTotaal(voor: pIdx)
                    let isLimiet = tot >= verliesLimiet
                    let zw = tot / 10
                    let wi = tot % 10

                    HStack {
                        Text("\(rank + 1).")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(rank == 0 ? .green : (isLimiet ? .red : .secondary))
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 4) {
                                Text(spelers[safe: pIdx] ?? "")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                if rank == 0 {
                                    Text("👑")
                                        .font(.caption)
                                } else if isLimiet {
                                    Text("💀")
                                        .font(.caption)
                                }
                            }
                            Text("⚫ \(zw)  ⚪ \(wi)")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Text("\(tot) pt")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(isLimiet ? .red : (rank == 0 ? .green : .primary))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(isLimiet ? Color.red.opacity(0.08) : Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Geschiedenis
    private var geschiedenisSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Vorige Rondes")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 8) {
                ForEach(geschiedenis) { rec in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Ronde \(rec.ronde)")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.pink)

                        Divider()

                        HStack {
                            ForEach(0..<spelers.count, id: \.self) { idx in
                                let d = rec.deltaPerSpeler[safe: idx] ?? 0
                                VStack(spacing: 2) {
                                    Text(spelers[idx].prefix(5))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text(d > 0 ? "+\(d)" : "\(d)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(d <= 0 ? .green : .pink)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(10)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Acties
    private func toggleKaart(spelerIndex: Int, waarde: Int) {
        guard spelerIndex < geselecteerdeKaarten.count else { return }
        let oudTotaal = nieuwTotaal(voor: spelerIndex)
        if geselecteerdeKaarten[spelerIndex].contains(waarde) {
            geselecteerdeKaarten[spelerIndex].remove(waarde)
            hapticManager.playImpact(.light)
            soundManager.playTick()
        } else {
            geselecteerdeKaarten[spelerIndex].insert(waarde)
            hapticManager.playImpact(waarde == 10 ? .heavy : .medium)
            if oudTotaal < verliesLimiet && nieuwTotaal(voor: spelerIndex) >= verliesLimiet {
                soundManager.playBuzzer()
            } else {
                soundManager.playTick()
            }
        }
        saveActiveSession()
    }

    private func pasExtraFichesAan(spelerIndex: Int, delta: Int) {
        guard spelerIndex < extraFichesDelta.count else { return }
        let basis = totaleScores[safe: spelerIndex] ?? 0
        let kaartenSom = (geselecteerdeKaarten[safe: spelerIndex] ?? []).reduce(0, +)
        let magisch = (magischFicheSpelerIndex == spelerIndex) ? 10 : 0
        let nieuwExtra = extraFichesDelta[spelerIndex] + delta
        // Voorkom negatief totaal
        let minExtra = -(basis + kaartenSom + magisch)
        extraFichesDelta[spelerIndex] = max(minExtra, nieuwExtra)

        hapticManager.playImpact(.light)
        soundManager.playTick()
        saveActiveSession()
    }

    private func voltooiRonde() {
        var deltas: [Int] = []
        for i in 0..<spelers.count {
            let d = rondeDelta(voor: i)
            deltas.append(d)
            totaleScores[i] = max(0, totaleScores[i] + d)
        }

        geschiedenis.append(
            LamaCadabraRondeRecord(ronde: huidigeRonde, deltaPerSpeler: deltas)
        )

        geselecteerdeKaarten = Array(repeating: Set<Int>(), count: spelers.count)
        extraFichesDelta = Array(repeating: 0, count: spelers.count)
        magischFicheSpelerIndex = -1

        if totaleScores.contains(where: { $0 >= verliesLimiet }) {
            afrondenNaScoreUpdate()
            return
        }

        huidigeRonde += 1
        soundManager.playSuccess()
        hapticManager.playImpact(.heavy)
        saveActiveSession()
    }

    private func voltooiSpel() {
        let heeftInvoer = spelers.indices.contains { i in
            !(geselecteerdeKaarten[safe: i]?.isEmpty ?? true) ||
            (extraFichesDelta[safe: i] ?? 0) != 0 ||
            magischFicheSpelerIndex == i
        }
        if heeftInvoer {
            var deltas: [Int] = []
            for i in 0..<spelers.count {
                let d = rondeDelta(voor: i)
                deltas.append(d)
                totaleScores[i] = max(0, totaleScores[i] + d)
            }
            geschiedenis.append(
                LamaCadabraRondeRecord(ronde: huidigeRonde, deltaPerSpeler: deltas)
            )
            geselecteerdeKaarten = Array(repeating: Set<Int>(), count: spelers.count)
            extraFichesDelta = Array(repeating: 0, count: spelers.count)
            magischFicheSpelerIndex = -1
        }
        afrondenNaScoreUpdate()
    }

    private func afrondenNaScoreUpdate() {
        let minScore = totaleScores.min() ?? 0
        let winIndex = totaleScores.firstIndex(of: minScore) ?? 0
        winnaarNaam = spelers[safe: winIndex] ?? "Speler 1"

        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()

        let detailed = spelers.indices.map { i in
            (name: spelers[i], score: totaleScores[safe: i] ?? 0)
        }
        scoreManager.saveGame(gameName: "Lama Cadabra", playerScores: detailed, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()

        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        geselecteerdeKaarten = Array(repeating: Set<Int>(), count: spelers.count)
        extraFichesDelta = Array(repeating: 0, count: spelers.count)
        magischFicheSpelerIndex = -1
        totaleScores = Array(repeating: startFiches, count: spelers.count)
        geschiedenis = []
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Lama Cadabra",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde) • Limiet: \(verliesLimiet) pt",
            state: [
                "verliesLimiet": "\(verliesLimiet)",
                "startFiches": "\(startFiches)",
                "huidigeRonde": "\(huidigeRonde)",
                "magischFicheSpelerIndex": "\(magischFicheSpelerIndex)",
                "totaleScores": totaleScores.map { String($0) }.joined(separator: ","),
                "extraFichesDelta": extraFichesDelta.map { String($0) }.joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Lama Cadabra",
              draft.playerNames == spelers else { return }

        if let r = draft.stateData["huidigeRonde"], let rInt = Int(r) {
            huidigeRonde = rInt
        }
        if let m = draft.stateData["magischFicheSpelerIndex"], let mInt = Int(m) {
            magischFicheSpelerIndex = mInt
        }
        if let tot = draft.stateData["totaleScores"] {
            let items = tot.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                totaleScores = items
            }
        }
        if let ex = draft.stateData["extraFichesDelta"] {
            let items = ex.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                extraFichesDelta = items
            }
        }
    }
}
