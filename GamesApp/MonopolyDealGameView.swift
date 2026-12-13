import SwiftUI

struct MonopolyDealPropertySet: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let neededCards: Int
    let color: Color

    static let allSets: [MonopolyDealPropertySet] = [
        MonopolyDealPropertySet(id: "bruin", name: "Bruin", shortName: "Bruin (2)", neededCards: 2, color: Color(red: 0.55, green: 0.34, blue: 0.20)),
        MonopolyDealPropertySet(id: "lichtblauw", name: "Lichtblauw", shortName: "Lichtbl. (3)", neededCards: 3, color: Color(red: 0.33, green: 0.72, blue: 0.94)),
        MonopolyDealPropertySet(id: "roze", name: "Roze", shortName: "Roze (3)", neededCards: 3, color: Color(red: 0.85, green: 0.25, blue: 0.58)),
        MonopolyDealPropertySet(id: "oranje", name: "Oranje", shortName: "Oranje (3)", neededCards: 3, color: Color.orange),
        MonopolyDealPropertySet(id: "rood", name: "Rood", shortName: "Rood (3)", neededCards: 3, color: Color.red),
        MonopolyDealPropertySet(id: "geel", name: "Geel", shortName: "Geel (3)", neededCards: 3, color: Color(red: 0.88, green: 0.72, blue: 0.05)),
        MonopolyDealPropertySet(id: "groen", name: "Groen", shortName: "Groen (3)", neededCards: 3, color: Color(red: 0.12, green: 0.62, blue: 0.32)),
        MonopolyDealPropertySet(id: "donkerblauw", name: "Donkerblauw", shortName: "Blauw (2)", neededCards: 2, color: Color(red: 0.10, green: 0.28, blue: 0.75)),
        MonopolyDealPropertySet(id: "station", name: "Stations", shortName: "Station (4)", neededCards: 4, color: Color(red: 0.25, green: 0.27, blue: 0.32)),
        MonopolyDealPropertySet(id: "nuts", name: "Nutsbedrijven", shortName: "Nuts (2)", neededCards: 2, color: Color.teal)
    ]
}

struct MonopolyDealGameView: View {
    let spelers: [String]
    let spelModus: MonopolyDealModus
    let doelPotjes: Int

    @ObservedObject private var scoreManager = ScoreManager.shared
    private let soundManager = SoundManager.shared
    private let hapticManager = HapticManager.shared

    // Per speler de IDs van complete stratensets in het huidige potje
    @State private var completeSets: [Set<String>]
    // Gewonnen potjes per speler (voor Serie-modus)
    @State private var gewonnenPotjes: [Int]
    @State private var huidigPotje: Int = 1

    // Beurt- & 3-kaarten-teller
    @State private var actieveSpelerIndex: Int = 0
    @State private var gespeeldeKaartenInBeurt: Int = 0

    // Progressie voor Serie-grafiek
    @State private var serieProgressie: [RoundScoreDataPoint] = []

    // Sheets & Alerts
    @State private var showRulesSheet: Bool = false
    @State private var showResetAlert: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarNaam: String = ""
    @State private var dealBreakerTargetPlayer: Int? = nil
    @State private var showDealBreakerSheet: Bool = false

    init(spelers: [String], spelModus: MonopolyDealModus = .enkelPotje, doelPotjes: Int = 3) {
        self.spelers = spelers
        self.spelModus = spelModus
        self.doelPotjes = doelPotjes
        _completeSets = State(initialValue: Array(repeating: Set<String>(), count: spelers.count))
        _gewonnenPotjes = State(initialValue: Array(repeating: 0, count: spelers.count))
    }

    private var spelerMetDrieSets: Int? {
        completeSets.indices.first { completeSets[$0].count >= 3 }
    }

