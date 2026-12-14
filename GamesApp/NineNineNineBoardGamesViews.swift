import SwiftUI

// MARK: - 999 Games Bordspellen: Wingspan, Catan, Carcassonne, Kwakzalvers, El Dorado, Weerwolven

struct NineNineNineBoardGameSetupView: View {
    enum BoardGameKind: String {
        case wingspan = "Wingspan"
        case catan = "Catan"
        case carcassonne = "Carcassonne"
        case kwakzalvers = "De Kwakzalvers van Kakelenburg"
        case elDorado = "De Zoektocht naar El Dorado"
        case weerwolven = "Weerwolven van Wakkerdam"

        var shortTitle: String {
            switch self {
            case .kwakzalvers: return "Kwakzalvers"
            case .elDorado: return "El Dorado"
            case .weerwolven: return "Weerwolven"
            default: return rawValue
            }
        }

        var assetName: String {
            switch self {
            case .wingspan: return "Wingspan"
            case .catan: return "Catan"
            case .carcassonne: return "Carcassonne"
            case .kwakzalvers: return "Kwakzalvers"
            case .elDorado: return "ElDorado"
            case .weerwolven: return "Weerwolven"
            }
        }

        var subtitle: String {
            switch self {
            case .wingspan: return "Officiële 6-categorieën eindscore: vogels, eieren, doelen & meer"
            case .catan: return "Live punten: Dorpen, Steden, Handelsroute & Riddermacht"
            case .carcassonne: return "Live scoreteller voor wegen, steden, kloosters & weilanden"
            case .kwakzalvers: return "9 rondes punten, robijnen & ketel-explosies tracker"
            case .elDorado: return "Expeditie-race met barrières & finish bij El Dorado"
            case .weerwolven: return "Spelleider-assistent: rollen, nacht/dag & winnaar"
            }
        }

        var accentColor: Color {
            switch self {
            case .wingspan: return .cyan
            case .catan: return .orange
            case .carcassonne: return .blue
            case .kwakzalvers: return .purple
            case .elDorado: return .yellow
            case .weerwolven: return .red
            }
        }

        var minPlayers: Int {
            switch self {
            case .wingspan: return 1
            case .weerwolven: return 6
            default: return 2
            }
        }

        var maxPlayers: Int {
            switch self {
            case .wingspan: return 5
            case .catan, .carcassonne: return 6
            case .kwakzalvers, .elDorado: return 4
            case .weerwolven: return 16
            }
        }

        var defaultPlayers: Int {
            switch self {
            case .weerwolven: return 8
            case .kwakzalvers, .elDorado: return 4
            default: return 4
            }
        }
    }

    let kind: BoardGameKind
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 4
    @State private var catanDoel: Int = 10
    @State private var spelers: [String] = Array(repeating: "", count: 16)
    @State private var showStartspelerKiezer: Bool = false

