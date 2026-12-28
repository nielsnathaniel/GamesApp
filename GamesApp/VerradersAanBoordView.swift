import SwiftUI

// ============================================================================
// MARK: - Verraders aan boord (999 Games — 3–8 spelers, Piraten vs Muiters)
// ============================================================================

struct VerradersOfficialConfig {
    let playerCount: Int

    var muiters: Int { playerCount >= 6 ? 2 : 1 }
    var piraten: Int { max(1, playerCount - muiters) }
    /// Officiële schatkist doelwaarde: 3→5, 4→8, 5→11, 6→14, 7→17, 8→20
    var schatkistDoel: Int { max(5, (playerCount - 3) * 3 + 5) }
    /// Officiële aantal plankkaarten in de trekstapel: 3→12, 4→14, ..., 8→22
    var plankkaartenInStapel: Int { 12 + max(0, playerCount - 3) * 2 }
}

enum VerradersPlayMode: String, CaseIterable, Identifiable {
    case assistent = "Spelassistent & Scores"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

enum VerradersTeamWinner: String, CaseIterable, Identifiable {
    case piraten = "Piraten"
    case muiters = "Muiters"
    var id: String { rawValue }
}

enum VerradersRevealedRole: String {
    case onbekend = "Onbekend"
    case piraat = "Piraat"
    case muiter = "Muiter"
}

struct VerradersRoundRecord: Identifiable {
    let id: Int
    let winningTeam: VerradersTeamWinner
    let finalChestGold: Int
    let muiterIndices: Set<Int>
    let winnerIndices: Set<Int>
}

// MARK: - Setup View

struct VerradersSetupView: View {
    @State private var aantalSpelers: Int = 5
    @State private var spelers: [String] = Array(repeating: "", count: 8)
    @State private var playMode: VerradersPlayMode = .assistent
    @State private var doelPotjes: Int = 3 // 0 = vrij spelen
    @State private var showRulesSheet: Bool = false

    private let potjesOpties: [(Int, String)] = [(1, "1 Potje"), (3, "3 Potjes"), (5, "5 Potjes"), (0, "Vrij")]

