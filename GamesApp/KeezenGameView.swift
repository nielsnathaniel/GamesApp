import SwiftUI

struct KeezenGameView: View {
    let spelers: [String]
    let isTeamMode: Bool
    let pionnenPerSpeler: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    @ObservedObject private var hapticManager = HapticManager.shared
    @Environment(\.dismiss) private var dismiss

    // Spelstatistieken & Voortgang
    @State private var pionnenBinnen: [Int]
    @State private var pionnenGeslagen: [Int]
    @State private var huidigeCyclus: Int = 1
    @State private var huidigeDeelrondeInCyclus: Int = 1 // 1: 5 kaarten, 2: 4 kaarten, 3: 4 kaarten
    @State private var delerIndex: Int = 0
    @State private var toonRuilAlert: Bool = true

    // UI States
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var winnendTeamIndex: Int? = nil
    @State private var showResetDialog: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var geselecteerdeTab: Int = 0 // 0: Bord & Spelers, 1: Kaartengids

    init(
        spelers: [String],
        isTeamMode: Bool = true,
        pionnenPerSpeler: Int = 4
    ) {
        self.spelers = spelers
        self.isTeamMode = isTeamMode
        self.pionnenPerSpeler = pionnenPerSpeler
        _pionnenBinnen = State(initialValue: Array(repeating: 0, count: spelers.count))
        _pionnenGeslagen = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var kaartenDezeDeelronde: Int {
        switch huidigeDeelrondeInCyclus {
        case 1: return 5
        case 2: return 4
        default: return 4
        }
    }

    // Teams logica
    private var aantalTeams: Int {
        if !isTeamMode { return spelers.count }
        if spelers.count == 4 { return 2 }
        if spelers.count == 6 { return 3 }
        return max(1, spelers.count / 2)
    }

    private func teamIndexForPlayer(_ playerIndex: Int) -> Int {
        if !isTeamMode { return playerIndex }
        if spelers.count == 4 {
            return playerIndex % 2 == 0 ? 0 : 1
        } else if spelers.count == 6 {
            return playerIndex % 3
        }
        return playerIndex % 2
    }

    private func playerIndicesForTeam(_ teamIndex: Int) -> [Int] {
        if !isTeamMode { return [teamIndex] }
        return (0..<spelers.count).filter { teamIndexForPlayer($0) == teamIndex }
    }

    private func teamNaam(_ teamIndex: Int) -> String {
        if !isTeamMode { return spelers[safe: teamIndex] ?? "Speler \(teamIndex + 1)" }
        let members = playerIndicesForTeam(teamIndex).map { spelers[safe: $0] ?? "Speler \($0 + 1)" }
        return "Team \(teamIndex + 1) (\(members.joined(separator: " & ")))"
    }

    private func teamKleur(_ teamIndex: Int) -> Color {
        switch teamIndex {
        case 0: return .blue
        case 1: return .orange
        case 2: return .green
        default: return .purple
        }
    }

    private func teamPionnenBinnen(_ teamIndex: Int) -> Int {
        let indices = playerIndicesForTeam(teamIndex)
        return indices.reduce(0) { $0 + (pionnenBinnen[safe: $1] ?? 0) }
    }

    private func teamPionnenDoel(_ teamIndex: Int) -> Int {
        let count = playerIndicesForTeam(teamIndex).count
        return count * pionnenPerSpeler
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header & Deelronde Tracker
                deelrondeHeaderCard

                // Kaarten ruil banner (bij teams)
                if isTeamMode && toonRuilAlert {
                    ruilBannerView
                }

                // Tab Kiezer (Spelbord / Pionnen vs Kaarten Cheat Sheet)
                Picker("Tab", selection: $geselecteerdeTab) {
                    Text("Bord & Pionnen").tag(0)
                    Text("Kaartengids").tag(1)
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)

                if geselecteerdeTab == 0 {
                    // Teams overzicht / Pionnen per speler
                    if isTeamMode {
                        teamsOverzichtSection
                    }

                    // Spelers Kaarten met Pionnen Binnen en Sla-teller
                    spelersLijstSection
                } else {
                    // Kaartengids Quick Reference
                    KeezenQuickCardGuideView()
                        .padding(.horizontal)
                }

                // Spel Voltooien Knop
                Button(action: {
                    beoordeelWinnaar(handmatig: true)
                }) {
                    HStack {
                        Image(systemName: "flag.checkered")
                        Text("Spel Afronden")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.indigo)
                    .cornerRadius(12)
                    .shadow(color: Color.indigo.opacity(0.3), radius: 4, x: 0, y: 2)
                }
                .padding(.horizontal)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Keezen")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(action: { showRulesSheet = true }) {
                        Label("Spelregels & Kaarten", systemImage: "questionmark.circle")
                    }
                    Button(action: { showPuntenWijzigenSheet = true }) {
                        Label("Pionnen Handmatig Aanpassen", systemImage: "pencil")
                    }
                    Button(role: .destructive, action: { showResetDialog = true }) {
                        Label("Spel Resetten", systemImage: "arrow.counterclockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.indigo)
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
            Text("Alle pionnen, deelrondes en geslagen tellers worden gewist.")
        }
        .sheet(isPresented: $showRulesSheet) {
            KeezenRulesSheet()
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: spelers,
                huidigeScores: pionnenBinnen,
                titel: "Pionnen Binnen Aanpassen",
                subtitel: "Pas het aantal pionnen dat al veilig in het honk staat handmatig aan.",
                isLowestScoreWins: false
            ) { nieuweScores in
                for i in 0..<spelers.count {
                    if i < nieuweScores.count {
                        pionnenBinnen[i] = max(0, min(pionnenPerSpeler, nieuweScores[i]))
                    }
                }
                checkAutoWinnaar()
                saveActiveSession()
            }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                winnaar: winnaarNaam,
                scores: winnaarScoresSummary,
                isLowestScoreWins: false,
                gameName: "Keezen",
                onNieuwSpel: {
                    resetGame()
                    showWinnaarView = false
                },
                onSluiten: {
                    showWinnaarView = false
                    ActiveGameManager.shared.clearActiveGame()
                    dismiss()
                }
            )
        }
    }

    // MARK: - Deelronde Header
    private var deelrondeHeaderCard: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DEELRONDE \(huidigeDeelrondeInCyclus) / 3 • CYCLUS \(huidigeCyclus)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.indigo)

                    Text("\(kaartenDezeDeelronde) kaarten per speler")
                        .font(.title2)
                        .fontWeight(.bold)
                }

                Spacer()

                // Deler Badge
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Deler aan beurt:")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text(spelers[safe: delerIndex] ?? "Speler 1")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.indigo.opacity(0.12))
                .cornerRadius(8)
            }

            // Voortgang van de cyclus
            HStack(spacing: 6) {
                ForEach(1...3, id: \.self) { ronde in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(ronde <= huidigeDeelrondeInCyclus ? Color.indigo : Color.secondary.opacity(0.2))
                            .frame(height: 6)
                        Text(ronde == 1 ? "5 krt" : "4 krt")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(ronde == huidigeDeelrondeInCyclus ? .indigo : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            // Volgende Deelronde knop
            Button(action: volgendeDeelronde) {
                HStack {
                    Image(systemName: "forward.fill")
                    Text(huidigeDeelrondeInCyclus < 3 ? "Volgende Deelronde (\(huidigeDeelrondeInCyclus == 1 ? "4" : "4") kaarten)" : "Nieuwe Cyclus Schudden (5 kaarten)")
                }
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.indigo)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.indigo.opacity(0.12))
                .cornerRadius(10)
            }
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Ruil Banner
    private var ruilBannerView: some View {
        HStack(spacing: 12) {
            Image(systemName: "arrow.triangle.2.circlepath")
                .font(.title2)
                .foregroundColor(.white)
                .frame(width: 36, height: 36)
                .background(Color.indigo)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text("Kaarten Ruilen!")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                Text("Ruil nu gelijktijdig 1 kaart 'blind' met je teamgenoot.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: {
                withAnimation { toonRuilAlert = false }
            }) {
                Text("Geruild")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.indigo)
                    .clipShape(Capsule())
            }
        }
        .padding(12)
        .background(Color.indigo.opacity(0.12))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.indigo.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal)
    }

    // MARK: - Teams Overzicht Section
    private var teamsOverzichtSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Teamstand (Totaal Pionnen Binnen)")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 8) {
                ForEach(0..<aantalTeams, id: \.self) { teamIdx in
                    let score = teamPionnenBinnen(teamIdx)
                    let doel = teamPionnenDoel(teamIdx)
                    let kleur = teamKleur(teamIdx)

                    VStack(spacing: 6) {
                        HStack {
                            Circle()
                                .fill(kleur)
                                .frame(width: 12, height: 12)

                            Text(teamNaam(teamIdx))
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)

                            Spacer()

                            Text("\(score) / \(doel)")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(kleur)

                            if score >= doel {
                                Text("🏆 WINNAAR!")
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.green)
                                    .clipShape(Capsule())
                            }
                        }

                        // Progress Bar
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color.secondary.opacity(0.2))
                                    .frame(height: 8)

                                RoundedRectangle(cornerRadius: 4)
                                    .fill(kleur)
                                    .frame(width: max(0, min(geo.size.width, geo.size.width * CGFloat(score) / CGFloat(max(1, doel)))), height: 8)
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }
            }
        }
    }

    // MARK: - Spelers Lijst Section
    private var spelersLijstSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Pionnen & Acties per Speler")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 12) {
                ForEach(0..<spelers.count, id: \.self) { index in
                    spelerCardView(index: index)
                }
            }
            .padding(.horizontal)
        }
    }

    @ViewBuilder
    private func spelerCardView(index: Int) -> some View {
        let teamIdx = teamIndexForPlayer(index)
        let kleur = isTeamMode ? teamKleur(teamIdx) : .indigo
        let binnen = pionnenBinnen[safe: index] ?? 0
        let geslagen = pionnenGeslagen[safe: index] ?? 0
        let isKlaar = binnen >= pionnenPerSpeler

        VStack(spacing: 12) {
            HStack(spacing: 12) {
                // Team Badge of Spelers Icoon
                ZStack {
                    Circle()
                        .fill(kleur.opacity(0.15))
                        .frame(width: 44, height: 44)

                    if isTeamMode {
                        Text("T\(teamIdx + 1)")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(kleur)
                    } else {
                        Image(systemName: "person.fill")
                            .foregroundColor(kleur)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(spelers[safe: index] ?? "Speler \(index + 1)")
                            .font(.headline)
                            .foregroundColor(.primary)

                        if index == delerIndex {
                            Text("DELER")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.indigo)
                                .clipShape(Capsule())
                        }
                    }

                    if isKlaar {
                        Text("🎉 Alle pionnen binnen! Helpt teamgenoot.")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                    } else {
                        Text("\(binnen) van \(pionnenPerSpeler) pionnen veilig in honk")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Grote teller
                Text("\(binnen)/\(pionnenPerSpeler)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(isKlaar ? .green : kleur)
            }

            // Visuele Pionnen Cirkels
            HStack(spacing: 10) {
                ForEach(0..<pionnenPerSpeler, id: \.self) { pionIdx in
                    let isBinnen = pionIdx < binnen
                    ZStack {
                        Circle()
                            .fill(isBinnen ? kleur : Color.clear)
                            .frame(width: 32, height: 32)
                            .overlay(
                                Circle()
                                    .stroke(kleur, lineWidth: 2)
                            )

                        if isBinnen {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        } else {
                            Text("\(pionIdx + 1)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.secondary)
                        }
                    }
                    .onTapGesture {
                        togglePion(playerIndex: index, targetCount: pionIdx + 1)
                    }
                }

                Spacer()

                // Snelle +/- knoppen voor pion binnen
                HStack(spacing: 8) {
                    Button(action: {
                        decrementPion(playerIndex: index)
                    }) {
                        Image(systemName: "minus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color(UIColor.tertiarySystemFill))
                            .clipShape(Circle())
                    }
                    .disabled(binnen <= 0)

                    Button(action: {
                        incrementPion(playerIndex: index)
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Binnen")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(isKlaar ? Color.secondary : kleur)
                        .cornerRadius(8)
                    }
                    .disabled(isKlaar)
                }
            }

            Divider()

            // Sla-teller (Keez! Sla van bord)
            HStack {
                HStack(spacing: 4) {
                    Text("💥")
                    Text("Pionnen geslagen:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(geslagen)")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                }

                Spacer()

                Button(action: {
                    incrementSla(playerIndex: index)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "bolt.fill")
                        Text("+1 Geslagen")
                    }
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.12))
                    .cornerRadius(6)
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isKlaar ? Color.green.opacity(0.4) : Color.clear, lineWidth: 1.5)
        )
    }

    // MARK: - Acties
    private func incrementPion(playerIndex: Int) {
        guard playerIndex < pionnenBinnen.count else { return }
        if pionnenBinnen[playerIndex] < pionnenPerSpeler {
            pionnenBinnen[playerIndex] += 1
            hapticManager.playImpact(.heavy)
            soundManager.playSuccess()
            checkAutoWinnaar()
            saveActiveSession()
        }
    }

    private func decrementPion(playerIndex: Int) {
        guard playerIndex < pionnenBinnen.count else { return }
        if pionnenBinnen[playerIndex] > 0 {
            pionnenBinnen[playerIndex] -= 1
            hapticManager.playImpact(.light)
            saveActiveSession()
        }
    }

    private func togglePion(playerIndex: Int, targetCount: Int) {
        guard playerIndex < pionnenBinnen.count else { return }
        if pionnenBinnen[playerIndex] == targetCount {
            pionnenBinnen[playerIndex] = targetCount - 1
        } else {
            pionnenBinnen[playerIndex] = min(pionnenPerSpeler, targetCount)
        }
        hapticManager.playImpact(.medium)
        checkAutoWinnaar()
        saveActiveSession()
    }

    private func incrementSla(playerIndex: Int) {
        guard playerIndex < pionnenGeslagen.count else { return }
        pionnenGeslagen[playerIndex] += 1
        hapticManager.playImpact(.rigid)
        soundManager.playTick()
        saveActiveSession()
    }

    private func volgendeDeelronde() {
        hapticManager.playImpact(.medium)
        soundManager.playSuccess()

        if huidigeDeelrondeInCyclus < 3 {
            huidigeDeelrondeInCyclus += 1
        } else {
            huidigeDeelrondeInCyclus = 1
            huidigeCyclus += 1
        }

        // Schuif deler door
        delerIndex = (delerIndex + 1) % max(1, spelers.count)
        toonRuilAlert = true

        saveActiveSession()
    }

    private func checkAutoWinnaar() {
        if isTeamMode {
            for teamIdx in 0..<aantalTeams {
                if teamPionnenBinnen(teamIdx) >= teamPionnenDoel(teamIdx) {
                    beoordeelWinnaar(handmatig: false, teamIndex: teamIdx)
                    return
                }
            }
        } else {
            for (idx, score) in pionnenBinnen.enumerated() {
                if score >= pionnenPerSpeler {
                    beoordeelWinnaar(handmatig: false, playerIndex: idx)
                    return
                }
            }
        }
    }

    private func beoordeelWinnaar(handmatig: Bool, teamIndex: Int? = nil, playerIndex: Int? = nil) {
        if isTeamMode {
            let targetTeamIdx: Int
            if let t = teamIndex {
                targetTeamIdx = t
            } else {
                // Hoogste scorende team
                var maxScore = -1
                var bestTeam = 0
                for t in 0..<aantalTeams {
                    let s = teamPionnenBinnen(t)
                    if s > maxScore {
                        maxScore = s
                        bestTeam = t
                    }
                }
                targetTeamIdx = bestTeam
            }
            winnendTeamIndex = targetTeamIdx
            winnaarNaam = teamNaam(targetTeamIdx)
        } else {
            let targetIdx: Int
            if let p = playerIndex {
                targetIdx = p
            } else {
                let maxScore = pionnenBinnen.max() ?? 0
                targetIdx = pionnenBinnen.firstIndex(of: maxScore) ?? 0
            }
            winnaarNaam = spelers[safe: targetIdx] ?? "Speler \(targetIdx + 1)"
        }

        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()
        saveGameResults()
        showWinnaarView = true
    }

    private var winnaarScoresSummary: [PlayerScore] {
        if isTeamMode {
            return (0..<aantalTeams).map { tIdx in
                PlayerScore(
                    playerName: teamNaam(tIdx),
                    score: teamPionnenBinnen(tIdx),
                    isWinner: tIdx == (winnendTeamIndex ?? 0)
                )
            }
        } else {
            return spelers.indices.map { i in
                PlayerScore(
                    playerName: spelers[i],
                    score: pionnenBinnen[safe: i] ?? 0,
                    isWinner: spelers[i] == winnaarNaam
                )
            }
        }
    }

    private func saveGameResults() {
        if isTeamMode {
            let teamData = (0..<aantalTeams).map { tIdx in
                (
                    teamName: "Team \(tIdx + 1)",
                    playerNames: playerIndicesForTeam(tIdx).map { spelers[safe: $0] ?? "Speler \($0 + 1)" },
                    score: teamPionnenBinnen(tIdx),
                    isWinner: tIdx == (winnendTeamIndex ?? 0)
                )
            }
            scoreManager.saveTeamGame(gameName: "Keezen", teams: teamData)
        } else {
            let scoresData = spelers.indices.map { i in
                (name: spelers[i], score: pionnenBinnen[safe: i] ?? 0)
            }
            scoreManager.saveGame(gameName: "Keezen", playerScores: scoresData, winnerName: winnaarNaam)
        }
    }

    private func resetGame() {
        pionnenBinnen = Array(repeating: 0, count: spelers.count)
        pionnenGeslagen = Array(repeating: 0, count: spelers.count)
        huidigeCyclus = 1
        huidigeDeelrondeInCyclus = 1
        delerIndex = 0
        toonRuilAlert = true
        ActiveGameManager.shared.clearActiveGame()
    }

    // MARK: - Active Game Draft
    private func saveActiveSession() {
        let summary = isTeamMode ?
            "Cyclus \(huidigeCyclus) - Ronde \(huidigeDeelrondeInCyclus) • Team 1: \(teamPionnenBinnen(0))/\(teamPionnenDoel(0))" :
            "Cyclus \(huidigeCyclus) - Ronde \(huidigeDeelrondeInCyclus)"

        var state: [String: String] = [
            "isTeamMode": isTeamMode ? "1" : "0",
            "pionnenPerSpeler": "\(pionnenPerSpeler)",
            "huidigeCyclus": "\(huidigeCyclus)",
            "huidigeDeelrondeInCyclus": "\(huidigeDeelrondeInCyclus)",
            "delerIndex": "\(delerIndex)",
            "pionnenBinnen": pionnenBinnen.map { String($0) }.joined(separator: ","),
            "pionnenGeslagen": pionnenGeslagen.map { String($0) }.joined(separator: ",")
        ]

        ActiveGameManager.shared.saveActiveGame(
            gameName: "Keezen",
            playerNames: spelers,
            currentRound: huidigeCyclus,
            summary: summary,
            state: state
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Keezen",
              draft.playerNames == spelers else { return }

        if let c = draft.stateData["huidigeCyclus"], let cInt = Int(c) {
            huidigeCyclus = cInt
        }
        if let d = draft.stateData["huidigeDeelrondeInCyclus"], let dInt = Int(d) {
            huidigeDeelrondeInCyclus = dInt
        }
        if let del = draft.stateData["delerIndex"], let delInt = Int(del) {
            delerIndex = delInt
        }
        if let pb = draft.stateData["pionnenBinnen"] {
            let items = pb.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                pionnenBinnen = items
            }
        }
        if let ps = draft.stateData["pionnenGeslagen"] {
            let items = ps.split(separator: ",").compactMap { Int($0) }
            if items.count == spelers.count {
                pionnenGeslagen = items
            }
        }
    }
}

// MARK: - Quick Card Guide View
struct KeezenQuickCardGuideView: View {
    struct CardRow: Identifiable {
        let id = UUID()
        let card: String
        let title: String
        let action: String
        let color: Color
        let isSpecial: Bool
    }

    private let cards: [CardRow] = [
        CardRow(card: "A", title: "Aas", action: "Pion opstarten OF 1 stap vooruit", color: .yellow, isSpecial: true),
        CardRow(card: "K", title: "Heer (Koning)", action: "Pion opstarten (veilig op startveld)", color: .orange, isSpecial: true),
        CardRow(card: "Q", title: "Vrouw", action: "12 stappen vooruit", color: .purple, isSpecial: false),
        CardRow(card: "J", title: "Boer", action: "VERPLICHT 2 pionnen van plek ruilen", color: .red, isSpecial: true),
        CardRow(card: "10", title: "10", action: "10 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "9", title: "9", action: "9 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "8", title: "8", action: "8 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "7", title: "7", action: "7 stappen VERDELEN over 2 pionnen", color: .green, isSpecial: true),
        CardRow(card: "6", title: "6", action: "6 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "5", title: "5", action: "5 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "4", title: "4", action: "4 stappen ACHTERUIT! (afsnijden naar honk)", color: .indigo, isSpecial: true),
        CardRow(card: "3", title: "3", action: "3 stappen vooruit", color: .blue, isSpecial: false),
        CardRow(card: "2", title: "2", action: "2 stappen vooruit", color: .blue, isSpecial: false)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Kaarten Betekenis & Acties")
                .font(.headline)

            VStack(spacing: 6) {
                ForEach(cards) { item in
                    HStack(spacing: 12) {
                        Text(item.card)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(item.color)
                            .frame(width: 36, height: 32)
                            .background(item.color.opacity(0.15))
                            .cornerRadius(6)

                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.title)
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)

                            Text(item.action)
                                .font(.caption)
                                .foregroundColor(item.isSpecial ? item.color : .secondary)
                                .fontWeight(item.isSpecial ? .semibold : .regular)
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .cornerRadius(10)
                }
            }
        }
    }
}