    init(kind: BoardGameKind) {
        self.kind = kind
        _aantalSpelers = State(initialValue: kind.defaultPlayers)
    }

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let raw = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(i + 1)" : raw
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                HStack(spacing: 14) {
                    if UIImage(named: kind.assetName) != nil {
                        Image(kind.assetName).resizable().scaledToFit().frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(kind.shortTitle).font(.largeTitle).fontWeight(.bold)
                        Text(kind.subtitle).font(.caption).foregroundColor(.secondary)
                    }
                }.padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Aantal Spelers (\(kind.minPlayers) tot \(kind.maxPlayers))").font(.headline)
                        Spacer()
                        Text("\(aantalSpelers) spelers").font(.subheadline).fontWeight(.semibold).foregroundColor(kind.accentColor)
                    }.padding(.horizontal)

                    if kind == .weerwolven {
                        Stepper("Aantal spelers: \(aantalSpelers)", value: $aantalSpelers, in: 6...16)
                            .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12).padding(.horizontal)
                    } else {
                        let counts = Array(kind.minPlayers...kind.maxPlayers)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: min(6, counts.count)), spacing: 8) {
                            ForEach(counts, id: \.self) { n in
                                Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                                    Text("\(n)").font(.headline).fontWeight(.bold)
                                        .foregroundColor(aantalSpelers == n ? .white : kind.accentColor)
                                        .frame(maxWidth: .infinity).padding(.vertical, 10)
                                        .background(aantalSpelers == n ? kind.accentColor : Color(UIColor.secondarySystemGroupedBackground))
                                        .cornerRadius(10)
                                }
                            }
                        }.padding(.horizontal)
                    }
                }

                if kind == .catan {
                    HStack {
                        Text("Winnen bij:").font(.headline)
                        Spacer()
                        ForEach([10, 12, 14], id: \.self) { target in
                            Button("\(target) pt") { HapticManager.shared.light(); catanDoel = target }
                                .font(.caption.bold()).foregroundColor(catanDoel == target ? .white : .orange)
                                .padding(.horizontal, 12).padding(.vertical, 7)
                                .background(catanDoel == target ? Color.orange : Color.orange.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12).padding(.horizontal)
                }

                VStack(alignment: .leading, spacing: 10) {
                    SavedPlayersQuickChipsView(spelers: $spelers, aantalSpelers: aantalSpelers, aantalSpelersBinding: $aantalSpelers, tintColor: kind.accentColor)
                    HStack {
                        Text("Spelersnamen").font(.headline)
                        Spacer()
                        Button(action: { showStartspelerKiezer = true }) {
                            Label("Wie begint?", systemImage: "die.face.5.fill").font(.caption).fontWeight(.semibold).foregroundColor(kind.accentColor)
                        }
                    }.padding(.horizontal)

                    VStack(spacing: 10) {
                        ForEach(0..<aantalSpelers, id: \.self) { i in
                            PlayerNameInputField(placeholder: "Naam Speler \(i + 1)", text: $spelers[i], suggestions: scoreManager.savedPlayerNames, submitLabel: i < aantalSpelers - 1 ? .next : .done)
                                .padding(.horizontal)
                        }
                    }
                }

                NavigationLink(destination: destinationView) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start \(kind.shortTitle)").fontWeight(.bold)
                    }
                    .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding()
                    .background(kind.accentColor).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(kind.shortTitle)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
    }

    @ViewBuilder
    private var destinationView: some View {
        switch kind {
        case .wingspan: WingspanGameView(spelers: activePlayerNames)
        case .catan: CatanGameView(spelers: activePlayerNames, doelPunten: catanDoel)
        case .carcassonne: CarcassonneGameView(spelers: activePlayerNames)
        case .kwakzalvers: KwakzalversGameView(spelers: activePlayerNames)
        case .elDorado: ElDoradoGameView(spelers: activePlayerNames)
        case .weerwolven: WeerwolvenGameView(spelers: activePlayerNames)
        }
    }
}

// MARK: - 1. Wingspan (Officiële 6 categorieën eindscore)
struct WingspanBoard {
    var vogels: Int = 0
    var bonuskaarten: Int = 0
    var eindeRondeDoelen: Int = 0
    var eieren: Int = 0
    var voedselOpKaarten: Int = 0
    var weggestopteKaarten: Int = 0
    var total: Int { vogels + bonuskaarten + eindeRondeDoelen + eieren + voedselOpKaarten + weggestopteKaarten }
}