    private var config: VerradersOfficialConfig {
        VerradersOfficialConfig(playerCount: aantalSpelers)
    }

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
                    if UIImage(named: "VerradersAanBoord") != nil {
                        Image("VerradersAanBoord")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 96, height: 96)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .shadow(radius: 5)
                    } else {
                        Image(systemName: "flag.2.crossed.fill")
                            .font(.system(size: 56))
                            .foregroundColor(.orange)
                    }
                    Text("Verraders aan boord")
                        .font(.largeTitle.bold())
                        .multilineTextAlignment(.center)
                    Text("999 Games • Schatkist, plankkaarten & geheime rollen")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                // Speelwijze
                VStack(alignment: .leading, spacing: 8) {
                    Text("Speelwijze").font(.headline)
                    Picker("Speelwijze", selection: $playMode) {
                        ForEach(VerradersPlayMode.allCases) { m in
                            Text(m.rawValue).tag(m)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)

                // Aantal spelers
                VStack(alignment: .leading, spacing: 10) {
                    Text("Aantal spelers (\(aantalSpelers))").font(.headline)
                    HStack(spacing: 6) {
                        ForEach(3...8, id: \.self) { n in
                            Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                Text("\(n)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == n ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                    .foregroundColor(aantalSpelers == n ? .white : .primary)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Officiële 999 Games opstelling-kaart
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Officiële opstelling voor \(aantalSpelers) spelers")
                            .font(.caption.bold())
                            .foregroundColor(.orange)
                        HStack(spacing: 8) {
                            setupStatBadge(icon: "🏴‍☠️", title: "Piraten", value: "\(config.piraten)")
                            setupStatBadge(icon: "🗡️", title: "Muiters", value: "\(config.muiters)")
                            setupStatBadge(icon: "💰", title: "Doel kist", value: "\(config.schatkistDoel) pt")
                            setupStatBadge(icon: "🪵", title: "Planken", value: "\(config.plankkaartenInStapel)")
                        }
                    }
                    .padding(12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(14)
                }
                .padding(.horizontal)

                if playMode == .assistent {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Aantal potjes").font(.headline)
                        HStack(spacing: 8) {
                            ForEach(potjesOpties, id: \.0) { opt in
                                Button(action: { HapticManager.shared.light(); doelPotjes = opt.0 }) {
                                    Text(opt.1)
                                        .font(.caption.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(doelPotjes == opt.0 ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(doelPotjes == opt.0 ? .white : .primary)
                                        .cornerRadius(10)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text("Elk gewonnen potje levert +1 punt op voor de spelers in het winnende team.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)
                }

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

                // Spelregels knop
                Button(action: { showRulesSheet = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill").foregroundColor(.orange)
                        Text("Spelregels & Opstelling Verraders aan boord").font(.subheadline.bold()).foregroundColor(.primary)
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
                                gameName: "Verraders aan boord",
                                spelers: activePlayerNames,
                                isLowestScoreWins: false
                            )
                        ) {
                            verradersStartButton(title: "Start Snelle Eindscore")
                        }
                    } else {
                        NavigationLink(
                            destination: VerradersGameView(
                                spelers: activePlayerNames,
                                doelPotjes: doelPotjes
                            )
                        ) {
                            verradersStartButton(title: "Hijs de zeilen! (Doel: \(config.schatkistDoel) goud)")
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Verraders aan boord")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRulesSheet) { VerradersRulesSheet() }
    }

    private func setupStatBadge(icon: String, title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(icon).font(.title3)
            Text(value).font(.subheadline.bold())
            Text(title).font(.caption2).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(UIColor.tertiarySystemGroupedBackground))
        .cornerRadius(10)
    }

    private func verradersStartButton(title: String) -> some View {
        HStack {
            Image(systemName: "play.fill")
            Text(title).fontWeight(.bold)
        }
        .font(.headline)
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(Color.orange)
        .cornerRadius(14)
        .shadow(color: Color.orange.opacity(0.35), radius: 5, x: 0, y: 3)
    }
}

// MARK: - Gameplay View

struct VerradersGameView: View {
    let spelers: [String]
    let doelPotjes: Int // 0 = vrij spelen

    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var huidigPotje: Int = 1
    @State private var totaalWins: [Int]
    @State private var chestGold: Int = 0
    @State private var chestCardsLog: [Int] = []
    @State private var planks: [Int]
    @State private var revealedRoles: [VerradersRevealedRole]
    @State private var potjeHistorie: [VerradersRoundRecord] = []

    // Sheet states
    @State private var showFinishRoundSheet: Bool = false
    @State private var pendingWinningTeam: VerradersTeamWinner = .piraten
    @State private var selectedMuiters: Set<Int> = []
    @State private var showRoleDealerSheet: Bool = false
    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], doelPotjes: Int = 3) {
        self.spelers = spelers
        self.doelPotjes = doelPotjes
        _totaalWins = State(initialValue: Array(repeating: 0, count: spelers.count))
        _planks = State(initialValue: Array(repeating: 0, count: spelers.count))
        _revealedRoles = State(initialValue: Array(repeating: .onbekend, count: spelers.count))
    }

    private var config: VerradersOfficialConfig {
        VerradersOfficialConfig(playerCount: spelers.count)
    }

    private var chestProgress: Double {
        let target = max(1, config.schatkistDoel)
        return min(1.0, max(0.0, Double(chestGold) / Double(target)))
    }

    private var chestTargetReached: Bool {
        chestGold >= config.schatkistDoel
    }

    private var muitersOverboardCount: Int {
        spelers.indices.filter { planks[$0] >= 3 && revealedRoles[$0] == .muiter }.count
    }

    private var livePlayerScores: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalWins[$0]) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(doelPotjes > 0 ? "Potje \(huidigPotje) van \(doelPotjes)" : "Potje \(huidigPotje)")
                            .font(.title2.bold())
                        Text("🏴‍☠️ \(config.piraten) Piraten vs 🗡️ \(config.muiters) Muiter\(config.muiters > 1 ? "s" : "") • 🪵 \(config.plankkaartenInStapel) planken")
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

                if totaalWins.contains(where: { $0 > 0 }) {
                    LiveGameLeadIndicatorView(playerScores: livePlayerScores, isLowestScoreWins: false)
                        .padding(.horizontal)
                }

                // 1. SCHATKIST TRACKER
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("💰 Schatkist").font(.headline)
                            Text("Tel geclaimde of opengelegde buitkaarten")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Text("\(chestGold) / \(config.schatkistDoel)")
                            .font(.title2.bold())
                            .foregroundColor(chestTargetReached ? .green : .orange)
                    }

                    ProgressView(value: chestProgress)
                        .tint(chestTargetReached ? .green : .orange)
                        .scaleEffect(x: 1, y: 2.0, anchor: .center)

                    if chestTargetReached {
                        Label("Doel van \(config.schatkistDoel) goudstukken bereikt — Piraten op winstkoers!", systemImage: "checkmark.seal.fill")
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    } else if muitersOverboardCount >= config.muiters {
                        Label("Alle \(config.muiters) Muiter(s) overboord — Piraten winnen!", systemImage: "checkmark.seal.fill")
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    }

                    // Buitkaarten knoppen
                    let lootButtons: [(String, Int, Color)] = [
                        ("-2", -2, .red),
                        ("-1", -1, .red),
                        ("0", 0, .gray),
                        ("+1", 1, .orange),
                        ("+2", 2, .orange),
                        ("+3", 3, .green)
                    ]
                    HStack(spacing: 6) {
                        ForEach(lootButtons, id: \.0) { btn in
                            Button(action: {
                                HapticManager.shared.light()
                                chestGold += btn.1
                                chestCardsLog.append(btn.1)
                                saveDraft()
                            }) {
                                Text(btn.0)
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .background(btn.2.opacity(0.16))
                                    .foregroundColor(btn.2)
                                    .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !chestCardsLog.isEmpty {
                        HStack {
                            Text("In kist (\(chestCardsLog.count) kaarten): \(chestCardsLog.suffix(8).map { $0 > 0 ? "+\($0)" : "\($0)" }.joined(separator: ", "))")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                            Spacer()
                            Button("1 terug") {
                                if let last = chestCardsLog.popLast() {
                                    chestGold -= last
                                    saveDraft()
                                    HapticManager.shared.light()
                                }
                            }
                            .font(.caption.bold())
                            .foregroundColor(.orange)

                            Button("Wis") {
                                chestGold = 0
                                chestCardsLog = []
                                saveDraft()
                                HapticManager.shared.light()
                            }
                            .font(.caption.bold())
                            .foregroundColor(.red)
                        }
                    }
                }
                .padding(14)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(16)
                .padding(.horizontal)

                // 2. PLANKKAARTEN & OVERBOORD PER SPELER
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("🪵 Plankkaarten (3 = Overboord!)")
                            .font(.headline)
                        Spacer()
                        Button(action: { showRoleDealerSheet = true }) {
                            Label("Rollen delen", systemImage: "person.2.badge.key.fill")
                                .font(.caption.bold())
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.purple.opacity(0.15))
                                .foregroundColor(.purple)
                                .cornerRadius(8)
                        }
                    }

                    ForEach(spelers.indices, id: \.self) { idx in
                        let pCount = planks[idx]
                        let isOverboard = pCount >= 3
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(spelers[idx]).font(.headline)
                                        if totaalWins[idx] > 0 {
                                            Text("🏆 \(totaalWins[idx])")
                                                .font(.caption.bold())
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.yellow.opacity(0.25))
                                                .foregroundColor(.orange)
                                                .cornerRadius(6)
                                        }
                                        if isOverboard {
                                            Text("🌊 OVERBOORD")
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.blue.opacity(0.2))
                                                .foregroundColor(.blue)
                                                .cornerRadius(6)
                                        }
                                    }
                                    HStack(spacing: 4) {
                                        ForEach(0..<3, id: \.self) { slot in
                                            Text(slot < pCount ? "🪵" : "▫️")
                                                .font(.caption)
                                        }
                                        Text("\(pCount)/3 planken")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }

                                Spacer()

                                HStack(spacing: 8) {
                                    Button(action: {
                                        HapticManager.shared.light()
                                        if planks[idx] > 0 {
                                            planks[idx] -= 1
                                            if planks[idx] < 3 { revealedRoles[idx] = .onbekend }
                                            saveDraft()
                                        }
                                    }) {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.title2)
                                            .foregroundColor(pCount > 0 ? .red.opacity(0.8) : .gray.opacity(0.3))
                                    }
                                    .buttonStyle(.plain)

                                    Button(action: {
                                        HapticManager.shared.medium()
                                        if planks[idx] < 3 {
                                            planks[idx] += 1
                                            saveDraft()
                                        }
                                    }) {
                                        Image(systemName: "plus.circle.fill")
                                            .font(.title2)
                                            .foregroundColor(pCount < 3 ? .orange : .gray.opacity(0.3))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            if isOverboard {
                                HStack(spacing: 8) {
                                    Text("Onthulde rol:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Button(action: {
                                        HapticManager.shared.light()
                                        revealedRoles[idx] = .piraat
                                        saveDraft()
                                    }) {
                                        Text("🏴‍☠️ Piraat")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(revealedRoles[idx] == .piraat ? Color.blue : Color.blue.opacity(0.14))
                                            .foregroundColor(revealedRoles[idx] == .piraat ? .white : .blue)
                                            .cornerRadius(8)
                                    }
                                    .buttonStyle(.plain)

                                    Button(action: {
                                        HapticManager.shared.medium()
                                        revealedRoles[idx] = .muiter
                                        saveDraft()
                                    }) {
                                        Text("🗡️ Muiter!")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(revealedRoles[idx] == .muiter ? Color.red : Color.red.opacity(0.14))
                                            .foregroundColor(revealedRoles[idx] == .muiter ? .white : .red)
                                            .cornerRadius(8)
                                    }
                                    .buttonStyle(.plain)
                                    Spacer()
                                }
                            }
                        }
                        .padding(12)
                        .background(isOverboard ? Color.blue.opacity(0.08) : Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }
                }
                .padding(.horizontal)

                // 3. POTJE AFRONDEN KNOPPEN
                VStack(alignment: .leading, spacing: 10) {
                    Text("🏆 Potje \(huidigPotje) afronden — wie wint?")
                        .font(.headline)

                    HStack(spacing: 10) {
                        Button(action: { openRoundFinishSheet(winner: .piraten) }) {
                            VStack(spacing: 4) {
                                Text("🏴‍☠️").font(.title2)
                                Text("Piraten winnen").font(.subheadline.bold())
                                Text("Kist vol of muiters weg").font(.caption2).opacity(0.9)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)

                        Button(action: { openRoundFinishSheet(winner: .muiters) }) {
                            VStack(spacing: 4) {
                                Text("🗡️").font(.title2)
                                Text("Muiters winnen").font(.subheadline.bold())
                                Text("Kist te laag / stapel leeg").font(.caption2).opacity(0.9)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Verraders aan boord")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.circle").foregroundColor(.orange)
                    }
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(.orange)
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Image(systemName: "pencil.circle").foregroundColor(.orange)
                    }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showFinishRoundSheet) { finishRoundSheetView }
        .sheet(isPresented: $showRoleDealerSheet) { VerradersRoleDealerSheet(spelers: spelers, config: config) }
        .sheet(isPresented: $showRulesSheet) { VerradersRulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalWins,
                titel: "Verraders aan boord Stand",
                isLowestScoreWins: false
            ) { nieuweScores in
                totaalWins = nieuweScores
                saveDraft()
                HapticManager.shared.success()
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Verraders aan boord",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalWins,
                isLowestScoreWins: false,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    private func openRoundFinishSheet(winner: VerradersTeamWinner) {
        HapticManager.shared.medium()
        pendingWinningTeam = winner
        // Pre-selecteer spelers die al overboord als Muiter waren gemarkeerd
        selectedMuiters = Set(spelers.indices.filter { revealedRoles[$0] == .muiter })
        showFinishRoundSheet = true
    }

    private var finishRoundSheetView: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Text(pendingWinningTeam == .piraten ? "🏴‍☠️" : "🗡️").font(.largeTitle)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(pendingWinningTeam.rawValue) winnen potje \(huidigPotje)!")
                                .font(.headline)
                            Text("Kies hieronder wie de \(config.muiters) Muiter\(config.muiters > 1 ? "s" : "") \(config.muiters > 1 ? "waren" : "was"), zodat het winnende team +1 punt krijgt.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Wie \(config.muiters > 1 ? "waren de \(config.muiters) Muiters" : "was de Muiter")?") {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let isMuiter = selectedMuiters.contains(idx)
                        Button(action: {
                            HapticManager.shared.light()
                            if isMuiter {
                                selectedMuiters.remove(idx)
                            } else {
                                selectedMuiters.insert(idx)
                            }
                        }) {
                            HStack {
                                Text(spelers[idx]).foregroundColor(.primary)
                                Spacer()
                                Text(isMuiter ? "🗡️ Muiter" : "🏴‍☠️ Piraat")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(isMuiter ? Color.red.opacity(0.18) : Color.green.opacity(0.15))
                                    .foregroundColor(isMuiter ? .red : .green)
                                    .cornerRadius(8)
                            }
                        }
                    }
                }

                Section {
                    Button(action: commitRound) {
                        HStack {
                            Spacer()
                            Image(systemName: "checkmark.circle.fill")
                            Text("Punten toekennen (+1 voor \(pendingWinningTeam.rawValue))")
                                .fontWeight(.bold)
                            Spacer()
                        }
                    }
                    .disabled(selectedMuiters.isEmpty)
                }
            }
            .navigationTitle("Wie was de Muiter?")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuleer") { showFinishRoundSheet = false }
                }
            }
        }
    }

    private func commitRound() {
        let winners: Set<Int>
        if pendingWinningTeam == .muiters {
            winners = selectedMuiters
        } else {
            winners = Set(spelers.indices.filter { !selectedMuiters.contains($0) })
        }

        for i in winners {
            totaalWins[i] += 1
        }
        potjeHistorie.append(
            VerradersRoundRecord(
                id: huidigPotje,
                winningTeam: pendingWinningTeam,
                finalChestGold: chestGold,
                muiterIndices: selectedMuiters,
                winnerIndices: winners
            )
        )
        showFinishRoundSheet = false

        if doelPotjes > 0 && huidigPotje >= doelPotjes {
            beëindigSpelNu()
            return
        }

        // Volgende potje klaarzetten
        huidigPotje += 1
        chestGold = 0
        chestCardsLog = []
        planks = Array(repeating: 0, count: spelers.count)
        revealedRoles = Array(repeating: .onbekend, count: spelers.count)
        saveDraft()
        HapticManager.shared.success()
    }

    private func undoLastRound() {
        guard let last = potjeHistorie.popLast() else { return }
        for i in last.winnerIndices where totaalWins.indices.contains(i) {
            totaalWins[i] = max(0, totaalWins[i] - 1)
        }
        huidigPotje = max(1, huidigPotje - 1)
        saveDraft()
        HapticManager.shared.light()
    }

    private func beëindigSpelNu() {
        let maxWins = totaalWins.max() ?? 0
        let winIdx = totaalWins.firstIndex(of: maxWins) ?? 0
        winnaarNaam = spelers[winIdx]
        let detailed = spelers.indices.map { (name: spelers[$0], score: totaalWins[$0]) }
        scoreManager.saveGame(
            gameName: "Verraders aan boord",
            playerScores: detailed,
            winnerName: winnaarNaam,
            scoreProgression: scoreProgression
        )
        ActiveGameManager.shared.clearActiveGame()
        HapticManager.shared.success()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigPotje = 1
        totaalWins = Array(repeating: 0, count: spelers.count)
        chestGold = 0
        chestCardsLog = []
        planks = Array(repeating: 0, count: spelers.count)
        revealedRoles = Array(repeating: .onbekend, count: spelers.count)
        potjeHistorie = []
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts: [RoundScoreDataPoint] = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in potjeHistorie {
            for i in spelers.indices {
                if rec.winnerIndices.contains(i) { running[i] += 1 }
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalWins.indices.max(by: { totaalWins[$0] < totaalWins[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Verraders aan boord",
            playerNames: spelers,
            currentRound: huidigPotje,
            summary: "Potje \(huidigPotje) • Schatkist: \(chestGold)/\(config.schatkistDoel) • Leider: \(leader)",
            state: [
                "huidigPotje": "\(huidigPotje)",
                "doelPotjes": "\(doelPotjes)",
                "chestGold": "\(chestGold)",
                "totaalScores": totaalWins.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Verraders aan boord",
              draft.playerNames == spelers else { return }
        if let p = Int(draft.stateData["huidigPotje"] ?? "") { huidigPotje = max(1, p) }
        if let c = Int(draft.stateData["chestGold"] ?? "") { chestGold = c }
        if let raw = draft.stateData["totaalScores"] {
            let parsed = raw.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count { totaalWins = parsed }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if potjeHistorie.isEmpty {
                    Text("Nog geen afgeronde potjes.").foregroundColor(.secondary)
                } else {
                    ForEach(potjeHistorie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Potje \(rec.id): \(rec.winningTeam == .piraten ? "🏴‍☠️ Piraten wonnen" : "🗡️ Muiters wonnen")")
                                .font(.headline)
                            Text("Schatkist: \(rec.finalChestGold) / \(config.schatkistDoel) goud")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            let muitersNames = rec.muiterIndices.sorted().compactMap { spelers.indices.contains($0) ? spelers[$0] : nil }.joined(separator: ", ")
                            Text("Muiter(s): \(muitersNames)")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                        .padding(.vertical, 4)
                    }
                    Section {
                        Button(role: .destructive, action: {
                            undoLastRound()
                            showHistorySheet = false
                        }) {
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

// MARK: - Optionele Geheime Rol-verdeler (Pass & Play)

struct VerradersRoleDealerSheet: View {
    let spelers: [String]
    let config: VerradersOfficialConfig
    @Environment(\.dismiss) private var dismiss

    @State private var assignedIsMuiter: [Bool] = []
    @State private var currentIdx: Int = 0
    @State private var isRevealed: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Spacer()
                if currentIdx < spelers.count && assignedIsMuiter.count == spelers.count {
                    Text("Geef de telefoon aan:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Text(spelers[currentIdx])
                        .font(.largeTitle.bold())

                    if isRevealed {
                        let muiter = assignedIsMuiter[currentIdx]
                        VStack(spacing: 10) {
                            Text(muiter ? "🗡️" : "🏴‍☠️").font(.system(size: 72))
                            Text(muiter ? "JE BENT EEN MUITER!" : "JE BENT EEN PIRAAT!")
                                .font(.title2.bold())
                                .foregroundColor(muiter ? .red : .green)
                            Text(muiter
                                 ? "Saboteer de schatkist zodat hij onder de \(config.schatkistDoel) goudstukken blijft en blijf onontdekt!"
                                 : "Vul de schatkist tot minstens \(config.schatkistDoel) goudstukken of gooi alle muiters overboord!")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 24)
                        }
                        .padding(22)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(20)
                        .padding(.horizontal)

                        Button(action: {
                            HapticManager.shared.light()
                            isRevealed = false
                            currentIdx += 1
                        }) {
                            Text(currentIdx + 1 < spelers.count ? "Verberg & volgende speler" : "Verberg & start spel!")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(14)
                        }
                        .padding(.horizontal, 28)
                    } else {
                        Button(action: {
                            HapticManager.shared.medium()
                            isRevealed = true
                        }) {
                            Label("Toon mijn geheime rol", systemImage: "eye.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.purple)
                                .foregroundColor(.white)
                                .cornerRadius(14)
                        }
                        .padding(.horizontal, 28)
                    }
                } else {
                    Text("⚓️").font(.system(size: 64))
                    Text("Alle rollen zijn verdeeld!")
                        .font(.title2.bold())
                    Text("Tijd om te bluffen en de schatkist te vullen!")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Button(action: { dismiss() }) {
                        Text("Terug naar het spel")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.orange)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                    }
                    .padding(.horizontal, 28)
                }
                Spacer()
            }
            .navigationTitle("Geheime rollen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
            .onAppear {
                if assignedIsMuiter.isEmpty {
                    var roles = Array(repeating: true, count: config.muiters) + Array(repeating: false, count: max(0, spelers.count - config.muiters))
                    roles.shuffle()
                    assignedIsMuiter = roles
                }
            }
        }
    }
}

// MARK: - Spelregels Sheet

struct VerradersRulesSheet: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                Section("Doel van het spel (999 Games)") {
                    Text("Piraten willen de schatkist vullen tot het goud-doel of alle Muiters overboord gooien. Muiters saboteren de schatkist in het geheim zodat de stapel opraakt vóór het doel bereikt is, of proberen te veel onschuldige piraten overboord te laten gaan.")
                }
                Section("Officiële opstelling per aantal spelers") {
                    Text("• 3 spelers: 2 Piraten, 1 Muiter • Doel: 5 goud • 12 planken")
                    Text("• 4 spelers: 3 Piraten, 1 Muiter • Doel: 8 goud • 14 planken")
                    Text("• 5 spelers: 4 Piraten, 1 Muiter • Doel: 11 goud • 16 planken")
                    Text("• 6 spelers: 4 Piraten, 2 Muiters • Doel: 14 goud • 18 planken")
                    Text("• 7 spelers: 5 Piraten, 2 Muiters • Doel: 17 goud • 20 planken")
                    Text("• 8 spelers: 6 Piraten, 2 Muiters • Doel: 20 goud • 22 planken")
                }
                Section("Beurt & Overboord") {
                    Text("• In je beurt leg je óf een buitkaart gesloten in de schatkist (en claimt een waarde), óf je speelt een actiekaart.")
                    Text("• Bij 3 plankkaarten voor een speler loopt diegene van de plank en onthult zijn geheime rol.")
                    Text("• Overboord gegooide spelers blijven meedoen met stemmen/helpen voor hun team!")
                }
            }
            .navigationTitle("Verraders aan boord")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Sluit") { dismiss() } }
            }
        }
    }
}
