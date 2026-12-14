import SwiftUI

// MARK: - 999 Games Dobbelspellen: Keer op Keer, Clever, Qwinto, Dizzle

struct NineNineNineDiceGameSetupView: View {
    enum DiceGameKind: String {
        case keerOpKeer = "Keer op Keer"
        case clever = "Clever"
        case qwinto = "Qwinto"
        case dizzle = "Dizzle"

        var assetName: String {
            switch self {
            case .keerOpKeer: return "KeerOpKeer"
            case .clever: return "Clever"
            case .qwinto: return "Qwinto"
            case .dizzle: return "Dizzle"
            }
        }

        var subtitle: String {
            switch self {
            case .keerOpKeer: return "Kolommen, kleurbonussen, jokers (+1) & open sterren (-2)"
            case .clever: return "5 kleurenbalken + automatische vossen-bonus (× laagste kleur)"
            case .qwinto: return "3 gekleurde rijen, vijfhoek-kolommen & misworpen (-5)"
            case .dizzle: return "Kruisjes, edelstenen, bommen & sloten eindteller"
            }
        }

        var accentColor: Color {
            switch self {
            case .keerOpKeer: return .orange
            case .clever: return .purple
            case .qwinto: return .indigo
            case .dizzle: return .teal
            }
        }

        var maxPlayers: Int {
            switch self {
            case .keerOpKeer, .qwinto: return 6
            case .clever, .dizzle: return 4
            }
        }
    }

    let kind: DiceGameKind
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 3
    @State private var spelers: [String] = Array(repeating: "", count: 6)
    @State private var showStartspelerKiezer: Bool = false

    init(kind: DiceGameKind) {
        self.kind = kind
        _aantalSpelers = State(initialValue: min(3, kind.maxPlayers))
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
                        Text(kind.rawValue).font(.largeTitle).fontWeight(.bold)
                        Text(kind.subtitle).font(.caption).foregroundColor(.secondary)
                    }
                }.padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Aantal Spelers (1 tot \(kind.maxPlayers))").font(.headline)
                        Spacer()
                        Text("\(aantalSpelers) \(aantalSpelers == 1 ? "speler" : "spelers")").font(.subheadline).fontWeight(.semibold).foregroundColor(kind.accentColor)
                    }.padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: min(6, kind.maxPlayers)), spacing: 8) {
                        ForEach(1...kind.maxPlayers, id: \.self) { n in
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
                        Text("Start \(kind.rawValue)").fontWeight(.bold)
                    }
                    .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding()
                    .background(kind.accentColor).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(kind.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
    }

    @ViewBuilder
    private var destinationView: some View {
        switch kind {
        case .keerOpKeer: KeerOpKeerGameView(spelers: activePlayerNames)
        case .clever: CleverGameView(spelers: activePlayerNames)
        case .qwinto: QwintoGameView(spelers: activePlayerNames)
        case .dizzle: DizzleGameView(spelers: activePlayerNames)
        }
    }
}

// MARK: - 1. Keer op Keer (Kolommen + Kleurbonussen + Jokers (+1) - Open sterren (-2))
struct KeerOpKeerBoard {
    var kolommen: Int = 0
    var kleurBonussen: Int = 0
    var jokersOver: Int = 0
    var openSterren: Int = 0
    var total: Int { kolommen + kleurBonussen + jokersOver - (2 * openSterren) }
}

struct KeerOpKeerGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var boards: [KeerOpKeerBoard]
    @State private var selectedIdx: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: KeerOpKeerBoard(), count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], boards[$0].total) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                playerTabs
                if boards.indices.contains(selectedIdx) {
                    VStack(spacing: 12) {
                        scoreStepperRow(title: "Voltooide kolommen", emoji: "📊", value: $boards[selectedIdx].kolommen, step: 1, bigStep: 5, color: .orange, range: 0...100)
                        scoreStepperRow(title: "Kleurbonussen (5 of 3 pt)", emoji: "🎨", value: $boards[selectedIdx].kleurBonussen, step: 1, bigStep: 5, color: .green, range: 0...50)
                        scoreStepperRow(title: "Overgebleven jokers (+1 pt)", emoji: "❗️", value: $boards[selectedIdx].jokersOver, step: 1, bigStep: 2, color: .blue, range: 0...8)
                        scoreStepperRow(title: "Open sterren (-2 pt per ster)", emoji: "⭐️", value: $boards[selectedIdx].openSterren, step: 1, bigStep: 2, color: .red, range: 0...15)
                    }.padding(.horizontal)

                    totalSummaryCard(name: spelers[selectedIdx], total: boards[selectedIdx].total, accent: .orange, detail: "Kolommen \(boards[selectedIdx].kolommen) + Kleuren \(boards[selectedIdx].kleurBonussen) + Jokers \(boards[selectedIdx].jokersOver) − Sterren \(boards[selectedIdx].openSterren * 2)")
                }

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.orange).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Keer op Keer")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Keer op Keer", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { boards = Array(repeating: KeerOpKeerBoard(), count: spelers.count); showWinnaarView = false })
        }
    }

    private var playerTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(spelers.indices, id: \.self) { i in
                    Button(action: { HapticManager.shared.light(); selectedIdx = i }) {
                        Text("\(spelers[i]) (\(boards[i].total) pt)").font(.caption).fontWeight(.bold)
                            .foregroundColor(selectedIdx == i ? .white : .primary)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(selectedIdx == i ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                            .clipShape(Capsule())
                    }
                }
            }.padding(.horizontal)
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Keer op Keer", playerScores: spelers.indices.map { (spelers[$0], boards[$0].total) }, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - 2. Clever (5 kleurenbalken + automatische vossen × laagste kleur!)
struct CleverBoard {
    var geel: Int = 0
    var blauw: Int = 0
    var groen: Int = 0
    var oranje: Int = 0
    var paars: Int = 0
    var vossen: Int = 0

