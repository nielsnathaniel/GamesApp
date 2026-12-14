import SwiftUI

struct FiveTowersSuit: Identifiable {
    let id: Int
    let name: String
    let emoji: String
    let color: Color

    static let allSuits: [FiveTowersSuit] = [
        FiveTowersSuit(id: 0, name: "Snoeptoren", emoji: "🍬", color: Color(red: 0.90, green: 0.28, blue: 0.56)),
        FiveTowersSuit(id: 1, name: "Spooktoren", emoji: "👻", color: Color(red: 0.54, green: 0.30, blue: 0.85)),
        FiveTowersSuit(id: 2, name: "Boomtoren", emoji: "🌳", color: Color(red: 0.18, green: 0.65, blue: 0.36)),
        FiveTowersSuit(id: 3, name: "Schroottoren", emoji: "⚙️", color: Color(red: 0.44, green: 0.48, blue: 0.54)),
        FiveTowersSuit(id: 4, name: "Zandtoren", emoji: "🏜️", color: Color(red: 0.86, green: 0.65, blue: 0.12))
    ]
}

struct FiveTowersPlayerBoard {
    var towerHeights: [Int] = Array(repeating: 0, count: 5)
    var hasTowerTop: [Bool] = Array(repeating: false, count: 5)
    var tornDownCards: Int = 0

    var tallestHeight: Int {
        towerHeights.max() ?? 0
    }

    var tallestTowerIndex: Int? {
        guard tallestHeight > 0 else { return nil }
        // Bij gelijke hoogste torens kiest de berekening de eerste met max hoogte (zelfde bonus: +tallestHeight)
        return towerHeights.firstIndex(of: tallestHeight)
    }

    var baseCardPoints: Int {
        towerHeights.reduce(0, +)
    }

    var towerTopBonus: Int {
        (0..<5).reduce(0) { acc, i in
            acc + ((hasTowerTop[i] && towerHeights[i] > 0) ? towerHeights[i] : 0)
        }
    }

    var tallestTowerBonus: Int {
        tallestHeight
    }

    var teardownPenalty: Int {
        let n = max(0, tornDownCards)
        return (n * (n + 1)) / 2
    }

    var totalScore: Int {
        baseCardPoints + towerTopBonus + tallestTowerBonus - teardownPenalty
    }

    func pointsForTower(at index: Int) -> Int {
        let h = towerHeights[safe: index] ?? 0
        guard h > 0 else { return 0 }
        let topMultiplier = (hasTowerTop[safe: index] == true) ? 2 : 1
        let isTallest = (tallestTowerIndex == index)
        return (h * topMultiplier) + (isTallest ? h : 0)
    }
}

struct FiveTowersGameView: View {
    let spelers: [String]

    @ObservedObject private var scoreManager = ScoreManager.shared
    private let soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared

    @State private var boards: [FiveTowersPlayerBoard]
    @State private var selectedPlayerIndex: Int = 0
    @State private var huidigeStapel: Int = 1 // 1 of 2 (spel eindigt als stapel 2 leeg is)

