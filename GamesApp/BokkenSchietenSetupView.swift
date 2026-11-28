import SwiftUI

enum BokkenSchietenInvoerModus: String, CaseIterable, Identifiable {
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

struct BokkenSchietenSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var invoerModus: BokkenSchietenInvoerModus = .live
    @State private var aantalSpelers: Int = 4
    @State private var aantalRondes: Int = 4
    @State private var spelers: [String] = Array(repeating: "", count: 6)

    @State private var showStartspelerKiezer: Bool = false
    @State private var showRulesSheet: Bool = false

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
                    if UIImage(named: "BokkenSchieten") != nil {
                        Image("BokkenSchieten")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .green.opacity(0.3), radius: 5, x: 0, y: 2)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Color.green, Color.mint], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 48, height: 48)
                            Text("🐐")
                                .font(.system(size: 26))
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Bokken Schieten")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("999 Games • Slagenspel met geiten & de heuvel")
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
                        ForEach(BokkenSchietenInvoerModus.allCases) { modus in
                            Label(modus.rawValue, systemImage: modus.icon).tag(modus)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)
                }

                // Aantal Spelers (3 t/m 6)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Aantal Spelers (3 tot 6)")
                        .font(.headline)
                        .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(3...6, id: \.self) { number in
                            Button(action: {
                                aantalSpelers = number
                            }) {
                                Text("\(number)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(aantalSpelers == number ? .white : .green)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == number ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.green.opacity(0.2), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Aantal Rondes
                if invoerModus == .live {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Aantal Rondes")
                            .font(.headline)
                            .padding(.horizontal)

                        HStack(spacing: 10) {
                            ForEach([3, 4, 5, 6], id: \.self) { r in
                                Button(action: { aantalRondes = r }) {
                                    Text("\(r) rondes")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(aantalRondes == r ? .white : .primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(aantalRondes == r ? Color.green : Color(UIColor.secondarySystemGroupedBackground))
                                        .cornerRadius(10)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(Color.green.opacity(0.25), lineWidth: 1)
                                        )
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                // Opgeslagen Spelers Quick Chips
                SavedPlayersQuickChipsView(
                    spelers: $spelers,
                    aantalSpelers: aantalSpelers,
                    aantalSpelersBinding: $aantalSpelers,
                    tintColor: .green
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
                                .foregroundColor(.green)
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
                            .foregroundColor(.green)
                        Text("Bokken Schieten Spelregels & Heuveluitleg")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.green)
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
                    .background(Color.green)
                    .cornerRadius(12)
                    .shadow(color: Color.green.opacity(0.3), radius: 5, x: 0, y: 3)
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
            BokkenSchietenRulesSheet()
        }
    }

    @ViewBuilder
    private var destinationGameView: some View {
        if invoerModus == .live {
            BokkenSchietenGameView(
                spelers: activePlayerNames,
                doelRondes: aantalRondes
            )
        } else {
            SnelleEindscoreGameView(
                gameName: "Bokken Schieten",
                assetName: "BokkenSchieten",
                themeColor: .green,
                spelers: activePlayerNames,
                isLowestScoreWins: false,
                scoreUnit: "geiten"
            )
        }
    }
}

// MARK: - Regels Sheet
struct BokkenSchietenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Het Doel van het Spel")) {
                    Text("In Bokken Schieten speel je 8 slagen per ronde. Je wilt zoveel mogelijk geiten (zwarte geitenkoppen op kaarten) verzamelen, zónder de **geitenlimiet** van de heuvel te overschrijden. Ga je eroverheen? Dan schiet je een bok en scoor je 0 punten!")
                        .font(.subheadline)
                }

                Section(header: Text("Spelverloop per Slag")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("1. Kaart spelen (geen volgplicht)")
                            .font(.headline)
                        Text("Iedere speler legt 1 handkaart open neer. Er is geen kleurvolgplicht en geen troef; de getallen bepalen alles.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("2. Laagste kaart bouwt de Heuvel (Slag 1 t/m 4)")
                            .font(.headline)
                        Text("De speler met de laagste kaart pakt een heuvelkaart, kiest één van de twee waarden en legt deze open neer. Na 4 slagen is de geitenlimiet bekend!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("3. Hoogste kaart wint de Slag")
                            .font(.headline)
                        Text("De speler met de hoogste kaart wint de slag, pakt alle gespeelde kaarten en begint de volgende slag.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(header: Text("Puntentelling")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Geiten tellen")
                            .font(.headline)
                        Text("• **Binnen of gelijk aan de limiet:** Je geiten zijn jouw punten voor deze ronde!\n• **Boven de limiet:** Bok geschoten! 💥 Je krijgt 0 punten voor deze ronde.")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Bokken Schieten Regels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }
}
