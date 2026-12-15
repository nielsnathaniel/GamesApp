import SwiftUI

struct CrokinoleRondeEntry: Identifiable {
    let id: UUID
    let ronde: Int
    let scoreWit: Int
    let scoreZwart: Int
    let totaleScoresNaRonde: [Int]
    let setScoresNaRonde: [Int]

    init(id: UUID = UUID(), ronde: Int, scoreWit: Int, scoreZwart: Int, totaleScoresNaRonde: [Int], setScoresNaRonde: [Int]) {
        self.id = id
        self.ronde = ronde
        self.scoreWit = scoreWit
        self.scoreZwart = scoreZwart
        self.totaleScoresNaRonde = totaleScoresNaRonde
        self.setScoresNaRonde = setScoresNaRonde
    }
}

struct CrockinoleGameView: View {
    @Environment(\.colorScheme) private var colorScheme

    var isTeamMode: Bool = false
    var teamWitNaam: String = "Wit"
    var teamWitSpelers: [String] = ["Wit"]
    var teamZwartNaam: String = "Zwart"
    var teamZwartSpelers: [String] = ["Zwart"]
    @State private var targetSets: Int

    @ObservedObject private var scoreManager = ScoreManager.shared

    // Telwijze kan nu ook tijdens het spelen worden aangepast!
    @State private var puntenMethode: String

    // Ronde-invoer scores [Wit, Zwart]
    @State private var scores: [Int] = [0, 0]
    // Gewonnen sets [Wit, Zwart]
    @State private var setScores: [Int] = [0, 0]
    // Cumulatieve score in de huidige set [Wit, Zwart]
    @State private var totaleScores: [Int] = [0, 0]
    @State private var huidigeRonde: Int = 1
    @State private var rondeGeschiedenis: [CrokinoleRondeEntry] = []
    @State private var crokinoleRoundRecords: [CrokinoleRoundRecord] = []
    @State private var maxRoundScore: Int = 0
    @State private var maxRoundScorePlayer: String = ""
    @State private var maxRoundScoreRound: Int = 1
    @State private var maxSetScore: Int = 0
    @State private var maxSetScorePlayer: String = ""
    @State private var maxDifferential: Int = 0
    @State private var huidigeSet: Int = 1
    @State private var currentGameStats: CrokinoleGameStats? = nil
    @State private var toonGeschiedenisSheet: Bool = false
    @State private var restoreTargetEntry: CrokinoleRondeEntry? = nil
    @State private var showRestoreDialog: Bool = false
    @State private var showPuntenWijzigenSheet: Bool = false
    @State private var showBoardScanner: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaarTeam: String?

    // Schietvolgorde & Startspeler (Wit 1 -> Zwart 1 -> Wit 2 -> Zwart 2)
    @State private var startSpelerIndex: Int = 0
    @State private var huidigeSchutterIndex: Int = 0

    // Selecties voor de score-invoer (0 = Wit, 1 = Zwart)
    @State private var selectedTeamIndex: Int = 0
    @State private var selectedPoints: Int = 5

    // Schijf-voor-schijf tellers per ring ("Berekend")
    @State private var schijvenWit20: Int = 0
    @State private var schijvenWit15: Int = 0
    @State private var schijvenWit10: Int = 0
    @State private var schijvenWit5: Int = 0

    @State private var schijvenZwart20: Int = 0
    @State private var schijvenZwart15: Int = 0
    @State private var schijvenZwart10: Int = 0
    @State private var schijvenZwart5: Int = 0

    let beschikbarePunten = [5, 10, 15, 20, 25, 30, 35, 40, 45, 50]

    init(spelers: [String] = ["Wit", "Zwart"], puntenMethode: String = "Alles", targetSets: Int = 2) {
        self.isTeamMode = false
        let w = spelers.indices.contains(0) ? spelers[0] : "Wit"
        let z = spelers.indices.contains(1) ? spelers[1] : "Zwart"
        self.teamWitNaam = w
        self.teamWitSpelers = [w]
        self.teamZwartNaam = z
        self.teamZwartSpelers = [z]
        _targetSets = State(initialValue: targetSets)
        _puntenMethode = State(initialValue: puntenMethode)
    }

    init(
        isTeamMode: Bool,
        teamWitNaam: String,
        teamWitSpelers: [String],
        teamZwartNaam: String,
        teamZwartSpelers: [String],
        puntenMethode: String = "Alles",
        targetSets: Int = 2
    ) {
        self.isTeamMode = isTeamMode
        self.teamWitNaam = teamWitNaam
        self.teamWitSpelers = teamWitSpelers
        self.teamZwartNaam = teamZwartNaam
        self.teamZwartSpelers = teamZwartSpelers
        _targetSets = State(initialValue: targetSets)
        _puntenMethode = State(initialValue: puntenMethode)
    }

    struct CrokinoleShooterItem: Identifiable {
        let id: Int
        let name: String
        let isWit: Bool
    }

