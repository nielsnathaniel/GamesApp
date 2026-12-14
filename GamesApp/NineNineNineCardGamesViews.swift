import SwiftUI

// MARK: - 999 Games Kaartspellen: Take 5!, L.A.M.A., Ligretto, Boonanza, Koehandel, De Crew

struct NineNineNineCardGameSetupView: View {
    enum CardGameKind: String {
        case take5 = "Take 5!"
        case lama = "L.A.M.A."
        case ligretto = "Ligretto"
        case boonanza = "Boonanza"
        case koehandel = "Koehandel"
        case deCrew = "De Crew"

        var assetName: String {
            switch self {
            case .take5: return "Take5"
            case .lama: return "LamaClassic"
            case .ligretto: return "Ligretto"
            case .boonanza: return "Boonanza"
            case .koehandel: return "Koehandel"
            case .deCrew: return "DeCrew"
            }
        }

        var subtitle: String {
            switch self {
            case .take5: return "Ontwijk stierenkoppen • Einde bij 66 strafpunten (minste wint)"
            case .lama: return "Leg Alle Minpunten Af • Einde bij 40 minpunten (minste wint)"
            case .ligretto: return "Razendsnel kaarten afleggen • +1 gespeeld, -2 op stapel"
            case .boonanza: return "Bonen verbouwen & handelen • Meeste munten wint"
            case .koehandel: return "Dierkwartetten bieden • Som kwartetwaarden × aantal kwartetten"
            case .deCrew: return "Coöperatief ruimteslagenspel • Missies 1 t/m 50"
            }
        }

        var accentColor: Color {
            switch self {
            case .take5: return .red
            case .lama: return .teal
            case .ligretto: return .blue
            case .boonanza: return .green
            case .koehandel: return .orange
            case .deCrew: return .indigo
            }
        }

        var minPlayers: Int {
            switch self {
            case .koehandel: return 3
            default: return 2
            }
        }

        var maxPlayers: Int {
            switch self {
            case .take5: return 10
            case .lama: return 6
            case .ligretto: return 8
            case .boonanza: return 7
            case .koehandel: return 5
            case .deCrew: return 5
            }
        }

        var defaultTarget: Int {
            switch self {
            case .take5: return 66
            case .lama: return 40
            case .ligretto: return 99
            default: return 0
            }
        }

        var hasTargetSetting: Bool {
            self == .take5 || self == .lama || self == .ligretto
        }
    }

    let kind: CardGameKind
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 4
    @State private var doelScore: Int = 66
    @State private var spelers: [String] = Array(repeating: "", count: 10)
    @State private var showStartspelerKiezer: Bool = false

    init(kind: CardGameKind) {
        self.kind = kind
        _aantalSpelers = State(initialValue: min(4, kind.maxPlayers))
        _doelScore = State(initialValue: kind.defaultTarget)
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
                headerSection
                playerCountSection
                if kind.hasTargetSetting { targetSection }
                playersSection
                startButton
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle(kind.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: kind.assetName) != nil {
                Image(kind.assetName)
                    .resizable().scaledToFit().frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(kind.rawValue).font(.largeTitle).fontWeight(.bold)
                Text(kind.subtitle).font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(.horizontal)
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (\(kind.minPlayers) tot \(kind.maxPlayers))").font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers").font(.subheadline).fontWeight(.semibold).foregroundColor(kind.accentColor)
            }.padding(.horizontal)

