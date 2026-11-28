import SwiftUI

enum SaboteurInvoerModus: String, CaseIterable, Identifiable {
    case live = "Ronde voor ronde"
    case snel = "Snelle eindscore"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .live: return "play.circle.fill"
        case .snel: return "bolt.fill"
        }
    }
}

struct SaboteurSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var invoerModus: SaboteurInvoerModus = .live
    @State private var aantalSpelers: Int = 5
    @State private var aantalRondes: Int = 3
    @State private var spelers: [String] = Array(repeating: "", count: 10)

    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false
    @State private var showRoleDistributorSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { idx in
            let raw = spelers[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(idx + 1)" : raw
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                HStack(spacing: 14) {
                    if UIImage(named: "Saboteur") != nil {
                        Image("Saboteur")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .orange.opacity(0.3), radius: 5, x: 0, y: 2)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Color.orange, Color.yellow], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 48, height: 48)
                            Text("⛏️")
                                .font(.system(size: 26))
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Saboteur")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("999 Games • Goudzoekers vs. Saboteurs")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)
                .frame(maxWidth: .infinity, alignment: .center)

                // Speelwijze Kiezer (Live vs Snelle Eindscore)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Speelwijze")
                        .font(.headline)
                        .padding(.horizontal)

                    Picker("Speelwijze", selection: $invoerModus) {
                        ForEach(SaboteurInvoerModus.allCases) { modus in
                            Label(modus.rawValue, systemImage: modus.icon).tag(modus)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                }

                // Aantal Spelers (3 t/m 10)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Aantal Spelers (3 tot 10)")
                            .font(.headline)
                        Spacer()
                        Text("\(aantalSpelers) spelers")
                            .font(.subheadline)
                            .foregroundColor(.orange)
                            .fontWeight(.semibold)
                    }
                    .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(3...10, id: \.self) { number in
                            Button(action: {
                                aantalSpelers = number
                            }) {
                                Text("\(number)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(aantalSpelers == number ? .white : .orange)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == number ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Aantal Rondes (Standaard 3)
                if invoerModus == .live {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Aantal Rondes")
                                .font(.headline)
                            Spacer()
                            Text("Officieel: 3 rondes")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)

                        HStack(spacing: 10) {
                            ForEach([1, 2, 3, 4, 5], id: \.self) { r in
                                Button(action: { aantalRondes = r }) {
                                    Text("\(r) \(r == 1 ? "ronde" : "rondes")")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(aantalRondes == r ? .white : .primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(aantalRondes == r ? Color.orange : Color(UIColor.secondarySystemGroupedBackground))
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.orange.opacity(0.25), lineWidth: 1)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                // Rolverdeling Spiekbriefje Card
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "person.2.badge.gearshape.fill")
                            .foregroundColor(.orange)
                        Text("Officiële Rolverdeling (\(aantalSpelers) Spelers)")
                            .font(.headline)
                        Spacer()
                    }

                    let dist = saboteurRoleDistribution(for: aantalSpelers)
                    HStack(spacing: 16) {
                        HStack(spacing: 6) {
                            Text("🪙")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(dist.diggers) Goudzoekers")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Doel: schat bereiken")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 6) {
                            Text("⛏️")
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(dist.saboteurs) Saboteurs")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Text("Doel: blokkeren")
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(10)
                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                    .cornerRadius(8)

                    Text("Tip: 1 rolkaart wordt gedekt opzij gelegd. Niemand weet zeker wie of hoeveel saboteurs meedoen!")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .padding(.horizontal)

                // Pass & Play Rollen Uitdelen knop
                Button(action: {
                    showRoleDistributorSheet = true
                }) {
                    HStack {
                        Image(systemName: "eye.slash.fill")
                            .foregroundColor(.orange)
                        Text("Geheime Rollen Uitdelen (Pass & Play)")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.orange.opacity(0.12))
                    .cornerRadius(10)
                }
                .padding(.horizontal)

                // Opgeslagen Spelers Quick Chips
                SavedPlayersQuickChipsView(
                    spelers: $spelers,
                    aantalSpelers: aantalSpelers,
                    aantalSpelersBinding: $aantalSpelers,
                    tintColor: .orange
                )

                // Invoervelden voor spelersnamen
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Spelers")
                            .font(.headline)
                        Spacer()
                        Button(action: {
                            showStartspelerKiezer = true
                        }) {
                            Label("Wie begint?", systemImage: "die.face.5.fill")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(.horizontal)

                    VStack(spacing: 12) {
                        ForEach(0..<aantalSpelers, id: \.self) { index in
                            PlayerNameInputField(
                                placeholder: "Naam Speler \(index + 1)",
                                text: $spelers[index],
                                suggestions: scoreManager.savedPlayerNames,
                                submitLabel: index < aantalSpelers - 1 ? .next : .done
                            )
                            .padding(.horizontal)
                        }
                    }
                }

                // Regels & Uitleg Knop
                Button(action: {
                    showRulesSheet = true
                }) {
                    HStack {
                        Image(systemName: "questionmark.circle.fill")
                            .foregroundColor(.orange)
                        Text("Saboteur Spelregels & Actiekaarten")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.orange)
                    }
                    .padding(.vertical, 6)
                }

                // Start Spel Knop
                NavigationLink(destination: destinationGameView) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Start Spel")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .cornerRadius(12)
                    .shadow(color: Color.orange.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Saboteur")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            SaboteurRulesSheet()
        }
        .sheet(isPresented: $showRoleDistributorSheet) {
            SaboteurRoleDistributorView(spelers: activePlayerNames)
        }
    }

    @ViewBuilder
    private var destinationGameView: some View {
        switch invoerModus {
        case .live:
            SaboteurGameView(
                spelers: activePlayerNames,
                doelRondes: aantalRondes
            )
        case .snel:
            SnelleEindscoreGameView(
                gameName: "Saboteur",
                assetName: "Saboteur",
                themeColor: .orange,
                spelers: activePlayerNames,
                isLowestScoreWins: false,
                scoreUnit: "goudklompjes"
            )
        }
    }
}

// Helper voor officiële rolverdeling
func saboteurRoleDistribution(for players: Int) -> (diggers: Int, saboteurs: Int) {
    switch players {
    case 3: return (3, 1)
    case 4: return (4, 1)
    case 5: return (4, 2)
    case 6: return (5, 2)
    case 7: return (5, 3)
    case 8: return (6, 3)
    case 9: return (7, 3)
    case 10: return (7, 4)
    default: return (max(1, players - 1), 1)
    }
}

// Pass & Play digitale rollen verdeler
struct SaboteurRoleDistributorView: View {
    let spelers: [String]
    @Environment(\.dismiss) private var dismiss

    @State private var assignedRoles: [String] = []
    @State private var currentPlayerIndex: Int = 0
    @State private var isRevealed: Bool = false

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                if currentPlayerIndex < spelers.count {
                    let speler = spelers[currentPlayerIndex]

                    VStack(spacing: 8) {
                        Text("Geef de telefoon aan:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(speler)
                            .font(.largeTitle)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                    .padding(.top, 20)

                    ZStack {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(UIColor.secondarySystemGroupedBackground))
                            .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 3)

                        if isRevealed {
                            let role = assignedRoles.indices.contains(currentPlayerIndex) ? assignedRoles[currentPlayerIndex] : "Goudzoeker"
                            let isSab = role == "Saboteur"

                            VStack(spacing: 12) {
                                Text(isSab ? "⛏️" : "🪙")
                                    .font(.system(size: 64))
                                Text(role)
                                    .font(.title)
                                    .fontWeight(.bold)
                                    .foregroundColor(isSab ? .red : .orange)
                                Text(isSab ? "Verhinder dat de dwergen de schat bereiken!" : "Graaf naar het goud en vind de schat!")
                                    .font(.subheadline)
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.secondary)
                                    .padding(.horizontal)
                            }
                            .padding()
                        } else {
                            VStack(spacing: 12) {
                                Image(systemName: "eye.slash.fill")
                                    .font(.system(size: 48))
                                    .foregroundColor(.orange)
                                Text("Tik om jouw rol te zien")
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                Text("Houd het geheim voor de andere spelers!")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                    }
                    .frame(height: 220)
                    .padding(.horizontal)
                    .onTapGesture {
                        withAnimation {
                            isRevealed.toggle()
                        }
                    }

                    Button(action: {
                        isRevealed = false
                        currentPlayerIndex += 1
                    }) {
                        Text(currentPlayerIndex == spelers.count - 1 ? "Alle Rollen Bekeken" : "Volgende Speler")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.orange)
                            .cornerRadius(12)
                    }
                    .padding(.horizontal)

                    Spacer()
                } else {
                    VStack(spacing: 16) {
                        Text("🎉")
                            .font(.system(size: 60))
                        Text("Iedereen kent zijn rol!")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Leg de rollen geheim op tafel en begin de ronde.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)

                        Button("Klaar om te Spelen") {
                            dismiss()
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.orange)
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                    .padding(.top, 40)
                    Spacer()
                }
            }
            .navigationTitle("Rollen Uitdelen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Sluiten") { dismiss() }
                }
            }
            .onAppear {
                setupRoles()
            }
        }
    }

    private func setupRoles() {
        let dist = saboteurRoleDistribution(for: spelers.count)
        var deck: [String] = []
        for _ in 0..<dist.diggers { deck.append("Goudzoeker") }
        for _ in 0..<dist.saboteurs { deck.append("Saboteur") }
        deck.shuffle()
        // 1 blind weggelegd als er meer kaarten zijn dan spelers
        assignedRoles = Array(deck.prefix(spelers.count))
    }
}