    private var alleSchutters: [CrokinoleShooterItem] {
        if isTeamMode {
            var list: [CrokinoleShooterItem] = []
            if let w1 = teamWitSpelers[safe: 0] { list.append(CrokinoleShooterItem(id: 0, name: w1, isWit: true)) }
            if let z1 = teamZwartSpelers[safe: 0] { list.append(CrokinoleShooterItem(id: 1, name: z1, isWit: false)) }
            if let w2 = teamWitSpelers[safe: 1] { list.append(CrokinoleShooterItem(id: 2, name: w2, isWit: true)) }
            if let z2 = teamZwartSpelers[safe: 1] { list.append(CrokinoleShooterItem(id: 3, name: z2, isWit: false)) }
            return list
        } else {
            return [
                CrokinoleShooterItem(id: 0, name: teamWitNaam, isWit: true),
                CrokinoleShooterItem(id: 1, name: teamZwartNaam, isWit: false)
            ]
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Header
                VStack(spacing: 4) {
                    HStack {
                        Image(systemName: "circle.circle.fill")
                            .foregroundColor(.blue)
                        Text("Crokinole")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                    }
                    Text("Ronde \(huidigeRonde) • Eerste team met 3 sets wint!")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding(.top, 4)

                // Beurt & Startspeler Banner (voor 1v1 én 2v2)
                beurtEnStartspelerBanner

                // 1. Team/Speler Tegels (Wit & Zwart)
                HStack(spacing: 14) {
                    teamTile(index: 0, isWit: true)
                    teamTile(index: 1, isWit: false)
                }
                .padding(.horizontal)

                // 1b. Offline Crokinole Bord-Scanner knop
                Button(action: { showBoardScanner = true }) {
                    HStack(spacing: 10) {
                        Image(systemName: "camera.viewfinder")
                            .font(.title3)
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.indigo)
                            .cornerRadius(9)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Bord scannen (Offline AI)")
                                .font(.subheadline.bold())
                                .foregroundColor(.primary)
                            Text("Maak foto van het bord & tel schijven automatisch")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundColor(.indigo)
                    }
                    .padding(10)
                    .background(Color.indigo.opacity(0.10))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.indigo.opacity(0.28), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal)

                // 2. Invoersectie op basis van gekozen telwijze (aanpasbaar via tandwiel)
                if puntenMethode == "Alles" {
                    directeInvoerSectie
                } else {
                    berekendeInvoerSectie
                }

                // 4. Knop Ronde beëindigen (Berekent het differentieel conform officiële regels)
                Button(action: {
                    berekenRondeEnBeëindig()
                }) {
                    HStack {
                        Image(systemName: "flag.checkered")
                        Text(rondeEindeKnopTekst)
                            .fontWeight(.bold)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.blue)
                    .cornerRadius(12)
                    .shadow(color: .blue.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
                .padding(.top, 4)

                Spacer(minLength: 20)
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 12) {
                    Button(action: {
                        showBoardScanner = true
                    }) {
                        Image(systemName: "camera.viewfinder")
                            .foregroundColor(.indigo)
                    }

                    Button(action: {
                        toonGeschiedenisSheet = true
                    }) {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundColor(.blue)
                    }

                    Menu {
                        Section("Telwijze") {
                            Button(action: { withAnimation { puntenMethode = "Alles" } }) {
                                Label("Alles (Direct)", systemImage: puntenMethode == "Alles" ? "checkmark" : "")
                            }
                            Button(action: { withAnimation { puntenMethode = "Berekend" } }) {
                                Label("Berekend (Per schijf)", systemImage: puntenMethode == "Berekend" ? "checkmark" : "")
                            }
                        }

                        Section("Wedstrijdduur") {
                            Button(action: { withAnimation { targetSets = 2 } }) {
                                Label("Best of 3 (2 sets)", systemImage: targetSets == 2 ? "checkmark" : "")
                            }
                            Button(action: { withAnimation { targetSets = 3 } }) {
                                Label("Best of 5 (3 sets)", systemImage: targetSets == 3 ? "checkmark" : "")
                            }
                        }
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundColor(.blue)
                    }

                    Button(action: {
                        showPuntenWijzigenSheet = true
                    }) {
                        Image(systemName: "pencil.circle")
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .sheet(isPresented: $toonGeschiedenisSheet) {
            historySheetView
        }
        .sheet(isPresented: $showBoardScanner) {
            CrokinoleBoardScannerSheet(
                teamWitNaam: teamWitNaam,
                teamZwartNaam: teamZwartNaam,
                initialWit20: schijvenWit20,
                initialZwart20: schijvenZwart20
            ) { result in
                schijvenWit20 = result.wit20
                schijvenWit15 = result.wit15
                schijvenWit10 = result.wit10
                schijvenWit5 = result.wit5

                schijvenZwart20 = result.zwart20
                schijvenZwart15 = result.zwart15
                schijvenZwart10 = result.zwart10
                schijvenZwart5 = result.zwart5

                puntenMethode = "Berekend"
                herberekenBerekendeScores()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
        .sheet(isPresented: $showPuntenWijzigenSheet) {
            PuntenWijzigenSheet(
                spelers: [teamWitNaam, teamZwartNaam],
                huidigeScores: totaleScores,
                titel: "Crokinole Stand Wijzigen",
                isLowestScoreWins: false
            ) { nieuweScores in
                totaleScores = nieuweScores
                let entry = CrokinoleRondeEntry(
                    id: UUID(),
                    ronde: huidigeRonde,
                    scoreWit: 0,
                    scoreZwart: 0,
                    totaleScoresNaRonde: nieuweScores,
                    setScoresNaRonde: setScores
                )
                rondeGeschiedenis.append(entry)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
        .confirmationDialog(
            "Herstel Ronde \(restoreTargetEntry?.ronde ?? 1)?",
            isPresented: $showRestoreDialog,
            titleVisibility: .visible
        ) {
            if let entry = restoreTargetEntry {
                Button("✏️ Punten direct wijzigen...") {
                    openPuntenWijzigenVanuitGeschiedenis()
                }
                Button("Herstel naar start van Ronde \(entry.ronde) (Wis deze ronde)", role: .destructive) {
                    herstelNaarStartVanRonde(entry)
                }
                Button("Zet stand terug naar na Ronde \(entry.ronde)") {
                    herstelNaarEindeVanRonde(entry)
                }
                Button("Annuleren", role: .cancel) {}
            }
        } message: {
            if let entry = restoreTargetEntry {
                Text("Wil je de setscores en punten terugzetten naar ronde \(entry.ronde)? Of pas de punten direct aan.")
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            if isTeamMode {
                let winnerName = (setScores[0] >= targetSets) ? teamWitNaam : teamZwartNaam
                let entries = [
                    WinnaarTeamEntry(
                        teamName: teamWitNaam,
                        playerNames: teamWitSpelers,
                        score: setScores[0],
                        isWinner: setScores[0] >= targetSets
                    ),
                    WinnaarTeamEntry(
                        teamName: teamZwartNaam,
                        playerNames: teamZwartSpelers,
                        score: setScores[1],
                        isWinner: setScores[1] >= targetSets
                    )
                ]
                WinnaarView(
                    gameName: "Crockinole",
                    winningTeamName: winnerName,
                    teams: entries,
                    isLowestScoreWins: false,
                    scoreProgression: crokinoleScoreProgression,
                    crokinoleStats: currentGameStats,
                    onReset: {
                        resetGame()
                    }
                )
            } else {
                let winnerName = (setScores[0] >= targetSets) ? teamWitNaam : teamZwartNaam
                WinnaarView(
                    gameName: "Crockinole",
                    winnaarNaam: winnerName,
                    spelersNamen: [teamWitNaam, teamZwartNaam],
                    scores: setScores,
                    isLowestScoreWins: false,
                    scoreProgression: crokinoleScoreProgression,
                    crokinoleStats: currentGameStats,
                    onReset: {
                        resetGame()
                    }
                )
            }
        }
    }

    // MARK: - Directe Invoer ("Alles")

    private var directeInvoerSectie: some View {
        VStack(spacing: 12) {
            // Statusbalkje met actieve selectie en reset-optie
            HStack(spacing: 8) {
                Circle()
                    .fill(selectedTeamIndex == 0 ? Color.white : Color.black)
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(selectedTeamIndex == 0 ? Color.gray : Color.white.opacity(0.7), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.15), radius: 1)

                Text("Puntentoewijzing aan: ")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                + Text(selectedTeamIndex == 0 ? teamWitNaam : teamZwartNaam)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)

                Spacer()

                if scores[0] > 0 || scores[1] > 0 {
                    Button(action: {
                        resetRonde()
                    }) {
                        Label("Ronde wissen", systemImage: "arrow.counterclockwise")
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
            }
            .padding(.horizontal)

            Divider()
                .padding(.horizontal)

            // Puntentegels
            VStack(alignment: .leading, spacing: 8) {
                Text("Kies punten van deze ronde")
                    .font(.headline)
                    .padding(.horizontal)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 5), spacing: 10) {
                    ForEach(beschikbarePunten, id: \.self) { punten in
                        Button(action: {
                            selectedPoints = punten
                        }) {
                            Text("\(punten)")
                                .font(.title3)
                                .fontWeight(.bold)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(selectedPoints == punten ? Color.blue : Color(UIColor.secondarySystemBackground))
                                .foregroundColor(selectedPoints == punten ? .white : .primary)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(selectedPoints == punten ? Color.blue : Color.gray.opacity(0.3), lineWidth: 2)
                                )
                        }
                    }
                }
                .padding(.horizontal)
            }

            // Knoppen Punten Toevoegen / Aftrekken
            HStack(spacing: 12) {
                if scores[selectedTeamIndex] > 0 {
                    Button(action: {
                        if scores[selectedTeamIndex] >= selectedPoints {
                            scores[selectedTeamIndex] -= selectedPoints
                        } else {
                            scores[selectedTeamIndex] = 0
                        }
                    }) {
                        Image(systemName: "minus.circle.fill")
                            .font(.title2)
                            .foregroundColor(.red)
                            .padding(.horizontal, 8)
                    }
                }

                Button(action: {
                    if selectedTeamIndex < scores.count {
                        scores[selectedTeamIndex] += selectedPoints
                    }
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("\(selectedPoints) pt toevoegen aan \(selectedTeamIndex == 0 ? teamWitNaam : teamZwartNaam)")
                            .fontWeight(.semibold)
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.green)
                    .cornerRadius(12)
                    .shadow(color: .green.opacity(0.3), radius: 5, x: 0, y: 3)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Berekende Invoer ("Berekend" - Schijf voor schijf)

    private var berekendeInvoerSectie: some View {
        VStack(spacing: 12) {
            // Snelle teamkeuze knoppen
            HStack(spacing: 12) {
                Button(action: { selectedTeamIndex = 0 }) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                        Text(teamWitNaam)
                            .font(.subheadline)
                            .fontWeight(selectedTeamIndex == 0 ? .bold : .medium)
                        Spacer()
                        Text("\(scores[0]) pt")
                            .font(.footnote)
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(selectedTeamIndex == 0 ? Color.blue.opacity(0.18) : Color(UIColor.secondarySystemBackground))
                    .foregroundColor(selectedTeamIndex == 0 ? .blue : .primary)
                    .cornerRadius(10)
                }

                Button(action: { selectedTeamIndex = 1 }) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(Color.black)
                            .frame(width: 14, height: 14)
                        Text(teamZwartNaam)
                            .font(.subheadline)
                            .fontWeight(selectedTeamIndex == 1 ? .bold : .medium)
                        Spacer()
                        Text("\(scores[1]) pt")
                            .font(.footnote)
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(selectedTeamIndex == 1 ? Color.orange.opacity(0.18) : Color(UIColor.secondarySystemBackground))
                    .foregroundColor(selectedTeamIndex == 1 ? .orange : .primary)
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal)

            // Header van actieve teamtelling
            HStack {
                Text("Schijven van \(selectedTeamIndex == 0 ? teamWitNaam : teamZwartNaam)")
                    .font(.headline)

                Spacer()

                if scores[0] > 0 || scores[1] > 0 {
                    Button(action: {
                        resetRonde()
                    }) {
                        Label("Ronde wissen", systemImage: "arrow.counterclockwise")
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
            }
            .padding(.horizontal)

            // Ring-tellers voor actieve speler/team
            VStack(spacing: 8) {
                discCounterRow(
                    label: "Centrum (Gat)",
                    ringPoints: 20,
                    icon: "record.circle",
                    color: .red,
                    count: selectedTeamIndex == 0 ? $schijvenWit20 : $schijvenZwart20
                )

                discCounterRow(
                    label: "Binnenste ring",
                    ringPoints: 15,
                    icon: "circle.inset.filled",
                    color: .orange,
                    count: selectedTeamIndex == 0 ? $schijvenWit15 : $schijvenZwart15
                )

                discCounterRow(
                    label: "Middelste ring",
                    ringPoints: 10,
                    icon: "circle.circle",
                    color: .blue,
                    count: selectedTeamIndex == 0 ? $schijvenWit10 : $schijvenZwart10
                )

                discCounterRow(
                    label: "Buitenste ring",
                    ringPoints: 5,
                    icon: "circle",
                    color: .green,
                    count: selectedTeamIndex == 0 ? $schijvenWit5 : $schijvenZwart5
                )
            }
            .padding(.horizontal)
        }
    }

    private func discCounterRow(
        label: String,
        ringPoints: Int,
        icon: String,
        color: Color,
        count: Binding<Int>
    ) -> some View {
        HStack {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: icon)
                        .foregroundColor(color)
                        .font(.system(size: 18))
                }

                VStack(alignment: .leading, spacing: 1) {
                    Text(label)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Text("\(ringPoints) pt per schijf")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Stepper: [-] count [+]
            HStack(spacing: 12) {
                Button(action: {
                    if count.wrappedValue > 0 {
                        count.wrappedValue -= 1
                        herberekenBerekendeScores()
                    }
                }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundColor(count.wrappedValue > 0 ? .red : .gray.opacity(0.3))
                }
                .disabled(count.wrappedValue <= 0)

                Text("\(count.wrappedValue)")
                    .font(.title3)
                    .fontWeight(.bold)
                    .frame(minWidth: 26, alignment: .center)

                Button(action: {
                    count.wrappedValue += 1
                    herberekenBerekendeScores()
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.green)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(UIColor.tertiarySystemBackground))
            .cornerRadius(10)

            // Subtotaal
            Text("\(count.wrappedValue * ringPoints) pt")
                .font(.footnote)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .frame(width: 48, alignment: .trailing)
        }
        .padding(10)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
    }

    // Tekst op de ronde beëindigen knop met differentieel preview
    private var rondeEindeKnopTekst: String {
        let score0 = scores.indices.contains(0) ? scores[0] : 0
        let score1 = scores.indices.contains(1) ? scores[1] : 0

        if score0 > score1 {
            return "Ronde beëindigen (+\(score0 - score1) pt voor \(teamWitNaam))"
        } else if score1 > score0 {
            return "Ronde beëindigen (+\(score1 - score0) pt voor \(teamZwartNaam))"
        } else if score0 > 0 {
            return "Ronde beëindigen (Gelijkspel: 0 pt)"
        } else {
            return "Ronde beëindigen"
        }
    }

    // MARK: - Beurt & Startspeler Banner
    private var beurtEnStartspelerBanner: some View {
        let total = max(1, alleSchutters.count)
        let activeShooter = alleSchutters[safe: huidigeSchutterIndex % total] ?? alleSchutters[0]
        let starterShooter = alleSchutters[safe: startSpelerIndex % total] ?? alleSchutters[0]

        return VStack(spacing: 12) {
            // Bovenste balk met actieve schutter en opties
            HStack(alignment: .center, spacing: 12) {
                // Indicatie van actieve schutter
                HStack(spacing: 10) {
                    Circle()
                        .fill(activeShooter.isWit ? Color.white : Color.black)
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(Color.gray, lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.15), radius: 3)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 4) {
                            Text("Aan de beurt:")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text("🎯 Starter: \(starterShooter.name)")
                                .font(.caption2)
                                .foregroundColor(.blue)
                        }

                        Text(activeShooter.name)
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                    }
                }

                Spacer()

                // Knoppen: Willekeurig & Volgende
                HStack(spacing: 6) {
                    // Willekeurige startspeler
                    Button(action: {
                        HapticManager.shared.medium()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
                            let randomIdx = Int.random(in: 0..<alleSchutters.count)
                            startSpelerIndex = randomIdx
                            huidigeSchutterIndex = randomIdx
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "dice.fill")
                                .font(.caption)
                            Text("Willekeurig")
                                .font(.caption2)
                                .fontWeight(.semibold)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(Color.purple.opacity(0.12))
                        .foregroundColor(.purple)
                        .cornerRadius(8)
                    }

                    // Volgende schutter
                    Button(action: {
                        HapticManager.shared.light()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            huidigeSchutterIndex = (huidigeSchutterIndex + 1) % total
                        }
                    }) {
                        HStack(spacing: 4) {
                            Text("Volgende")
                                .font(.caption)
                                .fontWeight(.bold)
                            Image(systemName: "arrow.right.circle.fill")
                                .font(.caption)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                    }
                }
            }

            // Chips van alle schutters (aantikken = aan de beurt, contextmenu = startspeler)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(alleSchutters.enumerated()), id: \.element.id) { index, shooter in
                        let isCurrent = (huidigeSchutterIndex % total) == index
                        let isStarter = (startSpelerIndex % total) == index

                        Button(action: {
                            HapticManager.shared.selection()
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                huidigeSchutterIndex = index
                            }
                        }) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(shooter.isWit ? Color.white : Color.black)
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().stroke(Color.gray, lineWidth: 1))

                                Text(shooter.name)
                                    .font(.caption)
                                    .fontWeight(isCurrent ? .bold : .medium)

                                if isStarter {
                                    Text("🎯")
                                        .font(.system(size: 10))
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                isCurrent ?
                                    Color.blue.opacity(0.18) :
                                    Color(UIColor.tertiarySystemBackground)
                            )
                            .foregroundColor(isCurrent ? .blue : .primary)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(isCurrent ? Color.blue : Color.clear, lineWidth: 1.5)
                            )
                            .clipShape(Capsule())
                        }
                        .contextMenu {
                            Button("Zet als actieve schutter") {
                                HapticManager.shared.selection()
                                huidigeSchutterIndex = index
                            }
                            Button("Zet als startspeler (🎯)") {
                                HapticManager.shared.medium()
                                startSpelerIndex = index
                                huidigeSchutterIndex = index
                            }
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    // Team / Speler Tegel
    private func teamTile(index: Int, isWit: Bool) -> some View {
        let isSelected = selectedTeamIndex == index
        let title = isWit ? teamWitNaam : teamZwartNaam
        let players = isWit ? teamWitSpelers : teamZwartSpelers
        let isDark = colorScheme == .dark

        // Achtergrond & Randkleuren perfect afgestemd op lichte en donkere modus
        let cardBg: Color = {
            if isSelected {
                if isWit {
                    return isDark ? Color(white: 0.96) : Color.white
                } else {
                    return isDark ? Color(red: 0.18, green: 0.18, blue: 0.23) : Color(red: 0.10, green: 0.10, blue: 0.13)
                }
            } else {
                return Color(UIColor.secondarySystemBackground)
            }
        }()

        let cardBorder: Color = {
            if isSelected {
                if isWit {
                    return Color(red: 0.05, green: 0.45, blue: 0.95)
                } else {
                    // In donkere modus een opvallende helderwitte rand (3pt) zodat Zwart eruit springt!
                    return isDark ? Color(white: 0.90) : Color.black
                }
            } else {
                return isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)
            }
        }()

        // Gegarandeerd hoog contrast tekstkleuren
        let textColor: Color = {
            if isSelected {
                // Wit geselecteerd = lichte tegel = ALTIJD diepzwart (geen Color.primary!)
                // Zwart geselecteerd = donkere tegel = ALTIJD helderwit
                return isWit ? Color(red: 0.08, green: 0.08, blue: 0.10) : Color.white
            } else {
                return Color.primary
            }
        }()

        let subtextColor: Color = {
            if isSelected {
                return isWit ? Color(white: 0.35) : Color.white.opacity(0.75)
            } else {
                return Color.secondary
            }
        }()

        let progressColor: Color = {
            if isSelected {
                return isWit ? Color(red: 0.05, green: 0.40, blue: 0.85) : Color.white
            } else {
                return isWit ? Color.blue : Color.primary
            }
        }()

        let setsColor: Color = {
            if isSelected {
                return isWit ? Color(red: 0.85, green: 0.40, blue: 0.0) : Color(red: 1.0, green: 0.70, blue: 0.25)
            } else {
                return Color.orange
            }
        }()

        return Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                selectedTeamIndex = index
            }
        }) {
            VStack(alignment: .leading, spacing: 10) {
                // Bovenste balk: Schijf, Naam & Checkmark
                HStack(spacing: 8) {
                    Circle()
                        .fill(isWit ? Color.white : Color.black)
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(isWit ? Color.gray.opacity(0.6) : Color.white.opacity(0.7), lineWidth: 1.5))
                        .shadow(color: Color.black.opacity(0.15), radius: 2)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(textColor)
                            .lineLimit(1)

                        if isTeamMode {
                            Text(players.joined(separator: " & "))
                                .font(.system(size: 11))
                                .foregroundColor(subtextColor)
                                .lineLimit(1)
                        }
                    }

                    Spacer(minLength: 4)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(isWit ? (isDark ? Color.blue : Color(red: 0.05, green: 0.45, blue: 0.95)) : Color.white)
                    }
                }

                Divider()
                    .overlay(isSelected ? (isWit ? Color.black.opacity(0.12) : Color.white.opacity(0.25)) : Color.gray.opacity(0.2))

                // Ronde score
                VStack(alignment: .leading, spacing: 2) {
                    Text("Deze ronde")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(subtextColor)
                    Text("\(scores[safe: index] ?? 0) pt")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundColor(textColor)
                }

                // Statistieken: Set-voortgang en Sets gewonnen (volledige breedte, geen afgebroken tekst!)
                VStack(spacing: 5) {
                    HStack {
                        Text("Set-voortgang")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(subtextColor)
                            .lineLimit(1)
                        Spacer()
                        Text("\(totaleScores[safe: index] ?? 0) / 100 pt")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(progressColor)
                            .lineLimit(1)
                    }

                    HStack {
                        Text("Sets gewonnen")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(subtextColor)
                            .lineLimit(1)
                        Spacer()
                        Text("\(setScores[safe: index] ?? 0) / \(targetSets)")
                            .font(.system(size: 12, weight: .heavy))
                            .foregroundColor(setsColor)
                            .lineLimit(1)
                    }
                }
                .padding(.top, 2)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(cardBg)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(cardBorder, lineWidth: isSelected ? 3 : 1)
            )
            .shadow(
                color: isSelected ? (isWit ? Color.black.opacity(0.15) : (isDark ? Color.white.opacity(0.15) : Color.black.opacity(0.4))) : Color.black.opacity(0.04),
                radius: isSelected ? 8 : 2,
                x: 0,
                y: isSelected ? 3 : 1
            )
        }
        .buttonStyle(.plain)
    }