    var lowestColor: Int { min(geel, blauw, groen, oranje, paars) }
    var foxBonus: Int { vossen * lowestColor }
    var total: Int { geel + blauw + groen + oranje + paars + foxBonus }
}

struct CleverGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var boards: [CleverBoard]
    @State private var selectedIdx: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: CleverBoard(), count: spelers.count))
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
                                    .background(selectedIdx == i ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal)
                }

                if boards.indices.contains(selectedIdx) {
                    VStack(spacing: 10) {
                        scoreStepperRow(title: "Geel", emoji: "🟨", value: $boards[selectedIdx].geel, step: 1, bigStep: 10, color: .yellow, range: 0...150)
                        scoreStepperRow(title: "Blauw", emoji: "🟦", value: $boards[selectedIdx].blauw, step: 1, bigStep: 10, color: .blue, range: 0...150)
                        scoreStepperRow(title: "Groen", emoji: "🟩", value: $boards[selectedIdx].groen, step: 1, bigStep: 10, color: .green, range: 0...150)
                        scoreStepperRow(title: "Oranje", emoji: "🟧", value: $boards[selectedIdx].oranje, step: 1, bigStep: 10, color: .orange, range: 0...150)
                        scoreStepperRow(title: "Paars", emoji: "🟪", value: $boards[selectedIdx].paars, step: 1, bigStep: 10, color: .purple, range: 0...150)
                        scoreStepperRow(title: "Aantal Vossen (× \(boards[selectedIdx].lowestColor) pt)", emoji: "🦊", value: $boards[selectedIdx].vossen, step: 1, bigStep: 1, color: .red, range: 0...7)
                    }.padding(.horizontal)

                    totalSummaryCard(name: spelers[selectedIdx], total: boards[selectedIdx].total, accent: .purple, detail: "Vossenbonus: \(boards[selectedIdx].vossen) × laagste kleur (\(boards[selectedIdx].lowestColor)) = +\(boards[selectedIdx].foxBonus) pt")
                }

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.purple).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Clever")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Clever", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { boards = Array(repeating: CleverBoard(), count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Clever", playerScores: spelers.indices.map { (spelers[$0], boards[$0].total) }, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - 3. Qwinto (3 rijen + vijfhoek-kolommen - 5 per misworp)
struct QwintoBoard {
    var oranjeRij: Int = 0
    var geelRij: Int = 0
    var paarsRij: Int = 0
    var kolommenBonus: Int = 0
    var misworpen: Int = 0
    var total: Int { oranjeRij + geelRij + paarsRij + kolommenBonus - (5 * misworpen) }
}

struct QwintoGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var boards: [QwintoBoard]
    @State private var selectedIdx: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: QwintoBoard(), count: spelers.count))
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
                                    .background(selectedIdx == i ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal)
                }

                if boards.indices.contains(selectedIdx) {
                    VStack(spacing: 10) {
                        scoreStepperRow(title: "Oranje rij (vol = hoogste getal)", emoji: "🟧", value: $boards[selectedIdx].oranjeRij, step: 1, bigStep: 5, color: .orange, range: 0...30)
                        scoreStepperRow(title: "Gele rij (vol = hoogste getal)", emoji: "🟨", value: $boards[selectedIdx].geelRij, step: 1, bigStep: 5, color: .yellow, range: 0...30)
                        scoreStepperRow(title: "Paarse rij (vol = hoogste getal)", emoji: "🟪", value: $boards[selectedIdx].paarsRij, step: 1, bigStep: 5, color: .purple, range: 0...30)
                        scoreStepperRow(title: "Volle vijfhoek-kolommen", emoji: "⬠", value: $boards[selectedIdx].kolommenBonus, step: 1, bigStep: 5, color: .indigo, range: 0...90)
                        scoreStepperRow(title: "Misworpen (-5 pt per stuk)", emoji: "❌", value: $boards[selectedIdx].misworpen, step: 1, bigStep: 1, color: .red, range: 0...4)
                    }.padding(.horizontal)

                    totalSummaryCard(name: spelers[selectedIdx], total: boards[selectedIdx].total, accent: .indigo, detail: "Rijen \(boards[selectedIdx].oranjeRij + boards[selectedIdx].geelRij + boards[selectedIdx].paarsRij) + Kolommen \(boards[selectedIdx].kolommenBonus) − Misworpen \(boards[selectedIdx].misworpen * 5)")
                }

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.indigo).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Qwinto")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Qwinto", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { boards = Array(repeating: QwintoBoard(), count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Qwinto", playerScores: spelers.indices.map { (spelers[$0], boards[$0].total) }, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - 4. Dizzle (Edelstenen, Vlaggen/Puzzels, Sloten, Bommen & Bonussen)
struct DizzleBoard {
    var kruisjesEnVlaggen: Int = 0
    var edelstenen: Int = 0
    var slotenEnBonussen: Int = 0
    var bommenMinpunten: Int = 0
    var total: Int { kruisjesEnVlaggen + edelstenen + slotenEnBonussen - bommenMinpunten }
}

struct DizzleGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var boards: [DizzleBoard]
    @State private var selectedIdx: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _boards = State(initialValue: Array(repeating: DizzleBoard(), count: spelers.count))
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
                                    .background(selectedIdx == i ? Color.teal : Color(UIColor.secondarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal)
                }

                if boards.indices.contains(selectedIdx) {
                    VStack(spacing: 10) {
                        scoreStepperRow(title: "Voltooide velden & vlaggen", emoji: "🏁", value: $boards[selectedIdx].kruisjesEnVlaggen, step: 1, bigStep: 5, color: .teal, range: 0...150)
                        scoreStepperRow(title: "Edelstenen (punten)", emoji: "💎", value: $boards[selectedIdx].edelstenen, step: 1, bigStep: 5, color: .blue, range: 0...100)
                        scoreStepperRow(title: "Sloten, sleutels & bonussen", emoji: "🔑", value: $boards[selectedIdx].slotenEnBonussen, step: 1, bigStep: 5, color: .orange, range: 0...100)
                        scoreStepperRow(title: "Bommen (strafpunten)", emoji: "💣", value: $boards[selectedIdx].bommenMinpunten, step: 1, bigStep: 5, color: .red, range: 0...100)
                    }.padding(.horizontal)

                    totalSummaryCard(name: spelers[selectedIdx], total: boards[selectedIdx].total, accent: .teal, detail: "Velden \(boards[selectedIdx].kruisjesEnVlaggen) + Edelstenen \(boards[selectedIdx].edelstenen) + Sloten \(boards[selectedIdx].slotenEnBonussen) − Bommen \(boards[selectedIdx].bommenMinpunten)")
                }

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.teal).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Dizzle")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Dizzle", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { boards = Array(repeating: DizzleBoard(), count: spelers.count); showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Dizzle", playerScores: spelers.indices.map { (spelers[$0], boards[$0].total) }, winnerName: winnaarNaam)
        showWinnaarView = true
    }
}