// Spelregels Sheet
struct SaboteurRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("Doel van het Spel")) {
                    Text("Saboteur wordt gespeeld over **3 rondes**. De spelers zijn dwergen in een mijn. De meeste dwergen zijn **Goudzoekers** die een gangenstelsel graven naar de schat. Maar enkele dwergen zijn **Saboteurs** die stiekem proberen te voorkomen dat de schat ooit bereikt wordt!")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Ronde Verloop")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Beurt van een speler")
                            .font(.headline)
                        Text("In je beurt doe je **1 actie**:\n1. **Gangenkaart aanleggen:** Moet aansluiten op bestaande gangen.\n2. **Actiekaart spelen:** Gereedschap slopen/maken, schatkaart bekijken of steenlawine spelen.\n3. **Passen:** Leg 1 kaart gedekt op de aflegstapel.\nTrek daarna altijd 1 nieuwe kaart van de trekstapel.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(header: Text("Actiekaarten")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("⛏️ Kapot Gereedschap")
                            .font(.headline)
                        Text("Plaats een kapot karretje, lamp of pikhouweel voor een medespeler. Die speler mag **geen gangenkaarten meer spelen** totdat het gereedschap met een passende reparatiekaart gerepareerd is. (Actiekaarten spelen en passen mag nog wel!)")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("🗺️ Schatkaart (Plattegrond)")
                            .font(.headline)
                        Text("Bekijk in het geheim 1 van de 3 doelkaarten en leg deze weer gedekt terug.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("💥 Steenlawine")
                            .font(.headline)
                        Text("Verwijder 1 gangenkaart naar keuze uit het doolhof (behalve de start- en doelkaarten).")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(header: Text("Puntentelling na elke Ronde")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("🪙 Als de Goudzoekers winnen:")
                            .font(.headline)
                            .foregroundColor(.orange)
                        Text("De speler die de winnende gang naar het goud legde trekt evenveel goudkaarten als er goudzoekers zijn, kiest er 1 en geeft de rest linksom door. De saboteurs krijgen deze ronde **0 goudklompjes**.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("⛏️ Als de Saboteurs winnen:")
                            .font(.headline)
                            .foregroundColor(.red)
                        Text("Als de trekstapel leeg is en niemand een gang naar het goud kan maken, winnen de saboteurs:\n• 1 Saboteur: ontvangt **4 goudklompjes**\n• 2 of 3 Saboteurs: ontvangen ieder **3 goudklompjes**\n• 4 Saboteurs: ontvangen ieder **2 goudklompjes**\nDe goudzoekers krijgen deze ronde **0 goudklompjes**.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
            .navigationTitle("Saboteur Spelregels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }
}