    private func herberekenBerekendeScores() {
        scores[0] = (schijvenWit20 * 20) + (schijvenWit15 * 15) + (schijvenWit10 * 10) + (schijvenWit5 * 5)
        scores[1] = (schijvenZwart20 * 20) + (schijvenZwart15 * 15) + (schijvenZwart10 * 10) + (schijvenZwart5 * 5)
    }

    private func resetSchijven() {
        schijvenWit20 = 0
        schijvenWit15 = 0
        schijvenWit10 = 0
        schijvenWit5 = 0
        schijvenZwart20 = 0
        schijvenZwart15 = 0
        schijvenZwart10 = 0
        schijvenZwart5 = 0
    }

    private func resetRonde() {
        scores = [0, 0]
        resetSchijven()
    }

    // Crokinole differentieel puntentelling conform regels
    private func berekenRondeEnBeëindig() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let score0 = scores.indices.contains(0) ? scores[0] : 0
        let score1 = scores.indices.contains(1) ? scores[1] : 0

        // Hoogste score in 1 ronde bijwerken
        if score0 > maxRoundScore {
            maxRoundScore = score0
            maxRoundScorePlayer = teamWitNaam
            maxRoundScoreRound = huidigeRonde
        }
        if score1 > maxRoundScore {
            maxRoundScore = score1
            maxRoundScorePlayer = teamZwartNaam
            maxRoundScoreRound = huidigeRonde
        }