            let counts = Array(kind.minPlayers...kind.maxPlayers)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: min(5, counts.count)), spacing: 8) {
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

    private var targetSection: some View {
        let presets: [Int] = {
            switch kind {
            case .take5: return [44, 66, 99]
            case .lama: return [30, 40, 50]
            case .ligretto: return [50, 99, 150]
            default: return []
            }
        }()
        return HStack {
            Text(kind == .ligretto ? "Doelscore:" : "Eindlimiet:").font(.headline)
            Spacer()
            ForEach(presets, id: \.self) { p in
                Button(action: { HapticManager.shared.light(); doelScore = p }) {
                    Text("\(p) pt").font(.caption).fontWeight(.bold)
                        .foregroundColor(doelScore == p ? .white : kind.accentColor)
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(doelScore == p ? kind.accentColor : kind.accentColor.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12).padding(.horizontal)
    }

    private var playersSection: some View {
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
    }

    private var startButton: some View {
        NavigationLink(destination: destinationView) {
            HStack {
                Image(systemName: "play.fill")
                Text("Start \(kind.rawValue)").fontWeight(.bold)
            }
            .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding()
            .background(kind.accentColor).cornerRadius(14)
        }.padding(.horizontal).padding(.bottom, 20)
    }

    @ViewBuilder
    private var destinationView: some View {
        switch kind {
        case .take5:
            Take5GameView(spelers: activePlayerNames, eindLimiet: doelScore)
        case .lama:
            LamaClassicGameView(spelers: activePlayerNames, eindLimiet: doelScore)
        case .ligretto:
            LigrettoGameView(spelers: activePlayerNames, doelScore: doelScore)
        case .boonanza:
            BoonanzaGameView(spelers: activePlayerNames)
        case .koehandel:
            KoehandelGameView(spelers: activePlayerNames)
        case .deCrew:
            DeCrewGameView(spelers: activePlayerNames)
        }
    }
}

// MARK: - 1. Take 5! (Stierenkoppen per ronde tot 66 pt, laagste wint)
struct Take5GameView: View {
    let spelers: [String]
    let eindLimiet: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var rondeInvoer: [Int]
    @State private var progressie: [RoundScoreDataPoint] = []
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], eindLimiet: Int = 66) {
        self.spelers = spelers
        self.eindLimiet = eindLimiet
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _rondeInvoer = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[safe: $0] ?? 0) }.sorted { $0.score < $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("RONDE \(huidigeRonde) • EINDLIMIET: \(eindLimiet) STIERENKOPPEN")
                        .font(.caption2).fontWeight(.bold).foregroundColor(.red)
                    Text("Minste stierenkoppen wint! 🐂").font(.headline).fontWeight(.bold)
                }
                .frame(maxWidth: .infinity).padding(14)
                .background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(16).padding(.horizontal)

                VStack(spacing: 10) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let total = totaalScores[safe: idx] ?? 0
                        let delta = rondeInvoer[safe: idx] ?? 0
                        VStack(spacing: 8) {
                            HStack {
                                PlayerAvatarView(name: spelers[idx], size: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(spelers[idx]).font(.subheadline).fontWeight(.bold)
                                    Text("Totaal: \(total) 🐂 \(delta > 0 ? "(+\(delta))" : "")")
                                        .font(.caption2).foregroundColor(total + delta >= eindLimiet ? .red : .secondary)
                                }
                                Spacer()
                                Text("+\(delta)").font(.title3).fontWeight(.heavy).foregroundColor(.red)
                            }
                            HStack(spacing: 8) {
                                ForEach([-1, 1, 2, 5, 7], id: \.self) { step in
                                    Button(action: {
                                        HapticManager.shared.light()
                                        rondeInvoer[idx] = max(0, rondeInvoer[idx] + step)
                                    }) {
                                        Text(step > 0 ? "+\(step)" : "\(step)")
                                            .font(.caption).fontWeight(.bold)
                                            .foregroundColor(.white)
                                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                                            .background(step < 0 ? Color.gray : Color.red.opacity(step >= 5 ? 0.95 : 0.78))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                VStack(spacing: 10) {
                    Button(action: { completeRound() }) {
                        Text("Ronde \(huidigeRonde) Opslaan ➔ Volgende Ronde")
                            .font(.headline).fontWeight(.bold).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding().background(Color.red).cornerRadius(14)
                    }
                    Button(action: { finishGame() }) {
                        Text("Spel nu afronden & opslaan").font(.footnote).fontWeight(.semibold).foregroundColor(.red)
                    }
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Take 5!")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            restoreDraftIfNeeded()
            if progressie.isEmpty { progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) } }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Take 5!", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: true, scoreProgression: progressie, onReset: { resetGame(); showWinnaarView = false })
        }
    }

    private func completeRound() {
        for i in spelers.indices {
            totaalScores[i] += rondeInvoer[i]
            progressie.append(RoundScoreDataPoint(round: huidigeRonde, playerName: spelers[i], cumulativeScore: totaalScores[i]))
        }
        rondeInvoer = Array(repeating: 0, count: spelers.count)
        if totaalScores.contains(where: { $0 >= eindLimiet }) {
            finishGame()
        } else {
            huidigeRonde += 1
            SoundManager.shared.playTick()
            saveActiveSession()
        }
    }

    private func finishGame() {
        if rondeInvoer.contains(where: { $0 > 0 }) {
            for i in spelers.indices { totaalScores[i] += rondeInvoer[i] }
            rondeInvoer = Array(repeating: 0, count: spelers.count)
        }
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Take 5!", playerScores: spelers.indices.map { (spelers[$0], totaalScores[$0]) }, winnerName: winnaarNaam, scoreProgression: progressie)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        rondeInvoer = Array(repeating: 0, count: spelers.count)
        progressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "Take 5!", playerNames: spelers, currentRound: huidigeRonde, summary: "Ronde \(huidigeRonde) • Limiet \(eindLimiet)", state: ["eindLimiet": "\(eindLimiet)", "huidigeRonde": "\(huidigeRonde)", "totaalScores": totaalScores.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Take 5!", d.playerNames == spelers else { return }
        if let r = Int(d.stateData["huidigeRonde"] ?? "") { huidigeRonde = r }
        if let t = d.stateData["totaalScores"]?.split(separator: ",").compactMap({ Int($0) }), t.count == spelers.count { totaalScores = t }
    }
}

// MARK: - 2. L.A.M.A. (Origineel: unieke kaarten 1-6 + Lama=10, witte/zwarte fiches, tot 40 pt)
struct LamaClassicGameView: View {
    let spelers: [String]
    let eindLimiet: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var geselecteerdeKaarten: [Set<Int>]
    @State private var extraDelta: [Int]
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    private let kaartOpties: [(Int, String)] = [(1,"1"),(2,"2"),(3,"3"),(4,"4"),(5,"5"),(6,"6"),(10,"🦙")]

    init(spelers: [String], eindLimiet: Int = 40) {
        self.spelers = spelers
        self.eindLimiet = eindLimiet
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _geselecteerdeKaarten = State(initialValue: Array(repeating: Set<Int>(), count: spelers.count))
        _extraDelta = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[safe: $0] ?? 0) }.sorted { $0.score < $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("RONDE \(huidigeRonde) • LIMIET: \(eindLimiet) MINPUNTEN").font(.caption2).fontWeight(.bold).foregroundColor(.teal)
                    Text("Elke unieke kaart telt 1× • Lege hand = 1 fiche terug (-1 of -10)").font(.caption).foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let total = totaalScores[idx]
                        let zwart = total / 10
                        let wit = total % 10
                        let delta = geselecteerdeKaarten[idx].reduce(0, +) + extraDelta[idx]

                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Spacer()
                                Text("⚫️\(zwart) ⚪️\(wit) = \(total) pt").font(.subheadline).fontWeight(.heavy).foregroundColor(.teal)
                            }
                            HStack(spacing: 6) {
                                ForEach(kaartOpties, id: \.0) { val, lbl in
                                    let sel = geselecteerdeKaarten[idx].contains(val)
                                    Button(action: {
                                        HapticManager.shared.light()
                                        if sel { geselecteerdeKaarten[idx].remove(val) } else { geselecteerdeKaarten[idx].insert(val) }
                                    }) {
                                        Text(lbl).font(.caption).fontWeight(.bold)
                                            .foregroundColor(sel ? .white : .primary)
                                            .frame(maxWidth: .infinity).padding(.vertical, 8)
                                            .background(sel ? Color.teal : Color(UIColor.tertiarySystemGroupedBackground))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                            HStack {
                                Button("-10 zwart") { HapticManager.shared.light(); extraDelta[idx] -= 10 }.font(.caption2).buttonStyle(.bordered).tint(.green)
                                Button("-1 wit") { HapticManager.shared.light(); extraDelta[idx] -= 1 }.font(.caption2).buttonStyle(.bordered).tint(.green)
                                Spacer()
                                Text("Ronde: \(delta >= 0 ? "+\(delta)" : "\(delta)")").font(.caption).fontWeight(.bold).foregroundColor(delta > 0 ? .red : .green)
                            }
                        }
                        .padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                VStack(spacing: 10) {
                    Button(action: { completeRound() }) {
                        Text("Ronde \(huidigeRonde) Afronden").font(.headline).fontWeight(.bold).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding().background(Color.teal).cornerRadius(14)
                    }
                    Button("Spel nu afronden & opslaan") { finishGame() }.font(.footnote).foregroundColor(.teal)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("L.A.M.A.")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "L.A.M.A.", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: true, onReset: { resetGame(); showWinnaarView = false })
        }
    }

    private func completeRound() {
        for i in spelers.indices {
            let delta = geselecteerdeKaarten[i].reduce(0, +) + extraDelta[i]
            totaalScores[i] = max(0, totaalScores[i] + delta)
            geselecteerdeKaarten[i] = []
            extraDelta[i] = 0
        }
        if totaalScores.contains(where: { $0 >= eindLimiet }) {
            finishGame()
        } else {
            huidigeRonde += 1
            SoundManager.shared.playTick()
            saveActiveSession()
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "L.A.M.A.", playerScores: spelers.indices.map { (spelers[$0], totaalScores[$0]) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        geselecteerdeKaarten = Array(repeating: Set<Int>(), count: spelers.count)
        extraDelta = Array(repeating: 0, count: spelers.count)
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "L.A.M.A.", playerNames: spelers, currentRound: huidigeRonde, summary: "Ronde \(huidigeRonde) • Limiet \(eindLimiet)", state: ["eindLimiet": "\(eindLimiet)", "huidigeRonde": "\(huidigeRonde)", "totaalScores": totaalScores.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "L.A.M.A.", d.playerNames == spelers else { return }
        if let r = Int(d.stateData["huidigeRonde"] ?? "") { huidigeRonde = r }
        if let t = d.stateData["totaalScores"]?.split(separator: ",").compactMap({ Int($0) }), t.count == spelers.count { totaalScores = t }
    }
}

// MARK: - 3. Ligretto (+1 per gespeelde kaart, -2 per overgebleven Ligretto-kaart)
struct LigrettoGameView: View {
    let spelers: [String]
    let doelScore: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var gespeeld: [Int]
    @State private var overOpStapel: [Int]
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String], doelScore: Int = 99) {
        self.spelers = spelers
        self.doelScore = doelScore
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _gespeeld = State(initialValue: Array(repeating: 0, count: spelers.count))
        _overOpStapel = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], totaalScores[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("RONDE \(huidigeRonde) • DOEL: \(doelScore) PUNTEN").font(.caption2).fontWeight(.bold).foregroundColor(.blue)
                    Text("Middenstapel = +1 pt • Ligretto-stapel over = -2 pt").font(.caption).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let delta = gespeeld[idx] - (2 * overOpStapel[idx])
                        VStack(spacing: 8) {
                            HStack {
                                Text(spelers[idx]).font(.headline).fontWeight(.bold)
                                Spacer()
                                Text("Totaal: \(totaalScores[idx]) pt (\(delta >= 0 ? "+\(delta)" : "\(delta)"))")
                                    .font(.subheadline).fontWeight(.heavy).foregroundColor(delta >= 0 ? .blue : .red)
                            }
                            HStack {
                                Text("Gespeeld (+1):").font(.caption).foregroundColor(.secondary)
                                Spacer()
                                Stepper("\(gespeeld[idx])", value: $gespeeld[idx], in: 0...40).labelsHidden()
                                Text("\(gespeeld[idx])").font(.subheadline).fontWeight(.bold).frame(width: 30)
                            }
                            HStack {
                                Text("Ligretto over (-2):").font(.caption).foregroundColor(.red)
                                Spacer()
                                Stepper("\(overOpStapel[idx])", value: $overOpStapel[idx], in: 0...10).labelsHidden()
                                Text("\(overOpStapel[idx])").font(.subheadline).fontWeight(.bold).foregroundColor(.red).frame(width: 30)
                            }
                        }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                VStack(spacing: 10) {
                    Button(action: { completeRound() }) {
                        Text("Ronde \(huidigeRonde) Opslaan").font(.headline).fontWeight(.bold).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding().background(Color.blue).cornerRadius(14)
                    }
                    Button("Spel nu afronden & opslaan") { finishGame() }.font(.footnote).foregroundColor(.blue)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Ligretto")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Ligretto", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { resetGame(); showWinnaarView = false })
        }
    }

    private func completeRound() {
        for i in spelers.indices {
            totaalScores[i] += gespeeld[i] - (2 * overOpStapel[i])
            gespeeld[i] = 0
            overOpStapel[i] = 0
        }
        if totaalScores.contains(where: { $0 >= doelScore }) {
            finishGame()
        } else {
            huidigeRonde += 1
            SoundManager.shared.playTick()
            saveActiveSession()
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Ligretto", playerScores: spelers.indices.map { (spelers[$0], totaalScores[$0]) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        gespeeld = Array(repeating: 0, count: spelers.count)
        overOpStapel = Array(repeating: 0, count: spelers.count)
        ActiveGameManager.shared.clearActiveGame()
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "Ligretto", playerNames: spelers, currentRound: huidigeRonde, summary: "Ronde \(huidigeRonde) • Doel \(doelScore)", state: ["doelScore": "\(doelScore)", "huidigeRonde": "\(huidigeRonde)", "totaalScores": totaalScores.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Ligretto", d.playerNames == spelers else { return }
        if let r = Int(d.stateData["huidigeRonde"] ?? "") { huidigeRonde = r }
        if let t = d.stateData["totaalScores"]?.split(separator: ",").compactMap({ Int($0) }), t.count == spelers.count { totaalScores = t }
    }
}

// MARK: - 4. Boonanza (Bonenmunten teller + 3x stapel indicator)
struct BoonanzaGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var munten: [Int]
    @State private var stapel: Int = 1
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    init(spelers: [String]) {
        self.spelers = spelers
        _munten = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], munten[safe: $0] ?? 0) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("BOONANZA • STAPEL \(stapel) VAN 3").font(.caption2).fontWeight(.bold).foregroundColor(.green)
                        Text("Verzamelde Bonenmunten 🪙").font(.headline).fontWeight(.bold)
                    }
                    Spacer()
                    ForEach([1, 2, 3], id: \.self) { nr in
                        Button("\(nr)") { stapel = nr; saveActiveSession() }
                            .font(.caption.bold()).foregroundColor(stapel == nr ? .white : .green)
                            .frame(width: 28, height: 28).background(stapel == nr ? Color.green : Color.green.opacity(0.12)).clipShape(Circle())
                    }
                }.padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                VStack(spacing: 10) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        HStack {
                            PlayerAvatarView(name: spelers[idx], size: 34)
                            Text(spelers[idx]).font(.headline).fontWeight(.bold)
                            Spacer()
                            Button("-1") { HapticManager.shared.light(); munten[idx] = max(0, munten[idx] - 1); saveActiveSession() }
                                .buttonStyle(.bordered).tint(.red)
                            Text("\(munten[idx]) 🪙").font(.title3).fontWeight(.heavy).frame(minWidth: 56)
                            Button("+1") { HapticManager.shared.light(); munten[idx] += 1; saveActiveSession() }
                                .buttonStyle(.borderedProminent).tint(.green)
                            Button("+3") { HapticManager.shared.light(); munten[idx] += 3; saveActiveSession() }
                                .buttonStyle(.bordered).tint(.green)
                        }.padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14)
                    }
                }.padding(.horizontal)

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.green).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Boonanza")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Boonanza", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { munten = Array(repeating: 0, count: spelers.count); stapel = 1; showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Boonanza", playerScores: spelers.indices.map { (spelers[$0], munten[$0]) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "Boonanza", playerNames: spelers, currentRound: stapel, summary: "Stapel \(stapel)/3", state: ["stapel": "\(stapel)", "munten": munten.map(String.init).joined(separator: ",")])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Boonanza", d.playerNames == spelers else { return }
        if let s = Int(d.stateData["stapel"] ?? "") { stapel = s }
        if let m = d.stateData["munten"]?.split(separator: ",").compactMap({ Int($0) }), m.count == spelers.count { munten = m }
    }
}

