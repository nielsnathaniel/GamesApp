import SwiftUI

struct SaboteurRondeRecord: Identifiable {
    let id = UUID()
    let ronde: Int
    let winnaarTeam: String
    let rollen: [String]
    let klompjesPerSpeler: [Int]
}

struct SaboteurGameView: View {
    let spelers: [String]
    let doelRondes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared
    @Environment(\.dismiss) private var dismiss

    @State private var huidigeRonde: Int = 1
    @State private var winnaarTeam: String = "Goudzoekers" // "Goudzoekers" of "Saboteurs"
    @State private var rollenDezeRonde: [String]
    @State private var klompjesDezeRonde: [Int]
    @State private var totaleScores: [Int]
    @State private var geschiedenis: [SaboteurRondeRecord] = []

    // UI States
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var showResetDialog: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false

    init(spelers: [String], doelRondes: Int = 3) {
        self.spelers = spelers
        self.doelRondes = doelRondes
        _rollenDezeRonde = State(initialValue: Array(repeating: "Goudzoeker", count: spelers.count))
        _klompjesDezeRonde = State(initialValue: Array(repeating: 0, count: spelers.count))
        _totaleScores = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header Card: Ronde & Winnaar Team
                rondeHeaderCard

                // Spelers Kaarten: Rol & Goudklompjes Invoer
                spelersNuggetsSection

                // Tussenstand / Score overzicht
                tussenstandSection

                // Geschiedenis vorige rondes
                if !geschiedenis.isEmpty {
                    geschiedenisSection
                }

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
                    .background(Color.orange)
                    .cornerRadius(12)
                    .shadow(color: Color.orange.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Saboteur")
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
                    Button(role: .destructive, action: { showResetDialog = true }) {
                        Label("Spel Resetten", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.orange)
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
            Text("Alle rondes en gouden klompjes worden gewist.")
        }
        .sheet(isPresented: $showRulesSheet) {
            SaboteurRulesSheet()
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaleScores,
                titel: "Tussenstand Aanpassen",
                subtitel: "Pas de totale goudklompjes handmatig aan.",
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
                gameName: "Saboteur",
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

    // MARK: - Header Card
    private var rondeHeaderCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ronde \(huidigeRonde) van \(doelRondes)")
                        .font(.title2)
                        .fontWeight(.bold)
                    Text("Wie heeft deze ronde gewonnen?")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text("⛏️ 🪙")
                    .font(.title)
            }

            // Keuze winnaar team
            HStack(spacing: 10) {
                Button(action: {
                    winnaarTeam = "Goudzoekers"
                    hapticManager.playTickHaptic()
                    saveActiveSession()
                }) {
                    HStack(spacing: 6) {
                        Text("🪙")
                        Text("Goudzoekers")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(winnaarTeam == "Goudzoekers" ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(winnaarTeam == "Goudzoekers" ? Color.orange : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(10)
                }

                Button(action: {
                    winnaarTeam = "Saboteurs"
                    hapticManager.playTickHaptic()
                    saveActiveSession()
                }) {
                    HStack(spacing: 6) {
                        Text("⛏️")
                        Text("Saboteurs")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(winnaarTeam == "Saboteurs" ? .white : .primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(winnaarTeam == "Saboteurs" ? Color.red : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }

            // Snelle Saboteur Auto-Toewijzen knop
            if winnaarTeam == "Saboteurs" {
                Button(action: {
                    pasOfficiëleSaboteurBeloningToe()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "wand.and.stars")
                        Text("Ken officiële saboteur-beloning toe")
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(0.12))
                    .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Spelers Nuggets Invoer Section
    private var spelersNuggetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Klompjes Deze Ronde")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(0..<spelers.count, id: \.self) { index in
                    let speler = spelers[index]
                    let rol = rollenDezeRonde[safe: index] ?? "Goudzoeker"
                    let isSab = rol == "Saboteur"
                    let klompjes = klompjesDezeRonde[safe: index] ?? 0
                    let totaal = totaleScores[safe: index] ?? 0

                    VStack(spacing: 8) {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(speler)
                                    .font(.headline)
                                Text("Totaal tot nu toe: \(totaal) 🪙")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            // Rol toggle badge
                            Button(action: {
                                rollenDezeRonde[index] = isSab ? "Goudzoeker" : "Saboteur"
                                hapticManager.playTickHaptic()
                                saveActiveSession()
                            }) {
                                HStack(spacing: 4) {
                                    Text(isSab ? "⛏️" : "🪙")
                                    Text(isSab ? "Saboteur" : "Goudzoeker")
                                        .font(.caption)
                                        .fontWeight(.semibold)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(isSab ? Color.red.opacity(0.15) : Color.orange.opacity(0.15))
                                .foregroundColor(isSab ? .red : .orange)
                                .cornerRadius(8)
                            }
                        }

                        Divider()

                        // Klompjes Stepper & Snelle Knoppen
                        HStack(spacing: 8) {
                            Text("Gewonnen:")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Spacer()

                            // Quick +1, +2, +3 buttons
                            HStack(spacing: 6) {
                                ForEach([1, 2, 3], id: \.self) { val in
                                    Button(action: {
                                        klompjesDezeRonde[index] = val
                                        hapticManager.playTickHaptic()
                                        saveActiveSession()
                                    }) {
                                        Text("+\(val)")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(klompjes == val ? .white : .orange)
                                            .frame(width: 34, height: 30)
                                            .background(klompjes == val ? Color.orange : Color(UIColor.tertiarySystemGroupedBackground))
                                            .cornerRadius(6)
                                    }
                                }
                            }

                            // Stepper (- en +)
                            HStack(spacing: 12) {
                                Button(action: {
                                    if klompjesDezeRonde[index] > 0 {
                                        klompjesDezeRonde[index] -= 1
                                        hapticManager.playTickHaptic()
                                        saveActiveSession()
                                    }
                                }) {
                                    Image(systemName: "minus.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(klompjesDezeRonde[index] > 0 ? .orange : .gray)
                                }

                                Text("\(klompjesDezeRonde[index])")
                                    .font(.headline)
                                    .frame(minWidth: 20)

                                Button(action: {
                                    klompjesDezeRonde[index] += 1
                                    hapticManager.playTickHaptic()
                                    saveActiveSession()
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundColor(.orange)
                                }
                            }
                        }
                    }
                    .padding()
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(isSab ? Color.red.opacity(0.3) : Color.orange.opacity(0.2), lineWidth: 1)
                    )
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Tussenstand Section
    private var tussenstandSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tussenstand (Goudklompjes)")
                .font(.headline)
                .padding(.horizontal)

            let ranked = spelers.indices.sorted { (totaleScores[safe: $0] ?? 0) > (totaleScores[safe: $1] ?? 0) }

            VStack(spacing: 6) {
                ForEach(0..<ranked.count, id: \.self) { rank in
                    let playerIndex = ranked[rank]
                    let speler = spelers[playerIndex]
                    let score = totaleScores[safe: playerIndex] ?? 0

                    HStack {
                        Text("\(rank + 1).")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .frame(width: 24, alignment: .leading)

                        Text(speler)
                            .font(.subheadline)
                            .fontWeight(rank == 0 ? .bold : .medium)

                        if rank == 0 && score > 0 {
                            Text("👑")
                                .font(.caption)
                        }

                        Spacer()

                        Text("\(score) 🪙")
                            .font(.headline)
                            .foregroundColor(.orange)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(rank == 0 ? Color.orange.opacity(0.1) : Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(8)
                }
            }
            .padding()
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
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
                        HStack {
                            Text("Ronde \(rec.ronde)")
                                .font(.subheadline)
                                .fontWeight(.bold)
                            Spacer()
                            Text(rec.winnaarTeam == "Saboteurs" ? "⛏️ Saboteurs wonnen" : "🪙 Goudzoekers wonnen")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(rec.winnaarTeam == "Saboteurs" ? .red : .orange)
                        }

                        Divider()

                        HStack {
                            ForEach(0..<spelers.count, id: \.self) { idx in
                                let speler = spelers[idx]
                                let k = rec.klompjesPerSpeler[safe: idx] ?? 0
                                let rol = rec.rollen[safe: idx] ?? ""
                                VStack(spacing: 2) {
                                    Text(speler.prefix(4))
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                    Text("+\(k) 🪙")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.orange)
                                    Text(rol == "Saboteur" ? "⛏️" : "🪙")
                                        .font(.caption2)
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
    private func pasOfficiëleSaboteurBeloningToe() {
        let saboteurIndices = spelers.indices.filter { rollenDezeRonde[safe: $0] == "Saboteur" }
        let saboteurCount = saboteurIndices.count

        let nuggetReward: Int
        switch saboteurCount {
        case 1: nuggetReward = 4
        case 2, 3: nuggetReward = 3
        case 4: nuggetReward = 2
        default: nuggetReward = saboteurCount > 0 ? 2 : 0
        }

        for i in 0..<spelers.count {
            if rollenDezeRonde[safe: i] == "Saboteur" {
                klompjesDezeRonde[i] = nuggetReward
            } else {
                klompjesDezeRonde[i] = 0
            }
        }

        hapticManager.playTickHaptic()
        soundManager.playTick()
        saveActiveSession()
    }

    private func voltooiRonde() {
        // Punten van deze ronde optellen bij totaal
        for i in 0..<spelers.count {
            totaleScores[i] += klompjesDezeRonde[safe: i] ?? 0
        }

        geschiedenis.append(
            SaboteurRondeRecord(
                ronde: huidigeRonde,
                winnaarTeam: winnaarTeam,
                rollen: rollenDezeRonde,
                klompjesPerSpeler: klompjesDezeRonde
            )
        )

        huidigeRonde += 1
        klompjesDezeRonde = Array(repeating: 0, count: spelers.count)
        rollenDezeRonde = Array(repeating: "Goudzoeker", count: spelers.count)
        winnaarTeam = "Goudzoekers"

        soundManager.playTick()
        hapticManager.playTickHaptic()
        saveActiveSession()
    }

    private func voltooiSpel() {
        // Laatste ronde meetellen
        for i in 0..<spelers.count {
            totaleScores[i] += klompjesDezeRonde[safe: i] ?? 0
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
        scoreManager.saveGame(gameName: "Saboteur", playerScores: detailed, winnerName: winnaarNaam)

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
        winnaarTeam = "Goudzoekers"
        rollenDezeRonde = Array(repeating: "Goudzoeker", count: spelers.count)
        klompjesDezeRonde = Array(repeating: 0, count: spelers.count)
        totaleScores = Array(repeating: 0, count: spelers.count)
        geschiedenis = []
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Saboteur",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde)/\(doelRondes) • \(winnaarTeam)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "doelRondes": "\(doelRondes)",
                "winnaarTeam": winnaarTeam,
                "totaleScores": totaleScores.map { String($0) }.joined(separator: ","),
                "klompjesDezeRonde": klompjesDezeRonde.map { String($0) }.joined(separator: ","),
                "rollenDezeRonde": rollenDezeRonde.joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Saboteur",
              draft.playerNames == spelers else { return }

        if let r = draft.stateData["huidigeRonde"], let rInt = Int(r) {
            huidigeRonde = rInt
        }
        if let wt = draft.stateData["winnaarTeam"] {
            winnaarTeam = wt
        }
        if let tot = draft.stateData["totaleScores"] {
            let items = tot.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                totaleScores = items
            }
        }
        if let k = draft.stateData["klompjesDezeRonde"] {
            let items = k.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                klompjesDezeRonde = items
            }
        }
        if let roles = draft.stateData["rollenDezeRonde"] {
            let items = roles.split(separator: ",").map { String($0) }
            if items.count == spelers.count {
                rollenDezeRonde = items
            }
        }
    }
}