        let diff = abs(score0 - score1)
        if diff > maxDifferential {
            maxDifferential = diff
        }

        let roundWinner = score0 > score1 ? teamWitNaam : (score1 > score0 ? teamZwartNaam : "Gelijkspel")

        if score0 > score1 {
            totaleScores[0] += diff
        } else if score1 > score0 {
            totaleScores[1] += diff
        }

        let pointsInSetBeforeReset = [totaleScores[0], totaleScores[1]]

        var setWonInThisRound = false
        var winningTeamName: String? = nil
        var finalSetScore: Int? = nil

        // Controleer of een team 100 punten heeft bereikt in de set
        if totaleScores[0] >= 100 {
            setScores[0] += 1
            setWonInThisRound = true
            winningTeamName = teamWitNaam
            finalSetScore = totaleScores[0]
            if totaleScores[0] > maxSetScore {
                maxSetScore = totaleScores[0]
                maxSetScorePlayer = teamWitNaam
            }
            totaleScores[0] = 0
            totaleScores[1] = 0
            huidigeSet += 1
        } else if totaleScores[1] >= 100 {
            setScores[1] += 1
            setWonInThisRound = true
            winningTeamName = teamZwartNaam
            finalSetScore = totaleScores[1]
            if totaleScores[1] > maxSetScore {
                maxSetScore = totaleScores[1]
                maxSetScorePlayer = teamZwartNaam
            }
            totaleScores[0] = 0
            totaleScores[1] = 0
            huidigeSet += 1
        }

