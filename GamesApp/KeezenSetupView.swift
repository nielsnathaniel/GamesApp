import SwiftUI

enum KeezenSpelModus: String, CaseIterable, Identifiable {
    case teams = "Teams"
    case individueel = "Individueel"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .teams: return "person.2.fill"
        case .individueel: return "person.fill"
        }
    }
}

enum KeezenInvoerModus: String, CaseIterable, Identifiable {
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

struct KeezenSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var invoerModus: KeezenInvoerModus = .live
    @State private var spelModus: KeezenSpelModus = .teams
    @State private var aantalSpelers: Int = 4
    @State private var pionnenPerSpeler: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 8)

    // Team namen
    @State private var team1Naam: String = "Team 1"
    @State private var team2Naam: String = "Team 2"
    @State private var team3Naam: String = "Team 3"

    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

    private var activePlayerNames: [String] {
        (0..<aantalSpelers).map { idx in
            let raw = spelers[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            return raw.isEmpty ? "Speler \(idx + 1)" : raw
        }
    }

    private var canUseTeams: Bool {
        aantalSpelers % 2 == 0 && aantalSpelers >= 4
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                HStack(spacing: 14) {
                    if UIImage(named: "Keezen") != nil {
                        Image("Keezen")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .indigo.opacity(0.3), radius: 5, x: 0, y: 2)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Color.indigo, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 48, height: 48)
                            Image(systemName: "suit.spade.fill")
                                .font(.system(size: 26))
                                .foregroundColor(.white)
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Keezen")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("Hollands bordspel met speelkaarten")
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
                        ForEach(KeezenInvoerModus.allCases) { modus in
                            Label(modus.rawValue, systemImage: modus.icon).tag(modus)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                }

                // Team vs Individueel
                if canUseTeams {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Spelopzet")
                            .font(.headline)
                            .padding(.horizontal)

                        Picker("Spelopzet", selection: $spelModus) {
                            ForEach(KeezenSpelModus.allCases) { mode in
                                Label(mode.rawValue, systemImage: mode.icon).tag(mode)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)
                    }
                }

                // Kies aantal spelers (2 t/m 8)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Aantal Spelers")
                        .font(.headline)
                        .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 7), spacing: 8) {
                        ForEach(2...8, id: \.self) { number in
                            Button(action: {
                                aantalSpelers = number
                                if !canUseTeams {
                                    spelModus = .individueel
                                }
                            }) {
                                Text("\(number)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(aantalSpelers == number ? .white : .indigo)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == number ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.indigo.opacity(0.2), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Pionnen per speler
                VStack(alignment: .leading, spacing: 8) {
                    Text("Pionnen per Speler")
                        .font(.headline)
                        .padding(.horizontal)

                    HStack(spacing: 12) {
                        ForEach([4, 3], id: \.self) { count in
                            Button(action: {
                                pionnenPerSpeler = count
                            }) {
                                HStack {
                                    Image(systemName: count == 4 ? "circle.grid.2x2.fill" : "circle.grid.3x3.circle.fill")
                                    Text(count == 4 ? "4 pionnen (Standaard)" : "3 pionnen (Snel spel)")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(pionnenPerSpeler == count ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(pionnenPerSpeler == count ? Color.indigo : Color(UIColor.secondarySystemGroupedBackground))
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(Color.indigo.opacity(0.25), lineWidth: 1)
                                )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Opgeslagen Spelers Quick Chips
                SavedPlayersQuickChipsView(
                    spelers: $spelers,
                    aantalSpelers: aantalSpelers,
                    aantalSpelersBinding: $aantalSpelers,
                    tintColor: .indigo
                )

                // Invoervelden voor spelersnamen
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Spelers & Volgorde (met de klok mee)")
                            .font(.headline)
                        Spacer()
                        Button(action: {
                            showStartspelerKiezer = true
                        }) {
                            Label("Wie begint?", systemImage: "die.face.5.fill")
                                .font(.caption)
                                .fontWeight(.bold)
                                .foregroundColor(.indigo)
                        }
                    }
                    .padding(.horizontal)

                    VStack(spacing: 12) {
                        ForEach(0..<aantalSpelers, id: \.self) { index in
                            HStack(spacing: 8) {
                                // Team badge if team mode
                                if spelModus == .teams && canUseTeams {
                                    let teamIdx = teamIndexForPlayer(index)
                                    Text("T\(teamIdx + 1)")
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(width: 28, height: 28)
                                        .background(teamColor(teamIdx))
                                        .clipShape(Circle())
                                }

                                PlayerNameInputField(
                                    placeholder: "Naam Speler \(index + 1)",
                                    text: $spelers[index],
                                    suggestions: scoreManager.savedPlayerNames,
                                    submitLabel: index < aantalSpelers - 1 ? .next : .done
                                )
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // Team Indeling preview (bij teammodus)
                if spelModus == .teams && canUseTeams {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Teamindeling (tegenover elkaar)")
                            .font(.headline)
                            .padding(.horizontal)

                        VStack(spacing: 8) {
                            if aantalSpelers == 4 {
                                teamPreviewCard(title: "Team 1", color: .blue, members: [playerNameOrPlaceholder(0), playerNameOrPlaceholder(2)])
                                teamPreviewCard(title: "Team 2", color: .orange, members: [playerNameOrPlaceholder(1), playerNameOrPlaceholder(3)])
                            } else if aantalSpelers == 6 {
                                teamPreviewCard(title: "Team 1", color: .blue, members: [playerNameOrPlaceholder(0), playerNameOrPlaceholder(3)])
                                teamPreviewCard(title: "Team 2", color: .orange, members: [playerNameOrPlaceholder(1), playerNameOrPlaceholder(4)])
                                teamPreviewCard(title: "Team 3", color: .green, members: [playerNameOrPlaceholder(2), playerNameOrPlaceholder(5)])
                            }
                        }
                        .padding(.horizontal)

                        Text("💡 Tip: Spelers van hetzelfde team zitten tegenover elkaar aan tafel en ruilen elke deelronde 1 kaart blind met elkaar!")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    }
                }

                // Regels & Kaartengids knop
                Button(action: {
                    showRulesSheet = true
                }) {
                    HStack {
                        Image(systemName: "questionmark.circle.fill")
                            .foregroundColor(.indigo)
                        Text("Keezen Spelregels & Kaartenoverzicht")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.indigo)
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
                    .background(Color.indigo)
                    .cornerRadius(12)
                    .shadow(color: Color.indigo.opacity(0.3), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            KeezenRulesSheet()
        }
    }

    private func teamIndexForPlayer(_ playerIndex: Int) -> Int {
        if aantalSpelers == 4 {
            return playerIndex % 2 == 0 ? 0 : 1
        } else if aantalSpelers == 6 {
            return playerIndex % 3
        }
        return playerIndex % 2
    }

    private func teamColor(_ teamIndex: Int) -> Color {
        switch teamIndex {
        case 0: return .blue
        case 1: return .orange
        case 2: return .green
        default: return .purple
        }
    }

    private func playerNameOrPlaceholder(_ index: Int) -> String {
        guard index < spelers.count else { return "Speler \(index + 1)" }
        let name = spelers[index].trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Speler \(index + 1)" : name
    }

    @ViewBuilder
    private func teamPreviewCard(title: String, color: Color, members: [String]) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(color)
                .frame(width: 14, height: 14)

            Text(title)
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(color)

            Spacer()

            Text(members.joined(separator: " & "))
                .font(.subheadline)
                .foregroundColor(.primary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(color.opacity(0.1))
        .cornerRadius(10)
    }

    @ViewBuilder
    private var destinationGameView: some View {
        if invoerModus == .live {
            KeezenGameView(
                spelers: activePlayerNames,
                isTeamMode: spelModus == .teams && canUseTeams,
                pionnenPerSpeler: pionnenPerSpeler
            )
        } else {
            SnelleEindscoreGameView(
                gameName: "Keezen",
                assetName: "Keezen",
                themeColor: .indigo,
                spelers: activePlayerNames,
                isLowestScoreWins: false,
                scoreUnit: "pionnen"
            )
        }
    }
}

// MARK: - Kaarten & Regels Sheet
struct KeezenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    struct CardHelp: Identifiable {
        let id = UUID()
        let card: String
        let title: String
        let description: String
        let icon: String
        let color: Color
    }

    private let cards: [CardHelp] = [
        CardHelp(card: "A", title: "Aas", description: "Pion opstarten (op je startveld zetten) OF 1 stap vooruit lopen.", icon: "star.fill", color: .yellow),
        CardHelp(card: "K", title: "Heer (Koning)", description: "Pion opstarten (op startveld zetten). Een pion op het startveld is veilig en blokkeert andere pionnen!", icon: "crown.fill", color: .orange),
        CardHelp(card: "Q", title: "Vrouw (Koningin)", description: "12 stappen vooruit lopen.", icon: "person.crop.circle.fill", color: .purple),
        CardHelp(card: "J", title: "Boer", description: "VERPLICHT 2 pionnen op het bord van plek omruilen! (Mag niet met pionnen op een startveld of in het honk/hemel).", icon: "arrow.triangle.swap", color: .red),
        CardHelp(card: "10", title: "Tien", description: "10 stappen vooruit lopen.", icon: "10.circle.fill", color: .blue),
        CardHelp(card: "9", title: "Negen", description: "9 stappen vooruit lopen.", icon: "9.circle.fill", color: .blue),
        CardHelp(card: "8", title: "Acht", description: "8 stappen vooruit lopen.", icon: "8.circle.fill", color: .blue),
        CardHelp(card: "7", title: "Zeven", description: "7 stappen VERDELEN over 2 pionnen (bijv. 4 en 3). Ideaal om te slaan of het honk precies te bereiken!", icon: "arrow.branch", color: .green),
        CardHelp(card: "6", title: "Zes", description: "6 stappen vooruit lopen.", icon: "6.circle.fill", color: .blue),
        CardHelp(card: "5", title: "Vijf", description: "5 stappen vooruit lopen.", icon: "5.circle.fill", color: .blue),
        CardHelp(card: "4", title: "Vier", description: "4 stappen ACHTERUIT lopen! Hiermee kun je direct vanaf je startveld achteruit lopen en afsnijden naar je honk!", icon: "arrow.counterclockwise", color: .indigo),
        CardHelp(card: "3", title: "Drie", description: "3 stappen vooruit lopen.", icon: "3.circle.fill", color: .blue),
        CardHelp(card: "2", title: "Twee", description: "2 stappen vooruit lopen.", icon: "2.circle.fill", color: .blue)
    ]

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Kaartwaarden & Acties")) {
                    ForEach(cards) { item in
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(item.color.opacity(0.15))
                                    .frame(width: 42, height: 42)
                                Text(item.card)
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundColor(item.color)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                HStack {
                                    Text(item.title)
                                        .font(.headline)
                                    Spacer()
                                    Image(systemName: item.icon)
                                        .font(.caption)
                                        .foregroundColor(item.color)
                                }
                                Text(item.description)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section(header: Text("Belangrijke Spelregels")) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("🃏 Deelrondes")
                            .font(.headline)
                        Text("Elke cyclus bestaat uit 3 deelrondes:\n• Ronde 1: 5 kaarten per speler\n• Ronde 2: 4 kaarten per speler\n• Ronde 3: 4 kaarten per speler\nDaarna worden alle kaarten weer geschud en opnieuw gedeeld.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("🤝 Kaarten Ruilen in Teams")
                            .font(.headline)
                        Text("Aan het begin van elke deelronde (bij 5 of 4 kaarten) ruil je gelijktijdig 1 kaart 'blind' met je partner. Je mag hierbij niet overleggen wat je ruilt!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("🏁 Al je pionnen binnen?")
                            .font(.headline)
                        Text("Zodra al jouw 4 pionnen veilig in het honk staan, speel je jouw kaarten door voor de pionnen van je partner! Het team dat als eerste alle 8 pionnen binnen heeft, wint!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("🚫 Geen geldige zet mogelijk?")
                            .font(.headline)
                        Text("Kun je met geen enkele kaart uit je hand een geldige zet doen? Dan moet je al je resterende kaarten weggooien en wachten op de volgende deelronde.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Keezen Regels & Kaarten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }
}
