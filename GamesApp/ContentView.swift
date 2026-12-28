import SwiftUI

enum GameSortOption: String, CaseIterable, Identifiable {
    case populair = "Populair"
    case toegevoegd = "Toegevoegd"
    case alfabetisch = "Alfabetisch"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .populair: return "flame.fill"
        case .toegevoegd: return "clock.arrow.circlepath"
        case .alfabetisch: return "textformat.abc"
        }
    }

    var iconColor: Color {
        switch self {
        case .populair: return .orange
        case .toegevoegd: return .blue
        case .alfabetisch: return .purple
        }
    }
}

enum GameViewMode: String, CaseIterable, Identifiable {
    case tegels = "Tegels"
    case lijst = "Lijst"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .tegels: return "square.grid.2x2"
        case .lijst: return "list.bullet"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: Int = 0
    @AppStorage("game_sort_option") private var sortOption: GameSortOption = .toegevoegd
    @AppStorage("game_view_mode") private var viewMode: GameViewMode = .tegels
    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var activeGameManager = ActiveGameManager.shared
    @ObservedObject private var liveScoreboardManager = LiveScoreboardManager.shared

    @State private var showDiscardDraftDialog: Bool = false
    @State private var searchText: String = ""
    @AppStorage("gamesapp_has_seen_onboarding_v1") private var hasSeenOnboarding: Bool = false
    @State private var showOnboarding: Bool = false

    let games = [
        ("Nmbr9", "Nmbr9"),
        ("Beverbende", "Beverbende"),
        ("Duizenden", "Duizenden"),
        ("Crockinole", "Crockinole"),
        ("Regenwormen", "Regenwormen"),
        ("Jatten", "Jatten"),
        ("Balzakken", "Balzakken"),
        ("Love Letter", "LoveLetter"),
        ("Qwixx", "Qwixx"),
        ("Pig Hole", "PigHole"),
        ("Ticket to Ride", "TicketToRide"),
        ("Quickstop", "Quickstop"),
        ("30 Seconds", "ThirtySeconds"),
        ("Cranium", "Cranium"),
        ("Fifty Fifty", "FiftyFifty"),
        ("Risk", "Risk"),
        ("Keezen", "Keezen"),
        ("Bokken Schieten", "BokkenSchieten"),
        ("Saboteur", "Saboteur"),
        ("Valse Motten", "ValseMotten"),
        ("Lama Cadabra", "LamaCadabra"),
        ("Monopoly Deal", "MonopolyDeal"),
        ("5 Torens", "FiveTowers"),
        ("Wizard", "Wizard"),
        ("Take 5!", "Take5"),
        ("L.A.M.A.", "LamaClassic"),
        ("Boonanza", "Boonanza"),
        ("Ligretto", "Ligretto"),
        ("Koehandel", "Koehandel"),
        ("De Crew", "DeCrew"),
        ("Keer op Keer", "KeerOpKeer"),
        ("Clever", "Clever"),
        ("Qwinto", "Qwinto"),
        ("Dizzle", "Dizzle"),
        ("Wingspan", "Wingspan"),
        ("Catan", "Catan"),
        ("Carcassonne", "Carcassonne"),
        ("De Kwakzalvers van Kakelenburg", "Kwakzalvers"),
        ("De Zoektocht naar El Dorado", "ElDorado"),
        ("Weerwolven van Wakkerdam", "Weerwolven"),
        ("Kippen Schikken", "KippenSchikken"),
        ("Flits", "Flits"),
        ("Flip 7", "Flip7"),
        ("Jokeren", "Jokeren"),
        ("Amerikaans Jokeren", "AmerikaansJokeren"),
        ("Schoppenvrouwen", "Schoppenvrouwen"),
        ("Verraders aan boord", "VerradersAanBoord"),
        ("Janken", "Janken"),
        ("Beverclan", "Beverclan"),
        ("Codenames", "Codenames")
    ]

    let tools: [(name: String, asset: String, subtitle: String)] = [
        ("Live Scorebord", "LiveScorebord", "Koppel 2e telefoon voor live stand, deler & starter"),
        ("Wie begint?", "WieBegint", "Bepaal willekeurig de startspeler"),
        ("Tafelschikking", "Tafelschikking", "Wie zit waar aan tafel?")
    ]

    private func playCount(for gameName: String) -> Int {
        if gameName == "Wie begint?" || gameName == "Tafelschikking" || gameName == "Live Scorebord" { return 0 }
        return scoreManager.playedGames.filter { played in
            let n1 = played.gameName.lowercased()
            let n2 = gameName.lowercased()
            if n1 == n2 { return true }
            if (n1.contains("crok") || n1.contains("crokinole")) && (n2.contains("crok") || n2.contains("crokinole")) {
                return true
            }
            return false
        }.count
    }

