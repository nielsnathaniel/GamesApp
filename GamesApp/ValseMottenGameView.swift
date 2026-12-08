import SwiftUI

struct ValseMottenRondeRecord: Identifiable {
    let id = UUID()
    let ronde: Int
    let strafpuntenPerSpeler: [Int]
}

struct ValseMottenGameView: View {
    let spelers: [String]
    let eindModus: ValseMottenEindModus
    let verliesLimiet: Int
    let doelRondes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var huidigeRonde: Int = 1
    @State private var bewakerIndex: Int = 0
    @State private var strafpuntenDezeRonde: [Int]
    @State private var totaleScores: [Int]
    @State private var geschiedenis: [ValseMottenRondeRecord] = []

    // UI States
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetDialog: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false

    init(
        spelers: [String],
        eindModus: ValseMottenEindModus = .verliesLimiet,
        verliesLimiet: Int = 50,
        doelRondes: Int = 4
    ) {
        self.spelers = spelers
        self.eindModus = eindModus
        self.verliesLimiet = verliesLimiet
        self.doelRondes = doelRondes
        _strafpuntenDezeRonde = State(initialValue: Array(repeating: 0, count: spelers.count))
        _totaleScores = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var iemandBereiktLimiet: Bool {
        guard eindModus == .verliesLimiet else { return false }
        return spelers.indices.contains { idx in
            let totaal = (totaleScores[safe: idx] ?? 0) + (strafpuntenDezeRonde[safe: idx] ?? 0)
            return totaal >= verliesLimiet
        }
    }

    private var isLaatsteRondeOfLimiet: Bool {
        if eindModus == .verliesLimiet {
            return iemandBereiktLimiet
        } else {
            return huidigeRonde >= doelRondes
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header Card: Ronde / Limiet & Bewakingskever
                headerCard

                // Spelers Kaarten: Strafpunten invoer (+1, +5, +10 en rode -1, -5)
                spelersStrafpuntenSection

                // Tussenstand (Minste strafpunten wint, meeste verliest)
                tussenstandSection

                // Geschiedenis vorige rondes
                if !geschiedenis.isEmpty {
                    geschiedenisSection
                }

                // Volgende Ronde / Spel Afronden Knop
                Button(action: {
                    if isLaatsteRondeOfLimiet {
                        voltooiSpel()
                    } else {
                        voltooiRonde()
                    }
                }) {
                    HStack {
                        Image(systemName: isLaatsteRondeOfLimiet ? "flag.checkered" : "arrow.right.circle.fill")
                        Text(actieKnopTekst)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(iemandBereiktLimiet ? Color.red : Color.purple)
                    .cornerRadius(12)
                    .shadow(color: (iemandBereiktLimiet ? Color.red : Color.purple).opacity(0.35), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Valse Motten")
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
                        .foregroundColor(.purple)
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
            Text("Alle rondes en strafpunten worden gewist.")
        }
        .sheet(isPresented: $showRulesSheet) {
            ValseMottenRulesSheet()
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaleScores,
                titel: "Tussenstand Aanpassen",
                subtitel: "Pas de totale strafpunten handmatig aan.",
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
                gameName: "Valse Motten",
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

    private var actieKnopTekst: String {
        if eindModus == .verliesLimiet {
            return iemandBereiktLimiet ? "Spel Afronden (Limiet bereikt!)" : "Ronde \(huidigeRonde) Voltooien"
        } else {
            return huidigeRonde >= doelRondes ? "Spel Afronden" : "Ronde \(huidigeRonde) Voltooien"
        }
    }

    private var gesorteerdeSpelersVoorWinnaar: [(name: String, score: Int)] {
        spelers.indices
            .map { (name: spelers[$0], score: totaleScores[safe: $0] ?? 0) }
            .sorted { $0.score < $1.score }
    }

    // MARK: - Header Card
    private var headerCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        eindModus == .verliesLimiet
                        ? "RONDE \(huidigeRonde) • VERLIESLIMIET"
                        : "RONDE \(huidigeRonde) VAN \(doelRondes)"
                    )
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.purple)

                    Text("Valse Motten")
                        .font(.title2)
                        .fontWeight(.bold)
                }

                Spacer()

                if eindModus == .verliesLimiet {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("VERLOREN BIJ")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.secondary)
                        HStack(spacing: 4) {
                            Text("💀")
                            Text("\(verliesLimiet) pt")
                                .font(.title3)
                                .fontWeight(.heavy)
                                .foregroundColor(.red)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.12))
                    .cornerRadius(10)
                } else {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("MEESTE MINPUNTEN")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.secondary)
                        Text("VERLIEST 💀")
                            .font(.caption)
                            .fontWeight(.heavy)
                            .foregroundColor(.purple)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.purple.opacity(0.12))
                    .cornerRadius(10)
                }
            }

            Divider()

            // Bewakingskever selector
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("🪲 Bewakingskever deze ronde:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Tik om te wisselen")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(0..<spelers.count, id: \.self) { idx in
                            let isBewaker = bewakerIndex == idx
                            Button(action: {
                                bewakerIndex = idx
                                hapticManager.playTickHaptic()
                                saveActiveSession()
                            }) {
                                HStack(spacing: 4) {
                                    if isBewaker {
                                        Text("🪲")
                                            .font(.caption)
                                    }
                                    Text(spelers[idx])
                                        .font(.caption)
                                        .fontWeight(isBewaker ? .bold : .medium)
                                }
                                .foregroundColor(isBewaker ? .white : .primary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(isBewaker ? Color.purple : Color(UIColor.tertiarySystemGroupedBackground))
                                .cornerRadius(8)
                            }
                        }
                    }
                }
            }

            // Kaartwaarden spiekbalkje
            HStack(spacing: 6) {
                Text("🔢 Cijfer = +1")
                Text("•")
                Text("🕷️ Actie = +5")
                Text("•")
                Text("🦋 Mot = +10")
            }
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.purple)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background(Color.purple.opacity(0.1))
            .cornerRadius(8)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Spelers Strafpunten Section
    private var spelersStrafpuntenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Strafpunten Deze Ronde")
                    .font(.headline)
                Spacer()
                Text("Minste punten wint")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.purple)
            }
            .padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<spelers.count, id: \.self) { index in
                    spelerCard(index: index)
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func spelerCard(index: Int) -> some View {
        let rondePunten = strafpuntenDezeRonde[safe: index] ?? 0
        let huidigTotaal = totaleScores[safe: index] ?? 0
        let nieuwTotaal = huidigTotaal + rondePunten
        let isBewaker = bewakerIndex == index
        let isVerlorenDoorLimiet = eindModus == .verliesLimiet && nieuwTotaal >= verliesLimiet

        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(spelers[safe: index] ?? "Speler \(index + 1)")
                            .font(.headline)
                            .foregroundColor(.primary)

                        if isBewaker {
                            Text("🪲 Bewaker")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.purple.opacity(0.15))
                                .foregroundColor(.purple)
                                .cornerRadius(6)
                        }
                    }

                    if isVerlorenDoorLimiet {
                        Text("💀 VERLOREN! Totaal \(nieuwTotaal) ≥ \(verliesLimiet) pt")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundColor(.red)
                    } else if rondePunten == 0 {
                        Text("🏆 Uit / 0 strafpunten (totaal: \(huidigTotaal) pt)")
                            .font(.caption)
                            .foregroundColor(.green)
                            .fontWeight(.semibold)
                    } else {
                        Text("Totaal wordt \(nieuwTotaal) pt (was \(huidigTotaal) pt)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Ronde strafpunten teller
                VStack(alignment: .trailing, spacing: 2) {
                    Text(rondePunten == 0 ? "0" : "+\(rondePunten)")
                        .font(.title)
                        .fontWeight(.heavy)
                        .monospacedDigit()
                        .foregroundColor(isVerlorenDoorLimiet ? .red : (rondePunten == 0 ? .green : .purple))
                    Text("strafpt")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            // Limiet voortgangsbalk (bij verlieslimiet modus)
            if eindModus == .verliesLimiet {
                let progress = min(1.0, Double(nieuwTotaal) / Double(max(1, verliesLimiet)))
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(UIColor.tertiarySystemFill))
                            .frame(height: 6)
                        Capsule()
                            .fill(isVerlorenDoorLimiet ? Color.red : (progress > 0.75 ? Color.orange : Color.purple))
                            .frame(width: geo.size.width * progress, height: 6)
                    }
                }
                .frame(height: 6)
            }

            // Knoppen rij 1: Kaartwaarden toevoegen (+1 cijfer, +5 actie, +10 mot)
            HStack(spacing: 8) {
                Button(action: {
                    voegStrafpuntenToe(index: index, delta: 1)
                }) {
                    VStack(spacing: 1) {
                        Text("+1")
                            .font(.subheadline).fontWeight(.bold)
                        Text("Cijfer")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.purple)
                    .cornerRadius(8)
                }

                Button(action: {
                    voegStrafpuntenToe(index: index, delta: 5)
                }) {
                    VStack(spacing: 1) {
                        Text("+5")
                            .font(.subheadline).fontWeight(.bold)
                        Text("🕷️ Actie")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.orange)
                    .cornerRadius(8)
                }

                Button(action: {
                    voegStrafpuntenToe(index: index, delta: 10)
                }) {
                    VStack(spacing: 1) {
                        Text("+10")
                            .font(.subheadline).fontWeight(.bold)
                        Text("🦋 Mot")
                            .font(.system(size: 10))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.pink)
                    .cornerRadius(8)
                }
            }

            // Knoppen rij 2: Rode minknoppen (-5, -1) en Uit (0)
            HStack(spacing: 8) {
                Button(action: {
                    verminderStrafpunten(index: index, delta: 5)
                }) {
                    Text("-5")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.red.opacity(rondePunten > 0 ? 0.85 : 0.35))
                        .cornerRadius(8)
                }
                .disabled(rondePunten <= 0)

                Button(action: {
                    verminderStrafpunten(index: index, delta: 1)
                }) {
                    Text("-1")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(Color.red.opacity(rondePunten > 0 ? 1.0 : 0.35))
                        .cornerRadius(8)
                }
                .disabled(rondePunten <= 0)

                Button(action: {
                    strafpuntenDezeRonde[index] = 0
                    hapticManager.playTickHaptic()
                    saveActiveSession()
                }) {
                    Text("0 (Uit)")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(rondePunten == 0 ? .white : .green)
                        .frame(maxWidth: .infinity)
                        .frame(height: 36)
                        .background(rondePunten == 0 ? Color.green : Color.green.opacity(0.15))
                        .cornerRadius(8)
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isVerlorenDoorLimiet ? Color.red.opacity(0.6) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Tussenstand Section
    private var tussenstandSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Tussenstand (Strafpunten)")
                    .font(.headline)
                Spacer()
                Text("Meeste = verloren 💀")
                    .font(.caption)
                    .foregroundColor(.red)
                    .fontWeight(.semibold)
            }
            .padding(.horizontal)

            let sortedIndices = spelers.indices.sorted {
                let s0 = (totaleScores[safe: $0] ?? 0) + (strafpuntenDezeRonde[safe: $0] ?? 0)
                let s1 = (totaleScores[safe: $1] ?? 0) + (strafpuntenDezeRonde[safe: $1] ?? 0)
                return s0 < s1
            }

            let maxProjected = spelers.indices.map {
                (totaleScores[safe: $0] ?? 0) + (strafpuntenDezeRonde[safe: $0] ?? 0)
            }.max() ?? 0

            VStack(spacing: 6) {
                ForEach(sortedIndices.indices, id: \.self) { rank in
                    let pIdx = sortedIndices[rank]
                    let basis = totaleScores[safe: pIdx] ?? 0
                    let deze = strafpuntenDezeRonde[safe: pIdx] ?? 0
                    let totaal = basis + deze
                    let isHoogste = maxProjected > 0 && totaal == maxProjected
                    let isLimiet = eindModus == .verliesLimiet && totaal >= verliesLimiet

                    HStack {
                        Text("\(rank + 1).")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(rank == 0 ? .green : (isHoogste ? .red : .secondary))
                            .frame(width: 24)

                        Text(spelers[safe: pIdx] ?? "")
                            .font(.subheadline)
                            .fontWeight(.semibold)

                        if rank == 0 && maxProjected > 0 {
                            Text("👑")
                                .font(.caption)
                        } else if isLimiet {
                            Text("💀 Limiet!")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                        } else if isHoogste {
                            Text("💀 Meeste")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(.red)
                        }

                        Spacer()

                        if deze > 0 {
                            Text("\(basis) +\(deze) = \(totaal) pt")
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(isHoogste || isLimiet ? .red : .purple)
                        } else {
                            Text("\(totaal) pt")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(rank == 0 ? .green : (isHoogste ? .red : .primary))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        isLimiet || isHoogste
                        ? Color.red.opacity(0.08)
                        : Color(UIColor.secondarySystemGroupedBackground)
                    )
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Geschiedenis Section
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
                            .foregroundColor(.purple)

                        Divider()

                        HStack {
                            ForEach(0..<spelers.count, id: \.self) { idx in
                                let pts = rec.strafpuntenPerSpeler[safe: idx] ?? 0
                                VStack(spacing: 2) {
                                    Text(spelers[idx].prefix(5))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text(pts == 0 ? "🏆 0" : "+\(pts)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(pts == 0 ? .green : .purple)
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

    // MARK: - Spel Logica
    private func voegStrafpuntenToe(index: Int, delta: Int) {
        guard index < strafpuntenDezeRonde.count else { return }
        let oudTotaal = (totaleScores[safe: index] ?? 0) + strafpuntenDezeRonde[index]
        strafpuntenDezeRonde[index] += delta
        let nieuwTotaal = oudTotaal + delta

        hapticManager.playImpact(delta >= 10 ? .heavy : .medium)
        if eindModus == .verliesLimiet && oudTotaal < verliesLimiet && nieuwTotaal >= verliesLimiet {
            soundManager.playBuzzer()
        } else {
            soundManager.playTick()
        }
        saveActiveSession()
    }

    private func verminderStrafpunten(index: Int, delta: Int) {
        guard index < strafpuntenDezeRonde.count else { return }
        strafpuntenDezeRonde[index] = max(0, strafpuntenDezeRonde[index] - delta)
        hapticManager.playImpact(.light)
        soundManager.playTick()
        saveActiveSession()
    }

    private func voltooiRonde() {
        for i in 0..<spelers.count {
            totaleScores[i] += strafpuntenDezeRonde[safe: i] ?? 0
        }

        geschiedenis.append(
            ValseMottenRondeRecord(
                ronde: huidigeRonde,
                strafpuntenPerSpeler: strafpuntenDezeRonde
            )
        )

        // Controleer of limiet bereikt is
        if eindModus == .verliesLimiet && totaleScores.contains(where: { $0 >= verliesLimiet }) {
            strafpuntenDezeRonde = Array(repeating: 0, count: spelers.count)
            afrondenNaScoreUpdate()
            return
        }

        huidigeRonde += 1
        bewakerIndex = (bewakerIndex + 1) % max(1, spelers.count)
        strafpuntenDezeRonde = Array(repeating: 0, count: spelers.count)

        soundManager.playSuccess()
        hapticManager.playImpact(.heavy)
        saveActiveSession()
    }

    private func voltooiSpel() {
        // Huidige ronde meetellen
        let heeftInvoer = strafpuntenDezeRonde.contains(where: { $0 > 0 })
        if heeftInvoer || geschiedenis.count < huidigeRonde {
            for i in 0..<spelers.count {
                totaleScores[i] += strafpuntenDezeRonde[safe: i] ?? 0
            }
            geschiedenis.append(
                ValseMottenRondeRecord(
                    ronde: huidigeRonde,
                    strafpuntenPerSpeler: strafpuntenDezeRonde
                )
            )
            strafpuntenDezeRonde = Array(repeating: 0, count: spelers.count)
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
        scoreManager.saveGame(gameName: "Valse Motten", playerScores: detailed, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()

        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        bewakerIndex = 0
        strafpuntenDezeRonde = Array(repeating: 0, count: spelers.count)
        totaleScores = Array(repeating: 0, count: spelers.count)
        geschiedenis = []
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        let summaryText = eindModus == .verliesLimiet
            ? "Ronde \(huidigeRonde) • Limiet: \(verliesLimiet) pt"
            : "Ronde \(huidigeRonde)/\(doelRondes)"

        ActiveGameManager.shared.saveActiveGame(
            gameName: "Valse Motten",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: summaryText,
            state: [
                "eindModus": eindModus.rawValue,
                "verliesLimiet": "\(verliesLimiet)",
                "doelRondes": "\(doelRondes)",
                "huidigeRonde": "\(huidigeRonde)",
                "bewakerIndex": "\(bewakerIndex)",
                "totaleScores": totaleScores.map { String($0) }.joined(separator: ","),
                "strafpuntenDezeRonde": strafpuntenDezeRonde.map { String($0) }.joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Valse Motten",
              draft.playerNames == spelers else { return }

        if let r = draft.stateData["huidigeRonde"], let rInt = Int(r) {
            huidigeRonde = rInt
        }
        if let b = draft.stateData["bewakerIndex"], let bInt = Int(b) {
            bewakerIndex = bInt % max(1, spelers.count)
        }
        if let tot = draft.stateData["totaleScores"] {
            let items = tot.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                totaleScores = items
            }
        }
        if let s = draft.stateData["strafpuntenDezeRonde"] {
            let items = s.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                strafpuntenDezeRonde = items
            }
        }
    }
}