struct WingspanGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var boards: [WingspanBoard]
    @State private var selectedIdx: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: WingspanBoard(), count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], boards[$0].total) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(spelers.indices, id: \.self) { i in
                            Button(action: { HapticManager.shared.light(); selectedIdx = i }) {
                                Text("\(spelers[i]) (\(boards[i].total) pt)").font(.caption).fontWeight(.bold)
                                    .foregroundColor(selectedIdx == i ? .white : .primary)
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(selectedIdx == i ? Color.cyan : Color(UIColor.secondarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal)
                }

                if boards.indices.contains(selectedIdx) {
                    VStack(spacing: 10) {
                        scoreStepperRow(title: "Vogels (veerpunten)", emoji: "🪶", value: $boards[selectedIdx].vogels, step: 1, bigStep: 5, color: .cyan, range: 0...150)
                        scoreStepperRow(title: "Bonuskaarten", emoji: "🃏", value: $boards[selectedIdx].bonuskaarten, step: 1, bigStep: 5, color: .purple, range: 0...60)
                        scoreStepperRow(title: "Einde-ronde-doelen", emoji: "🎯", value: $boards[selectedIdx].eindeRondeDoelen, step: 1, bigStep: 5, color: .orange, range: 0...40)
                        scoreStepperRow(title: "Eieren (1 pt/ei)", emoji: "🥚", value: $boards[selectedIdx].eieren, step: 1, bigStep: 5, color: .pink, range: 0...60)
                        scoreStepperRow(title: "Voedsel op kaarten", emoji: "🍒", value: $boards[selectedIdx].voedselOpKaarten, step: 1, bigStep: 5, color: .green, range: 0...60)
                        scoreStepperRow(title: "Weggestopte kaarten", emoji: "📦", value: $boards[selectedIdx].weggestopteKaarten, step: 1, bigStep: 5, color: .indigo, range: 0...80)
                    }.padding(.horizontal)

                    totalSummaryCard(name: spelers[selectedIdx], total: boards[selectedIdx].total, accent: .cyan, detail: "Vogels \(boards[selectedIdx].vogels) + Bonus \(boards[selectedIdx].bonuskaarten) + Doelen \(boards[selectedIdx].eindeRondeDoelen) + Eieren \(boards[selectedIdx].eieren) + Voedsel \(boards[selectedIdx].voedselOpKaarten) + Weggestopt \(boards[selectedIdx].weggestopteKaarten)")
                }

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.cyan).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Wingspan")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Wingspan", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { boards = Array(repeating: WingspanBoard(), count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Wingspan", playerScores: spelers.indices.map { (spelers[$0], boards[$0].total) }, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - 2. Catan (Dorpen 1, Steden 2, Ontwikkelingskaarten 1, exclusieve Handelsroute +2 & Riddermacht +2)
struct CatanPlayerState {
    var dorpen: Int = 2
    var steden: Int = 0
    var ontwikkelingsPunten: Int = 0
}

struct CatanGameView: View {
    let spelers: [String]
    let doelPunten: Int
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var states: [CatanPlayerState]
    @State private var langsteRouteIndex: Int? = nil
    @State private var grootsteRidderIndex: Int? = nil
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], doelPunten: Int = 10) {
        self.spelers = spelers
        self.doelPunten = doelPunten
        _states = State(initialValue: Array(repeating: CatanPlayerState(), count: spelers.count))
    }

    private func pointsFor(_ idx: Int) -> Int {
        let s = states[idx]
        return s.dorpen + (2 * s.steden) + s.ontwikkelingsPunten + (langsteRouteIndex == idx ? 2 : 0) + (grootsteRidderIndex == idx ? 2 : 0)
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], pointsFor($0)) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text("CATAN • EERSTE OP \(doelPunten) OVERWINNINGSPUNTEN").font(.caption2).fontWeight(.bold).foregroundColor(.orange)
                    Text("Dorp = 1 • Stad = 2 • Handelsroute = +2 • Riddermacht = +2").font(.caption2).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let pts = pointsFor(idx)
                        VStack(spacing: 8) {
                            HStack {
                                PlayerAvatarView(name: spelers[idx], size: 32)
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Spacer()
                                Text("\(pts) / \(doelPunten) pt").font(.title3).fontWeight(.black).foregroundColor(pts >= doelPunten ? .green : .orange)
                            }
                            HStack(spacing: 10) {
                                miniCounter("🏠 Dorp", value: $states[idx].dorpen, range: 0...5)
                                miniCounter("🏰 Stad", value: $states[idx].steden, range: 0...4)
                                miniCounter("📜 Ontw.", value: $states[idx].ontwikkelingsPunten, range: 0...5)
                            }
                            HStack(spacing: 8) {
                                Button(action: {
                                    HapticManager.shared.light()
                                    langsteRouteIndex = (langsteRouteIndex == idx) ? nil : idx
                                    saveActiveSession()
                                }) {
                                    Text("🛣️ Handelsroute (+2)").font(.caption2.bold())
                                        .foregroundColor(langsteRouteIndex == idx ? .white : .orange)
                                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                                        .background(langsteRouteIndex == idx ? Color.orange : Color.orange.opacity(0.12)).cornerRadius(8)
                                }
                                Button(action: {
                                    HapticManager.shared.light()
                                    grootsteRidderIndex = (grootsteRidderIndex == idx) ? nil : idx
                                    saveActiveSession()
                                }) {
                                    Text("⚔️ Riddermacht (+2)").font(.caption2.bold())
                                        .foregroundColor(grootsteRidderIndex == idx ? .white : .purple)
                                        .frame(maxWidth: .infinity).padding(.vertical, 7)
                                        .background(grootsteRidderIndex == idx ? Color.purple : Color.purple.opacity(0.12)).cornerRadius(8)
                                }
                            }
                        }
                        .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(pts >= doelPunten ? Color.green : Color.clear, lineWidth: 2))
                    }
                }.padding(.horizontal)

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.orange).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Catan")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Catan", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { states = Array(repeating: CatanPlayerState(), count: spelers.count); langsteRouteIndex = nil; grootsteRidderIndex = nil; showWinnaarView = false })
        }
    }

    private func miniCounter(_ label: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption2).foregroundColor(.secondary)
            HStack(spacing: 6) {
                Button("-") { HapticManager.shared.light(); value.wrappedValue = max(range.lowerBound, value.wrappedValue - 1); saveActiveSession() }
                    .font(.caption.bold()).frame(width: 24, height: 24).background(Color.red.opacity(0.15)).cornerRadius(6)
                Text("\(value.wrappedValue)").font(.subheadline).fontWeight(.heavy)
                Button("+") { HapticManager.shared.light(); value.wrappedValue = min(range.upperBound, value.wrappedValue + 1); saveActiveSession() }
                    .font(.caption.bold()).frame(width: 24, height: 24).background(Color.green.opacity(0.18)).cornerRadius(6)
            }
        }.frame(maxWidth: .infinity).padding(.vertical, 6).background(Color(UIColor.tertiarySystemGroupedBackground)).cornerRadius(8)
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Catan", playerScores: spelers.indices.map { (spelers[$0], pointsFor($0)) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        let enc = states.map { "\($0.dorpen),\($0.steden),\($0.ontwikkelingsPunten)" }.joined(separator: ";")
        ActiveGameManager.shared.saveActiveGame(gameName: "Catan", playerNames: spelers, currentRound: 1, summary: "Leider: \(ranked.first?.name ?? "-") (\(ranked.first?.score ?? 0) pt)", state: ["doel": "\(doelPunten)", "states": enc, "route": "\(langsteRouteIndex ?? -1)", "ridder": "\(grootsteRidderIndex ?? -1)"])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Catan", d.playerNames == spelers else { return }
        if let r = Int(d.stateData["route"] ?? ""), r >= 0 { langsteRouteIndex = r }
        if let k = Int(d.stateData["ridder"] ?? ""), k >= 0 { grootsteRidderIndex = k }
        if let parts = d.stateData["states"]?.components(separatedBy: ";"), parts.count == spelers.count {
            states = parts.map { p in
                let c = p.split(separator: ",").compactMap { Int($0) }
                return CatanPlayerState(dorpen: c[safe: 0] ?? 2, steden: c[safe: 1] ?? 0, ontwikkelingsPunten: c[safe: 2] ?? 0)
            }
        }
    }
}