    /// Verwijdert voorvoegsels/lidwoorden (De, Het, Een, 't, The, A, An) voor natuurlijke alfabetische sortering
    private func alphabeticalSortKey(for name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = trimmed.lowercased()
        let articles = ["de ", "het ", "een ", "'t ", "the ", "a ", "an "]
        for article in articles {
            if lower.hasPrefix(article) {
                return String(trimmed.dropFirst(article.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return trimmed
    }

    private var sortedGames: [(String, String)] {
        switch sortOption {
        case .populair:
            return games.sorted { g1, g2 in
                let c1 = playCount(for: g1.0)
                let c2 = playCount(for: g2.0)
                if c1 != c2 {
                    return c1 > c2
                }
                guard let i1 = games.firstIndex(where: { $0.0 == g1.0 }),
                      let i2 = games.firstIndex(where: { $0.0 == g2.0 }) else { return false }
                return i1 < i2
            }
        case .toegevoegd:
            return games
        case .alfabetisch:
            return games.sorted {
                let k1 = alphabeticalSortKey(for: $0.0)
                let k2 = alphabeticalSortKey(for: $1.0)
                let cmp = k1.localizedCaseInsensitiveCompare(k2)
                if cmp != .orderedSame { return cmp == .orderedAscending }
                return $0.0.localizedCaseInsensitiveCompare($1.0) == .orderedAscending
            }
        }
    }

    private func matchesSearch(_ text: String, query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return true }
        if text.localizedCaseInsensitiveContains(trimmed) { return true }
        let normText = text.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ".", with: "").replacingOccurrences(of: "-", with: "")
        let normQuery = trimmed.lowercased().replacingOccurrences(of: " ", with: "").replacingOccurrences(of: ".", with: "").replacingOccurrences(of: "-", with: "")
        if normText.contains(normQuery) { return true }
        if normQuery.contains("crokinole") && normText.contains("crockinole") { return true }
        if normQuery.contains("hartenjag") && normText.contains("schoppenvrouwen") { return true }
        return false
    }

    private var filteredGames: [(String, String)] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return sortedGames }
        return sortedGames.filter { matchesSearch($0.0, query: q) }
    }

