import SwiftUI
import Charts

/// Model voor één beurt-snapshot (voor geschiedenis, herstellen en de scoreverloop-grafiek)
struct RegenwormenTurnSnapshot: Identifiable {
    let id: UUID
    let beurtNummer: Int
    let spelerIndex: Int
    let spelerNaam: String
    let actieOmschrijving: String
    let tafelStenen: [Int]
    let omgedraaideStenen: Set<Int>
    let spelerStapels: [[Int]]
    let scoresNaBeurt: [Int] // Aantal wormen per speler na deze beurt
    let raafFiches: [Int]
    let specialistOwners: [String: Int]
    let specialistOnStone: [String: Int]

    init(
        id: UUID = UUID(),
        beurtNummer: Int,
        spelerIndex: Int,
        spelerNaam: String,
        actieOmschrijving: String,
        tafelStenen: [Int],
        omgedraaideStenen: Set<Int>,
        spelerStapels: [[Int]],
        scoresNaBeurt: [Int],
        raafFiches: [Int] = [],
        specialistOwners: [String: Int] = [:],
        specialistOnStone: [String: Int] = [:]
    ) {
        self.id = id
        self.beurtNummer = beurtNummer
        self.spelerIndex = spelerIndex
        self.spelerNaam = spelerNaam
        self.actieOmschrijving = actieOmschrijving
        self.tafelStenen = tafelStenen
        self.omgedraaideStenen = omgedraaideStenen
        self.spelerStapels = spelerStapels
        self.scoresNaBeurt = scoresNaBeurt
        self.raafFiches = raafFiches
        self.specialistOwners = specialistOwners
        self.specialistOnStone = specialistOnStone
    }
}

enum RegenwormenViewTab: String, CaseIterable, Identifiable {
    case beurtInvoer = "Beurt voor beurt"
    case eindstand = "Eindstand"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .beurtInvoer: return "hand.tap.fill"
        case .eindstand: return "square.grid.4x4.fill"
        }
    }
}

struct RegenwormenGameView: View {
    var spelers: [Player]
    let gebruikUitbreiding: Bool

    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var activeGameManager = ActiveGameManager.shared

    // Huidige geselecteerde weergave tab
    @State private var geselecteerdeTab: RegenwormenViewTab

    // Geselecteerde speler voor directe eindstand invoer
    @State private var geselecteerdeSpelerIndexVoorEindstand: Int = 0

    // Actieve speler en beurt (voor beurt-voor-beurt invoer)
    @State private var actieveSpelerIndex: Int = 0
    @State private var beurtNummer: Int = 1

    // Staat van de stenen (21..36, of bij uitbreiding: 11, 13, 21..36)
    // Tafelstenen: stenen die nog open op de barbecue liggen (gesorteerd)
    @State private var tafelStenen: [Int]
    // Omgedraaide stenen: stenen die na een mislukte worp omgedraaid zijn (uit het spel)
    @State private var omgedraaideStenen: Set<Int> = []
    // Stapel stenen per speler (onderste steen op index 0, bovenste steen op .last)
    @State private var spelerStapels: [[Int]]
    // Uitbreiding: Raaf-regenwormfiches (+1 worm elk, max 7 totaal) per speler
    @State private var raafFiches: [Int]
    // Uitbreiding: Eigenaar per specialist (index in spelers)
    @State private var specialistOwners: [String: Int] = [:]
    // Uitbreiding: Op welke barbecue-steen staat elk dier nu (start: 11, 21, 23, 25, 27)
    @State private var specialistOnStone: [String: Int]
    // Uitbreiding: Algemene "Verplaats dier"-sheet voor alle 5 specialisten
    @State private var moveSpecialistId: String? = nil
    // Uitbreiding: Keuze bij 2e specialist (max 1 tegelijk)
    @State private var pendingSpecialistChoice: (spelerIndex: Int, oudId: String, nieuwId: String, steenNummer: Int?, targetStealIdx: Int?)? = nil
    @State private var showSpecialistChoiceDialog: Bool = false
    // Uitbreiding: Keuze bij aanval op speler met 🐔 Kloek
    @State private var pendingKloekAttack: (targetIndex: Int, beschermdeSteen: Int)? = nil
    @State private var showKloekAttackDialog: Bool = false

    // Geschiedenis van beurten (voor herstel en grafiek)
    @State private var geschiedenis: [RegenwormenTurnSnapshot] = []

    // Dialogen en sheets
    @State private var toonGeschiedenisSheet: Bool = false
    @State private var showMoveStonesSheet: Bool = false
    @State private var selectedMoveStone: Int? = nil
    @State private var dropHighlightTarget: String? = nil
    @State private var restoreTargetEntry: RegenwormenTurnSnapshot? = nil
    @State private var showRestoreDialog: Bool = false
    @State private var showConfirmMisluktDialog: Bool = false
    @State private var showResetDialog: Bool = false
    @State private var transferPending: (steen: Int, van: Int, naar: Int)? = nil
    @State private var showTransferDialog: Bool = false
    @State private var showWinnaarView: Bool = false
    @State private var winnaar: Player?
    @State private var laatsteMelding: String? = nil

    // Kleurenpalet voor spelers (duidelijk herkenbaar per steen)
    private let spelerKleuren: [Color] = [
        Color(red: 0.18, green: 0.65, blue: 1.00), // Sky Blue
        Color(red: 1.00, green: 0.50, blue: 0.15), // Coral Orange
        Color(red: 0.65, green: 0.30, blue: 0.95), // Purple
        Color(red: 0.18, green: 0.80, blue: 0.44), // Emerald Green
        Color(red: 0.95, green: 0.25, blue: 0.45), // Pink/Red
        Color(red: 0.10, green: 0.85, blue: 0.85), // Cyan
        Color(red: 1.00, green: 0.78, blue: 0.15)  // Amber / Sun Yellow
    ]

    init(spelers: [Player], initialTab: RegenwormenViewTab = .beurtInvoer, gebruikUitbreiding: Bool = false) {
        self.spelers = spelers
        self.gebruikUitbreiding = gebruikUitbreiding
        _geselecteerdeTab = State(initialValue: initialTab)
        _tafelStenen = State(initialValue: gebruikUitbreiding ? ([11, 13] + Array(21...36)) : Array(21...36))
        _spelerStapels = State(initialValue: Array(repeating: [Int](), count: spelers.count))
        _raafFiches = State(initialValue: Array(repeating: 0, count: spelers.count))
        _specialistOnStone = State(initialValue: gebruikUitbreiding ? [
            "worm": 11,
            "kloek": 21,
            "raaf": 23,
            "wezel": 25,
            "goud": 27
        ] : [:])
    }

    private var alleSpelStenen: [Int] {
        gebruikUitbreiding ? ([11, 13] + Array(21...36)) : Array(21...36)
    }

    private var totaalUitgedeeldeRaafFiches: Int {
        raafFiches.reduce(0, +)
    }

    private let uitbreidingSpecialisten: [(id: String, emoji: String, kort: String, naam: String, startSteen: Int, kracht: String)] = [
        ("worm", "🪱", "Blik", "Ingeblikte worm", 11, "Telt als worm (5 pt) zonder gegooide worm"),
        ("kloek", "🐔", "Kloek", "Kloek", 21, "Beschermt bovenste steen bij stelen & mislukt"),
        ("raaf", "🐦‍⬛", "Raaf", "Raaf", 23, "Geeft +1 🪱 fiche & vliegt naar vrije steen"),
        ("wezel", "🦡", "Wezel", "Wezel", 25, "1× per beurt alle stenen hergooien"),
        ("goud", "🎲", "Goud", "Gouden steen", 27, "Extra 9e dobbelsteen (3× worm, 3× 1)")
    ]

    private func specialistInfo(for id: String) -> (id: String, emoji: String, kort: String, naam: String, startSteen: Int, kracht: String)? {
        uitbreidingSpecialisten.first { $0.id == id }
    }

    /// Welk dier staat momenteel op deze open barbecue-steen?
    private func specialistOpSteen(_ nummer: Int) -> (id: String, emoji: String, kort: String, naam: String, startSteen: Int, kracht: String)? {
        guard gebruikUitbreiding else { return nil }
        for spec in uitbreidingSpecialisten {
            if specialistOnStone[spec.id] == nummer {
                return spec
            }
        }
        return nil
    }

    /// Welke specialist bezit deze speler (max 1 tegelijk)?
    private func specialistVanSpeler(_ spelerIndex: Int) -> (id: String, emoji: String, kort: String, naam: String, startSteen: Int, kracht: String)? {
        guard gebruikUitbreiding else { return nil }
        for spec in uitbreidingSpecialisten where spec.id != "raaf" {
            if specialistOwners[spec.id] == spelerIndex {
                return spec
            }
        }
        return nil
    }

    private func heeftKloek(_ spelerIndex: Int) -> Bool {
        gebruikUitbreiding && specialistOwners["kloek"] == spelerIndex
    }

    /// Vrije open stenen op de barbecue (NOOIT 2 dieren op 1 steen!)
    private func vrijeBarbecueStenen(exclusief specialistId: String? = nil) -> [Int] {
        let bezet = Set(specialistOnStone.compactMap { (key, val) in
            key == specialistId ? nil : val
        })
        return tafelStenen.filter { !bezet.contains($0) }.sorted()
    }

    /// Zet een specialist terug op de laagste vrije open steen op de barbecue (of uit het spel als geen vrije steen over is)
    @discardableResult
    private func plaatsSpecialistOpLaagsteVrijeSteen(_ id: String) -> Int? {
        specialistOwners.removeValue(forKey: id)
        if let target = vrijeBarbecueStenen(exclusief: id).first {
            specialistOnStone[id] = target
            return target
        } else {
            specialistOnStone.removeValue(forKey: id)
            return nil
        }
    }

    /// Geeft een specialist aan een speler; heeft die speler er al 1, dan gaat de oude terug naar de laagste vrije steen
    @discardableResult
    private func geefSpecialistAanSpeler(_ id: String, spelerIndex: Int) -> String? {
        specialistOnStone.removeValue(forKey: id)
        var extraMelding: String? = nil
        if let huidige = specialistVanSpeler(spelerIndex), huidige.id != id {
            if let terugSteen = plaatsSpecialistOpLaagsteVrijeSteen(huidige.id) {
                extraMelding = "\(huidige.emoji) \(huidige.naam) → steen \(terugSteen)"
            } else {
                extraMelding = "\(huidige.emoji) \(huidige.naam) uit spel"
            }
        }
        specialistOwners[id] = spelerIndex
        return extraMelding
    }