        // Sla snapshot van de ronde op
        let entry = CrokinoleRondeEntry(
            ronde: huidigeRonde,
            scoreWit: score0,
            scoreZwart: score1,
            totaleScoresNaRonde: totaleScores,
            setScoresNaRonde: setScores
        )
        rondeGeschiedenis.append(entry)

        let roundRecord = CrokinoleRoundRecord(
            roundNumber: huidigeRonde,
            setNumber: huidigeSet,
            scoreWit: score0,
            scoreZwart: score1,
            differential: diff,
            roundWinner: roundWinner,
            setScoresAfterRound: setScores,
            pointsInSetAfterRound: pointsInSetBeforeReset,
            setWonInThisRound: setWonInThisRound,
            winningTeamName: winningTeamName,
            finalSetScore: finalSetScore
        )
        crokinoleRoundRecords.append(roundRecord)

        // Controleer of een team de match heeft gewonnen
        if setScores.contains(where: { $0 >= targetSets }) {
            let winner = (setScores[0] >= targetSets) ? teamWitNaam : teamZwartNaam
            winnaarTeam = winner

            let stats = CrokinoleGameStats(
                maxRoundScore: maxRoundScore,
                maxRoundScorePlayer: maxRoundScorePlayer,
                maxRoundScoreRound: maxRoundScoreRound,
                maxDifferential: maxDifferential,
                maxSetScore: maxSetScore,
                maxSetScorePlayer: maxSetScorePlayer,
                totalRounds: huidigeRonde,
                totalSets: setScores[0] + setScores[1],
                rounds: crokinoleRoundRecords
            )
            currentGameStats = stats

            let progression = crokinoleScoreProgression

            if isTeamMode {
                let teamsToSave = [
                    (teamName: teamWitNaam, playerNames: teamWitSpelers, score: setScores[0], isWinner: setScores[0] >= targetSets),
                    (teamName: teamZwartNaam, playerNames: teamZwartSpelers, score: setScores[1], isWinner: setScores[1] >= targetSets)
                ]
                scoreManager.saveTeamGame(
                    gameName: "Crockinole",
                    teams: teamsToSave,
                    scoreProgression: progression,
                    crokinoleStats: stats
                )
            } else {
                let detailed = [
                    (name: teamWitNaam, score: setScores[0]),
                    (name: teamZwartNaam, score: setScores[1])
                ]
                scoreManager.saveGame(
                    gameName: "Crockinole",
                    playerScores: detailed,
                    winnerName: winner,
                    scoreProgression: progression,
                    crokinoleStats: stats
                )
            }
            showWinnaarView = true
        }