// MARK: - Gedeelde Score-UI Helpers
func scoreStepperRow(title: String, emoji: String, value: Binding<Int>, step: Int, bigStep: Int, color: Color, range: ClosedRange<Int>) -> some View {
    HStack(spacing: 8) {
        Text(emoji).font(.title3)
        Text(title).font(.caption).fontWeight(.bold).lineLimit(2)
        Spacer()
        if bigStep > step {
            Button("-\(bigStep)") { HapticManager.shared.light(); value.wrappedValue = max(range.lowerBound, value.wrappedValue - bigStep) }
                .font(.caption2.bold()).foregroundColor(.white).padding(.horizontal, 7).padding(.vertical, 6).background(Color.red.opacity(0.8)).cornerRadius(6)
        }
        Button("-\(step)") { HapticManager.shared.light(); value.wrappedValue = max(range.lowerBound, value.wrappedValue - step) }
            .font(.caption2.bold()).foregroundColor(.white).padding(.horizontal, 8).padding(.vertical, 6).background(Color.red).cornerRadius(6)
        Text("\(value.wrappedValue)").font(.subheadline).fontWeight(.heavy).frame(minWidth: 32)
        Button("+\(step)") { HapticManager.shared.light(); value.wrappedValue = min(range.upperBound, value.wrappedValue + step) }
            .font(.caption2.bold()).foregroundColor(.white).padding(.horizontal, 8).padding(.vertical, 6).background(color).cornerRadius(6)
        if bigStep > step {
            Button("+\(bigStep)") { HapticManager.shared.light(); value.wrappedValue = min(range.upperBound, value.wrappedValue + bigStep) }
                .font(.caption2.bold()).foregroundColor(.white).padding(.horizontal, 7).padding(.vertical, 6).background(color.opacity(0.85)).cornerRadius(6)
        }
    }
    .padding(11).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12)
}

func totalSummaryCard(name: String, total: Int, accent: Color, detail: String) -> some View {
    VStack(spacing: 6) {
        HStack {
            Text("Totaal \(name)").font(.subheadline).fontWeight(.bold)
            Spacer()
            Text("\(total) pt").font(.title2).fontWeight(.black).foregroundColor(accent)
        }
        Text(detail).font(.caption2).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)
}