    /// Houdt de laatste beurt-snapshot synchroon bij handmatige verplaatsingen
    private func syncLastSnapshotSpecialists() {
        guard !geschiedenis.isEmpty else { return }
        let last = geschiedenis[geschiedenis.count - 1]
        geschiedenis[geschiedenis.count - 1] = RegenwormenTurnSnapshot(
            id: last.id,
            beurtNummer: last.beurtNummer,
            spelerIndex: last.spelerIndex,
            spelerNaam: last.spelerNaam,
            actieOmschrijving: last.actieOmschrijving,
            tafelStenen: tafelStenen,
            omgedraaideStenen: omgedraaideStenen,
            spelerStapels: spelerStapels,
            scoresNaBeurt: spelers.indices.map { totaleWormen(voor: $0) },
            raafFiches: raafFiches,
            specialistOwners: specialistOwners,
            specialistOnStone: specialistOnStone
        )
    }

    private func kleur(voor spelerIndex: Int) -> Color {
        spelerKleuren[spelerIndex % spelerKleuren.count]
    }

    // Wormwaarde per steen (11, 13 en 21..36)
    private func wormen(voor steenNummer: Int) -> Int {
        switch steenNummer {
        case 11, 13, 21...24: return 1
        case 25...28: return 2
        case 29...32: return 3
        default: return 4
        }
    }

    // Totaal aantal wormen voor een speler (incl. optionele Raaf-fiches uit uitbreiding)
    private func totaleWormen(voor spelerIndex: Int) -> Int {
        guard spelerIndex < spelerStapels.count else { return 0 }
        let steenWormen = spelerStapels[spelerIndex].reduce(0) { $0 + wormen(voor: $1) }
        let extraFiches = (gebruikUitbreiding && raafFiches.indices.contains(spelerIndex)) ? raafFiches[spelerIndex] : 0
        return steenWormen + extraFiches
    }

    // Eigenaar van een steen (speler-index + of het de bovenste steen is)
    private func eigenaar(van steenNummer: Int) -> (spelerIndex: Int, isBovenste: Bool)? {
        for (idx, stapel) in spelerStapels.enumerated() {
            if let pos = stapel.firstIndex(of: steenNummer) {
                return (spelerIndex: idx, isBovenste: pos == stapel.count - 1)
            }
        }
        return nil
    }

    private var actieveSpeler: Player {
        guard !spelers.isEmpty else { return Player(name: "") }
        return spelers[actieveSpelerIndex % spelers.count]
    }

    private var actieveKleur: Color {
        kleur(voor: actieveSpelerIndex)
    }

    // MARK: - Body

