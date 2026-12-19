import SwiftUI

// MARK: - Flip 7 (Officiële puntentelling — 2–12 spelers, eerste bij 200 punten wint)

enum Flip7PlayMode: String, CaseIterable, Identifiable {
    case perRonde = "Per Ronde"
    case snelleEindscore = "Snelle Eindscore"
    var id: String { rawValue }
}

enum Flip7InputStyle: String, CaseIterable, Identifiable {
    case kaarten = "Kaarten-teller"
    case direct = "Directe punten"
    var id: String { rawValue }
}

struct Flip7PlayerRoundDraft: Equatable {
    var selectedNumbers: Set<Int> = []
    var hasTimesTwo: Bool = false
    var selectedModifiers: Set<Int> = [] // +2, +4, +6, +8, +10
    var isBust: Bool = false
    var directPoints: Int = 0

    var numberSum: Int {
        selectedNumbers.reduce(0, +)
    }

    var modifierSum: Int {
        selectedModifiers.reduce(0, +)
    }

    var isFlip7: Bool {
        !isBust && selectedNumbers.count >= 7
    }

    /// Officiële Flip 7 berekeningsvolgorde:
    /// 1. Som van unieke cijferkaarten (0–12)
    /// 2. ×2 toepassen (uitsluitend op cijferkaarten!)
    /// 3. +2/+4/+6/+8/+10 modifiers optellen
    /// 4. +15 Flip 7 bonus bij 7 unieke cijferkaarten
    func score(usingDirectInput: Bool) -> Int {
        if isBust { return 0 }
        if usingDirectInput { return max(0, directPoints) }
        let afterMultiplier = hasTimesTwo ? (numberSum * 2) : numberSum
        let flip7Bonus = isFlip7 ? 15 : 0
        return afterMultiplier + modifierSum + flip7Bonus
    }

    func formulaDescription(usingDirectInput: Bool) -> String {
        if isBust { return "💥 Bust (dubbele kaart) → 0 pt" }
        if usingDirectInput { return "Directe rondescore: \(max(0, directPoints)) pt" }

        if selectedNumbers.isEmpty && selectedModifiers.isEmpty && !hasTimesTwo {
            return "Tik cijferkaarten (0–12) en modifiers aan"
        }

        var parts: [String] = []
        if !selectedNumbers.isEmpty {
            let base = numberSum
            if hasTimesTwo {
                parts.append("(\(base) × 2 = \(base * 2))")
            } else {
                parts.append("Cijfers \(base)")
            }
        } else if hasTimesTwo {
            parts.append("×2 (0 cijfers)")
        }

        if modifierSum > 0 {
            parts.append("+\(modifierSum) mod")
        }
        if isFlip7 {
            parts.append("🎉 +15 Flip 7!")
        }
        return parts.joined(separator: "  •  ")
    }
}

struct Flip7RoundRecord: Identifiable {
    let id: Int
    let roundScores: [Int]
    let bustedIndices: Set<Int>
    let flip7Indices: Set<Int>
}

// MARK: - Setup View