    @State private var showRulesSheet: Bool = false
    @State private var showResetAlert: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: FiveTowersPlayerBoard(), count: spelers.count))
    }

    private var sortedStandings: [(index: Int, name: String, score: Int)] {
        spelers.indices
            .map { (index: $0, name: spelers[$0], score: boards[safe: $0]?.totalScore ?? 0) }
            .sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 1. Stapel & Live Tussenstand Header
                topStatusCard

                // 2. Speler-tabs
                playerSelectorTabs

                // 3. Actieve speler toren-invoer (5 torens)
                if boards.indices.contains(selectedPlayerIndex) {
                    activePlayerTowersSection(playerIndex: selectedPlayerIndex)
                    teardownSection(playerIndex: selectedPlayerIndex)
                    scoreBreakdownCard(playerIndex: selectedPlayerIndex)
                }

                // 4. Spel Afronden Knop
                finishButtonSection
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("5 Torens")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: { showRulesSheet = true }) {
                    Image(systemName: "book.closed.fill")
                }
                Button(action: { showResetAlert = true }) {
                    Image(systemName: "arrow.counterclockwise")
                }
            }
        }
        .onAppear {
            restoreDraftIfNeeded()
        }
        .alert("Spel opnieuw starten?", isPresented: $showResetAlert) {
            Button("Annuleren", role: .cancel) {}
            Button("Opnieuw", role: .destructive) { resetGame() }
        } message: {
            Text("Alle ingevulde torens, toppen en afgebroken kaarten worden gereset.")
        }
        .sheet(isPresented: $showRulesSheet) {
            FiveTowersRulesSheet()
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "5 Torens",
                winnaarNaam: winnaarNaam,
                spelersNamen: sortedStandings.map { $0.name },
                scores: sortedStandings.map { $0.score },
                isLowestScoreWins: false,
                onReset: {
                    resetGame()
                    showWinnaarView = false
                }
            )
        }
    }

    // MARK: - Top Status Card
    private var topStatusCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("5 TORENS • MEESTE PUNTEN WINT")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.indigo)
                    Text("Trekstapel \(huidigeStapel) van 2")
                        .font(.headline)
                        .fontWeight(.heavy)
                }

                Spacer()

                HStack(spacing: 6) {
                    ForEach([1, 2], id: \.self) { nr in
                        Button(action: {
                            hapticManager.light()
                            huidigeStapel = nr
                            saveActiveSession()
                        }) {
                            Text("Stapel \(nr)")
                                .font(.caption2)
                                .fontWeight(.bold)
                                .foregroundColor(huidigeStapel == nr ? .white : .indigo)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(huidigeStapel == nr ? Color.indigo : Color.indigo.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }
            }

            // Live klassement chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(sortedStandings.enumerated()), id: \.element.index) { rank, item in
                        HStack(spacing: 6) {
                            Text(rank == 0 ? "👑" : "#\(rank + 1)")
                                .font(.caption2)
                            Text(item.name)
                                .font(.caption)
                                .fontWeight(.semibold)
                            Text("\(item.score) pt")
                                .font(.caption)
                                .fontWeight(.heavy)
                                .foregroundColor(rank == 0 ? .indigo : .secondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(rank == 0 ? Color.indigo.opacity(0.14) : Color(UIColor.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }

            Text("9 op alles (behalve 0) • Alles op 8 • 0 sluit toren af (2× punten)")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Speler Selector Tabs
    private var playerSelectorTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(spelers.indices, id: \.self) { idx in
                    let isSelected = selectedPlayerIndex == idx
                    let score = boards[safe: idx]?.totalScore ?? 0
                    Button(action: {
                        hapticManager.light()
                        selectedPlayerIndex = idx
                    }) {
                        HStack(spacing: 6) {
                            PlayerAvatarView(name: spelers[idx], size: 24)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(spelers[idx])
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(isSelected ? .white : .primary)
                                Text("\(score) pt")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundColor(isSelected ? .white.opacity(0.9) : .secondary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(isSelected ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - 5 Torens van Actieve Speler
    private func activePlayerTowersSection(playerIndex: Int) -> some View {
        let board = boards[playerIndex]

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Torens van \(spelers[playerIndex])")
                    .font(.headline)
                Spacer()
                Text("Aantal kaarten + 0-top")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)

            VStack(spacing: 10) {
                ForEach(FiveTowersSuit.allSuits) { suit in
                    let height = board.towerHeights[suit.id]
                    let hasTop = board.hasTowerTop[suit.id]
                    let isTallest = board.tallestTowerIndex == suit.id
                    let pts = board.pointsForTower(at: suit.id)

                    VStack(spacing: 8) {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(suit.color.opacity(0.18))
                                    .frame(width: 40, height: 40)
                                Text(suit.emoji)
                                    .font(.title3)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(suit.name)
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                    if isTallest {
                                        Text("⭐ HOOGSTE")
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.orange)
                                            .clipShape(Capsule())
                                    }
                                }

                                Text(height == 0 ? "Nog niet gebouwd" : "\(pts) punten (\(multiplierText(hasTop: hasTop, isTallest: isTallest)))")
                                    .font(.caption2)
                                    .foregroundColor(height > 0 ? suit.color : .secondary)
                            }

                            Spacer()

                            // - / hoogte / + knoppen
                            HStack(spacing: 10) {
                                Button(action: {
                                    adjustTowerHeight(playerIndex: playerIndex, suitId: suit.id, delta: -1)
                                }) {
                                    Image(systemName: "minus")
                                        .font(.caption.bold())
                                        .foregroundColor(height > 0 ? .white : .secondary)
                                        .frame(width: 34, height: 34)
                                        .background(height > 0 ? Color.red.opacity(0.85) : Color(UIColor.tertiarySystemGroupedBackground))
                                        .clipShape(Circle())
                                }
                                .disabled(height == 0)

                                Text("\(height)")
                                    .font(.title3)
                                    .fontWeight(.heavy)
                                    .frame(minWidth: 26)
                                    .foregroundColor(.primary)

                                Button(action: {
                                    adjustTowerHeight(playerIndex: playerIndex, suitId: suit.id, delta: 1)
                                }) {
                                    Image(systemName: "plus")
                                        .font(.caption.bold())
                                        .foregroundColor(.white)
                                        .frame(width: 34, height: 34)
                                        .background(suit.color)
                                        .clipShape(Circle())
                                }
                                .disabled(height >= 16)
                            }
                        }

                        // 0-Torentop knop
                        if height > 0 {
                            Button(action: {
                                hapticManager.light()
                                boards[playerIndex].hasTowerTop[suit.id].toggle()
                                saveActiveSession()
                            }) {
                                HStack(spacing: 6) {
                                    Image(systemName: hasTop ? "crown.fill" : "crown")
                                        .font(.caption)
                                    Text(hasTop ? "Torentop (0) geplaatst — 2× punten!" : "Torentop (0) plaatsen voor 2× punten")
                                        .font(.caption2)
                                        .fontWeight(.semibold)
                                    Spacer()
                                    Image(systemName: hasTop ? "checkmark.circle.fill" : "circle")
                                        .font(.caption)
                                }
                                .foregroundColor(hasTop ? .white : suit.color)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(hasTop ? suit.color : suit.color.opacity(0.1))
                                .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(isTallest ? Color.orange.opacity(0.6) : (hasTop && height > 0 ? suit.color.opacity(0.45) : Color.clear), lineWidth: 1.5)
                    )
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Afgebroken Kaarten (Strafpunten)
    private func teardownSection(playerIndex: Int) -> some View {
        let torn = boards[playerIndex].tornDownCards
        let penalty = boards[playerIndex].teardownPenalty

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    Text("💥")
                        .font(.title3)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Afgebroken kaarten")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text(torn == 0 ? "Geen strafpunten" : "\(torn) kaarten = -\(penalty) strafpunten (-1, -2, -3...)")
                            .font(.caption2)
                            .foregroundColor(torn > 0 ? .red : .secondary)
                    }
                }

                Spacer()

                HStack(spacing: 10) {
                    Button(action: {
                        guard boards[playerIndex].tornDownCards > 0 else { return }
                        hapticManager.light()
                        boards[playerIndex].tornDownCards -= 1
                        saveActiveSession()
                    }) {
                        Image(systemName: "minus")
                            .font(.caption.bold())
                            .foregroundColor(torn > 0 ? .primary : .secondary)
                            .frame(width: 34, height: 34)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Circle())
                    }
                    .disabled(torn == 0)

                    Text("\(torn)")
                        .font(.title3)
                        .fontWeight(.heavy)
                        .frame(minWidth: 26)
                        .foregroundColor(torn > 0 ? .red : .primary)

                    Button(action: {
                        hapticManager.medium()
                        boards[playerIndex].tornDownCards += 1
                        saveActiveSession()
                    }) {
                        Image(systemName: "plus")
                            .font(.caption.bold())
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.red)
                            .clipShape(Circle())
                    }
                }
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(torn > 0 ? Color.red.opacity(0.35) : Color.clear, lineWidth: 1)
            )
            .padding(.horizontal)
        }
    }

    // MARK: - Puntenspecificatie
    private func scoreBreakdownCard(playerIndex: Int) -> some View {
        let b = boards[playerIndex]
        return VStack(spacing: 8) {
            HStack {
                Text("Score-overzicht \(spelers[playerIndex])")
                    .font(.subheadline)
                    .fontWeight(.bold)
                Spacer()
                Text("\(b.totalScore) pt")
                    .font(.title2)
                    .fontWeight(.black)
                    .foregroundColor(.indigo)
            }

            Divider()

            breakdownRow("Kaarten in torens (1 pt/kaart)", value: "+\(b.baseCardPoints)", color: .primary)
            breakdownRow("Torentop (0) bonus (+1 pt/kaart)", value: "+\(b.towerTopBonus)", color: .purple)
            breakdownRow("Hoogste toren bonus (+1 pt/kaart)", value: "+\(b.tallestTowerBonus)", color: .orange)
            breakdownRow("Afgebroken kaarten (\(b.tornDownCards)×)", value: "-\(b.teardownPenalty)", color: b.teardownPenalty > 0 ? .red : .secondary)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private func breakdownRow(_ label: String, value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(color)
        }
    }

    // MARK: - Afronden Knop
    private var finishButtonSection: some View {
        Button(action: {
            finishGame()
        }) {
            HStack {
                Image(systemName: "trophy.fill")
                Text("Eindstand Opslaan & Winnaar Tonen")
                    .fontWeight(.bold)
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .leading, endPoint: .trailing)
            )
            .cornerRadius(14)
            .shadow(color: Color.indigo.opacity(0.35), radius: 8, x: 0, y: 4)
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    // MARK: - Helpers & Opslaan
    private func multiplierText(hasTop: Bool, isTallest: Bool) -> String {
        switch (hasTop, isTallest) {
        case (true, true): return "3 pt/kaart (0-top + hoogste)"
        case (true, false): return "2 pt/kaart (0-top)"
        case (false, true): return "2 pt/kaart (hoogste)"
        case (false, false): return "1 pt/kaart"
        }
    }

    private func adjustTowerHeight(playerIndex: Int, suitId: Int, delta: Int) {
        hapticManager.light()
        let next = max(0, min(16, boards[playerIndex].towerHeights[suitId] + delta))
        boards[playerIndex].towerHeights[suitId] = next
        if next == 0 {
            boards[playerIndex].hasTowerTop[suitId] = false
        }
        saveActiveSession()
    }

    private func finishGame() {
        let ranked = sortedStandings
        winnaarNaam = ranked.first?.name ?? "Speler 1"

        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()

        let detailed = spelers.indices.map { i in
            (name: spelers[i], score: boards[safe: i]?.totalScore ?? 0)
        }
        scoreManager.saveGame(
            gameName: "5 Torens",
            playerScores: detailed,
            winnerName: winnaarNaam
        )
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        boards = Array(repeating: FiveTowersPlayerBoard(), count: spelers.count)
        selectedPlayerIndex = 0
        huidigeStapel = 1
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        let encodedBoards = boards.map { b in
            let h = b.towerHeights.map(String.init).joined(separator: ",")
            let t = b.hasTowerTop.map { $0 ? "1" : "0" }.joined(separator: ",")
            return "\(h)|\(t)|\(b.tornDownCards)"
        }.joined(separator: ";")

        ActiveGameManager.shared.saveActiveGame(
            gameName: "5 Torens",
            playerNames: spelers,
            currentRound: huidigeStapel,
            summary: "Stapel \(huidigeStapel)/2 • Leider: \(sortedStandings.first?.name ?? "-") (\(sortedStandings.first?.score ?? 0) pt)",
            state: [
                "huidigeStapel": "\(huidigeStapel)",
                "boards": encodedBoards
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "5 Torens",
              draft.playerNames == spelers else { return }

        if let s = draft.stateData["huidigeStapel"], let sInt = Int(s) {
            huidigeStapel = sInt
        }
        if let rawBoards = draft.stateData["boards"] {
            let playerParts = rawBoards.components(separatedBy: ";")
            if playerParts.count == spelers.count {
                boards = playerParts.map { part in
                    let fields = part.components(separatedBy: "|")
                    var b = FiveTowersPlayerBoard()
                    if fields.count >= 3 {
                        let hs = fields[0].split(separator: ",").compactMap { Int($0) }
                        let ts = fields[1].split(separator: ",").map { $0 == "1" }
                        if hs.count == 5 { b.towerHeights = hs }
                        if ts.count == 5 { b.hasTowerTop = ts }
                        b.tornDownCards = Int(fields[2]) ?? 0
                    }
                    return b
                }
            }
        }
    }
}