    var body: some View {
        mainScrollContent
            .scrollContentBackground(.hidden)
            .safeAreaInset(edge: .top, spacing: 0) {
                if geselecteerdeTab == .beurtInvoer {
                    activePlayerStickyHeader
                }
            }
            .background(backgroundLayer)
            .navigationTitle(geselecteerdeTab == .beurtInvoer ? "Regenwormen • \(actieveSpeler.name)" : "Regenwormen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 12) {
                        Button(action: {
                            HapticManager.shared.light()
                            selectedMoveStone = nil
                            showMoveStonesSheet = true
                        }) {
                            Image(systemName: "arrow.left.arrow.right.circle")
                                .foregroundColor(.orange)
                        }
                        .accessibilityLabel("Stenen verplaatsen")

                        Button(action: {
                            HapticManager.shared.light()
                            toonGeschiedenisSheet = true
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundColor(.orange)
                        }
                        .accessibilityLabel("Beurtengeschiedenis")
                    }
                }
            }
            .sheet(isPresented: $toonGeschiedenisSheet) {
                geschiedenisSheetView
            }
            .sheet(isPresented: $showMoveStonesSheet) {
                stenenVerplaatsenSheetView
            }
        .confirmationDialog(
            "Steen overdragen?",
            isPresented: $showTransferDialog,
            titleVisibility: .visible
        ) {
            if let p = transferPending {
                Button("Verplaats naar \(spelers[p.naar].name)") {
                    bevestigTransfer()
                }
            }
            Button("Annuleren", role: .cancel) {
                transferPending = nil
            }
        } message: {
            if let p = transferPending {
                Text("Steen \(p.steen) is momenteel van \(spelers[p.van].name). Wil je deze toewijzen aan \(spelers[p.naar].name)?")
            }
        }
        .confirmationDialog(
            "Alle stenen wissen?",
            isPresented: $showResetDialog,
            titleVisibility: .visible
        ) {
            Button("Alles wissen", role: .destructive) {
                resetGame()
            }
            Button("Annuleren", role: .cancel) {}
        } message: {
            Text("Alle stenen worden weer vrijgegeven.")
        }
        .confirmationDialog(
            heeftKloek(actieveSpelerIndex) ? "🐔 Mislukte worp met Kloek!" : "Mislukte worp?",
            isPresented: $showConfirmMisluktDialog,
            titleVisibility: .visible
        ) {
            if heeftKloek(actieveSpelerIndex) {
                Button("🐔 Kloek inleveren (steen blijft veilig, hoogste steen om)") {
                    voerMislukteWorpUit(metKloekBescherming: true, draaiTafelSteenOm: true)
                }
                Button("🐔 Kloek vangt alles op (steen & tafel ongewijzigd)") {
                    voerMislukteWorpUit(metKloekBescherming: true, draaiTafelSteenOm: false)
                }
                Button("Normale mislukte worp (steen + Kloek terug)", role: .destructive) {
                    voerMislukteWorpUit(metKloekBescherming: false, draaiTafelSteenOm: true)
                }
            } else {
                Button("Mislukte Worp (Bovenste steen terugleggen)", role: .destructive) {
                    voerMislukteWorpUit(metKloekBescherming: false, draaiTafelSteenOm: true)
                }
            }
            Button("Annuleren", role: .cancel) {}
        } message: {
            if heeftKloek(actieveSpelerIndex) {
                Text("\(actieveSpeler.name) bezit de 🐔 Kloek! Lever de Kloek in (terug op de laagste vrije steen) om je bovenste steen en punten veilig te houden.")
            } else if let topSteen = spelerStapels[safe: actieveSpelerIndex]?.last {
                let extraSpec = specialistVanSpeler(actieveSpelerIndex).map { " Ook \($0.emoji) \($0.naam) gaat terug naar tafel." } ?? ""
                Text("De bovenste steen (\(topSteen)) van \(actieveSpeler.name) gaat terug naar de tafel. De hoogste open steen op tafel wordt omgedraaid.\(extraSpec)")
            } else {
                Text("\(actieveSpeler.name) heeft geen stenen. De hoogste open steen op tafel wordt omgedraaid.")
            }
        }
        .sheet(isPresented: Binding(
            get: { moveSpecialistId != nil },
            set: { if !$0 { moveSpecialistId = nil } }
        )) {
            if let specId = moveSpecialistId {
                moveSpecialistSheetView(specId: specId)
            }
        }
        .confirmationDialog(
            "Max. 1 specialist! Welke wil je houden?",
            isPresented: $showSpecialistChoiceDialog,
            titleVisibility: .visible
        ) {
            if let choice = pendingSpecialistChoice,
               let oud = specialistInfo(for: choice.oudId),
               let nieuw = specialistInfo(for: choice.nieuwId) {
                Button("Behoud \(nieuw.emoji) \(nieuw.naam) (\(oud.emoji) → barbecue)") {
                    voltooiSpecialistKeuze(choice: choice, houdNieuwe: true)
                }
                Button("Behoud \(oud.emoji) \(oud.naam) (\(nieuw.emoji) → barbecue)") {
                    voltooiSpecialistKeuze(choice: choice, houdNieuwe: false)
                }
            }
            Button("Annuleren", role: .cancel) {
                pendingSpecialistChoice = nil
            }
        } message: {
            if let choice = pendingSpecialistChoice,
               let oud = specialistInfo(for: choice.oudId),
               let nieuw = specialistInfo(for: choice.nieuwId),
               spelers.indices.contains(choice.spelerIndex) {
                Text("\(spelers[choice.spelerIndex].name) heeft al \(oud.emoji) \(oud.naam) en krijgt \(nieuw.emoji) \(nieuw.naam). Kies welke specialist je houdt; de andere gaat naar de laagste vrije open steen op tafel.")
            }
        }
        .confirmationDialog(
            "🐔 Kloek beschermt deze steen!",
            isPresented: $showKloekAttackDialog,
            titleVisibility: .visible
        ) {
            if let attack = pendingKloekAttack, spelers.indices.contains(attack.targetIndex) {
                Button("🐔 Kloek terug op barbecue (steen \(attack.beschermdeSteen) blijft veilig)") {
                    handelKloekAanvalAf(targetIndex: attack.targetIndex, beschermdeSteen: attack.beschermdeSteen, neemKloekOver: false)
                }
                Button("🐔 \(actieveSpeler.name) pakt Kloek af (steen \(attack.beschermdeSteen) blijft veilig)") {
                    handelKloekAanvalAf(targetIndex: attack.targetIndex, beschermdeSteen: attack.beschermdeSteen, neemKloekOver: true)
                }
            }
            Button("Annuleren", role: .cancel) {
                pendingKloekAttack = nil
            }
        } message: {
            if let attack = pendingKloekAttack, spelers.indices.contains(attack.targetIndex) {
                Text("De bovenste steen (\(attack.beschermdeSteen)) van \(spelers[attack.targetIndex].name) blijft veilig liggen. Kies wat er met de Kloek gebeurt.")
            }
        }
        .confirmationDialog(
            "Beurt herstellen?",
            isPresented: $showRestoreDialog,
            titleVisibility: .visible
        ) {
            if let entry = restoreTargetEntry {
                Button("Herstel naar Beurt \(entry.beurtNummer)", role: .destructive) {
                    herstelNaarBeurt(entry)
                }
            }
            Button("Annuleren", role: .cancel) {}
        } message: {
            if let entry = restoreTargetEntry {
                Text("De stand wordt exact teruggezet naar beurt \(entry.beurtNummer) (\(entry.actieOmschrijving)).")
            }
        }
        .navigationDestination(isPresented: $showWinnaarView) {
            if let winnaar = winnaar {
                WinnaarView(
                    gameName: "Regenwormen",
                    winnaar: winnaar,
                    sortedSpelers: sortedSpelersResultaat,
                    sortedScores: sortedScoresResultaat,
                    isLowestScoreWins: false,
                    scoreProgression: scoreDataPoints,
                    onReset: resetGame
                )
            }
        }
        .onAppear {
            restoreDraftIfNeeded()
        }
    }

    // MARK: - Sticky Pinned Header voor Beurt-Invoer

    private var activePlayerStickyHeader: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Avatar met spelerskleur en puls
                ZStack {
                    Circle()
                        .fill(actieveKleur)
                        .frame(width: 44, height: 44)
                        .shadow(color: actieveKleur.opacity(0.45), radius: 4, x: 0, y: 2)

                    Text(playerInitials(actieveSpeler.name))
                        .font(.system(size: 16, weight: .black))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("PUNTEN INVOEREN VOOR:")
                            .font(.system(size: 10, weight: .black))
                            .foregroundColor(actieveKleur)
                            .tracking(0.6)

                        Text("• Beurt \(beurtNummer)")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.secondary)
                    }

                    Text(actieveSpeler.name)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    if gebruikUitbreiding {
                        HStack(spacing: 6) {
                            if let spec = specialistVanSpeler(actieveSpelerIndex) {
                                Text("\(spec.emoji) \(spec.naam)")
                                    .font(.system(size: 10, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.2))
                                    .foregroundColor(.orange)
                                    .clipShape(Capsule())
                            }
                            let fCount = raafFiches[safe: actieveSpelerIndex] ?? 0
                            if fCount > 0 {
                                Text("+\(fCount) 🪱 fiche")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }

                Spacer()

                // Wissel knop menu om snel van beurt/speler te wisselen indien nodig
                Menu {
                    ForEach(spelers.indices, id: \.self) { idx in
                        Button(action: {
                            withAnimation {
                                actieveSpelerIndex = idx
                            }
                        }) {
                            HStack {
                                Text(spelers[idx].name)
                                if idx == actieveSpelerIndex {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(actieveKleur)
                        .padding(7)
                        .background(actieveKleur.opacity(0.12))
                        .clipShape(Circle())
                }

                // Aantal stenen van deze actieve speler (wormen blijven geheim tijdens het spel)
                let stoneCount = spelerStapels[safe: actieveSpelerIndex]?.count ?? 0
                HStack(spacing: 5) {
                    Image(systemName: "square.stack.3d.up.fill")
                        .font(.system(size: 13))
                        .foregroundColor(actieveKleur)

                    Text("\(stoneCount)")
                        .font(.system(size: 20, weight: .black))
                        .foregroundColor(actieveKleur)

                    Text(stoneCount == 1 ? "steen" : "stenen")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(actieveKleur.opacity(0.14))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(actieveKleur.opacity(0.4), lineWidth: 1)
                )
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                Color(UIColor.secondarySystemGroupedBackground)
                    .overlay(actieveKleur.opacity(0.12))
            )

            // Dikke gekleurde accent-lijn onderaan
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [actieveKleur, actieveKleur.opacity(0.4)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 3)
                .shadow(color: actieveKleur.opacity(0.35), radius: 2, x: 0, y: 1)
        }
        .shadow(color: Color.black.opacity(0.08), radius: 5, x: 0, y: 3)
        .animation(.easeInOut(duration: 0.25), value: actieveSpelerIndex)
    }

    private func playerInitials(_ name: String) -> String {
        let parts = name.split(separator: " ").map { String($0) }
        if parts.count >= 2, let first = parts.first?.first, let second = parts[1].first {
            return "\(first)\(second)".uppercased()
        } else if let first = name.first {
            return String(first).uppercased()
        }
        return "?"
    }

    // MARK: - Modus 1: Eindstand (Stenen invullen per speler)

    private var eindstandStenenView: some View {
        VStack(spacing: 16) {
            // Speler Selector Kaarten
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Kies speler om stenen toe te wijzen:")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.secondary)

                    Spacer()

                    Text("Tik op een steen hieronder")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(spelers.indices, id: \.self) { idx in
                            let player = spelers[idx]
                            let isSelected = geselecteerdeSpelerIndexVoorEindstand == idx
                            let playerColor = kleur(voor: idx)
                            let count = spelerStapels[idx].count

                            Button(action: {
                                HapticManager.shared.selection()
                                geselecteerdeSpelerIndexVoorEindstand = idx
                            }) {
                                VStack(spacing: 4) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(playerColor)
                                            .frame(width: 10, height: 10)
                                        Text(player.name)
                                            .font(.headline)
                                            .foregroundColor(isSelected ? .white : .primary)
                                            .lineLimit(1)
                                    }

                                    HStack(spacing: 4) {
                                        Image(systemName: "square.stack.3d.up.fill")
                                            .font(.caption2)
                                        Text("\(count) \(count == 1 ? "steen" : "stenen")")
                                            .font(.caption)
                                            .fontWeight(.bold)
                                    }
                                    .foregroundColor(isSelected ? .white : playerColor)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(isSelected ? playerColor : Color(UIColor.secondarySystemBackground))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(playerColor, lineWidth: isSelected ? 2.5 : 1)
                                )
                                .shadow(color: isSelected ? playerColor.opacity(0.3) : Color.clear, radius: 4, x: 0, y: 2)
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                    }
                    .padding(.horizontal)
                }
            }

            // Indicatie actieve toewijzing & tip
            let activePlayer = spelers[geselecteerdeSpelerIndexVoorEindstand]
            let activeCol = kleur(voor: geselecteerdeSpelerIndexVoorEindstand)
            HStack(spacing: 6) {
                Image(systemName: "hand.tap.fill")
                    .foregroundColor(activeCol)
                Text("Stenen toewijzen aan ")
                    .foregroundColor(.secondary)
                + Text(activePlayer.name)
                    .bold()
                    .foregroundColor(activeCol)
                + Text(" • Kleurt mee!")
                    .foregroundColor(.secondary)
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(activeCol.opacity(0.12))
            .cornerRadius(8)
            .padding(.horizontal)

            // Laatste actie / feedback snackbar
            if let melding = laatsteMelding {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.caption)
                    Text(melding)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                }
                .padding(.horizontal)
                .transition(.opacity)
            }

            // Stenen Raster (21 t/m 36, of 11, 13 & 21 t/m 36 bij uitbreiding)
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(gebruikUitbreiding ? "Regenwormen Stenen (11, 13 & 21–36)" : "Regenwormen Stenen (21 t/m 36)", systemImage: "square.grid.4x4.fill")
                        .font(.headline)
                        .foregroundColor(.orange)
                    Spacer()
                    Text("Elke steen max 1x!")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                    ForEach(alleSpelStenen, id: \.self) { nummer in
                        let info = eigenaar(van: nummer)
                        let wCount = wormen(voor: nummer)

                        Button(action: {
                            HapticManager.shared.medium()
                            toggleSteenVoorEindstand(nummer)
                        }) {
                            VStack(spacing: 3) {
                                Text("\(nummer)")
                                    .font(.title3)
                                    .fontWeight(.black)
                                    .foregroundColor(info != nil ? .primary : Color.primary.opacity(0.85))

                                HStack(spacing: 1.5) {
                                    ForEach(0..<wCount, id: \.self) { _ in
                                        Text("🪱")
                                            .font(.system(size: 9))
                                    }
                                }

                                // Eigenaar Capsule of Vrij
                                if let eig = info {
                                    let eigKleur = kleur(voor: eig.spelerIndex)
                                    Text(spelers[eig.spelerIndex].name)
                                        .font(.system(size: 8, weight: .bold))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(eigKleur)
                                        .clipShape(Capsule())
                                } else {
                                    Text("Vrij")
                                        .font(.system(size: 8, weight: .semibold))
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .clipShape(Capsule())
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                Group {
                                    if let eig = info {
                                        kleur(voor: eig.spelerIndex).opacity(0.18)
                                    } else {
                                        Color(UIColor.secondarySystemBackground)
                                    }
                                }
                            )
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(
                                        info != nil ? kleur(voor: info!.spelerIndex) : Color.orange.opacity(0.3),
                                        lineWidth: info != nil ? 2.5 : 1
                                    )
                            )
                            .shadow(
                                color: info != nil ? kleur(voor: info!.spelerIndex).opacity(0.2) : Color.black.opacity(0.03),
                                radius: 3,
                                x: 0,
                                y: 1
                            )
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.horizontal)
            }

            Divider()
                .padding(.horizontal)

            // Overzicht per speler met bezeten stenen
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Overzicht Stenen per Speler")
                        .font(.headline)
                    Spacer()
                    Button(action: {
                        showResetDialog = true
                    }) {
                        Text("Alles wissen")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                .padding(.horizontal)

                VStack(spacing: 8) {
                    ForEach(spelers.indices, id: \.self) { idx in
                        let player = spelers[idx]
                        let pColor = kleur(voor: idx)
                        let stapel = spelerStapels[idx].sorted()

                        HStack(spacing: 10) {
                            Circle()
                                .fill(pColor)
                                .frame(width: 10, height: 10)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(player.name)
                                    .font(.subheadline)
                                    .fontWeight(.bold)

                                if stapel.isEmpty {
                                    Text("Nog geen stenen gekozen")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                } else {
                                    Text("Stenen: " + stapel.map { "\($0)" }.joined(separator: ", "))
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }

                            Spacer()

                            HStack(spacing: 4) {
                                Text("\(stapel.count)")
                                    .font(.headline)
                                    .fontWeight(.black)
                                    .foregroundColor(pColor)
                                Text(stapel.count == 1 ? "steen" : "stenen")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(10)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(10)
                        .padding(.horizontal)
                    }
                }
            }
        }
    }

    /// Steen aanklikken in de eindstand weergave
    private func toggleSteenVoorEindstand(_ nummer: Int) {
        if let eig = eigenaar(van: nummer) {
            if eig.spelerIndex == geselecteerdeSpelerIndexVoorEindstand {
                // Eigenaar tikt eigen steen aan: ontkoppel steen (maak weer vrij)
                HapticManager.shared.medium()
                spelerStapels[geselecteerdeSpelerIndexVoorEindstand].removeAll { $0 == nummer }
                if !tafelStenen.contains(nummer) {
                    tafelStenen.append(nummer)
                    tafelStenen.sort()
                }
                let spelerNaam = spelers[geselecteerdeSpelerIndexVoorEindstand].name
                laatsteMelding = "Steen \(nummer) ontkoppeld van \(spelerNaam)"
                saveDraft()
            } else {
                // Steen is van een andere speler: vraag bevestiging voor overdracht
                HapticManager.shared.warning()
                transferPending = (steen: nummer, van: eig.spelerIndex, naar: geselecteerdeSpelerIndexVoorEindstand)
                showTransferDialog = true
            }
        } else {
            // Steen is nog vrij: wijs toe aan huidige speler
            HapticManager.shared.medium()
            tafelStenen.removeAll { $0 == nummer }
            omgedraaideStenen.remove(nummer)
            spelerStapels[geselecteerdeSpelerIndexVoorEindstand].append(nummer)
            let spelerNaam = spelers[geselecteerdeSpelerIndexVoorEindstand].name
            laatsteMelding = "\(spelerNaam) krijgt steen \(nummer)"
            saveDraft()
        }
    }

    private func bevestigTransfer() {
        guard let pending = transferPending else { return }
        HapticManager.shared.medium()
        spelerStapels[pending.van].removeAll { $0 == pending.steen }
        spelerStapels[pending.naar].append(pending.steen)
        let vanNaam = spelers[pending.van].name
        let naarNaam = spelers[pending.naar].name
        laatsteMelding = "Steen \(pending.steen) verplaatst van \(vanNaam) naar \(naarNaam)"
        transferPending = nil
        saveDraft()
    }

    // MARK: - Modus 2: Beurt Invoer (Stenen op tafel + Bovenste steen afpakken)

    private var beurtInvoerView: some View {
        VStack(spacing: 20) {
            // SECTIE 1: Stenen op tafel
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Stenen op tafel", systemImage: "flame.fill")
                        .font(.headline)
                        .foregroundColor(.orange)
                        .lineLimit(1)

                    Spacer()

                    Text("\(tafelStenen.count) open stenen")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal)

                // Duidelijke actieve speler instructie banner (op 1 regel)
                HStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill")
                        .foregroundColor(actieveKleur)
                        .font(.system(size: 12, weight: .semibold))
                    Text("Tik op een steen om te pakken voor ")
                        .foregroundColor(.secondary)
                    + Text(actieveSpeler.name)
                        .bold()
                        .foregroundColor(actieveKleur)
                }
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(actieveKleur.opacity(0.14))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(actieveKleur.opacity(0.35), lineWidth: 1)
                )
                .padding(.horizontal)

                if tafelStenen.isEmpty {
                    VStack(spacing: 6) {
                        Text("🔥 De barbecue is leeg!")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                        Text("Er liggen geen stenen meer op tafel. Het spel kan worden afgerond!")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(12)
                    .padding(.horizontal)
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                        ForEach(tafelStenen, id: \.self) { nummer in
                            let spec = specialistOpSteen(nummer)
                            Button(action: {
                                HapticManager.shared.medium()
                                pakSteenVanTafel(nummer)
                            }) {
                                dominoTileView(
                                    nummer: nummer,
                                    wormenAantal: wormen(voor: nummer),
                                    accentKleur: spec != nil ? .purple : .orange,
                                    badgeText: spec != nil ? "\(spec!.emoji) \(spec!.kort)" : (nummer == 11 || nummer == 13 ? "Exact!" : "Op tafel")
                                )
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                    }
                    .padding(.horizontal)
                }

                // Snelle Dubbel-1 Fiche knop bij Regenwormen Extra
                if gebruikUitbreiding {
                    HStack(spacing: 8) {
                        Button(action: {
                            HapticManager.shared.medium()
                            if totaalUitgedeeldeRaafFiches < 7, raafFiches.indices.contains(actieveSpelerIndex) {
                                raafFiches[actieveSpelerIndex] += 1
                                laatsteMelding = "\(actieveSpeler.name) krijgt +1 🪱 regenwormfiche (dubbel 1)!"
                                saveDraft()
                            }
                        }) {
                            HStack(spacing: 6) {
                                Text("🎲🎲")
                                Text("Dubbel 1 → +1 🪱 Fiche voor \(actieveSpeler.name)")
                                    .font(.caption.bold())
                                    .lineLimit(1)
                                Spacer()
                                Text("\(7 - totaalUitgedeeldeRaafFiches) over")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.2))
                                    .clipShape(Capsule())
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .foregroundColor(totaalUitgedeeldeRaafFiches < 7 ? .orange : .secondary)
                            .cornerRadius(10)
                            .overlay(
                                RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.orange.opacity(0.35), lineWidth: 1)
                            )
                        }
                        .disabled(totaalUitgedeeldeRaafFiches >= 7)
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal)
                }
            }

            // SECTIE 2: Steen afpakken
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Steen afpakken", systemImage: "hand.raised.fill")
                        .font(.headline)
                        .foregroundColor(.purple)
                        .lineLimit(1)

                    Spacer()

                    Text("Alleen bovenste steen zichtbaar")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal)

                // Duidelijke actieve speler instructie banner voor afpakken (op 1 regel)
                HStack(spacing: 6) {
                    Image(systemName: "hand.raised.fill")
                        .foregroundColor(actieveKleur)
                        .font(.system(size: 12, weight: .semibold))
                    Text("Tik op de bovenste steen om af te pakken voor ")
                        .foregroundColor(.secondary)
                    + Text(actieveSpeler.name)
                        .bold()
                        .foregroundColor(actieveKleur)
                }
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(actieveKleur.opacity(0.14))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(actieveKleur.opacity(0.35), lineWidth: 1)
                )
                .padding(.horizontal)

                let medespelers = spelers.indices.filter { $0 != actieveSpelerIndex }
                if medespelers.isEmpty {
                    Text("Geen medespelers")
                        .font(.caption)
                        .padding(.horizontal)
                } else {
                    VStack(spacing: 10) {
                        ForEach(medespelers, id: \.self) { otherIdx in
                            let otherPlayer = spelers[otherIdx]
                            let otherKleur = kleur(voor: otherIdx)
                            let otherStapel = spelerStapels[otherIdx]
                            let topSteen = otherStapel.last

                            HStack(spacing: 12) {
                                // Speler info
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Circle()
                                            .fill(otherKleur)
                                            .frame(width: 8, height: 8)
                                        Text(otherPlayer.name)
                                            .font(.headline)
                                            .foregroundColor(.primary)
                                        if let otherSpec = specialistVanSpeler(otherIdx) {
                                            Text("\(otherSpec.emoji) \(otherSpec.kort)")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(otherSpec.id == "kloek" ? Color.blue.opacity(0.18) : Color.orange.opacity(0.16))
                                                .foregroundColor(otherSpec.id == "kloek" ? .blue : .orange)
                                                .clipShape(Capsule())
                                        }
                                    }

                                    HStack(spacing: 4) {
                                        Image(systemName: "square.stack.3d.up.fill")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                        Text("\(otherStapel.count) \(otherStapel.count == 1 ? "steen" : "stenen")")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.secondary)
                                        if heeftKloek(otherIdx) {
                                            Text("• 🐔 beschermd")
                                                .font(.caption2.bold())
                                                .foregroundColor(.blue)
                                        }
                                    }
                                }

                                Spacer()

                                // Alleen de LAATSTE (bovenste) steen mag gezien en afgepakt worden!
                                if let steen = topSteen {
                                    let isNietSteelbaar = gebruikUitbreiding && (steen == 11 || steen == 13)
                                    let heeftBeschermendeKloek = heeftKloek(otherIdx)
                                    if isNietSteelbaar {
                                        VStack(spacing: 2) {
                                            Text("🔒 \(steen)")
                                                .font(.caption.bold())
                                                .foregroundColor(.secondary)
                                            Text("Niet steelbaar")
                                                .font(.system(size: 8, weight: .semibold))
                                                .foregroundColor(.secondary)
                                        }
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 5)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .cornerRadius(8)
                                    } else if heeftBeschermendeKloek {
                                        Button(action: {
                                            HapticManager.shared.medium()
                                            pendingKloekAttack = (targetIndex: otherIdx, beschermdeSteen: steen)
                                            showKloekAttackDialog = true
                                        }) {
                                            VStack(spacing: 2) {
                                                Text("🐔 Kloek")
                                                    .font(.caption.bold())
                                                    .foregroundColor(.white)
                                                Text("Steen \(steen) veilig!")
                                                    .font(.system(size: 9, weight: .semibold))
                                                    .foregroundColor(.white.opacity(0.9))
                                            }
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color.blue)
                                            .cornerRadius(10)
                                        }
                                        .buttonStyle(ScaleButtonStyle())
                                    } else {
                                        Button(action: {
                                            HapticManager.shared.medium()
                                            steelSteenVanMedespeler(van: otherIdx, steenNummer: steen)
                                        }) {
                                            miniSteenBadge(nummer: steen, wormenAantal: wormen(voor: steen), tint: otherKleur)
                                                .padding(4)
                                                .background(actieveKleur.opacity(0.14))
                                                .cornerRadius(10)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(actieveKleur.opacity(0.4), lineWidth: 1.5)
                                                )
                                        }
                                        .buttonStyle(ScaleButtonStyle())
                                    }
                                } else {
                                    Text("Geen stenen")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .cornerRadius(8)
                                }
                            }
                            .padding(12)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(12)
                            .padding(.horizontal)
                        }
                    }
                }
            }

            // SECTIE 3: Mislukte Worp
            VStack(spacing: 8) {
                Button(action: {
                    HapticManager.shared.light()
                    showConfirmMisluktDialog = true
                }) {
                    HStack(spacing: 10) {
                        Image(systemName: "xmark.octagon.fill")
                            .font(.title3)

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mislukte Worp (\(actieveSpeler.name))")
                                .font(.headline)
                                .fontWeight(.bold)
                            Text(heeftKloek(actieveSpelerIndex)
                                 ? "🐔 Kloek beschermt jouw bovenste steen!"
                                 : "Bovenste steen terugleggen & hoogste open steen omdraaien")
                                .font(.caption2)
                                .foregroundColor(heeftKloek(actieveSpelerIndex) ? .blue : .red.opacity(0.85))
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.red.opacity(0.6))
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.12))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red.opacity(0.35), lineWidth: 1.5)
                    )
                }
                .buttonStyle(ScaleButtonStyle())
                .padding(.horizontal)
            }
        }
    }

    // MARK: - Scoreverloop Datapunten voor Eindstand & Geschiedenis

    private var scoreDataPoints: [RoundScoreDataPoint] {
        var points: [RoundScoreDataPoint] = []

        // Startpunt bij ronde 0 (iedereen 0 wormen)
        for p in spelers {
            points.append(RoundScoreDataPoint(round: 0, playerName: p.name, cumulativeScore: 0))
        }

        // Voeg punten toe uit elke geregistreerde beurt in de geschiedenis
        for snap in geschiedenis {
            for (idx, p) in spelers.enumerated() {
                let wormScore = snap.scoresNaBeurt[safe: idx] ?? 0
                points.append(RoundScoreDataPoint(
                    round: snap.beurtNummer,
                    playerName: p.name,
                    cumulativeScore: wormScore
                ))
            }
        }

        // Huidig punt toevoegen indien er nog geen geschiedenis was (directe eindstand modus)
        // of indien de huidige stand afwijkt van de laatste geregistreerde beurt
        let lastSnapRound = geschiedenis.last?.beurtNummer ?? 0
        if geschiedenis.isEmpty {
            for (idx, p) in spelers.enumerated() {
                points.append(RoundScoreDataPoint(
                    round: 1,
                    playerName: p.name,
                    cumulativeScore: totaleWormen(voor: idx)
                ))
            }
        } else if let lastSnap = geschiedenis.last {
            let currentScores = spelers.indices.map { totaleWormen(voor: $0) }
            if currentScores != lastSnap.scoresNaBeurt {
                let nextRound = lastSnapRound + 1
                for (idx, p) in spelers.enumerated() {
                    points.append(RoundScoreDataPoint(
                        round: nextRound,
                        playerName: p.name,
                        cumulativeScore: currentScores[idx]
                    ))
                }
            }
        }

        return points
    }

    // MARK: - Spelacties (Beurt-voor-Beurt)

    /// Actieve speler pakt een steen van de barbecue
    private func pakSteenVanTafel(_ nummer: Int) {
        HapticManager.shared.medium()

        let dierOpSteen = specialistOpSteen(nummer)

        // Als de speler al een andere specialist bezit en een nieuwe specialist (niet de Raaf) pakt:
        // laat de speler ZELF kiezen welke specialist hij houdt!
        if let dier = dierOpSteen,
           dier.id != "raaf",
           let huidige = specialistVanSpeler(actieveSpelerIndex),
           huidige.id != dier.id {
            pendingSpecialistChoice = (
                spelerIndex: actieveSpelerIndex,
                oudId: huidige.id,
                nieuwId: dier.id,
                steenNummer: nummer,
                targetStealIdx: nil
            )
            showSpecialistChoiceDialog = true
            return
        }

        // 1. Verwijder steen van tafel & leg bovenop stapel van actieve speler
        tafelStenen.removeAll { $0 == nummer }
        spelerStapels[actieveSpelerIndex].append(nummer)

        var omschrijving = "\(actieveSpeler.name) pakt steen \(nummer) van tafel"

        // 2. Verwerk eventueel dier op deze steen
        if let dier = dierOpSteen {
            if dier.id == "raaf" {
                // Raaf: +1 wormfiche & verplaatst direct naar de laagste vrije open steen (nooit op bezette steen!)
                if totaalUitgedeeldeRaafFiches < 7, raafFiches.indices.contains(actieveSpelerIndex) {
                    raafFiches[actieveSpelerIndex] += 1
                    omschrijving += " + 🐦‍⬛ Raaf (+1 🪱 fiche)"
                } else {
                    omschrijving += " + 🐦‍⬛ Raaf (alle 7 fiches op)"
                }
                if let nieuweSteen = plaatsSpecialistOpLaagsteVrijeSteen("raaf") {
                    omschrijving += " → Raaf op \(nieuweSteen)"
                } else {
                    omschrijving += " → Raaf uit spel (geen vrije steen)"
                }
            } else {
                specialistOnStone.removeValue(forKey: dier.id)
                specialistOwners[dier.id] = actieveSpelerIndex
                omschrijving += " + \(dier.emoji) \(dier.naam)"
            }
        }

        laatsteMelding = omschrijving
        volgendeBeurt(actieOmschrijving: omschrijving)
    }

    /// Rondt de keuze af wanneer een speler een 2e specialist zou krijgen
    private func voltooiSpecialistKeuze(
        choice: (spelerIndex: Int, oudId: String, nieuwId: String, steenNummer: Int?, targetStealIdx: Int?),
        houdNieuwe: Bool
    ) {
        HapticManager.shared.medium()
        pendingSpecialistChoice = nil
        let oudInfo = specialistInfo(for: choice.oudId)
        let nieuwInfo = specialistInfo(for: choice.nieuwId)

        var omschrijving = ""
        if let steen = choice.steenNummer {
            tafelStenen.removeAll { $0 == steen }
            spelerStapels[choice.spelerIndex].append(steen)
            omschrijving = "\(spelers[choice.spelerIndex].name) pakt steen \(steen)"
        } else if let targetIdx = choice.targetStealIdx, spelers.indices.contains(targetIdx) {
            omschrijving = "🐔 \(spelers[choice.spelerIndex].name) pakt Kloek van \(spelers[targetIdx].name)"
        }

        specialistOnStone.removeValue(forKey: choice.nieuwId)

        if houdNieuwe {
            let terugSteen = plaatsSpecialistOpLaagsteVrijeSteen(choice.oudId)
            specialistOwners[choice.nieuwId] = choice.spelerIndex
            let terugTekst = terugSteen.map { "steen \($0)" } ?? "uit spel"
            omschrijving += " • houdt \(nieuwInfo?.emoji ?? "") \(nieuwInfo?.naam ?? ""), \(oudInfo?.emoji ?? "") → \(terugTekst)"
        } else {
            let terugSteen = plaatsSpecialistOpLaagsteVrijeSteen(choice.nieuwId)
            specialistOwners[choice.oudId] = choice.spelerIndex
            let terugTekst = terugSteen.map { "steen \($0)" } ?? "uit spel"
            omschrijving += " • houdt \(oudInfo?.emoji ?? "") \(oudInfo?.naam ?? ""), \(nieuwInfo?.emoji ?? "") → \(terugTekst)"
        }

        laatsteMelding = omschrijving
        volgendeBeurt(actieOmschrijving: omschrijving)
    }

    /// Actieve speler steelt de bovenste steen van een medespeler
    private func steelSteenVanMedespeler(van targetIndex: Int, steenNummer: Int) {
        guard targetIndex < spelerStapels.count,
              let lastSteen = spelerStapels[targetIndex].last,
              lastSteen == steenNummer else { return }

        HapticManager.shared.medium()

        // 1. Haal van bovenkant van medespeler
        spelerStapels[targetIndex].removeLast()

        // 2. Leg bovenop stapel van actieve speler
        spelerStapels[actieveSpelerIndex].append(steenNummer)

        let targetNaam = spelers[targetIndex].name
        let omschrijving = "\(actieveSpeler.name) pakt steen \(steenNummer) af van \(targetNaam)!"
        laatsteMelding = omschrijving

        // 3. Volgende beurt registreren
        volgendeBeurt(actieOmschrijving: omschrijving)
    }

    /// Medespeler heeft de 🐔 Kloek: steen blijft veilig; Kloek gaat terug naar barbecue of naar de aanvaller
    private func handelKloekAanvalAf(targetIndex: Int, beschermdeSteen: Int, neemKloekOver: Bool) {
        pendingKloekAttack = nil
        HapticManager.shared.medium()
        let targetNaam = spelers[targetIndex].name

        if !neemKloekOver {
            let terugSteen = plaatsSpecialistOpLaagsteVrijeSteen("kloek")
            let waar = terugSteen.map { "steen \($0)" } ?? "uit spel"
            let omschrijving = "🐔 Kloek van \(targetNaam) beschermt steen \(beschermdeSteen) en gaat terug op \(waar)!"
            laatsteMelding = omschrijving
            volgendeBeurt(actieOmschrijving: omschrijving)
            return
        }

        // Aanvaller pakt Kloek over — check of aanvaller al een andere specialist heeft!
        if let huidige = specialistVanSpeler(actieveSpelerIndex), huidige.id != "kloek" {
            pendingSpecialistChoice = (
                spelerIndex: actieveSpelerIndex,
                oudId: huidige.id,
                nieuwId: "kloek",
                steenNummer: nil,
                targetStealIdx: targetIndex
            )
            showSpecialistChoiceDialog = true
            return
        }

        specialistOnStone.removeValue(forKey: "kloek")
        specialistOwners["kloek"] = actieveSpelerIndex
        let omschrijving = "🐔 \(actieveSpeler.name) pakt de Kloek af van \(targetNaam) (steen \(beschermdeSteen) blijft veilig!)"
        laatsteMelding = omschrijving
        volgendeBeurt(actieOmschrijving: omschrijving)
    }

    /// Mislukte worp: EERST barbecue-rij definitief maken (steen terug + hoogste omdraaien), DAN pas specialisten terugplaatsen op laagste vrije stenen!
    private func voerMislukteWorpUit(metKloekBescherming: Bool = false, draaiTafelSteenOm: Bool = true) {
        HapticManager.shared.warning()

        var omschrijving = "Mislukte worp van \(actieveSpeler.name)"
        var terugTePlaatsenDieren: [String] = []

        if metKloekBescherming && heeftKloek(actieveSpelerIndex) {
            // 🐔 Kloek beschermt de bovenste steen! Kloek verlaat speler en gaat na stap 2 op de laagste vrije steen.
            specialistOwners.removeValue(forKey: "kloek")
            terugTePlaatsenDieren.append("kloek")
            omschrijving += ": bovenste steen blijft veilig door 🐔 Kloek"
        } else {
            // 1. Als de speler stenen heeft: bovenste steen terug op tafel
            if let top = spelerStapels[actieveSpelerIndex].popLast() {
                if !tafelStenen.contains(top) {
                    tafelStenen.append(top)
                    tafelStenen.sort()
                }
                omschrijving += ": steen \(top) terug op tafel"
            }

            // 1b. Eventuele specialist van deze speler moet na stap 2 terug op tafel
            if let spec = specialistVanSpeler(actieveSpelerIndex) {
                specialistOwners.removeValue(forKey: spec.id)
                terugTePlaatsenDieren.append(spec.id)
            }
        }

        // 2. Draai de hoogste open steen op tafel om (conform officiële regels)
        if draaiTafelSteenOm, let hoogsteOpen = tafelStenen.max() {
            let dierOpHoogste = specialistOpSteen(hoogsteOpen)
            tafelStenen.removeAll { $0 == hoogsteOpen }
            omgedraaideStenen.insert(hoogsteOpen)
            omschrijving += ", steen \(hoogsteOpen) omgedraaid"
            if let dier = dierOpHoogste {
                specialistOnStone.removeValue(forKey: dier.id)
                if !terugTePlaatsenDieren.contains(dier.id) {
                    terugTePlaatsenDieren.append(dier.id)
                }
            }
        }

        // 3. Plaats nu pas alle terugkerende dieren op unieke laagste vrije open stenen
        for dierId in terugTePlaatsenDieren {
            let emoji = specialistInfo(for: dierId)?.emoji ?? ""
            if let nieuw = plaatsSpecialistOpLaagsteVrijeSteen(dierId) {
                omschrijving += " • \(emoji) → steen \(nieuw)"
            } else {
                omschrijving += " • \(emoji) uit spel"
            }
        }

        laatsteMelding = omschrijving
        volgendeBeurt(actieOmschrijving: omschrijving)
    }

    /// Registreert snapshot en schuift beurt door
    private func volgendeBeurt(actieOmschrijving: String) {
        let scoresNu = spelers.indices.map { totaleWormen(voor: $0) }

        let snapshot = RegenwormenTurnSnapshot(
            beurtNummer: beurtNummer,
            spelerIndex: actieveSpelerIndex,
            spelerNaam: actieveSpeler.name,
            actieOmschrijving: actieOmschrijving,
            tafelStenen: tafelStenen,
            omgedraaideStenen: omgedraaideStenen,
            spelerStapels: spelerStapels,
            scoresNaBeurt: scoresNu,
            raafFiches: raafFiches,
            specialistOwners: specialistOwners,
            specialistOnStone: specialistOnStone
        )
        geschiedenis.append(snapshot)

        // Volgende speler
        actieveSpelerIndex = (actieveSpelerIndex + 1) % spelers.count
        beurtNummer += 1
        saveDraft()

        if tafelStenen.isEmpty {
            laatsteMelding = "Alle stenen zijn van tafel! Het spel is afgelopen."
            finishGame()
            return
        }
    }

    /// Herstelt naar een eerdere beurt
    private func herstelNaarBeurt(_ entry: RegenwormenTurnSnapshot) {
        HapticManager.shared.medium()
        withAnimation {
            tafelStenen = entry.tafelStenen
            omgedraaideStenen = entry.omgedraaideStenen
            spelerStapels = entry.spelerStapels
            if entry.raafFiches.count == spelers.count {
                raafFiches = entry.raafFiches
            }
            specialistOwners = entry.specialistOwners
            specialistOnStone = entry.specialistOnStone
            actieveSpelerIndex = entry.spelerIndex
            beurtNummer = entry.beurtNummer
            laatsteMelding = "Hersteld naar beurt \(entry.beurtNummer)"
            geschiedenis.removeAll { $0.beurtNummer >= entry.beurtNummer }
            toonGeschiedenisSheet = false
            saveDraft()
        }
    }

    // MARK: - Afronden & Winnaar

    private func finishGame() {
        HapticManager.shared.celebration()

        let scoresNu = spelers.indices.map { totaleWormen(voor: $0) }
        let maxScore = scoresNu.max() ?? 0

        // Bepaal winnaar: meeste wormen. Bij gelijkspel: hoogste steen in bezit
        let kandidaten = spelers.indices.filter { scoresNu[$0] == maxScore }
        var winnaarIdx = kandidaten.first ?? 0

        if kandidaten.count > 1 {
            // Tie-breaker: wie heeft de hoogste individuele steen?
            var hoogsteSteen = 0
            for c in kandidaten {
                if let maxSteen = spelerStapels[c].max(), maxSteen > hoogsteSteen {
                    hoogsteSteen = maxSteen
                    winnaarIdx = c
                }
            }
        }

        winnaar = spelers[winnaarIdx]

        // Automatisch opslaan in ScoreManager INCLUSIEF scoreverloop!
        let playerScoresDetailed = spelers.indices.map { i in
            (player: spelers[i], score: scoresNu[i])
        }
        scoreManager.saveGame(
            gameName: "Regenwormen",
            playerScores: playerScoresDetailed,
            winner: winnaar,
            scoreProgression: scoreDataPoints
        )

        activeGameManager.clearActiveGame()
        showWinnaarView = true
    }

    private var sortedSpelersResultaat: [Player] {
        let scoresNu = spelers.indices.map { totaleWormen(voor: $0) }
        let geordend = spelers.indices.sorted { scoresNu[$0] > scoresNu[$1] }
        return geordend.map { spelers[$0] }
    }

    private var sortedScoresResultaat: [Int] {
        let scoresNu = spelers.indices.map { totaleWormen(voor: $0) }
        return scoresNu.sorted(by: >)
    }

    private func resetGame() {
        tafelStenen = alleSpelStenen
        omgedraaideStenen.removeAll()
        spelerStapels = Array(repeating: [Int](), count: spelers.count)
        raafFiches = Array(repeating: 0, count: spelers.count)
        specialistOwners.removeAll()
        specialistOnStone = gebruikUitbreiding ? ["worm": 11, "kloek": 21, "raaf": 23, "wezel": 25, "goud": 27] : [:]
        geschiedenis.removeAll()
        actieveSpelerIndex = 0
        beurtNummer = 1
        laatsteMelding = nil
        activeGameManager.clearActiveGame()
    }

    private func moveSpecialistSheetView(specId: String) -> some View {
        let info = specialistInfo(for: specId)
        let vrij = vrijeBarbecueStenen(exclusief: specId)
        let huidigeSteen = specialistOnStone[specId]
        let huidigeOwner = specialistOwners[specId]

        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        Text(info?.emoji ?? "🎭").font(.system(size: 44))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(info?.naam ?? specId).font(.title3.bold())
                            Text(info?.kracht ?? "").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .padding(.horizontal)

                    // 1. Op een vrije barbecue-steen plaatsen
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Op barbecue-steen plaatsen").font(.headline)
                        if vrij.isEmpty {
                            Text("Geen vrije open stenen beschikbaar op de barbecue.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                                ForEach(vrij, id: \.self) { steen in
                                    let isHuidig = huidigeSteen == steen
                                    let isLaagste = steen == vrij.first
                                    Button(action: {
                                        HapticManager.shared.medium()
                                        specialistOwners.removeValue(forKey: specId)
                                        specialistOnStone[specId] = steen
                                        laatsteMelding = "\(info?.emoji ?? "") \(info?.naam ?? "") staat nu op steen \(steen)"
                                        syncLastSnapshotSpecialists()
                                        saveDraft()
                                        moveSpecialistId = nil
                                    }) {
                                        VStack(spacing: 2) {
                                            Text("\(steen)").font(.headline.bold())
                                            Text(isLaagste ? "Laagste" : String(repeating: "🪱", count: wormen(voor: steen)))
                                                .font(.system(size: 9, weight: .semibold))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 9)
                                        .background(isHuidig ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                                        .foregroundColor(isHuidig ? .white : .primary)
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(isLaagste ? Color.purple.opacity(0.6) : Color.clear, lineWidth: 1.5)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal)

                    // 2. Bij een speler zetten (niet voor de Raaf!)
                    if specId != "raaf" {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Bij een speler plaatsen").font(.headline)
                            VStack(spacing: 8) {
                                ForEach(spelers.indices, id: \.self) { idx in
                                    let isEigenaar = huidigeOwner == idx
                                    Button(action: {
                                        HapticManager.shared.medium()
                                        let extra = geefSpecialistAanSpeler(specId, spelerIndex: idx)
                                        laatsteMelding = "\(info?.emoji ?? "") \(info?.naam ?? "") bij \(spelers[idx].name)" + (extra.map { " (\($0))" } ?? "")
                                        syncLastSnapshotSpecialists()
                                        saveDraft()
                                        moveSpecialistId = nil
                                    }) {
                                        HStack {
                                            Circle().fill(kleur(voor: idx)).frame(width: 10, height: 10)
                                            Text(spelers[idx].name).font(.subheadline.bold()).foregroundColor(.primary)
                                            Spacer()
                                            if isEigenaar {
                                                Text("Huidig").font(.caption.bold()).foregroundColor(.green)
                                            }
                                        }
                                        .padding(12)
                                        .background(isEigenaar ? kleur(voor: idx).opacity(0.16) : Color(UIColor.secondarySystemGroupedBackground))
                                        .cornerRadius(10)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    // 3. Uit het spel halen
                    Button(role: .destructive, action: {
                        HapticManager.shared.light()
                        specialistOwners.removeValue(forKey: specId)
                        specialistOnStone.removeValue(forKey: specId)
                        laatsteMelding = "\(info?.emoji ?? "") \(info?.naam ?? "") uit het spel gehaald"
                        syncLastSnapshotSpecialists()
                        saveDraft()
                        moveSpecialistId = nil
                    }) {
                        Label("Uit het spel halen", systemImage: "xmark.circle")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.opacity(0.12))
                            .foregroundColor(.red)
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Verplaats \(info?.naam ?? "dier")")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sluit") { moveSpecialistId = nil }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var regenwormenUitbreidingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Regenwormen Extra (Uitbreiding)", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundColor(.orange)
                Spacer()
                Text("Raaf-fiches: \(totaalUitgedeeldeRaafFiches)/7")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.16))
                    .foregroundColor(.orange)
                    .cornerRadius(8)
            }

            // 1. Raaf-regenwormfiches (+1 worm elk) per speler
            VStack(spacing: 8) {
                ForEach(spelers.indices, id: \.self) { idx in
                    HStack {
                        Circle()
                            .fill(kleur(voor: idx))
                            .frame(width: 10, height: 10)
                        Text(spelers[idx].name)
                            .font(.subheadline.bold())
                        Spacer()
                        Text("🐦‍⬛ +\(raafFiches[idx]) 🪱")
                            .font(.caption.bold())
                            .foregroundColor(raafFiches[idx] > 0 ? .orange : .secondary)
                        Button(action: {
                            HapticManager.shared.light()
                            if raafFiches[idx] > 0 {
                                raafFiches[idx] -= 1
                                saveDraft()
                            }
                        }) {
                            Image(systemName: "minus.circle.fill")
                                .foregroundColor(raafFiches[idx] > 0 ? .red.opacity(0.8) : .gray.opacity(0.3))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)

                        Button(action: {
                            HapticManager.shared.light()
                            if totaalUitgedeeldeRaafFiches < 7 {
                                raafFiches[idx] += 1
                                saveDraft()
                            }
                        }) {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(totaalUitgedeeldeRaafFiches < 7 ? .orange : .gray.opacity(0.3))
                                .font(.title3)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Divider()

            // 2. 5 Specialisten (lopen automatisch mee met de barbecue & spelers; tik om handmatig aan te passen)
            HStack {
                Text("5 Specialisten (lopen automatisch mee)")
                    .font(.caption.bold())
                    .foregroundColor(.secondary)
                Spacer()
                Text("Tik om te verplaatsen")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(uitbreidingSpecialisten, id: \.id) { spec in
                        let ownerIdx = specialistOwners[spec.id]
                        let stoneNum = specialistOnStone[spec.id]
                        let ownerLabel: String = {
                            if let oi = ownerIdx, spelers.indices.contains(oi) {
                                return "Bij \(spelers[oi].name)"
                            }
                            if let st = stoneNum {
                                return "Op steen \(st)"
                            }
                            return "Uit spel"
                        }()
                        let tint = ownerIdx.map { kleur(voor: $0) } ?? Color.purple

                        Button(action: {
                            HapticManager.shared.light()
                            moveSpecialistId = spec.id
                        }) {
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 4) {
                                    Text(spec.emoji)
                                    Text(spec.naam).font(.caption.bold())
                                }
                                Text(spec.kracht)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .lineLimit(1)
                                Text(ownerLabel)
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(ownerIdx != nil ? tint : (stoneNum != nil ? Color.purple.opacity(0.16) : Color.gray.opacity(0.18)))
                                    .foregroundColor(ownerIdx != nil ? .white : (stoneNum != nil ? .purple : .primary))
                                    .cornerRadius(6)
                            }
                            .padding(10)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .cornerRadius(12)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Draft / Lopend Spel Bewaren

    private func saveDraft() {
        let scoreSummary = spelers.indices.map { "\(spelers[$0].name):\(totaleWormen(voor: $0))" }.joined(separator: ", ")
        let summary = "\(spelers.count) spelers • Stand: \(scoreSummary)"

        var state: [String: String] = [:]
        state["beurtNummer"] = "\(beurtNummer)"
        state["actieveSpelerIndex"] = "\(actieveSpelerIndex)"
        state["tafelStenen"] = tafelStenen.map { "\($0)" }.joined(separator: ",")
        state["omgedraaideStenen"] = Array(omgedraaideStenen).map { "\($0)" }.joined(separator: ",")
        state["gebruikUitbreiding"] = gebruikUitbreiding ? "1" : "0"
        state["raafFiches"] = raafFiches.map { "\($0)" }.joined(separator: ",")
        state["specialistOwners"] = specialistOwners.map { "\($0.key):\($0.value)" }.joined(separator: ";")
        state["specialistOnStone"] = specialistOnStone.map { "\($0.key):\($0.value)" }.joined(separator: ";")

        for i in spelers.indices {
            state["stapel_\(i)"] = spelerStapels[i].map { "\($0)" }.joined(separator: ",")
        }

        activeGameManager.saveActiveGame(
            gameName: "Regenwormen",
            playerNames: spelers.map { $0.name },
            currentRound: beurtNummer,
            summary: summary,
            state: state
        )
    }

    private func restoreDraftIfNeeded() {
        guard let draft = activeGameManager.activeSession,
              draft.gameName == "Regenwormen",
              draft.playerNames == spelers.map({ $0.name }) else { return }

        if let b = draft.stateData["beurtNummer"], let bInt = Int(b) {
            self.beurtNummer = bInt
        }
        if let a = draft.stateData["actieveSpelerIndex"], let aInt = Int(a) {
            self.actieveSpelerIndex = aInt
        }
        if let t = draft.stateData["tafelStenen"] {
            self.tafelStenen = t.split(separator: ",").compactMap { Int($0) }
        }
        if let o = draft.stateData["omgedraaideStenen"] {
            self.omgedraaideStenen = Set(o.split(separator: ",").compactMap { Int($0) })
        }

        var hersteldeStapels: [[Int]] = []
        for i in spelers.indices {
            if let st = draft.stateData["stapel_\(i)"] {
                let stenen = st.split(separator: ",").compactMap { Int($0) }
                hersteldeStapels.append(stenen)
            } else {
                hersteldeStapels.append([])
            }
        }
        if hersteldeStapels.count == spelers.count {
            self.spelerStapels = hersteldeStapels
        }
        if let rf = draft.stateData["raafFiches"] {
            let parsed = rf.split(separator: ",").compactMap { Int($0) }
            if parsed.count == spelers.count {
                self.raafFiches = parsed
            }
        }
        if let so = draft.stateData["specialistOwners"] {
            var map: [String: Int] = [:]
            for pair in so.split(separator: ";") {
                let parts = pair.split(separator: ":")
                if parts.count == 2, let idx = Int(parts[1]) {
                    map[String(parts[0])] = idx
                }
            }
            self.specialistOwners = map
        }
        if let ss = draft.stateData["specialistOnStone"] {
            var map: [String: Int] = [:]
            for pair in ss.split(separator: ";") {
                let parts = pair.split(separator: ":")
                if parts.count == 2, let st = Int(parts[1]) {
                    map[String(parts[0])] = st
                }
            }
            self.specialistOnStone = map
        }
    }

    // MARK: - UI Helpers

    private func dominoTileView(
        nummer: Int,
        wormenAantal: Int,
        accentKleur: Color,
        badgeText: String?
    ) -> some View {
        VStack(spacing: 3) {
            Text("\(nummer)")
                .font(.title2)
                .fontWeight(.black)
                .foregroundColor(.primary)

            HStack(spacing: 2) {
                ForEach(0..<wormenAantal, id: \.self) { _ in
                    Text("🪱")
                        .font(.caption2)
                }
            }

            if let badge = badgeText {
                Text(badge)
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(accentKleur)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(accentKleur.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(accentKleur.opacity(0.4), lineWidth: 1.5)
        )
        .shadow(color: .black.opacity(0.04), radius: 3, x: 0, y: 2)
    }

    private func miniSteenBadge(nummer: Int, wormenAantal: Int, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text("\(nummer)")
                .font(.subheadline)
                .fontWeight(.black)
                .foregroundColor(.white)

            HStack(spacing: 1) {
                ForEach(0..<wormenAantal, id: \.self) { _ in
                    Text("🪱")
                        .font(.system(size: 8))
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tint)
        .cornerRadius(8)
        .shadow(color: tint.opacity(0.4), radius: 3, x: 0, y: 1)
    }

    private var finishButton: some View {
        Button(action: {
            HapticManager.shared.celebration()
            finishGame()
        }) {
            HStack(spacing: 8) {
                Image(systemName: "flag.checkered")
                Text("Spel Afronden & Winnaar Bekijken")
            }
            .font(.headline)
            .fontWeight(.bold)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.green)
            .cornerRadius(12)
            .shadow(color: Color.green.opacity(0.3), radius: 5, x: 0, y: 3)
        }
        .padding(.horizontal)
    }

    // MARK: - Stenen Verslepen / Handmatig Verplaatsen (Foutje herstellen)

    private enum StoneMoveTarget {
        case barbecue
        case flipped
        case player(Int)
    }

    private func verplaatsSteenHandmatig(_ steen: Int, naar doel: StoneMoveTarget) {
        HapticManager.shared.medium()
        let dierOpSteen = specialistOpSteen(steen)

        // 1. Verwijder steen van huidige plek (barbecue, omgedraaid of spelerstapel)
        let wasOpBarbecue = tafelStenen.contains(steen)
        tafelStenen.removeAll { $0 == steen }
        omgedraaideStenen.remove(steen)
        for i in spelerStapels.indices {
            spelerStapels[i].removeAll { $0 == steen }
        }

        // 2. Plaats op nieuwe plek
        switch doel {
        case .barbecue:
            tafelStenen.append(steen)
            tafelStenen.sort()
            laatsteMelding = "Steen \(steen) teruggezet op de barbecue"
        case .flipped:
            omgedraaideStenen.insert(steen)
            laatsteMelding = "Steen \(steen) omgedraaid (uit het spel)"
        case .player(let idx):
            guard spelerStapels.indices.contains(idx) else { return }
            spelerStapels[idx].append(steen)
            laatsteMelding = "Steen \(steen) verplaatst naar \(spelers[idx].name) (bovenop)"
        }

        // 3. Als er een dier op deze steen op de barbecue stond en de steen is van tafel gehaald: schuif dier door!
        if wasOpBarbecue, case .barbecue = doel {
            // Blijft op de barbecue, dier blijft er gewoon op staan
        } else if wasOpBarbecue, let dier = dierOpSteen {
            specialistOnStone.removeValue(forKey: dier.id)
            _ = plaatsSpecialistOpLaagsteVrijeSteen(dier.id)
        }

        selectedMoveStone = nil
        syncLastSnapshotSpecialists()
        saveDraft()
    }

    private var stenenVerplaatsenSheetView: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Instructie + geselecteerde steen banner
                    if let sel = selectedMoveStone {
                        HStack(spacing: 10) {
                            Text("Steen \(sel) opgepakt")
                                .font(.subheadline.bold())
                                .foregroundColor(.white)
                            Spacer()
                            Button("Annuleer") {
                                selectedMoveStone = nil
                            }
                            .font(.caption.bold())
                            .foregroundColor(.white.opacity(0.9))
                        }
                        .padding(12)
                        .background(Color.orange)
                        .cornerRadius(12)
                        .padding(.horizontal)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "hand.draw.fill").foregroundColor(.orange)
                            Text("Sleep een steen naar een andere plek (of tik een steen aan en tik op het doel).")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // ZONE 1: Barbecue (open op tafel)
                    moveBarbecueZone

                    // ZONE 2: Spelerstapels
                    ForEach(spelers.indices, id: \.self) { pIdx in
                        movePlayerZone(pIdx: pIdx)
                    }

                    // ZONE 3: Omgedraaide stenen (uit het spel)
                    moveFlippedZone
                }
                .padding(.vertical)
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Stenen verplaatsen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Klaar") {
                        selectedMoveStone = nil
                        showMoveStonesSheet = false
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private var moveBarbecueZone: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Barbecue (open op tafel • \(tafelStenen.count))", systemImage: "flame.fill")
                    .font(.headline)
                    .foregroundColor(.orange)
                Spacer()
                if let sel = selectedMoveStone, !tafelStenen.contains(sel) {
                    Button("Zet hier neer") {
                        verplaatsSteenHandmatig(sel, naar: .barbecue)
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            }

            if tafelStenen.isEmpty {
                Text("Sleep een steen hierheen om hem open op tafel te leggen")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 44)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(tafelStenen, id: \.self) { steen in
                        draggableStoneChip(steen: steen, tint: .orange, isTopOfStack: false)
                    }
                }
            }
        }
        .padding(12)
        .background(dropHighlightTarget == "bbq" ? Color.orange.opacity(0.2) : Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(dropHighlightTarget == "bbq" ? Color.orange : Color.orange.opacity(0.3), lineWidth: dropHighlightTarget == "bbq" ? 2.5 : 1)
        )
        .padding(.horizontal)
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, let num = Int(raw) else { return false }
            verplaatsSteenHandmatig(num, naar: .barbecue)
            return true
        } isTargeted: { targeted in
            dropHighlightTarget = targeted ? "bbq" : (dropHighlightTarget == "bbq" ? nil : dropHighlightTarget)
        }
    }

    private func movePlayerZone(pIdx: Int) -> some View {
        let stapel = spelerStapels[pIdx]
        let pColor = kleur(voor: pIdx)
        let zoneKey = "player_\(pIdx)"
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle().fill(pColor).frame(width: 10, height: 10)
                Text(spelers[pIdx].name).font(.headline)
                Text("(\(totaleWormen(voor: pIdx)) 🪱)")
                    .font(.caption.bold())
                    .foregroundColor(pColor)
                Spacer()
                if let sel = selectedMoveStone {
                    Button(stapel.last == sel ? "Staat bovenop" : "Zet bovenop") {
                        verplaatsSteenHandmatig(sel, naar: .player(pIdx))
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(pColor)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            }

            if stapel.isEmpty {
                Text("Geen stenen — sleep een steen hierheen")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 40)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(stapel.enumerated()), id: \.offset) { offset, steen in
                            let isTop = offset == stapel.count - 1
                            draggableStoneChip(steen: steen, tint: pColor, isTopOfStack: isTop)
                        }
                    }
                    .padding(.vertical, 2)
                }
                Text("Rechts = bovenste steen (zichtbaar voor stelen)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(dropHighlightTarget == zoneKey ? pColor.opacity(0.2) : Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(dropHighlightTarget == zoneKey ? pColor : pColor.opacity(0.35), lineWidth: dropHighlightTarget == zoneKey ? 2.5 : 1)
        )
        .padding(.horizontal)
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, let num = Int(raw) else { return false }
            verplaatsSteenHandmatig(num, naar: .player(pIdx))
            return true
        } isTargeted: { targeted in
            dropHighlightTarget = targeted ? zoneKey : (dropHighlightTarget == zoneKey ? nil : dropHighlightTarget)
        }
    }

    private var moveFlippedZone: some View {
        let sortedFlipped = Array(omgedraaideStenen).sorted()
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Omgedraaid (uit het spel • \(sortedFlipped.count))", systemImage: "arrow.uturn.down.circle.fill")
                    .font(.headline)
                    .foregroundColor(.red)
                Spacer()
                if let sel = selectedMoveStone, !omgedraaideStenen.contains(sel) {
                    Button("Draai om") {
                        verplaatsSteenHandmatig(sel, naar: .flipped)
                    }
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.red)
                    .foregroundColor(.white)
                    .clipShape(Capsule())
                }
            }

            if sortedFlipped.isEmpty {
                Text("Sleep een steen hierheen om hem om te draaien (uit het spel)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 40)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                    ForEach(sortedFlipped, id: \.self) { steen in
                        draggableStoneChip(steen: steen, tint: .red, isTopOfStack: false)
                    }
                }
            }
        }
        .padding(12)
        .background(dropHighlightTarget == "flipped" ? Color.red.opacity(0.18) : Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(dropHighlightTarget == "flipped" ? Color.red : Color.red.opacity(0.3), lineWidth: dropHighlightTarget == "flipped" ? 2.5 : 1)
        )
        .padding(.horizontal)
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first, let num = Int(raw) else { return false }
            verplaatsSteenHandmatig(num, naar: .flipped)
            return true
        } isTargeted: { targeted in
            dropHighlightTarget = targeted ? "flipped" : (dropHighlightTarget == "flipped" ? nil : dropHighlightTarget)
        }
    }

    private func draggableStoneChip(steen: Int, tint: Color, isTopOfStack: Bool) -> some View {
        let isSelected = selectedMoveStone == steen
        let spec = specialistOpSteen(steen)
        return VStack(spacing: 2) {
            Text("\(steen)")
                .font(.headline.bold())
                .foregroundColor(isSelected ? .white : .primary)
            Text(spec != nil ? spec!.emoji : String(repeating: "🪱", count: wormen(voor: steen)))
                .font(.system(size: 9))
            if isTopOfStack {
                Text("TOP")
                    .font(.system(size: 7, weight: .black))
                    .foregroundColor(isSelected ? .white : tint)
            }
        }
        .frame(minWidth: 50)
        .padding(.horizontal, 6)
        .padding(.vertical, 7)
        .background(isSelected ? Color.orange : tint.opacity(0.14))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isSelected ? Color.orange : tint.opacity(0.45), lineWidth: isSelected ? 2.5 : 1)
        )
        .onTapGesture {
            HapticManager.shared.light()
            selectedMoveStone = (selectedMoveStone == steen) ? nil : steen
        }
        .draggable("\(steen)")
    }

    private var mainScrollContent: some View {
        ScrollView {
            VStack(spacing: 16) {
                // Tab Switcher (Eindstand, Beurt Invoer)
                Picker("Weergave", selection: $geselecteerdeTab) {
                    ForEach(RegenwormenViewTab.allCases) { tab in
                        Label(tab.rawValue, systemImage: tab.icon).tag(tab)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Live Spanning & Inhaalslag Indicator
                let wormPairs = spelers.indices.map { (name: spelers[$0].name, score: totaleWormen(voor: $0)) }
                if wormPairs.contains(where: { $0.score > 0 }) {
                    LiveGameLeadIndicatorView(playerScores: wormPairs, isLowestScoreWins: false)
                        .padding(.horizontal)
                }

                // Laatste actie / feedback snackbar
                if let melding = laatsteMelding {
                    feedbackBanner(melding)
                }

                // Huidige weergave
                switch geselecteerdeTab {
                case .beurtInvoer:
                    beurtInvoerView
                case .eindstand:
                    eindstandStenenView
                }

                // Optionele Uitbreiding: Raaf-fiches (+1 worm) & 5 Specialisten
                if gebruikUitbreiding {
                    regenwormenUitbreidingSection
                }

                Spacer(minLength: 16)

                moveStonesButton

                finishButton
            }
            .padding(.vertical)
        }
    }

    private func feedbackBanner(_ melding: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
                .font(.caption)
            Text(melding)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal)
        .transition(.opacity)
    }

    private var moveStonesButton: some View {
        Button(action: {
            HapticManager.shared.light()
            selectedMoveStone = nil
            showMoveStonesSheet = true
        }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.left.arrow.right.circle.fill")
                Text("Foutje gemaakt? Stenen verslepen / herstellen")
                    .font(.subheadline.bold())
            }
            .foregroundColor(.orange)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.orange.opacity(0.12))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.orange.opacity(0.35), lineWidth: 1)
            )
        }
        .padding(.horizontal)
    }

    private var backgroundLayer: some View {
        ZStack {
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()

            if geselecteerdeTab == .beurtInvoer {
                LinearGradient(
                    colors: [
                        actieveKleur.opacity(0.25),
                        actieveKleur.opacity(0.14),
                        actieveKleur.opacity(0.04),
                        Color(UIColor.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.35), value: actieveSpelerIndex)
            } else {
                LinearGradient(
                    colors: [
                        Color.orange.opacity(0.14),
                        Color.orange.opacity(0.03),
                        Color(UIColor.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
            }
        }
    }

    // MARK: - Geschiedenis & Herstel Sheet

    private var geschiedenisSheetView: some View {
        NavigationStack {
            List {
                if geschiedenis.isEmpty {
                    Text("Nog geen beurten geregistreerd.")
                        .foregroundColor(.secondary)
                        .padding()
                } else {
                    Section(
                        header: Text("Beurtenverloop (\(geschiedenis.count))"),
                        footer: Text("💡 Tik op een beurt of houd ingedrukt om de stand daarnaartoe te herstellen.")
                    ) {
                        ForEach(geschiedenis.reversed()) { entry in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    HStack(spacing: 6) {
                                        Image(systemName: "clock.fill")
                                            .foregroundColor(.orange)
                                            .font(.caption)
                                        Text("Beurt \(entry.beurtNummer)")
                                            .font(.headline)
                                    }

                                    Spacer()

                                    Text(entry.spelerNaam)
                                        .font(.caption)
                                        .fontWeight(.bold)
                                        .foregroundColor(.orange)
                                }

                                Text(entry.actieOmschrijving)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)

                                HStack(spacing: 8) {
                                    ForEach(spelers.indices, id: \.self) { i in
                                        let s = entry.spelerStapels[safe: i]?.count ?? 0
                                        Text("\(spelers[i].name): \(s) st")
                                            .font(.caption2)
                                            .foregroundColor(.secondary)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                HapticManager.shared.light()
                                restoreTargetEntry = entry
                                showRestoreDialog = true
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    restoreTargetEntry = entry
                                    showRestoreDialog = true
                                } label: {
                                    Label("Herstel naar Beurt \(entry.beurtNummer)", systemImage: "arrow.counterclockwise")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Beurtengeschiedenis")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Klaar") {
                        toonGeschiedenisSheet = false
                    }
                }
            }
        }
    }
}

// MARK: - UI Button Style
private struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Safe Array Indexing Helper
private extension Array {
    subscript(safe index: Int) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}

#Preview {
    NavigationStack {
        RegenwormenGameView(spelers: [Player(name: "Niels"), Player(name: "Lisa"), Player(name: "Mark")])
    }
}