    private var filteredTools: [(name: String, asset: String, subtitle: String)] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return tools }
        return tools.filter { matchesSearch($0.name, query: q) || matchesSearch($0.subtitle, query: q) }
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            gameSelectionView
                .tabItem {
                    Label("Spellen", systemImage: "gamecontroller")
                }
                .tag(0)

            StatisticsView()
                .tabItem {
                    Label("Statistieken", systemImage: "chart.bar.xaxis")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Instellingen", systemImage: "gearshape")
                }
                .tag(2)
        }
        .onAppear {
            if !hasSeenOnboarding {
                showOnboarding = true
            }
        }
        .fullScreenCover(isPresented: $showOnboarding) {
            AppOnboardingView {
                hasSeenOnboarding = true
                showOnboarding = false
            }
        }
    }

    private var gameSelectionView: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Actieve Live Scorebord uitzending banner
                    if liveScoreboardManager.isHosting {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 10, height: 10)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("LIVE • Code \(LiveScoreboardManager.shortDisplayCode(liveScoreboardManager.hostRoomCode))")
                                    .font(.caption.bold())
                                    .foregroundColor(.green)
                                if let dealer = liveScoreboardManager.currentHostPayload?.safeDealerName,
                                   let starter = liveScoreboardManager.currentHostPayload?.safeStarterName {
                                    Text("🃏 \(dealer)  •  🎯 \(starter)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                } else {
                                    Text("2e telefoon kijkt live mee")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Spacer()
                            Button(action: {
                                HapticManager.shared.light()
                                liveScoreboardManager.rotateDealerAndStarter()
                            }) {
                                Image(systemName: "forward.fill")
                                    .font(.caption.bold())
                                    .padding(8)
                                    .background(Color.blue.opacity(0.15))
                                    .foregroundColor(.blue)
                                    .clipShape(Circle())
                            }
                            NavigationLink(destination: LiveScoreboardHubView()) {
                                Text("Beheer")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.green)
                                    .foregroundColor(.white)
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.green.opacity(0.45), lineWidth: 1.5)
                        )
                        .padding(.horizontal)
                        .padding(.top, 4)
                    }

                    // Lopend spel hervatten card
                    if let session = activeGameManager.activeSession {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                HStack(spacing: 6) {
                                    Image(systemName: "pause.circle.fill")
                                        .foregroundColor(.orange)
                                    Text("Lopend spel")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.orange)
                                }
                                Spacer()
                                Text("Ronde \(session.currentRound)")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }

                            HStack(alignment: .center) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(session.gameName)
                                        .font(.title3)
                                        .fontWeight(.bold)
                                        .foregroundColor(.primary)
                                    Text(session.summary)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                        .lineLimit(2)
                                }

                                Spacer()

                                HStack(spacing: 8) {
                                    NavigationLink(destination: resumeDestinationView(for: session)) {
                                        HStack(spacing: 4) {
                                            Image(systemName: "play.fill")
                                            Text("Hervatten")
                                        }
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(Color.green)
                                        .clipShape(Capsule())
                                    }

                                    Button(action: {
                                        HapticManager.shared.light()
                                        showDiscardDraftDialog = true
                                    }) {
                                        Image(systemName: "trash")
                                            .font(.caption)
                                            .foregroundColor(.red)
                                            .padding(8)
                                            .background(Color.red.opacity(0.12))
                                            .clipShape(Circle())
                                    }
                                }
                            }
                        }
                        .padding(14)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.orange.opacity(0.4), lineWidth: 1.5)
                        )
                        .padding(.horizontal)
                        .padding(.top, 4)
                    }

                    if filteredGames.isEmpty && filteredTools.isEmpty {
                        VStack(spacing: 14) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 42))
                                .foregroundColor(.secondary)
                            Text("Geen spel gevonden voor \"\(searchText)\"")
                                .font(.headline)
                                .multilineTextAlignment(.center)
                            Text("Probeer een andere zoekterm of vraag dit spel direct aan!")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)

                            HStack(spacing: 12) {
                                Button(action: {
                                    HapticManager.shared.light()
                                    searchText = ""
                                }) {
                                    Text("Wis zoekterm")
                                        .font(.subheadline.bold())
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(Color(UIColor.secondarySystemBackground))
                                        .foregroundColor(.primary)
                                        .cornerRadius(12)
                                }

                                NavigationLink(destination: GameRequestView()) {
                                    Label("Spel aanvragen", systemImage: "plus.bubble.fill")
                                        .font(.subheadline.bold())
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .background(Color.teal)
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                            }
                            .padding(.top, 4)
                        }
                        .padding(.horizontal, 24)
                        .padding(.vertical, 44)
                    } else if viewMode == .tegels {
                        if !filteredGames.isEmpty {
                            // Tegelweergave (2 kolommen voor spellen, alle tegels exact even groot)
                            let tileHeight: CGFloat = sortOption == .populair ? 182 : 164
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                                ForEach(filteredGames, id: \.0) { game in
                                    NavigationLink(destination: destinationView(for: game.0)) {
                                        VStack(spacing: 8) {
                                            ZStack(alignment: .topTrailing) {
                                                gameIcon(for: game.0, assetName: game.1)

                                                if sortOption == .populair {
                                                    let count = playCount(for: game.0)
                                                    HStack(spacing: 2) {
                                                        Image(systemName: "flame.fill")
                                                            .font(.system(size: 8))
                                                        Text("\(count)x")
                                                            .font(.system(size: 10, weight: .bold))
                                                    }
                                                    .padding(.horizontal, 6)
                                                    .padding(.vertical, 3)
                                                    .background(count > 0 ? Color.orange : Color.gray.opacity(0.5))
                                                    .foregroundColor(.white)
                                                    .clipShape(Capsule())
                                                    .offset(x: 10, y: -6)
                                                }
                                            }

                                            VStack(spacing: 2) {
                                                Text(game.0)
                                                    .font(.headline)
                                                    .foregroundColor(.primary)
                                                    .multilineTextAlignment(.center)
                                                    .lineLimit(2)
                                                    .minimumScaleFactor(0.75)
                                                    .frame(maxWidth: .infinity, minHeight: 42, maxHeight: 42, alignment: .center)

                                                if sortOption == .populair {
                                                    let count = playCount(for: game.0)
                                                    Text(count == 1 ? "1x gespeeld" : "\(count)x gespeeld")
                                                        .font(.caption2)
                                                        .foregroundColor(.secondary)
                                                        .lineLimit(1)
                                                }
                                            }
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 14)
                                        .frame(maxWidth: .infinity, minHeight: tileHeight, maxHeight: tileHeight)
                                        .background(Color(UIColor.secondarySystemBackground))
                                        .cornerRadius(14)
                                        .shadow(color: .black.opacity(0.08), radius: 5, x: 0, y: 4)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }

                        // Tools sectie altijd onderaan: 2 brede tegels (breedte van 2 tegels naast elkaar)
                        if !filteredTools.isEmpty {
                            toolsWideSection
                        }
                    } else {
                        if !filteredGames.isEmpty {
                            // Lijstweergave voor spellen
                            VStack(spacing: 10) {
                                ForEach(filteredGames, id: \.0) { game in
                                    NavigationLink(destination: destinationView(for: game.0)) {
                                        HStack(spacing: 14) {
                                            gameIcon(for: game.0, assetName: game.1, size: 46)

                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(game.0)
                                                    .font(.headline)
                                                    .foregroundColor(.primary)

                                                let count = playCount(for: game.0)
                                                if count > 0 || sortOption == .populair {
                                                    Text(count == 1 ? "1x gespeeld" : "\(count)x gespeeld")
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                }
                                            }

                                            Spacer()

                                            if sortOption == .populair {
                                                let count = playCount(for: game.0)
                                                HStack(spacing: 2) {
                                                    Image(systemName: "flame.fill")
                                                        .font(.system(size: 9))
                                                    Text("\(count)x")
                                                        .font(.caption2)
                                                        .fontWeight(.bold)
                                                }
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 4)
                                                .background(count > 0 ? Color.orange : Color.gray.opacity(0.45))
                                                .foregroundColor(.white)
                                                .clipShape(Capsule())
                                            }

                                            Image(systemName: "chevron.right")
                                                .font(.caption)
                                                .fontWeight(.semibold)
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Color(UIColor.secondarySystemBackground))
                                        .cornerRadius(12)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }

                        // Aparte Tools sectie onderaan in lijstweergave
                        if !filteredTools.isEmpty {
                            toolsListSection
                        }
                    }
                }
                .padding(.vertical, 4)
                .padding(.bottom, 16)
            }
            .navigationTitle("Spellen")
            .searchable(text: $searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Zoek een spel of tool...")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 4) {
                        NavigationLink(destination: LiveScoreboardHubView()) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "dot.radiowaves.left.and.right")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundColor(liveScoreboardManager.isHosting ? .green : .blue)
                                    .frame(width: 34, height: 34)
                                    .contentShape(Rectangle())
                                if liveScoreboardManager.isHosting {
                                    Circle()
                                        .fill(Color.green)
                                        .frame(width: 8, height: 8)
                                        .offset(x: -2, y: 4)
                                }
                            }
                        }
                        .accessibilityLabel("Live Scorebord 2e scherm")

                        Button(action: {
                            HapticManager.shared.light()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewMode = (viewMode == .tegels) ? .lijst : .tegels
                            }
                        }) {
                            Image(systemName: viewMode == .tegels ? "list.bullet" : "square.grid.2x2")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(.primary)
                                .frame(width: 34, height: 34)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(viewMode == .tegels ? "Schakel naar lijstweergave" : "Schakel naar tegelweergave")

                        filterSortMenu
                    }
                }
            }
            .confirmationDialog(
                "Weet je zeker dat je het lopende spel wilt verwijderen?",
                isPresented: $showDiscardDraftDialog,
                titleVisibility: .visible
            ) {
                Button("Verwijderen", role: .destructive) {
                    withAnimation {
                        activeGameManager.clearActiveGame()
                    }
                }
                Button("Annuleren", role: .cancel) {}
            } message: {
                Text("De voortgang van dit spel gaat verloren.")
            }
            .onAppear {
                scoreManager.refresh()
            }
        }
    }

    // MARK: - Tools Secties (Altijd Onderaan)

    /// In de normale tegelweergave: 2 brede tegels (volledige breedte van 2 tegels naast elkaar)
    private var toolsWideSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Text("Tools")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
            }
            .padding(.top, 6)

            VStack(spacing: 14) {
                ForEach(filteredTools, id: \.name) { tool in
                    NavigationLink(destination: destinationView(for: tool.name)) {
                        HStack(spacing: 16) {
                            gameIcon(for: tool.name, assetName: tool.asset, size: 60)

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(tool.name)
                                        .font(.headline)
                                        .foregroundColor(.primary)

                                    HStack(spacing: 3) {
                                        Image(systemName: "sparkles")
                                            .font(.system(size: 8))
                                        Text("TOOL")
                                            .font(.system(size: 9, weight: .black))
                                    }
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(tool.name == "Live Scorebord" ? Color.blue : (tool.name == "Tafelschikking" ? Color.green : Color.yellow))
                                    .foregroundColor(tool.name == "Live Scorebord" ? .white : .black)
                                    .clipShape(Capsule())
                                }

                                Text(tool.subtitle)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(14)
                        .shadow(color: .black.opacity(0.08), radius: 5, x: 0, y: 4)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    /// In de lijstweergave: apart onder het kopje Tools
    private var toolsListSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "wrench.and.screwdriver.fill")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("Tools")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 8)

            VStack(spacing: 10) {
                ForEach(filteredTools, id: \.name) { tool in
                    NavigationLink(destination: destinationView(for: tool.name)) {
                        HStack(spacing: 14) {
                            gameIcon(for: tool.name, assetName: tool.asset, size: 46)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(tool.name)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text(tool.subtitle)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            HStack(spacing: 3) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 8))
                                Text("TOOL")
                                    .font(.system(size: 9, weight: .black))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(tool.name == "Live Scorebord" ? Color.blue : (tool.name == "Tafelschikking" ? Color.green : Color.yellow))
                            .foregroundColor(tool.name == "Live Scorebord" ? .white : .black)
                            .clipShape(Capsule())

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(Color(UIColor.secondarySystemBackground))
                        .cornerRadius(12)
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Filter / Sorteer Knop Rechtsboven

    private var filterSortMenu: some View {
        Menu {
            Picker("Weergave", selection: $viewMode) {
                ForEach(GameViewMode.allCases) { mode in
                    Label(mode.rawValue, systemImage: mode.icon)
                        .tag(mode)
                }
            }

            Divider()

            Picker("Sorteer spellen", selection: $sortOption) {
                ForEach(GameSortOption.allCases) { option in
                    Label(option.rawValue, systemImage: option.icon)
                        .tag(option)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: sortOption == .toegevoegd ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundColor(sortOption == .toegevoegd ? .primary : .blue)
            }
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
        }
        .accessibilityLabel("Sorteer spellen")
    }

    private func resolveImageName(for assetName: String) -> String? {
        if UIImage(named: assetName) != nil { return assetName }
        if assetName.caseInsensitiveCompare("nmbr9") == .orderedSame {
            if UIImage(named: "Nmbr9") != nil { return "Nmbr9" }
            if UIImage(named: "NMbr9") != nil { return "NMbr9" }
        }
        if assetName.caseInsensitiveCompare("loveletter") == .orderedSame || assetName.caseInsensitiveCompare("love letter") == .orderedSame {
            if UIImage(named: "LoveLetter") != nil { return "LoveLetter" }
        }
        if assetName.caseInsensitiveCompare("qwixx") == .orderedSame {
            if UIImage(named: "Qwixx") != nil { return "Qwixx" }
        }
        if assetName.caseInsensitiveCompare("pighole") == .orderedSame || assetName.caseInsensitiveCompare("pig hole") == .orderedSame {
            if UIImage(named: "PigHole") != nil { return "PigHole" }
        }
        if assetName.caseInsensitiveCompare("tickettoride") == .orderedSame || assetName.caseInsensitiveCompare("ticket to ride") == .orderedSame {
            if UIImage(named: "TicketToRide") != nil { return "TicketToRide" }
        }
        if assetName.caseInsensitiveCompare("quickstop") == .orderedSame || assetName.caseInsensitiveCompare("quick stop") == .orderedSame {
            if UIImage(named: "Quickstop") != nil { return "Quickstop" }
        }
        if assetName.caseInsensitiveCompare("fiftyfifty") == .orderedSame || assetName.caseInsensitiveCompare("fifty fifty") == .orderedSame {
            if UIImage(named: "FiftyFifty") != nil { return "FiftyFifty" }
        }
        if assetName.caseInsensitiveCompare("risk") == .orderedSame {
            if UIImage(named: "Risk") != nil { return "Risk" }
        }
        return nil
    }

    @ViewBuilder
    private func gameIcon(for gameName: String, assetName: String, size: CGFloat = 80) -> some View {
        let cornerRadius: CGFloat = size <= 50 ? 10 : 14
        let symbolFontSize: CGFloat = size * 0.45

        if gameName == "Live Scorebord" {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.blue.opacity(0.28), Color.indigo.opacity(0.28)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)

                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.system(size: symbolFontSize * 0.92, weight: .bold))
                    .foregroundColor(.blue)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        } else if gameName == "Wie begint?" {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.yellow.opacity(0.25), Color.orange.opacity(0.25)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)

                Image(systemName: "hand.tap.fill")
                    .font(.system(size: symbolFontSize))
                    .foregroundColor(.yellow)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        } else if gameName == "Tafelschikking" {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color.green.opacity(0.3), Color.teal.opacity(0.25)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)

                Image(systemName: "person.3.sequence.fill")
                    .font(.system(size: symbolFontSize * 0.9))
                    .foregroundColor(.green)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        } else if let actualName = resolveImageName(for: assetName) {
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))

                Image(actualName)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: size, maxHeight: size)
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .shadow(color: .black.opacity(0.08), radius: 4, x: 0, y: 2)
        } else {
            // Aantrekkelijke SF Symbol fallback voor games zonder asset image
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(gameIconColor(for: gameName).opacity(0.15))
                    .frame(width: size, height: size)

                Image(systemName: gameIconSymbol(for: gameName))
                    .font(.system(size: symbolFontSize))
                    .foregroundColor(gameIconColor(for: gameName))
            }
        }
    }

    private func gameIconSymbol(for gameName: String) -> String {
        switch gameName {
        case "Crockinole": return "circle.circle.fill"
        case "Regenwormen": return "circle.hexagongrid.fill"
        case "Jatten": return "hand.raised.fill"
        case "Balzakken": return "flame.fill"
        case "Love Letter": return "heart.fill"
        case "Qwixx": return "dice.fill"
        case "Pig Hole": return "circle.circle.fill"
        case "Ticket to Ride": return "tram.fill"
        case "Quickstop": return "bolt.fill"
        case "30 Seconds": return "timer"
        case "Cranium": return "brain.head.profile"
        case "Fifty Fifty": return "square.stack.3d.up.fill"
        case "Risk": return "shield.lefthalf.filled"
        case "Keezen": return "suit.spade.fill"
        case "Bokken Schieten": return "hare.fill"
        case "Saboteur": return "hammer.fill"
        case "Valse Motten": return "ant.fill"
        case "Lama Cadabra": return "sparkles"
        case "Monopoly Deal": return "banknote.fill"
        case "5 Torens": return "building.2.fill"
        case "Wizard": return "wand.and.stars"
        case "Take 5!": return "flame.fill"
        case "L.A.M.A.": return "sparkles"
        case "Boonanza": return "leaf.fill"
        case "Ligretto": return "bolt.fill"
        case "Koehandel": return "hammer.fill"
        case "De Crew": return "moon.stars.fill"
        case "Keer op Keer": return "square.grid.3x3.fill"
        case "Clever": return "dice.fill"
        case "Qwinto": return "pentagon.fill"
        case "Dizzle": return "diamond.fill"
        case "Wingspan": return "bird.fill"
        case "Catan": return "hexagon.fill"
        case "Carcassonne": return "building.columns.fill"
        case "De Kwakzalvers van Kakelenburg": return "flask.fill"
        case "De Zoektocht naar El Dorado": return "map.fill"
        case "Weerwolven van Wakkerdam": return "moon.fill"
        case "Kippen Schikken": return "bird.fill"
        case "Flits": return "bolt.fill"
        case "Flip 7": return "7.circle.fill"
        case "Jokeren": return "suit.club.fill"
        case "Amerikaans Jokeren": return "star.circle.fill"
        case "Schoppenvrouwen": return "suit.spade.fill"
        case "Verraders aan boord": return "flag.2.crossed.fill"
        case "Janken": return "flame.fill"
        case "Beverclan": return "pawprint.fill"
        case "Codenames": return "magnifyingglass.circle.fill"
        case "Wie begint?": return "hand.tap.fill"
        default: return "gamecontroller.fill"
        }
    }

    private func gameIconColor(for gameName: String) -> Color {
        switch gameName {
        case "Crockinole": return .blue
        case "Regenwormen": return .orange
        case "Jatten": return .purple
        case "Balzakken": return .red
        case "Love Letter": return .pink
        case "Qwixx": return .orange
        case "Pig Hole": return .pink
        case "Ticket to Ride": return .blue
        case "Quickstop": return .yellow
        case "30 Seconds": return .orange
        case "Cranium": return .purple
        case "Fifty Fifty": return .orange
        case "Risk": return .red
        case "Keezen": return .indigo
        case "Bokken Schieten": return .green
        case "Saboteur": return .orange
        case "Valse Motten": return .purple
        case "Lama Cadabra": return .pink
        case "Monopoly Deal": return .green
        case "5 Torens": return .indigo
        case "Wizard": return .indigo
        case "Take 5!": return .red
        case "L.A.M.A.": return .teal
        case "Boonanza": return .green
        case "Ligretto": return .blue
        case "Koehandel": return .orange
        case "De Crew": return .indigo
        case "Keer op Keer": return .orange
        case "Clever": return .purple
        case "Qwinto": return .indigo
        case "Dizzle": return .teal
        case "Wingspan": return .cyan
        case "Catan": return .orange
        case "Carcassonne": return .blue
        case "De Kwakzalvers van Kakelenburg": return .purple
        case "De Zoektocht naar El Dorado": return .yellow
        case "Weerwolven van Wakkerdam": return .red
        case "Kippen Schikken": return .orange
        case "Flits": return .purple
        case "Flip 7": return .teal
        case "Jokeren": return .green
        case "Amerikaans Jokeren": return .indigo
        case "Schoppenvrouwen": return .purple
        case "Verraders aan boord": return .orange
        case "Janken": return .pink
        case "Beverclan": return .brown
        case "Codenames": return .red
        case "Wie begint?": return .yellow
        default: return .green
        }
    }

    @ViewBuilder
    private func destinationView(for gameName: String) -> some View {
        switch gameName {
        case "Nmbr9":
            Nmbr9DetailView()
        case "Beverbende":
            BeverbendeSetupView()
        case "Duizenden":
            DuizendenSetupView()
        case "Crockinole":
            CrockinoleSetupView()
        case "Regenwormen":
            RegenwormenSetupView()
        case "Jatten":
            JattenSetupView()
        case "Balzakken":
            BalzakkenSetupView()
        case "Love Letter":
            LoveLetterSetupView()
        case "Qwixx":
            QwixxSetupView()
        case "Pig Hole":
            PigHoleSetupView()
        case "Ticket to Ride":
            TicketToRideSetupView()
        case "Quickstop":
            QuickstopSetupView()
        case "30 Seconds":
            ThirtySecondsSetupView()
        case "Cranium":
            CraniumSetupView()
        case "Fifty Fifty":
            FiftyFiftySetupView()
        case "Risk":
            RiskSetupView()
        case "Keezen":
            KeezenSetupView()
        case "Bokken Schieten":
            BokkenSchietenSetupView()
        case "Saboteur":
            SaboteurSetupView()
        case "Valse Motten":
            ValseMottenSetupView()
        case "Lama Cadabra":
            LamaCadabraSetupView()
        case "Monopoly Deal":
            MonopolyDealSetupView()
        case "5 Torens":
            FiveTowersSetupView()
        case "Wizard":
            WizardSetupView()
        case "Take 5!":
            NineNineNineCardGameSetupView(kind: .take5)
        case "L.A.M.A.":
            NineNineNineCardGameSetupView(kind: .lama)
        case "Boonanza":
            NineNineNineCardGameSetupView(kind: .boonanza)
        case "Ligretto":
            NineNineNineCardGameSetupView(kind: .ligretto)
        case "Koehandel":
            NineNineNineCardGameSetupView(kind: .koehandel)
        case "De Crew":
            NineNineNineCardGameSetupView(kind: .deCrew)
        case "Keer op Keer":
            NineNineNineDiceGameSetupView(kind: .keerOpKeer)
        case "Clever":
            NineNineNineDiceGameSetupView(kind: .clever)
        case "Qwinto":
            NineNineNineDiceGameSetupView(kind: .qwinto)
        case "Dizzle":
            NineNineNineDiceGameSetupView(kind: .dizzle)
        case "Wingspan":
            NineNineNineBoardGameSetupView(kind: .wingspan)
        case "Catan":
            NineNineNineBoardGameSetupView(kind: .catan)
        case "Carcassonne":
            NineNineNineBoardGameSetupView(kind: .carcassonne)
        case "De Kwakzalvers van Kakelenburg":
            NineNineNineBoardGameSetupView(kind: .kwakzalvers)
        case "De Zoektocht naar El Dorado":
            NineNineNineBoardGameSetupView(kind: .elDorado)
        case "Weerwolven van Wakkerdam":
            NineNineNineBoardGameSetupView(kind: .weerwolven)
        case "Kippen Schikken":
            KippenSchikkenSetupView()
        case "Flits":
            FlitsSetupView()
        case "Flip 7":
            Flip7SetupView()
        case "Jokeren":
            JokerenSetupView()
        case "Amerikaans Jokeren":
            AmerikaansJokerenSetupView()
        case "Schoppenvrouwen":
            SchoppenvrouwenSetupView()
        case "Verraders aan boord":
            VerradersSetupView()
        case "Janken":
            JankenSetupView()
        case "Beverclan":
            BeverclanSetupView()
        case "Codenames":
            CodenamesSetupView()
        case "Live Scorebord":
            LiveScoreboardHubView()
        case "Wie begint?":
            StartspelerKiezerView()
        case "Tafelschikking":
            TafelschikkingView()
        default:
            Text("Onbekend Spel")
        }
    }

    @ViewBuilder
    private func resumeDestinationView(for session: ActiveGameSession) -> some View {
        switch session.gameName {
        case "Regenwormen":
            RegenwormenGameView(
                spelers: session.playerNames.map { Player(name: $0) },
                initialTab: session.stateData["initialTab"] == "eindstand" ? .eindstand : .beurtInvoer,
                gebruikUitbreiding: session.stateData["gebruikUitbreiding"] == "1"
            )
        case "Pig Hole":
            PigHoleGameView(
                spelers: session.playerNames,
                startVarkens: Int(session.stateData["startVarkens"] ?? "") ?? (60 / max(1, session.playerNames.count)),
                penaltyRule: PigHolePenaltyRule(rawValue: session.stateData["penaltyRule"] ?? "") ?? .vakje
            )
        case "Fifty Fifty":
            FiftyFiftyGameView(
                spelers: session.playerNames,
                gameMode: FiftyFiftyWhiteGoblinMode(rawValue: session.stateData["gameMode"] ?? "") ?? .rondes,
                aantalRondesDoel: Int(session.stateData["aantalRondesDoel"] ?? "3") ?? 3,
                gebruikLimiet: session.stateData["gebruikLimiet"] == "1",
                limietStrafkaarten: Int(session.stateData["limietStrafkaarten"] ?? "25") ?? 25
            )
        case "Duizenden":
            DuizendenGameView(
                spelers: session.playerNames.map { Player(name: $0) },
                aantalSpellenKaarten: Int(session.stateData["aantalSpellenKaarten"] ?? "2") ?? 2,
                eindscore: Int(session.stateData["eindscore"] ?? "1000") ?? 1000
            )
        case "Ticket to Ride":
            TicketToRideGameView(
                spelers: session.playerNames,
                initialMode: TicketToRideSetupView.TTRScoreMode(rawValue: session.stateData["currentMode"] ?? "") ?? .categorieen
            )
        case "Quickstop":
            QuickstopGameView(
                spelers: session.playerNames,
                limietStrafpunten: Int(session.stateData["limietStrafpunten"] ?? "40") ?? 40
            )
        case "Qwixx":
            QwixxGameView(
                spelers: session.playerNames,
                initialMode: session.stateData["currentMode"] == "Directe Score" ? .direct : .formulier
            )
        case "Balzakken":
            BalzakkenGameView(
                spelers: session.playerNames.map { Player(name: $0) },
                eindscore: Int(session.stateData["eindscore"] ?? "100") ?? 100
            )
        case "Beverbende":
            BeverbendeScoreView(
                aantalRondes: Int(session.stateData["aantalRondes"] ?? "5") ?? 5,
                spelers: session.playerNames.map { Player(name: $0) }
            )
        case "Jatten":
            JattenGameView(
                spelers: session.playerNames.map { Player(name: $0) }
            )
        case "Love Letter":
            LoveLetterGameView(
                spelers: session.playerNames,
                doelFiches: Int(session.stateData["doelFiches"] ?? "4") ?? 4
            )
        case "Nmbr9":
            CurrentGameView(
                gameName: "Nmbr9",
                imageName: "Nmbr9",
                spelers: session.playerNames.map { Player(name: $0) },
                rekenversie: .totaalwaardePerLaag,
                speelwijze: .aantalRondes,
                aantalRondes: 4,
                totaleScore: 150
            )
        case "Risk":
            RiskGameView(
                players: session.playerNames.enumerated().map { (idx, name) in
                    RiskPlayer(name: name, armyColor: RiskArmyColor.allCases[idx % RiskArmyColor.allCases.count])
                },
                gameMode: RiskGameMode(rawValue: session.stateData["gameMode"] ?? "") ?? .worldDomination,
                progressiveCards: true
            )
        case "30 Seconds":
            ThirtySecondsGameView(
                teams: session.playerNames.enumerated().map { (idx, name) in
                    let colors: [Color] = [.orange, .blue, .green, .purple]
                    return ThirtySecondsTeam(name: name, playerNames: [name], color: colors[idx % colors.count])
                },
                doelScore: 30,
                timerDuur: 30
            )
        case "Cranium":
            CraniumGameView(
                teams: session.playerNames.enumerated().map { (idx, name) in
                    let colors: [Color] = [.yellow, .blue, .red, .green]
                    return CraniumTeam(name: name, playerNames: [name], color: colors[idx % colors.count])
                },
                doelScore: 16,
                timerDuur: 60,
                vereisAlleCategorieen: true
            )
        case "Crockinole":
            CrockinoleGameView(
                spelers: session.playerNames
            )
        case "Keezen":
            KeezenGameView(
                spelers: session.playerNames,
                isTeamMode: session.stateData["isTeamMode"] != "0",
                pionnenPerSpeler: Int(session.stateData["pionnenPerSpeler"] ?? "4") ?? 4
            )
        case "Bokken Schieten":
            BokkenSchietenGameView(
                spelers: session.playerNames,
                doelRondes: Int(session.stateData["doelRondes"] ?? "4") ?? 4
            )
        case "Saboteur":
            SaboteurGameView(
                spelers: session.playerNames,
                doelRondes: Int(session.stateData["doelRondes"] ?? "3") ?? 3
            )
        case "Valse Motten":
            ValseMottenGameView(
                spelers: session.playerNames,
                eindModus: ValseMottenEindModus(rawValue: session.stateData["eindModus"] ?? "") ?? .verliesLimiet,
                verliesLimiet: Int(session.stateData["verliesLimiet"] ?? "50") ?? 50,
                doelRondes: Int(session.stateData["doelRondes"] ?? "4") ?? 4
            )
        case "Lama Cadabra":
            LamaCadabraGameView(
                spelers: session.playerNames,
                verliesLimiet: Int(session.stateData["verliesLimiet"] ?? "40") ?? 40,
                startFiches: Int(session.stateData["startFiches"] ?? "3") ?? 3
            )
        case "Monopoly Deal":
            MonopolyDealGameView(
                spelers: session.playerNames,
                spelModus: MonopolyDealModus(rawValue: session.stateData["spelModus"] ?? "") ?? .enkelPotje,
                doelPotjes: Int(session.stateData["doelPotjes"] ?? "3") ?? 3
            )
        case "5 Torens":
            FiveTowersGameView(spelers: session.playerNames)
        case "Wizard":
            WizardGameView(spelers: session.playerNames)
        case "Take 5!":
            Take5GameView(spelers: session.playerNames, eindLimiet: Int(session.stateData["eindLimiet"] ?? "66") ?? 66)
        case "L.A.M.A.":
            LamaClassicGameView(spelers: session.playerNames, eindLimiet: Int(session.stateData["eindLimiet"] ?? "40") ?? 40)
        case "Ligretto":
            LigrettoGameView(spelers: session.playerNames, doelScore: Int(session.stateData["doelScore"] ?? "99") ?? 99)
        case "Boonanza":
            BoonanzaGameView(spelers: session.playerNames)
        case "Koehandel":
            KoehandelGameView(spelers: session.playerNames)
        case "De Crew":
            DeCrewGameView(spelers: session.playerNames)
        case "Catan":
            CatanGameView(spelers: session.playerNames, doelPunten: Int(session.stateData["doel"] ?? "10") ?? 10)
        case "Carcassonne":
            CarcassonneGameView(spelers: session.playerNames)
        case "De Kwakzalvers van Kakelenburg":
            KwakzalversGameView(spelers: session.playerNames)
        case "Kippen Schikken":
            KippenSchikkenGameView(
                spelers: session.playerNames,
                doelRondes: Int(session.stateData["doelRondes"] ?? "1") ?? 1
            )
        case "Flits":
            FlitsGameView(
                spelers: session.playerNames,
                doelPunten: Int(session.stateData["doelPunten"] ?? "3") ?? 3
            )
        case "Flip 7":
            Flip7GameView(
                spelers: session.playerNames,
                doelScore: Int(session.stateData["doelScore"] ?? "200") ?? 200
            )
        case "Jokeren":
            JokerenGameView(
                spelers: session.playerNames,
                endMode: JokerenEndMode(rawValue: session.stateData["endMode"] ?? "") ?? .limiet,
                strafLimiet: Int(session.stateData["strafLimiet"] ?? "100") ?? 100,
                doelRondes: Int(session.stateData["doelRondes"] ?? "7") ?? 7,
                aasWaarde: Int(session.stateData["aasWaarde"] ?? "15") ?? 15,
                jokerWaarde: Int(session.stateData["jokerWaarde"] ?? "25") ?? 25
            )
        case "Amerikaans Jokeren":
            AmerikaansJokerenGameView(
                spelers: session.playerNames,
                variant: AmerikaansJokerenVariant(rawValue: session.stateData["variant"] ?? "") ?? .zevenRondes,
                jokerWaarde: Int(session.stateData["jokerWaarde"] ?? "25") ?? 25
            )
        case "Schoppenvrouwen":
            SchoppenvrouwenGameView(
                spelers: session.playerNames,
                variant: SchoppenvrouwenVariant(rawValue: session.stateData["variant"] ?? "") ?? .nederlands15,
                gebruikLimiet: session.stateData["gebruikLimiet"] != "0",
                strafLimiet: Int(session.stateData["strafLimiet"] ?? "50") ?? 50
            )
        case "Verraders aan boord":
            VerradersGameView(
                spelers: session.playerNames,
                doelPotjes: Int(session.stateData["doelPotjes"] ?? "3") ?? 3
            )
        case "Janken":
            JankenGameView(
                spelers: session.playerNames,
                isCardValueMode: session.stateData["isCardValueMode"] == "1",
                strafLimiet: Int(session.stateData["strafLimiet"] ?? "3") ?? 3
            )
        case "Beverclan":
            BeverclanGameView(
                spelers: session.playerNames,
                doelRondes: Int(session.stateData["doelRondes"] ?? "4") ?? 4
            )
        case "Codenames":
            CodenamesGameView(
                teamRedName: session.playerNames.first ?? "Team Rood",
                teamBlueName: session.playerNames.dropFirst().first ?? "Team Blauw",
                redPlayers: (session.stateData["redPlayers"] ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty },
                bluePlayers: (session.stateData["bluePlayers"] ?? "").split(separator: "|").map(String.init).filter { !$0.isEmpty },
                doelWins: Int(session.stateData["doelWins"] ?? "2") ?? 2,
                timerSeconds: Int(session.stateData["timerSeconds"] ?? "90") ?? 90
            )
        default:
            destinationView(for: session.gameName)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