// MARK: - 5. Koehandel (10 dierkwartetten: som kwartetwaarden × aantal kwartetten!)
struct KoehandelAnimal: Identifiable {
    let id: String
    let name: String
    let emoji: String
    let value: Int

    static let all: [KoehandelAnimal] = [
        KoehandelAnimal(id: "paard", name: "Paard", emoji: "🐴", value: 1000),
        KoehandelAnimal(id: "koe", name: "Koe", emoji: "🐄", value: 800),
        KoehandelAnimal(id: "varken", name: "Varken", emoji: "🐖", value: 650),
        KoehandelAnimal(id: "ezel", name: "Ezel", emoji: "🫏", value: 500),
        KoehandelAnimal(id: "geit", name: "Geit", emoji: "🐐", value: 350),
        KoehandelAnimal(id: "schaap", name: "Schaap", emoji: "🐑", value: 250),
        KoehandelAnimal(id: "hond", name: "Hond", emoji: "🐕", value: 160),
        KoehandelAnimal(id: "kat", name: "Kat", emoji: "🐈", value: 90),
        KoehandelAnimal(id: "gans", name: "Gans", emoji: "🪿", value: 40),
        KoehandelAnimal(id: "haan", name: "Haan", emoji: "🐓", value: 10)
    ]
}