// MARK: - 3. Carcassonne (Live scoreteller: Weg, Stad, Klooster, Weiland)
struct CarcassonneGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var scores: [Int]
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _scores = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], scores[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text("CARCASSONNE • LIVE SCORESPOOR").font(.caption2).fontWeight(.bold).foregroundColor(.blue)
                    Text("Weg +1/tegel • Stad +2/tegel (+2 schild) • Klooster +9 • Weiland +3/stad").font(.caption2).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        VStack(spacing: 8) {
                            HStack {
                                PlayerAvatarView(name: spelers[idx], size: 32)
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Spacer()
                                Text("\(scores[idx]) pt").font(.title2).fontWeight(.black).foregroundColor(.blue)
                            }
                            HStack(spacing: 6) {
                                quickAddBtn("-1", delta: -1, idx: idx, color: .red)
                                quickAddBtn("+1", delta: 1, idx: idx, color: .blue)
                                quickAddBtn("+2", delta: 2, idx: idx, color: .blue)
                                quickAddBtn("+3 🌾", delta: 3, idx: idx, color: .green)
                                quickAddBtn("+4 🏰", delta: 4, idx: idx, color: .indigo)
                                quickAddBtn("+9 ⛪️", delta: 9, idx: idx, color: .purple)
                            }
                        }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.blue).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Carcassonne")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Carcassonne", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { scores = Array(repeating: 0, count: spelers.count); showWinnaarView = false })
        }
    }

    private func quickAddBtn(_ label: String, delta: Int, idx: Int, color: Color) -> some View {
        Button(action: {
            HapticManager.shared.light()
            scores[idx] = max(0, scores[idx] + delta)
            saveActiveSession()
        }) {
            Text(label).font(.caption2.bold()).foregroundColor(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 8).background(color).cornerRadius(8)
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Carcassonne", playerScores: spelers.indices.map { (spelers[$0], scores[$0]) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "Carcassonne", playerNames: spelers, currentRound: 1, summary: "Leider: \(ranked.first?.name ?? "-") (\(ranked.first?.score ?? 0) pt)", state: ["scores": scores.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Carcassonne", d.playerNames == spelers else { return }
        if let s = d.stateData["scores"]?.split(separator: ",").compactMap({ Int($0) }), s.count == spelers.count { scores = s }
    }
}