        // Reset ronde-invoer voor de volgende ronde
        resetRonde()
        huidigeRonde += 1

        // Roteer de startspeler automatisch voor de volgende ronde (officiële regel)
        let total = max(1, alleSchutters.count)
        startSpelerIndex = (startSpelerIndex + 1) % total
        huidigeSchutterIndex = startSpelerIndex

        // Stuur live update naar 2e scherm indien actief
        let starterTeamIdx = (alleSchutters[safe: startSpelerIndex]?.isWit ?? true) ? 0 : 1
        LiveScoreboardManager.shared.publishDirectGameUpdate(
            gameName: "Crokinole",
            currentRound: huidigeRonde,
            summary: "Set \(huidigeSet) • Sets: \(teamWitNaam) \(setScores[0]) – \(setScores[1]) \(teamZwartNaam)",
            playerScores: [
                (teamWitNaam, totaleScores[0]),
                (teamZwartNaam, totaleScores[1])
            ],
            isLowestScoreWins: false,
            explicitDealerIndex: 1 - starterTeamIdx,
            explicitStarterIndex: starterTeamIdx
        )
    }

    private var crokinoleScoreProgression: [RoundScoreDataPoint] {
        var points: [RoundScoreDataPoint] = []
        points.append(RoundScoreDataPoint(round: 0, playerName: teamWitNaam, cumulativeScore: 0))
        points.append(RoundScoreDataPoint(round: 0, playerName: teamZwartNaam, cumulativeScore: 0))

        for rec in crokinoleRoundRecords {
            let witSets = rec.setScoresAfterRound[safe: 0] ?? 0
            let zwartSets = rec.setScoresAfterRound[safe: 1] ?? 0
            let witPts = rec.pointsInSetAfterRound[safe: 0] ?? 0
            let zwartPts = rec.pointsInSetAfterRound[safe: 1] ?? 0

            // 100 pt per gewonnen set + huidige set punten
            let witVal = (witSets * 100) + (rec.setWonInThisRound && rec.winningTeamName == teamWitNaam ? 0 : witPts)
            let zwartVal = (zwartSets * 100) + (rec.setWonInThisRound && rec.winningTeamName == teamZwartNaam ? 0 : zwartPts)

            points.append(RoundScoreDataPoint(
                round: rec.roundNumber,
                playerName: teamWitNaam,
                cumulativeScore: witVal
            ))
            points.append(RoundScoreDataPoint(
                round: rec.roundNumber,
                playerName: teamZwartNaam,
                cumulativeScore: zwartVal
            ))
        }

        return points
    }

    // MARK: - Rondegeschiedenis & Herstel

    private var historySheetView: some View {
        NavigationStack {
            List {
                // Live match records banner
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Image(systemName: "flame.fill")
                                .foregroundColor(.orange)
                            Text("Hoogste scores dit potje")
                                .font(.headline)
                                .fontWeight(.bold)
                            Spacer()
                        }

                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("IN 1 RONDE")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundColor(.orange)
                                Text(maxRoundScore > 0 ? "\(maxRoundScore) pt" : "-")
                                    .font(.title3)
                                    .fontWeight(.heavy)
                                if maxRoundScore > 0 {
                                    Text("\(maxRoundScorePlayer) • R\(maxRoundScoreRound)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.orange.opacity(0.12))
                            .cornerRadius(10)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("IN 1 SET")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundColor(.yellow)
                                Text(maxSetScore > 0 ? "\(maxSetScore) pt" : "-")
                                    .font(.title3)
                                    .fontWeight(.heavy)
                                if maxSetScore > 0 {
                                    Text("\(maxSetScorePlayer)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.yellow.opacity(0.12))
                            .cornerRadius(10)
                        }
                    }
                    .padding(.vertical, 4)
                }

                if rondeGeschiedenis.isEmpty {
                    Text("Er zijn nog geen voltooide rondes.")
                        .foregroundColor(.secondary)
                } else {
                    Section {
                        HStack(spacing: 8) {
                            Image(systemName: "hand.tap.fill")
                                .foregroundColor(.yellow)
                            Text("Houd een ronde ingedrukt om de stand daarnaartoe te herstellen.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 2)
                    }

                    ForEach(rondeGeschiedenis) { entry in
                        Section(header:
                            HStack {
                                Text("Ronde \(entry.ronde)")
                                Spacer()
                                Button(action: {
                                    restoreTargetEntry = entry
                                    showRestoreDialog = true
                                }) {
                                    Label("Herstel", systemImage: "arrow.uturn.backward.circle")
                                        .font(.caption2)
                                        .foregroundColor(.orange)
                                }
                            }
                        ) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("⚪ \(teamWitNaam): \(entry.scoreWit) pt")
                                        .font(.subheadline)
                                    Spacer()
                                    Text("⚫ \(teamZwartNaam): \(entry.scoreZwart) pt")
                                        .font(.subheadline)
                                }

                                Divider()

                                HStack {
                                    Text("Sets: \(entry.setScoresNaRonde[safe: 0] ?? 0) - \(entry.setScoresNaRonde[safe: 1] ?? 0)")
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.blue)
                                    Spacer()
                                    Text("Punten in set: \(entry.totaleScoresNaRonde[safe: 0] ?? 0) - \(entry.totaleScoresNaRonde[safe: 1] ?? 0)")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                            .contentShape(Rectangle())
                            .onLongPressGesture {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                restoreTargetEntry = entry
                                showRestoreDialog = true
                            }
                            .contextMenu {
                                Button(action: {
                                    openPuntenWijzigenVanuitGeschiedenis()
                                }) {
                                    Label("Punten direct wijzigen", systemImage: "pencil.line")
                                }
                                Button(role: .destructive, action: {
                                    herstelNaarStartVanRonde(entry)
                                }) {
                                    Label("Herstel naar start van Ronde \(entry.ronde)", systemImage: "arrow.uturn.backward")
                                }
                                Button(action: {
                                    herstelNaarEindeVanRonde(entry)
                                }) {
                                    Label("Herstel naar einde van Ronde \(entry.ronde)", systemImage: "arrow.uturn.forward")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Rondegeschiedenis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        openPuntenWijzigenVanuitGeschiedenis()
                    }) {
                        Label("Punten wijzigen", systemImage: "pencil.circle")
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Klaar") {
                        toonGeschiedenisSheet = false
                    }
                }
            }
        }
    }

    private func openPuntenWijzigenVanuitGeschiedenis() {
        toonGeschiedenisSheet = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            showPuntenWijzigenSheet = true
        }
    }

    private func herstelNaarStartVanRonde(_ entry: CrokinoleRondeEntry) {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        guard let idx = rondeGeschiedenis.firstIndex(where: { $0.id == entry.id }) else { return }
        let kept = Array(rondeGeschiedenis.prefix(idx))

        if let prev = kept.last {
            totaleScores = prev.totaleScoresNaRonde
            setScores = prev.setScoresNaRonde
        } else {
            totaleScores = [0, 0]
            setScores = [0, 0]
        }
        huidigeRonde = entry.ronde
        resetRonde()
        rondeGeschiedenis = kept
        crokinoleRoundRecords = Array(crokinoleRoundRecords.prefix(idx))
        toonGeschiedenisSheet = false
    }

    private func herstelNaarEindeVanRonde(_ entry: CrokinoleRondeEntry) {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
        guard let idx = rondeGeschiedenis.firstIndex(where: { $0.id == entry.id }) else { return }
        let kept = Array(rondeGeschiedenis.prefix(idx + 1))

        totaleScores = entry.totaleScoresNaRonde
        setScores = entry.setScoresNaRonde
        huidigeRonde = entry.ronde + 1
        resetRonde()
        rondeGeschiedenis = kept
        crokinoleRoundRecords = Array(crokinoleRoundRecords.prefix(idx + 1))
        toonGeschiedenisSheet = false
    }

    private func resetGame() {
        scores = [0, 0]
        setScores = [0, 0]
        totaleScores = [0, 0]
        huidigeRonde = 1
        huidigeSet = 1
        startSpelerIndex = 0
        huidigeSchutterIndex = 0
        rondeGeschiedenis = []
        crokinoleRoundRecords = []
        maxRoundScore = 0
        maxRoundScorePlayer = ""
        maxRoundScoreRound = 1
        maxSetScore = 0
        maxSetScorePlayer = ""
        maxDifferential = 0
        currentGameStats = nil
        resetSchijven()
        winnaarTeam = nil
        showWinnaarView = false
    }
}

#Preview {
    NavigationStack {
        CrockinoleGameView(
            isTeamMode: true,
            teamWitNaam: "The Aces",
            teamWitSpelers: ["Niels", "Tom"],
            teamZwartNaam: "The Kings",
            teamZwartSpelers: ["Lisa", "Sam"],
            puntenMethode: "Berekend"
        )
    }
}