struct Flip7SetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var aantalSpelers: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 12)
    @State private var doelScore: Int = 200
    @State private var playMode: Flip7PlayMode = .perRonde
    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

    private let doelOpties = [100, 150, 200, 300]

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { i in
            let raw = spelers[i].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(i + 1)" : raw
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                headerSection
                playModeSection
                if playMode == .perRonde {
                    targetScoreSection
                }
                playerCountSection
                playersSection
                rulesButton
                startButton
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Flip 7")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) { StartspelerKiezerView() }
        .sheet(isPresented: $showRulesSheet) { Flip7RulesSheet() }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "Flip7") != nil {
                Image("Flip7")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Text("7️⃣").font(.system(size: 38))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Flip 7").font(.largeTitle).fontWeight(.bold)
                Text("Push-your-luck kaartspel • Eerste bij \(doelScore) pt wint")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.horizontal)
    }

    private var playModeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Speelwijze").font(.headline).padding(.horizontal)
            Picker("Speelwijze", selection: $playMode) {
                ForEach(Flip7PlayMode.allCases) { m in
                    Text(m.rawValue).tag(m)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
        }
    }

    private var targetScoreSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Doelscore").font(.headline)
                Spacer()
                Text(doelScore == 200 ? "200 pt (Officieel)" : "\(doelScore) punten")
                    .font(.caption.bold())
                    .foregroundColor(.teal)
            }
            .padding(.horizontal)

            HStack(spacing: 8) {
                ForEach(doelOpties, id: \.self) { doel in
                    Button(action: {
                        HapticManager.shared.light()
                        doelScore = doel
                    }) {
                        VStack(spacing: 1) {
                            Text("\(doel)")
                                .font(.headline.bold())
                            if doel == 200 {
                                Text("Officieel")
                                    .font(.system(size: 9, weight: .bold))
                            }
                        }
                        .foregroundColor(doelScore == doel ? .white : .teal)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(doelScore == doel ? Color.teal : Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (2 tot 12)").font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers").font(.caption.bold()).foregroundColor(.teal)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(2...9, id: \.self) { n in
                    Button(action: { HapticManager.shared.light(); aantalSpelers = n }) {
                        Text("\(n)")
                            .font(.headline.bold())
                            .foregroundColor(aantalSpelers == n ? .white : .teal)
                            .frame(maxWidth: .infinity).padding(.vertical, 9)
                            .background(aantalSpelers == n ? Color.teal : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                    }
                }
            }
            .padding(.horizontal)

            if aantalSpelers >= 9 {
                Stepper("Grote groep: \(aantalSpelers) spelers", value: $aantalSpelers, in: 2...12)
                    .font(.subheadline)
                    .padding(.horizontal)
            }
        }
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Spelers").font(.headline)
                Spacer()
                let seating = scoreManager.fetchTafelschikking()
                if !seating.isEmpty {
                    Button(action: {
                        HapticManager.shared.light()
                        let count = min(12, max(2, seating.count))
                        aantalSpelers = count
                        for i in 0..<count {
                            spelers[i] = seating[i]
                        }
                    }) {
                        Label("Tafelschikking", systemImage: "person.3.sequence.fill")
                            .font(.caption.bold())
                            .foregroundColor(.green)
                    }
                }
                Button(action: { showStartspelerKiezer = true }) {
                    Label("Wie begint?", systemImage: "hand.tap.fill")
                        .font(.caption.bold())
                        .foregroundColor(.orange)
                }
            }
            .padding(.horizontal)

            SavedPlayersQuickChipsView(
                spelers: $spelers,
                aantalSpelers: aantalSpelers
            )

            VStack(spacing: 8) {
                ForEach(0..<aantalSpelers, id: \.self) { i in
                    HStack(spacing: 10) {
                        Text("\(i + 1).")
                            .font(.subheadline.bold())
                            .foregroundColor(.teal)
                            .frame(width: 24)
                        TextField("Speler \(i + 1)", text: $spelers[i])
                            .textFieldStyle(.roundedBorder)
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    private var rulesButton: some View {
        Button(action: { showRulesSheet = true }) {
            HStack(spacing: 8) {
                Image(systemName: "book.fill").foregroundColor(.teal)
                Text("Spelregels & Puntentelling Flip 7").font(.subheadline.bold()).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .padding(.horizontal)
        }
    }

    private var startButton: some View {
        Group {
            if playMode == .snelleEindscore {
                NavigationLink(
                    destination: SnelleEindscoreGameView(
                        gameName: "Flip 7",
                        spelers: activePlayerNames,
                        isLowestScoreWins: false
                    )
                ) {
                    startButtonLabel(title: "Start Snelle Eindscore")
                }
            } else {
                NavigationLink(
                    destination: Flip7GameView(
                        spelers: activePlayerNames,
                        doelScore: doelScore
                    )
                ) {
                    startButtonLabel(title: "Start Flip 7 (\(doelScore) pt)")
                }
            }
        }
        .padding(.horizontal)
    }

    private func startButtonLabel(title: String) -> some View {
        HStack {
            Image(systemName: "play.fill")
            Text(title).fontWeight(.bold)
        }
        .font(.headline)
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 15)
        .background(Color.teal)
        .cornerRadius(14)
        .shadow(color: Color.teal.opacity(0.3), radius: 5, x: 0, y: 3)
    }
}

// MARK: - Gameplay View

struct Flip7GameView: View {
    let spelers: [String]
    let doelScore: Int

    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var huidigeRonde: Int = 1
    @State private var totaalScores: [Int]
    @State private var drafts: [Flip7PlayerRoundDraft]
    @State private var selectedPlayerIdx: Int = 0
    @State private var inputStyle: Flip7InputStyle = .kaarten
    @State private var rondeHistorie: [Flip7RoundRecord] = []

    @State private var showHistorySheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""

    private let numberCards = Array(0...12)
    private let bonusModifiers = [2, 4, 6, 8, 10]

    init(spelers: [String], doelScore: Int = 200) {
        self.spelers = spelers
        self.doelScore = doelScore
        _totaalScores = State(initialValue: Array(repeating: 0, count: spelers.count))
        _drafts = State(initialValue: Array(repeating: Flip7PlayerRoundDraft(), count: spelers.count))
    }

    private var livePlayerScores: [(name: String, score: Int)] {
        spelers.indices.map { i in
            (spelers[i], totaalScores[i])
        }
    }

    private var roundTotalPreview: Int {
        drafts.reduce(0) { $0 + $1.score(usingDirectInput: inputStyle == .direct) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                roundHeaderBanner
                LiveGameLeadIndicatorView(playerScores: livePlayerScores, isLowestScoreWins: false)
                    .padding(.horizontal)

                playersStripSection
                inputModePicker
                selectedPlayerEntryCard
                finishRoundButton
            }
            .padding(.vertical, 10)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Flip 7")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 10) {
                    Button(action: { showRulesSheet = true }) {
                        Image(systemName: "book.circle").foregroundColor(.teal)
                    }
                    Button(action: { showHistorySheet = true }) {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(.teal)
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Image(systemName: "pencil.circle").foregroundColor(.teal)
                    }
                }
            }
        }
        .onAppear {
            restoreDraftIfMatching()
            saveDraft()
        }
        .sheet(isPresented: $showRulesSheet) { Flip7RulesSheet() }
        .sheet(isPresented: $showHistorySheet) { historySheetView }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: totaalScores,
                titel: "Flip 7 Stand Wijzigen",
                isLowestScoreWins: false
            ) { nieuweScores in
                totaalScores = nieuweScores
                saveDraft()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Flip 7",
                winnaarNaam: winnaarNaam,
                spelersNamen: spelers,
                scores: totaalScores,
                isLowestScoreWins: false,
                scoreProgression: scoreProgression,
                onReset: { resetGame() }
            )
        }
    }

    private var roundHeaderBanner: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ronde \(huidigeRonde)")
                    .font(.title2.bold())
                Text("Doel: \(doelScore) punten • Hoogste score wint")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
            Button(action: {
                beëindigSpelNu()
            }) {
                Text("Beëindig")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.orange.opacity(0.16))
                    .foregroundColor(.orange)
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal)
    }

    private var playersStripSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Tik op een speler om diens ronde in te vullen")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(spelers.indices, id: \.self) { idx in
                    let isSelected = idx == selectedPlayerIdx
                    let draft = drafts[idx]
                    let rScore = draft.score(usingDirectInput: inputStyle == .direct)
                    let projected = totaalScores[idx] + rScore
                    let progress = min(1.0, Double(projected) / Double(max(1, doelScore)))

                    Button(action: {
                        HapticManager.shared.light()
                        selectedPlayerIdx = idx
                    }) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                PlayerAvatarView(name: spelers[idx], size: 22)
                                Text(spelers[idx])
                                    .font(.subheadline.bold())
                                    .foregroundColor(.primary)
                                    .lineLimit(1)
                                Spacer()
                                if draft.isBust {
                                    Text("💥")
                                        .font(.caption)
                                } else if draft.isFlip7 && inputStyle == .kaarten {
                                    Text("7️⃣")
                                        .font(.caption)
                                }
                            }

                            HStack(alignment: .firstTextBaseline) {
                                Text("\(totaalScores[idx])")
                                    .font(.title2.bold())
                                    .foregroundColor(.primary)
                                if rScore > 0 {
                                    Text("+\(rScore)")
                                        .font(.caption.bold())
                                        .foregroundColor(.teal)
                                } else if draft.isBust {
                                    Text("Bust")
                                        .font(.caption2.bold())
                                        .foregroundColor(.red)
                                }
                                Spacer()
                                Text("\(projected)/\(doelScore)")
                                    .font(.caption2)
                                    .foregroundColor(projected >= doelScore ? .green : .secondary)
                            }

                            ProgressView(value: progress)
                                .tint(projected >= doelScore ? .green : .teal)
                        }
                        .padding(10)
                        .background(isSelected ? Color.teal.opacity(0.14) : Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(13)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13)
                                .stroke(isSelected ? Color.teal : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }

    private var inputModePicker: some View {
        Picker("Invoer", selection: $inputStyle) {
            ForEach(Flip7InputStyle.allCases) { style in
                Text(style.rawValue).tag(style)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
    }

    private var selectedPlayerEntryCard: some View {
        let idx = min(selectedPlayerIdx, max(0, spelers.count - 1))
        let playerName = spelers[idx]
        let draft = drafts[idx]
        let roundScore = draft.score(usingDirectInput: inputStyle == .direct)

        return VStack(alignment: .leading, spacing: 12) {
            // Speler header + Bust knop + Volgende knop
            HStack {
                HStack(spacing: 8) {
                    PlayerAvatarView(name: playerName, size: 28)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(playerName)
                            .font(.headline)
                        Text("Deze ronde: \(roundScore) pt")
                            .font(.caption.bold())
                            .foregroundColor(draft.isBust ? .red : .teal)
                    }
                }
                Spacer()

                Button(action: {
                    HapticManager.shared.medium()
                    drafts[idx].isBust.toggle()
                    if drafts[idx].isBust {
                        drafts[idx].selectedNumbers.removeAll()
                        drafts[idx].selectedModifiers.removeAll()
                        drafts[idx].hasTimesTwo = false
                        drafts[idx].directPoints = 0
                    }
                }) {
                    Label(draft.isBust ? "Bust ✓" : "Bust", systemImage: "flame.fill")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(draft.isBust ? Color.red : Color.red.opacity(0.14))
                        .foregroundColor(draft.isBust ? .white : .red)
                        .clipShape(Capsule())
                }

                if spelers.count > 1 {
                    Button(action: {
                        HapticManager.shared.light()
                        selectedPlayerIdx = (idx + 1) % spelers.count
                    }) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.title2)
                            .foregroundColor(.teal)
                    }
                }
            }

            // Formule-balk
            Text(draft.formulaDescription(usingDirectInput: inputStyle == .direct))
                .font(.caption.bold())
                .foregroundColor(draft.isFlip7 ? .orange : (draft.isBust ? .red : .secondary))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color(UIColor.tertiarySystemBackground))
                .cornerRadius(9)

            if inputStyle == .kaarten {
                // Cijferkaarten 0 t/m 12
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Cijferkaarten (0–12)")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                        Spacer()
                        Text("\(draft.selectedNumbers.count)/7 uniek")
                            .font(.caption.bold())
                            .foregroundColor(draft.isFlip7 ? .orange : .teal)
                    }

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                        ForEach(numberCards, id: \.self) { num in
                            let isOn = draft.selectedNumbers.contains(num)
                            Button(action: {
                                HapticManager.shared.light()
                                drafts[idx].isBust = false
                                if isOn {
                                    drafts[idx].selectedNumbers.remove(num)
                                } else {
                                    drafts[idx].selectedNumbers.insert(num)
                                }
                            }) {
                                Text("\(num)")
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(isOn ? Color.teal : Color(UIColor.tertiarySystemBackground))
                                    .foregroundColor(isOn ? .white : .primary)
                                    .cornerRadius(9)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                // Officiële Score Modifiers: ×2, +2, +4, +6, +8, +10
                VStack(alignment: .leading, spacing: 6) {
                    Text("Score Modifiers (×2 verdubbelt alleen cijfers!)")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)

                    HStack(spacing: 6) {
                        Button(action: {
                            HapticManager.shared.light()
                            drafts[idx].isBust = false
                            drafts[idx].hasTimesTwo.toggle()
                        }) {
                            Text("×2")
                                .font(.subheadline.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(draft.hasTimesTwo ? Color.orange : Color.orange.opacity(0.15))
                                .foregroundColor(draft.hasTimesTwo ? .white : .orange)
                                .cornerRadius(9)
                        }
                        .buttonStyle(.plain)

                        ForEach(bonusModifiers, id: \.self) { mod in
                            let isOn = draft.selectedModifiers.contains(mod)
                            Button(action: {
                                HapticManager.shared.light()
                                drafts[idx].isBust = false
                                if isOn {
                                    drafts[idx].selectedModifiers.remove(mod)
                                } else {
                                    drafts[idx].selectedModifiers.insert(mod)
                                }
                            }) {
                                Text("+\(mod)")
                                    .font(.caption.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 9)
                                    .background(isOn ? Color.purple : Color.purple.opacity(0.14))
                                    .foregroundColor(isOn ? .white : .purple)
                                    .cornerRadius(9)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if draft.isFlip7 {
                    HStack(spacing: 6) {
                        Text("🎉")
                        Text("FLIP 7 behaald! +15 bonuspunten automatisch opgeteld.")
                            .font(.caption.bold())
                            .foregroundColor(.orange)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.14))
                    .cornerRadius(10)
                }

                if !draft.selectedNumbers.isEmpty || !draft.selectedModifiers.isEmpty || draft.hasTimesTwo || draft.isBust {
                    Button(action: {
                        drafts[idx] = Flip7PlayerRoundDraft()
                    }) {
                        Label("Wis kaarten van \(playerName)", systemImage: "arrow.counterclockwise")
                            .font(.caption.bold())
                            .foregroundColor(.secondary)
                    }
                }
            } else {
                // Directe punten-invoer
                VStack(spacing: 10) {
                    HStack(spacing: 16) {
                        Button(action: {
                            drafts[idx].isBust = false
                            drafts[idx].directPoints = max(0, drafts[idx].directPoints - 5)
                        }) {
                            Text("-5")
                                .font(.headline.bold())
                                .frame(width: 48, height: 42)
                                .background(Color.red.opacity(0.15))
                                .foregroundColor(.red)
                                .cornerRadius(10)
                        }
                        Button(action: {
                            drafts[idx].isBust = false
                            drafts[idx].directPoints = max(0, drafts[idx].directPoints - 1)
                        }) {
                            Text("-1")
                                .font(.headline.bold())
                                .frame(width: 44, height: 42)
                                .background(Color.red.opacity(0.12))
                                .foregroundColor(.red)
                                .cornerRadius(10)
                        }

                        Text("\(draft.isBust ? 0 : draft.directPoints)")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .frame(minWidth: 64)

                        Button(action: {
                            drafts[idx].isBust = false
                            drafts[idx].directPoints += 1
                        }) {
                            Text("+1")
                                .font(.headline.bold())
                                .frame(width: 44, height: 42)
                                .background(Color.teal.opacity(0.15))
                                .foregroundColor(.teal)
                                .cornerRadius(10)
                        }
                        Button(action: {
                            drafts[idx].isBust = false
                            drafts[idx].directPoints += 5
                        }) {
                            Text("+5")
                                .font(.headline.bold())
                                .frame(width: 48, height: 42)
                                .background(Color.teal.opacity(0.20))
                                .foregroundColor(.teal)
                                .cornerRadius(10)
                        }
                    }
                    .frame(maxWidth: .infinity)

                    HStack(spacing: 8) {
                        ForEach([10, 15, 20, 25], id: \.self) { delta in
                            Button("+\(delta)") {
                                HapticManager.shared.light()
                                drafts[idx].isBust = false
                                drafts[idx].directPoints += delta
                            }
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(Color.teal.opacity(0.14))
                            .foregroundColor(.teal)
                            .cornerRadius(9)
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private var finishRoundButton: some View {
        Button(action: {
            voltooiRonde()
        }) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                Text("Ronde \(huidigeRonde) opslaan (+\(roundTotalPreview) pt totaal)")
                    .fontWeight(.bold)
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Color.teal)
            .cornerRadius(14)
            .shadow(color: Color.teal.opacity(0.3), radius: 5, x: 0, y: 3)
        }
        .padding(.horizontal)
    }

    // MARK: - Spel-logica

    private func voltooiRonde() {
        HapticManager.shared.medium()
        let useDirect = inputStyle == .direct
        let scoresThisRound = drafts.map { $0.score(usingDirectInput: useDirect) }
        var busted = Set<Int>()
        var flipped7 = Set<Int>()

        for i in spelers.indices {
            totaalScores[i] += scoresThisRound[i]
            if drafts[i].isBust { busted.insert(i) }
            if drafts[i].isFlip7 && !useDirect { flipped7.insert(i) }
        }

        rondeHistorie.append(
            Flip7RoundRecord(
                id: huidigeRonde,
                roundScores: scoresThisRound,
                bustedIndices: busted,
                flip7Indices: flipped7
            )
        )

        // Controleer of iemand >= doelScore (standaard 200 pt) heeft bereikt
        if totaalScores.contains(where: { $0 >= doelScore }) {
            beëindigSpelNu()
            return
        }

        huidigeRonde += 1
        drafts = Array(repeating: Flip7PlayerRoundDraft(), count: spelers.count)
        selectedPlayerIdx = 0
        saveDraft()
    }

    private func beëindigSpelNu() {
        let bestScore = totaalScores.max() ?? 0
        let winIdx = totaalScores.firstIndex(of: bestScore) ?? 0
        winnaarNaam = spelers[winIdx]

        let detailed = spelers.indices.map { i in
            (name: spelers[i], score: totaalScores[i])
        }
        scoreManager.saveGame(
            gameName: "Flip 7",
            playerScores: detailed,
            winnerName: winnaarNaam,
            scoreProgression: scoreProgression
        )
        ActiveGameManager.shared.clearActiveGame()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        showWinnaarView = true
    }

    private func resetGame() {
        huidigeRonde = 1
        totaalScores = Array(repeating: 0, count: spelers.count)
        drafts = Array(repeating: Flip7PlayerRoundDraft(), count: spelers.count)
        rondeHistorie = []
        selectedPlayerIdx = 0
        showWinnaarView = false
        saveDraft()
    }

    private var scoreProgression: [RoundScoreDataPoint] {
        var pts: [RoundScoreDataPoint] = []
        for name in spelers {
            pts.append(RoundScoreDataPoint(round: 0, playerName: name, cumulativeScore: 0))
        }
        var running = Array(repeating: 0, count: spelers.count)
        for rec in rondeHistorie {
            for i in spelers.indices {
                running[i] += (rec.roundScores.indices.contains(i) ? rec.roundScores[i] : 0)
                pts.append(RoundScoreDataPoint(round: rec.id, playerName: spelers[i], cumulativeScore: running[i]))
            }
        }
        return pts
    }

    private func saveDraft() {
        let bestIdx = totaalScores.indices.max(by: { totaalScores[$0] < totaalScores[$1] }) ?? 0
        let leader = spelers.indices.contains(bestIdx) ? spelers[bestIdx] : "-"
        let leaderScore = totaalScores.indices.contains(bestIdx) ? totaalScores[bestIdx] : 0
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Flip 7",
            playerNames: spelers,
            currentRound: huidigeRonde,
            summary: "Ronde \(huidigeRonde) • Doel \(doelScore) pt • Leider: \(leader) (\(leaderScore) pt)",
            state: [
                "huidigeRonde": "\(huidigeRonde)",
                "doelScore": "\(doelScore)",
                "totaalScores": totaalScores.map(String.init).joined(separator: ",")
            ]
        )
    }

    private func restoreDraftIfMatching() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Flip 7",
              draft.playerNames == spelers else { return }
        if let r = Int(draft.stateData["huidigeRonde"] ?? "") {
            huidigeRonde = max(1, r)
        }
        if let rawScores = draft.stateData["totaalScores"] {
            let parsed = rawScores.split(separator: ",").compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            if parsed.count == spelers.count {
                totaalScores = parsed
            }
        }
    }

    private var historySheetView: some View {
        NavigationStack {
            List {
                if rondeHistorie.isEmpty {
                    Text("Nog geen rondes opgeslagen.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(rondeHistorie.reversed()) { rec in
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Ronde \(rec.id)")
                                .font(.headline)
                            ForEach(spelers.indices, id: \.self) { i in
                                HStack {
                                    Text(spelers[i])
                                    if rec.bustedIndices.contains(i) {
                                        Text("💥 Bust").font(.caption).foregroundColor(.red)
                                    }
                                    if rec.flip7Indices.contains(i) {
                                        Text("🎉 Flip 7!").font(.caption).foregroundColor(.orange)
                                    }
                                    Spacer()
                                    Text("+\(rec.roundScores[i]) pt")
                                        .fontWeight(.bold)
                                        .foregroundColor(.teal)
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Rondehistorie Flip 7")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sluiten") { showHistorySheet = false }
                }
            }
        }
    }
}

// MARK: - Spelregels Sheet

struct Flip7RulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ruleCard(
                        title: "Doel van het spel",
                        body: "Draai kaarten om zonder ooit twee keer dezelfde cijferkaart te krijgen. Stop op tijd om je punten veilig te stellen! De eerste speler met 200 punten (of de hoogste score in die eindronde) wint."
                    )
                    ruleCard(
                        title: "Officiële puntentelling (exacte volgorde)",
                        body: "1. Tel al je unieke cijferkaarten (0 t/m 12) bij elkaar op.\n2. Heb je ×2? Verdubbel UITSLUITEND de som van je cijferkaarten.\n3. Tel daarna je bonuskaarten (+2, +4, +6, +8, +10) erbij op.\n4. 7 unieke cijferkaarten = FLIP 7! De ronde eindigt direct en je krijgt +15 bonuspunten."
                    )
                    ruleCard(
                        title: "Actiekaarten",
                        body: "• Freeze: Wijs een actieve speler aan — die moet direct stoppen en zijn huidige kaarten banken.\n• Flip Three: Wijs een speler aan — die moet direct 3 kaarten omdraaien.\n• Second Chance: Bewaar als schild; trek je een dubbele cijferkaart, leg beide af in plaats van bust te gaan!"
                    )
                    ruleCard(
                        title: "Bust (dubbele cijferkaart)",
                        body: "Krijg je een cijferkaart die al voor je ligt (en heb je geen Second Chance)? Dan ga je Bust en scoor je 0 punten deze ronde — ook eventuele modifiers tellen dan niet mee."
                    )
                }
                .padding()
            }
            .navigationTitle("Flip 7 Regels")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }

    private func ruleCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline).foregroundColor(.teal)
            Text(body).font(.subheadline).foregroundColor(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}