// MARK: - 4. De Kwakzalvers van Kakelenburg (9 rondes tracker: punten, robijnen, explosies)
struct KwakzalversGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var punten: [Int]
    @State private var robijnen: [Int]
    @State private var explosies: [Int]
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _punten = State(initialValue: Array(repeating: 0, count: spelers.count))
        _robijnen = State(initialValue: Array(repeating: 1, count: spelers.count))
        _explosies = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], punten[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("RONDE \(huidigeRonde) VAN 9").font(.caption2).fontWeight(.bold).foregroundColor(.purple)
                        Text("De Kwakzalvers van Kakelenburg 🧪").font(.headline).fontWeight(.bold)
                    }
                    Spacer()
                    Button("-1") { huidigeRonde = max(1, huidigeRonde - 1); saveActiveSession() }.buttonStyle(.bordered)
                    Button("+1") { huidigeRonde = min(9, huidigeRonde + 1); saveActiveSession() }.buttonStyle(.borderedProminent).tint(.purple)
                }.padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        VStack(spacing: 8) {
                            HStack {
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Spacer()
                                Text("💎 \(robijnen[idx]) • 💥 \(explosies[idx])").font(.caption).foregroundColor(.secondary)
                                Text("\(punten[idx]) pt").font(.title3).fontWeight(.black).foregroundColor(.purple)
                            }
                            HStack(spacing: 6) {
                                Button("-1") { punten[idx] = max(0, punten[idx] - 1); saveActiveSession() }.buttonStyle(.bordered).tint(.red)
                                Button("+1") { punten[idx] += 1; saveActiveSession() }.buttonStyle(.borderedProminent).tint(.purple)
                                Button("+5") { punten[idx] += 5; saveActiveSession() }.buttonStyle(.borderedProminent).tint(.purple)
                                Spacer()
                                Button("+1 💎") { robijnen[idx] += 1; saveActiveSession() }.font(.caption2.bold()).buttonStyle(.bordered).tint(.pink)
                                Button("💥") { explosies[idx] += 1; HapticManager.shared.medium(); saveActiveSession() }.font(.caption2.bold()).buttonStyle(.bordered).tint(.orange)
                            }
                        }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.purple).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Kwakzalvers")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "De Kwakzalvers van Kakelenburg", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { huidigeRonde = 1; punten = Array(repeating: 0, count: spelers.count); robijnen = Array(repeating: 1, count: spelers.count); explosies = Array(repeating: 0, count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "De Kwakzalvers van Kakelenburg", playerScores: spelers.indices.map { (spelers[$0], punten[$0]) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "De Kwakzalvers van Kakelenburg", playerNames: spelers, currentRound: huidigeRonde, summary: "Ronde \(huidigeRonde)/9", state: ["ronde": "\(huidigeRonde)", "punten": punten.map(String.init).joined(separator: ","), "robijnen": robijnen.map(String.init).joined(separator: ","), "explosies": explosies.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "De Kwakzalvers van Kakelenburg", d.playerNames == spelers else { return }
        if let r = Int(d.stateData["ronde"] ?? "") { huidigeRonde = r }
        if let p = d.stateData["punten"]?.split(separator: ",").compactMap({ Int($0) }), p.count == spelers.count { punten = p }
        if let b = d.stateData["robijnen"]?.split(separator: ",").compactMap({ Int($0) }), b.count == spelers.count { robijnen = b }
        if let e = d.stateData["explosies"]?.split(separator: ",").compactMap({ Int($0) }), e.count == spelers.count { explosies = e }
    }
}