struct KoehandelGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var eigenaarPerDier: [String: Int] = [:] // animalId -> playerIndex
    @State private var selectedPlayer: Int = 0
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    private func scoreFor(_ playerIdx: Int) -> Int {
        let animals = KoehandelAnimal.all.filter { eigenaarPerDier[$0.id] == playerIdx }
        let sumVal = animals.reduce(0) { $0 + $1.value }
        return sumVal * animals.count
    }

    private var ranked: [(name: String, score: Int)] {
        spelers.indices.map { (spelers[$0], scoreFor($0)) }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("KOEHANDEL • EINDTELLING KWARTETTEN").font(.caption2).fontWeight(.bold).foregroundColor(.orange)
                    Text("Score = (som kwartetwaarden) × (aantal kwartetten)").font(.caption).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(12).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(spelers.indices, id: \.self) { idx in
                            let sel = selectedPlayer == idx
                            Button(action: { HapticManager.shared.light(); selectedPlayer = idx }) {
                                Text("\(spelers[idx]) (\(scoreFor(idx)))")
                                    .font(.caption).fontWeight(.bold)
                                    .foregroundColor(sel ? .white : .primary)
                                    .padding(.horizontal, 12).padding(.vertical, 8)
                                    .background(sel ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                    .clipShape(Capsule())
                            }
                        }
                    }.padding(.horizontal)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(KoehandelAnimal.all) { animal in
                        let owner = eigenaarPerDier[animal.id]
                        let isMine = owner == selectedPlayer
                        Button(action: {
                            HapticManager.shared.light()
                            if isMine { eigenaarPerDier.removeValue(forKey: animal.id) }
                            else { eigenaarPerDier[animal.id] = selectedPlayer }
                            saveActiveSession()
                        }) {
                            HStack(spacing: 8) {
                                Text(animal.emoji).font(.title2)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(animal.name) (\(animal.value))").font(.caption).fontWeight(.bold)
                                        .foregroundColor(isMine ? .white : .primary)
                                    Text(owner != nil ? spelers[owner!] : "Nog vrij")
                                        .font(.caption2).foregroundColor(isMine ? .white.opacity(0.9) : .secondary)
                                }
                                Spacer()
                            }
                            .padding(10)
                            .background(isMine ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(12)
                        }.buttonStyle(.plain)
                    }
                }.padding(.horizontal)

                Button(action: { finishGame() }) {
                    Text("Eindstand Opslaan & Winnaar Tonen 🏆").font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.orange).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Koehandel")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "Koehandel", winnaarNaam: winnaarNaam, spelersNamen: ranked.map { $0.name }, scores: ranked.map { $0.score }, isLowestScoreWins: false, onReset: { eigenaarPerDier = [:]; showWinnaarView = false })
        }
    }

    private func finishGame() {
        winnaarNaam = ranked.first?.name ?? "Speler 1"
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "Koehandel", playerScores: spelers.indices.map { (spelers[$0], scoreFor($0)) }, winnerName: winnaarNaam)
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        let enc = eigenaarPerDier.map { "\($0.key)=\($0.value)" }.joined(separator: ",")
        ActiveGameManager.shared.saveActiveGame(gameName: "Koehandel", playerNames: spelers, currentRound: eigenaarPerDier.count, summary: "\(eigenaarPerDier.count)/10 kwartetten verdeeld", state: ["owners": enc])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "Koehandel", d.playerNames == spelers else { return }
        if let raw = d.stateData["owners"] {
            var map: [String: Int] = [:]
            for pair in raw.split(separator: ",") {
                let parts = pair.split(separator: "=")
                if parts.count == 2, let idx = Int(parts[1]) { map[String(parts[0])] = idx }
            }
            eigenaarPerDier = map
        }
    }
}