    private var eindScoresVoorWinnaar: [(name: String, score: Int)] {
        spelers.indices.map { i in
            let s = spelModus == .serie ? (gewonnenPotjes[safe: i] ?? 0) : (completeSets[safe: i]?.count ?? 0)
            return (name: spelers[i], score: s)
        }.sorted { $0.score > $1.score }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 1. Beurt- & 3-kaarten-tracker
                beurtTrackerCard

                // 2. Winnaar-banner zodra iemand 3 complete sets heeft
                if let winIdx = spelerMetDrieSets, let naam = spelers[safe: winIdx] {
                    winBannerCard(playerIndex: winIdx, playerName: naam)
                }

                // 3. Spelers & Complete Stratensets
                VStack(spacing: 12) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        playerSetCard(index: idx)
                    }
                }
                .padding(.horizontal)

                // 4. Snelle Acties (Deal Breaker & Handmatig Winnaar Kiezen)
                if spelModus == .serie && gewonnenPotjes.contains(where: { $0 > 0 }) {
                    Button(action: {
                        rondSerieAf()
                    }) {
                        HStack {
                            Image(systemName: "flag.checkered")
                            Text("Serie nu afronden & opslaan")
                                .fontWeight(.semibold)
                        }
                        .font(.subheadline)
                        .foregroundColor(.green)
                        .frame(maxWidth: .infinity)
                        .padding(12)
                        .background(Color.green.opacity(0.12))
                        .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Monopoly Deal")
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
            if serieProgressie.isEmpty && spelModus == .serie {
                serieProgressie = spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
            }
        }
        .alert("Spel opnieuw starten?", isPresented: $showResetAlert) {
            Button("Annuleren", role: .cancel) {}
            Button("Opnieuw", role: .destructive) {
                resetGame()
            }
        } message: {
            Text("Alle complete sets en tussenstanden worden gereset.")
        }
        .sheet(isPresented: $showRulesSheet) {
            MonopolyDealRulesSheet()
        }
        .sheet(isPresented: $showDealBreakerSheet) {
            if let thiefIdx = dealBreakerTargetPlayer {
                dealBreakerSheet(thiefIndex: thiefIdx)
            }
        }
        .sheet(isPresented: $showWinnaarView) {
            WinnaarView(
                gameName: "Monopoly Deal",
                winnaarNaam: winnaarNaam,
                spelersNamen: eindScoresVoorWinnaar.map { $0.name },
                scores: eindScoresVoorWinnaar.map { $0.score },
                isLowestScoreWins: false,
                scoreProgression: spelModus == .serie ? serieProgressie : nil,
                onReset: {
                    resetGame()
                    showWinnaarView = false
                }
            )
        }
    }

    // MARK: - Beurt & 3-Kaarten Tracker
    private var beurtTrackerCard: some View {
        let activeName = spelers[safe: actieveSpelerIndex] ?? "Speler 1"

        return VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(spelModus == .serie ? "POTJE \(huidigPotje) • DOEL: \(doelPotjes) ZEGES" : "MONOPOLY DEAL • EERSTE TOT 3 SETS")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)

                    HStack(spacing: 6) {
                        Text("Aan de beurt:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(activeName)
                            .font(.headline)
                            .fontWeight(.heavy)
                            .foregroundColor(.primary)
                    }
                }

                Spacer()

                Button(action: {
                    hapticManager.light()
                    actieveSpelerIndex = (actieveSpelerIndex + 1) % max(1, spelers.count)
                    gespeeldeKaartenInBeurt = 0
                    saveActiveSession()
                }) {
                    HStack(spacing: 4) {
                        Text("Volgende")
                            .font(.caption)
                            .fontWeight(.bold)
                        Image(systemName: "arrow.right")
                            .font(.caption2)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .clipShape(Capsule())
                }
            }

            // 3 Kaarten in deze beurt
            HStack(spacing: 10) {
                ForEach(1...3, id: \.self) { kaartNr in
                    let isPlayed = gespeeldeKaartenInBeurt >= kaartNr
                    Button(action: {
                        hapticManager.light()
                        if gespeeldeKaartenInBeurt == kaartNr {
                            gespeeldeKaartenInBeurt = kaartNr - 1
                        } else {
                            gespeeldeKaartenInBeurt = kaartNr
                        }
                        saveActiveSession()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: isPlayed ? "checkmark.circle.fill" : "rectangle.portrait")
                                .font(.subheadline)
                            Text("Kaart \(kaartNr)")
                                .font(.caption)
                                .fontWeight(.bold)
                        }
                        .foregroundColor(isPlayed ? .white : .primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(isPlayed ? Color.green : Color(UIColor.tertiarySystemGroupedBackground))
                        .cornerRadius(10)
                    }
                    .buttonStyle(.plain)
                }
            }

            Text("Trek 2 kaarten (5 bij lege hand) • Speel max. 3 kaarten • Houd max. 7 over")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Win Banner bij 3 complete sets
    private func winBannerCard(playerIndex: Int, playerName: String) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Text("🏆")
                    .font(.title)
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(playerName) heeft 3 complete sets!")
                        .font(.headline)
                        .fontWeight(.heavy)
                        .foregroundColor(.white)
                    Text(spelModus == .serie ? "Ken de potjeswinst toe of ga door naar het volgende potje." : "Tik hieronder om het spel af te ronden en op te slaan.")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.9))
                }
                Spacer()
            }

            Button(action: {
                registreerPotjeWinnaar(playerIndex: playerIndex)
            }) {
                HStack {
                    Image(systemName: "crown.fill")
                    Text(spelModus == .serie ? "+1 Zege voor \(playerName)" : "Winnaar Opslaan (\(playerName))")
                        .fontWeight(.bold)
                }
                .foregroundColor(.green)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.white)
                .cornerRadius(10)
            }
        }
        .padding(14)
        .background(
            LinearGradient(colors: [Color.green, Color.teal], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(16)
        .shadow(color: .green.opacity(0.35), radius: 8, x: 0, y: 4)
        .padding(.horizontal)
    }

    // MARK: - Speler Set Kaart
    private func playerSetCard(index: Int) -> some View {
        let name = spelers[index]
        let owned = completeSets[safe: index] ?? []
        let count = owned.count
        let isTurn = actieveSpelerIndex == index
        let hasOtherWithSet = completeSets.indices.contains { $0 != index && !completeSets[$0].isEmpty }

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                PlayerAvatarView(name: name, size: 36)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(name)
                            .font(.headline)
                            .fontWeight(.bold)
                        if isTurn {
                            Text("BEURT")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundColor(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green)
                                .clipShape(Capsule())
                        }
                    }

                    if spelModus == .serie {
                        Text("Gewonnen potjes: \(gewonnenPotjes[safe: index] ?? 0) / \(doelPotjes)")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // 3-sets voortgangsindicator
                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { slot in
                        Image(systemName: slot < count ? "house.fill" : "house")
                            .font(.subheadline)
                            .foregroundColor(slot < count ? (count >= 3 ? .yellow : .green) : .secondary.opacity(0.35))
                    }
                    Text("\(count)/3")
                        .font(.subheadline)
                        .fontWeight(.heavy)
                        .foregroundColor(count >= 3 ? .orange : .green)
                        .padding(.leading, 4)
                }
            }

            // 10 Stratenset kleur-chips
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 5), spacing: 6) {
                ForEach(MonopolyDealPropertySet.allSets) { propSet in
                    let isOwnedByMe = owned.contains(propSet.id)
                    let ownerElsewhere = completeSets.indices.first(where: { $0 != index && completeSets[$0].contains(propSet.id) })

                    Button(action: {
                        toggleSet(propSet.id, for: index)
                    }) {
                        VStack(spacing: 2) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(isOwnedByMe ? Color.white : propSet.color)
                                .frame(height: 6)
                                .padding(.horizontal, 4)

                            Text(propSet.name)
                                .font(.system(size: 9, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .foregroundColor(isOwnedByMe ? .white : (ownerElsewhere != nil ? .secondary.opacity(0.45) : .primary))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .padding(.horizontal, 2)
                        .background(
                            isOwnedByMe
                                ? propSet.color
                                : Color(UIColor.tertiarySystemGroupedBackground)
                        )
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isOwnedByMe ? propSet.color : (ownerElsewhere != nil ? Color.clear : propSet.color.opacity(0.35)), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Actie-rij onderaan kaart (Deal Breaker & Direct Winst)
            HStack(spacing: 8) {
                if hasOtherWithSet {
                    Button(action: {
                        hapticManager.medium()
                        dealBreakerTargetPlayer = index
                        showDealBreakerSheet = true
                    }) {
                        Label("Deal Breaker (Steel set)", systemImage: "bolt.shield.fill")
                            .font(.caption2)
                            .fontWeight(.bold)
                            .foregroundColor(.purple)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.purple.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                Spacer()

                Button(action: {
                    registreerPotjeWinnaar(playerIndex: index)
                }) {
                    Label(spelModus == .serie ? "+1 Potje" : "Wint direct", systemImage: "trophy.fill")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(count >= 3 ? Color.yellow : (isTurn ? Color.green.opacity(0.55) : Color.clear), lineWidth: count >= 3 ? 2 : 1.5)
        )
    }

    // MARK: - Deal Breaker Sheet
    private func dealBreakerSheet(thiefIndex: Int) -> some View {
        let thiefName = spelers[safe: thiefIndex] ?? "Speler"
        return NavigationStack {
            List {
                Section(header: Text("Kies welke complete set \(thiefName) steelt")) {
                    ForEach(spelers.indices, id: \.self) { victimIdx in
                        if victimIdx != thiefIndex, !completeSets[victimIdx].isEmpty {
                            let victimSets = MonopolyDealPropertySet.allSets.filter { completeSets[victimIdx].contains($0.id) }
                            ForEach(victimSets) { propSet in
                                Button(action: {
                                    hapticManager.medium()
                                    completeSets[victimIdx].remove(propSet.id)
                                    completeSets[thiefIndex].insert(propSet.id)
                                    saveActiveSession()
                                    showDealBreakerSheet = false
                                }) {
                                    HStack(spacing: 12) {
                                        Circle()
                                            .fill(propSet.color)
                                            .frame(width: 24, height: 24)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("\(propSet.name) (complete set)")
                                                .font(.subheadline)
                                                .fontWeight(.bold)
                                                .foregroundColor(.primary)
                                            Text("Van \(spelers[victimIdx]) ➔ naar \(thiefName)")
                                                .font(.caption2)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Text("Steel!")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                            .foregroundColor(.purple)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("⚡ Deal Breaker!")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Annuleren") { showDealBreakerSheet = false }
                }
            }
        }
    }

    // MARK: - Logica
    private func toggleSet(_ setId: String, for playerIndex: Int) {
        hapticManager.light()
        if completeSets[playerIndex].contains(setId) {
            completeSets[playerIndex].remove(setId)
        } else {
            // Elke kleur kan maar 1x compleet op tafel liggen (behalve met jokers, dus we nemen hem over of voegen toe)
            for i in completeSets.indices where i != playerIndex {
                completeSets[i].remove(setId)
            }
            completeSets[playerIndex].insert(setId)
            if completeSets[playerIndex].count >= 3 {
                hapticManager.success()
            }
        }
        saveActiveSession()
    }

    private func registreerPotjeWinnaar(playerIndex: Int) {
        if spelModus == .enkelPotje {
            // Zorg dat de winnaar minstens 3 sets geregistreerd heeft als er op "Wint direct" werd gedrukt
            if completeSets[playerIndex].count < 3 {
                // Laat de echte sets staan maar sla 3 op voor de winnaar
                let detailed = spelers.indices.map { i in
                    (name: spelers[i], score: i == playerIndex ? max(3, completeSets[i].count) : min(2, completeSets[i].count))
                }
                slaDefinitiefOp(winnaar: spelers[playerIndex], detailedScores: detailed)
            } else {
                let detailed = spelers.indices.map { i in
                    (name: spelers[i], score: completeSets[i].count)
                }
                slaDefinitiefOp(winnaar: spelers[playerIndex], detailedScores: detailed)
            }
        } else {
            gewonnenPotjes[playerIndex] += 1
            for i in spelers.indices {
                serieProgressie.append(
                    RoundScoreDataPoint(round: huidigPotje, playerName: spelers[i], cumulativeScore: gewonnenPotjes[i])
                )
            }

            if gewonnenPotjes[playerIndex] >= doelPotjes {
                let detailed = spelers.indices.map { i in
                    (name: spelers[i], score: gewonnenPotjes[i])
                }
                slaDefinitiefOp(winnaar: spelers[playerIndex], detailedScores: detailed)
            } else {
                // Volgende potje in de serie
                hapticManager.success()
                huidigPotje += 1
                completeSets = Array(repeating: Set<String>(), count: spelers.count)
                gespeeldeKaartenInBeurt = 0
                actieveSpelerIndex = (actieveSpelerIndex + 1) % max(1, spelers.count)
                saveActiveSession()
            }
        }
    }

    private func rondSerieAf() {
        let maxWins = gewonnenPotjes.max() ?? 0
        let winIdx = gewonnenPotjes.firstIndex(of: maxWins) ?? 0
        let detailed = spelers.indices.map { i in
            (name: spelers[i], score: gewonnenPotjes[i])
        }
        slaDefinitiefOp(winnaar: spelers[winIdx], detailedScores: detailed)
    }

    private func slaDefinitiefOp(winnaar: String, detailedScores: [(name: String, score: Int)]) {
        winnaarNaam = winnaar
        soundManager.playFanfare()
        hapticManager.playVictoryHaptic()

        scoreManager.saveGame(
            gameName: "Monopoly Deal",
            playerScores: detailedScores,
            winnerName: winnaarNaam,
            scoreProgression: spelModus == .serie ? serieProgressie : nil
        )
        ActiveGameManager.shared.clearActiveGame()
        showWinnaarView = true
    }

    private func resetGame() {
        completeSets = Array(repeating: Set<String>(), count: spelers.count)
        gewonnenPotjes = Array(repeating: 0, count: spelers.count)
        huidigPotje = 1
        actieveSpelerIndex = 0
        gespeeldeKaartenInBeurt = 0
        serieProgressie = spelModus == .serie
            ? spelers.map { RoundScoreDataPoint(round: 0, playerName: $0, cumulativeScore: 0) }
            : []
        ActiveGameManager.shared.clearActiveGame()
    }

    // MARK: - Hervatten (ActiveGameManager)
    private func saveActiveSession() {
        let setsEncoded = completeSets.map { $0.sorted().joined(separator: "|") }.joined(separator: ";")
        ActiveGameManager.shared.saveActiveGame(
            gameName: "Monopoly Deal",
            playerNames: spelers,
            currentRound: huidigPotje,
            summary: spelModus == .serie ? "Potje \(huidigPotje) • Doel: \(doelPotjes) zeges" : "Live sets bijhouden (0–3)",
            state: [
                "spelModus": spelModus.rawValue,
                "doelPotjes": "\(doelPotjes)",
                "huidigPotje": "\(huidigPotje)",
                "actieveSpelerIndex": "\(actieveSpelerIndex)",
                "gespeeldeKaartenInBeurt": "\(gespeeldeKaartenInBeurt)",
                "gewonnenPotjes": gewonnenPotjes.map(String.init).joined(separator: ","),
                "completeSets": setsEncoded
            ]
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = ActiveGameManager.shared.activeSession,
              draft.gameName == "Monopoly Deal",
              draft.playerNames == spelers else { return }

        if let p = draft.stateData["huidigPotje"], let pInt = Int(p) {
            huidigPotje = pInt
        }
        if let idx = draft.stateData["actieveSpelerIndex"], let idxInt = Int(idx), idxInt < spelers.count {
            actieveSpelerIndex = idxInt
        }
        if let k = draft.stateData["gespeeldeKaartenInBeurt"], let kInt = Int(k) {
            gespeeldeKaartenInBeurt = kInt
        }
        if let w = draft.stateData["gewonnenPotjes"] {
            let parsed = w.split(separator: ",").compactMap { Int($0) }
            if parsed.count == spelers.count {
                gewonnenPotjes = parsed
            }
        }
        if let s = draft.stateData["completeSets"] {
            let parts = s.components(separatedBy: ";")
            if parts.count == spelers.count {
                completeSets = parts.map { part in
                    let items = part.split(separator: "|").map(String.init)
                    return Set(items)
                }
            }
        }
    }
}