// MARK: - 5. De Zoektocht naar El Dorado (Barrières / Tie-breaker + Directe Finish-winnaar)
struct ElDoradoGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var barrieres: [Int]
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _barrieres = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], barrieres[$0]) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 4) {
                    Text("DE ZOEKTOCHT NAAR EL DORADO 🌴").font(.caption2).fontWeight(.bold).foregroundColor(.orange)
                    Text("Houd overwonnen barrières bij (tie-breaker!) en tik op Finish zodra iemand El Dorado bereikt.").font(.caption2).foregroundColor(.secondary).multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        HStack {
                            PlayerAvatarView(name: spelers[idx], size: 34)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Text("Barrières: \(barrieres[idx])").font(.caption2).foregroundColor(.secondary)
                            }
                            Spacer()
                            Button("-") { barrieres[idx] = max(0, barrieres[idx] - 1) }.buttonStyle(.bordered)
                            Button("+1 🚧") { barrieres[idx] += 1 }.buttonStyle(.bordered).tint(.orange)
                            Button("🏆 Finish") { finishWithWinner(idx) }.font(.caption.bold()).buttonStyle(.borderedProminent).tint(.green)
                        }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("El Dorado")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "De Zoektocht naar El Dorado", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { barrieres = Array(repeating: 0, count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishWithWinner(_ winIdx: Int) {
        winnaarNaam = spelers[winIdx]
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        let detailed = spelers.indices.map { i in (name: spelers[i], score: i == winIdx ? max(1, barrieres[i] + 10) : barrieres[i]) }
        scoreManager.saveGame(gameName: "De Zoektocht naar El Dorado", playerScores: detailed, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - 6. Weerwolven van Wakkerdam (Spelleider-assistent: rollen, nacht/dag, levend/dood)
struct WeerwolvenGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared

    private let rollenOpties = ["Burger 🧑‍🌾", "Weerwolf 🐺", "Ziener 🔮", "Heks 🧪", "Jager 🏹", "Cupido 💘", "Onschuldig Meisje 👀", "Burgemeester 🎖️"]

    @State private var rolPerSpeler: [String]
    @State private var levend: [Bool]
    @State private var dagNummer: Int = 1
    @State private var isNacht: Bool = true
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _rolPerSpeler = State(initialValue: Array(repeating: "Burger 🧑‍🌾", count: spelers.count))
        _levend = State(initialValue: Array(repeating: true, count: spelers.count))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 8) {
                    Text(isNacht ? "🌙 NACHT \(dagNummer)" : "☀️ DAG \(dagNummer)")
                        .font(.title2).fontWeight(.black).foregroundColor(isNacht ? .indigo : .orange)
                    Text(isNacht ? "Volgorde: Cupido (nacht 1) ➔ Ziener ➔ Weerwolven ➔ Heks" : "Het dorp ontwaakt — bespreek en stem iemand weg!")
                        .font(.caption).foregroundColor(.secondary).multilineTextAlignment(.center)
                    HStack(spacing: 10) {
                        Button(isNacht ? "☀️ Naar Dag \(dagNummer)" : "🌙 Naar Nacht \(dagNummer + 1)") {
                            HapticManager.shared.medium()
                            if isNacht { isNacht = false } else { isNacht = true; dagNummer += 1 }
                        }.buttonStyle(.borderedProminent).tint(isNacht ? .orange : .indigo)

                        Button("🎲 Willekeurige Rollen") {
                            verdeelRollen()
                        }.buttonStyle(.bordered)
                    }
                }.frame(maxWidth: .infinity).padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(16).padding(.horizontal)

                VStack(spacing: 8) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        HStack {
                            Button(action: { HapticManager.shared.light(); levend[idx].toggle() }) {
                                Image(systemName: levend[idx] ? "heart.fill" : "xmark.circle.fill")
                                    .foregroundColor(levend[idx] ? .green : .red)
                                    .font(.title3)
                            }
                            Text(spelers[idx])
                                .font(.subheadline).fontWeight(.bold)
                                .strikethrough(!levend[idx])
                                .foregroundColor(levend[idx] ? .primary : .secondary)
                            Spacer()
                            Picker("Rol", selection: $rolPerSpeler[idx]) {
                                ForEach(rollenOpties, id: \.self) { r in Text(r).tag(r) }
                            }.pickerStyle(.menu)
                        }
                        .padding(10).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12)
                        .opacity(levend[idx] ? 1.0 : 0.6)
                    }
                }.padding(.horizontal)

                HStack(spacing: 10) {
                    Button(action: { finishFaction(weerwolvenWinnen: false) }) {
                        Text("🧑‍🌾 Dorp Wint!").font(.subheadline.bold()).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding().background(Color.green).cornerRadius(12)
                    }
                    Button(action: { finishFaction(weerwolvenWinnen: true) }) {
                        Text("🐺 Weerwolven Winnen!").font(.subheadline.bold()).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding().background(Color.red).cornerRadius(12)
                    }
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Weerwolven")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Weerwolven van Wakkerdam", winnaarNaam: winnaarNaam, spelersNamen: spelers, scores: spelers.indices.map { levend[$0] ? 1 : 0 }, isLowestScoreWins: false, onReset: { levend = Array(repeating: true, count: spelers.count); dagNummer = 1; isNacht = true; showWinnaarView = false })
        }
    }

    private func verdeelRollen() {
        HapticManager.shared.medium()
        let wolfCount = max(2, spelers.count / 4)
        var pool: [String] = Array(repeating: "Weerwolf 🐺", count: wolfCount)
        pool.append("Ziener 🔮")
        pool.append("Heks 🧪")
        if spelers.count >= 7 { pool.append("Jager 🏹") }
        if spelers.count >= 8 { pool.append("Cupido 💘") }
        while pool.count < spelers.count { pool.append("Burger 🧑‍🌾") }
        rolPerSpeler = Array(pool.prefix(spelers.count)).shuffled()
    }

    private func finishFaction(weerwolvenWinnen: Bool) {
        let winners = spelers.indices.filter { idx in
            let isWolf = rolPerSpeler[idx].contains("Weerwolf")
            return weerwolvenWinnen ? isWolf : !isWolf
        }
        let winnerList = winners.map { spelers[$0] }
        winnaarNaam = weerwolvenWinnen ? "Weerwolven (\(winnerList.joined(separator: ", ")))" : "Burgers (\(winnerList.joined(separator: ", ")))"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        let detailed = spelers.indices.map { i in (name: spelers[i], score: winners.contains(i) ? 1 : 0) }
        scoreManager.saveGame(gameName: "Weerwolven van Wakkerdam", playerScores: detailed, winnerName: winnerList.joined(separator: ", "))
        showWinnaarView = true
    }
}