// MARK: - 6. De Crew (Coöperatieve missietracker 1 t/m 50 + pogingen)
struct DeCrewGameView: View {
    let spelers: [String]
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var huidigeMissie: Int = 1
    @State private var pogingenHuidigeMissie: Int = 1
    @State private var voltooideMissies: Int = 0
    @State private var totaalPogingen: Int = 0
    @State private var showWinnaarView: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    Text("🚀 DE CREW • COÖPERATIEF LOGBOEK").font(.caption2).fontWeight(.bold).foregroundColor(.indigo)
                    Text("Missie \(huidigeMissie) / 50").font(.largeTitle).fontWeight(.black).foregroundColor(.indigo)
                    HStack(spacing: 16) {
                        Button("-1") { huidigeMissie = max(1, huidigeMissie - 1); saveActiveSession() }.buttonStyle(.bordered)
                        Button("+1") { huidigeMissie = min(50, huidigeMissie + 1); saveActiveSession() }.buttonStyle(.bordered)
                    }
                    Text("Poging \(pogingenHuidigeMissie) voor deze missie • Voltooid deze sessie: \(voltooideMissies)")
                        .font(.caption).foregroundColor(.secondary)
                }.frame(maxWidth: .infinity).padding(18).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(16).padding(.horizontal)

                HStack(spacing: 12) {
                    Button(action: {
                        HapticManager.shared.medium()
                        pogingenHuidigeMissie += 1
                        totaalPogingen += 1
                        saveActiveSession()
                    }) {
                        VStack(spacing: 4) {
                            Text("💥").font(.title2)
                            Text("Mislukt (+1 poging)").font(.caption).fontWeight(.bold)
                        }.foregroundColor(.white).frame(maxWidth: .infinity).padding().background(Color.red.opacity(0.85)).cornerRadius(14)
                    }

                    Button(action: {
                        HapticManager.shared.success()
                        SoundManager.shared.playTick()
                        voltooideMissies += 1
                        totaalPogingen += 1
                        huidigeMissie = min(50, huidigeMissie + 1)
                        pogingenHuidigeMissie = 1
                        saveActiveSession()
                    }) {
                        VStack(spacing: 4) {
                            Text("✅").font(.title2)
                            Text("Missie Geslaagd!").font(.caption).fontWeight(.bold)
                        }.foregroundColor(.white).frame(maxWidth: .infinity).padding().background(Color.green).cornerRadius(14)
                    }
                }.padding(.horizontal)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Bemanning (\(spelers.count) astronauten)").font(.subheadline).fontWeight(.bold)
                    Text(spelers.joined(separator: " • ")).font(.caption).foregroundColor(.secondary)
                    Text("Totaal pogingen deze sessie: \(totaalPogingen)").font(.caption2).foregroundColor(.indigo)
                }.frame(maxWidth: .infinity, alignment: .leading).padding(14).background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(14).padding(.horizontal)

                Button(action: { finishSession() }) {
                    Text("Sessie Opslaan (\(voltooideMissies) missies geslaagd) 🏆")
                        .font(.headline).fontWeight(.bold).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding().background(Color.indigo).cornerRadius(14)
                }.padding(.horizontal).padding(.bottom, 20)
            }.padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("De Crew")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { restoreDraftIfNeeded() }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(gameName: "De Crew", winnaarNaam: "Bemanning (\(voltooideMissies) missies)", spelersNamen: spelers, scores: Array(repeating: voltooideMissies, count: spelers.count), isLowestScoreWins: false, onReset: { voltooideMissies = 0; totaalPogingen = 0; pogingenHuidigeMissie = 1; showWinnaarView = false })
        }
    }

    private func finishSession() {
        SoundManager.shared.playFanfare()
        HapticManager.shared.playVictoryHaptic()
        scoreManager.saveGame(gameName: "De Crew", playerScores: spelers.map { ($0, voltooideMissies) }, winnerName: spelers.joined(separator: ", "))
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func saveActiveSession() {
        ActiveGameManager.shared.saveActiveGame(gameName: "De Crew", playerNames: spelers, currentRound: huidigeMissie, summary: "Missie \(huidigeMissie) • \(voltooideMissies) geslaagd", state: ["missie": "\(huidigeMissie)", "pogingen": "\(pogingenHuidigeMissie)", "voltooid": "\(voltooideMissies)", "totaal": "\(totaalPogingen)"])
    }

    private func restoreDraftIfNeeded() {
        guard let d = ActiveGameManager.shared.activeSession, d.gameName == "De Crew", d.playerNames == spelers else { return }
        if let m = Int(d.stateData["missie"] ?? "") { huidigeMissie = m }
        if let p = Int(d.stateData["pogingen"] ?? "") { pogingenHuidigeMissie = p }
        if let v = Int(d.stateData["voltooid"] ?? "") { voltooideMissies = v }
        if let t = Int(d.stateData["totaal"] ?? "") { totaalPogingen = t }
    }
}
