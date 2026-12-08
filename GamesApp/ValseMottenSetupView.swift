import SwiftUI

enum ValseMottenEindModus: String, CaseIterable, Identifiable {
    case verliesLimiet = "Verlieslimiet"
    case aantalRondes = "Aantal rondes"

    var id: String { rawValue }
}

struct ValseMottenSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var eindModus: ValseMottenEindModus = .verliesLimiet
    @State private var aantalSpelers: Int = 4
    @State private var verliesLimiet: Int = 50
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
                    if UIImage(named: "ValseMotten") != nil {
                        Image("ValseMotten")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .purple.opacity(0.35), radius: 5, x: 0, y: 2)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Color.purple, Color.indigo], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 48, height: 48)
                            Text("🦋")
                                .font(.system(size: 26))
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Valse Motten")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("999 Games • Valsspelen mag! Minste strafpunten wint")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)
                .frame(maxWidth: .infinity, alignment: .center)

                // Aantal Spelers (3 t/m 6, officieel 3-5)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Aantal Spelers")
                            .font(.headline)
                        Spacer()
                        Text("Officieel: 3–5 spelers")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                        ForEach(3...6, id: \.self) { number in
                            Button(action: {
                                aantalSpelers = number
                                aantalRondes = number
                            }) {
                                Text("\(number)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(aantalSpelers == number ? .white : .purple)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == number ? Color.purple : Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.purple.opacity(0.25), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Spelmodus: Verlieslimiet of Aantal Rondes
                VStack(alignment: .leading, spacing: 10) {
                    Text("Wanneer eindigt het spel?")
                        .font(.headline)
                        .padding(.horizontal)

                    Picker("Eindvoorwaarde", selection: $eindModus) {
                        ForEach(ValseMottenEindModus.allCases) { optie in
                            Text(optie.rawValue).tag(optie)
                        }
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding(.horizontal)

                    if eindModus == .verliesLimiet {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Verloren bij totaalscore:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Spacer()
                                Text("\(verliesLimiet) pt")
                                    .font(.title3)
                                    .fontWeight(.heavy)
                                    .foregroundColor(.purple)
                            }

                            // Snelle presets
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
                                ForEach([30, 40, 50, 60, 75, 100], id: \.self) { val in
                                    Button(action: { verliesLimiet = val }) {
                                        Text("\(val) pt")
                                            .font(.subheadline)
                                            .fontWeight(.bold)
                                            .foregroundColor(verliesLimiet == val ? .white : .primary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(verliesLimiet == val ? Color.purple : Color(UIColor.tertiarySystemGroupedBackground))
                                            .cornerRadius(8)
                                    }
                                }
                            }

                            // Handmatig fijn afstellen (-5 / -1 / +1 / +5)
                            HStack(spacing: 8) {
                                Button(action: { verliesLimiet = max(10, verliesLimiet - 5) }) {
                                    Text("-5")
                                        .font(.subheadline).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.red.opacity(0.85))
                                        .cornerRadius(8)
                                }
                                Button(action: { verliesLimiet = max(10, verliesLimiet - 1) }) {
                                    Text("-1")
                                        .font(.subheadline).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.red)
                                        .cornerRadius(8)
                                }
                                Button(action: { verliesLimiet = min(500, verliesLimiet + 1) }) {
                                    Text("+1")
                                        .font(.subheadline).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.purple)
                                        .cornerRadius(8)
                                }
                                Button(action: { verliesLimiet = min(500, verliesLimiet + 5) }) {
                                    Text("+5")
                                        .font(.subheadline).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.purple.opacity(0.85))
                                        .cornerRadius(8)
                                }
                            }

                            Text("Zodra een speler \(verliesLimiet) of meer strafpunten behaalt, verliest die speler en stopt het spel. De speler met de minste strafpunten wint!")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Aantal rondes:")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                Spacer()
                                Text("\(aantalRondes) \(aantalRondes == 1 ? "ronde" : "rondes")")
                                    .font(.title3)
                                    .fontWeight(.heavy)
                                    .foregroundColor(.purple)
                            }

                            HStack(spacing: 8) {
                                ForEach([3, 4, 5, 6, 8], id: \.self) { r in
                                    Button(action: { aantalRondes = r }) {
                                        Text("\(r)")
                                            .font(.subheadline)
                                            .fontWeight(.bold)
                                            .foregroundColor(aantalRondes == r ? .white : .primary)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 8)
                                            .background(aantalRondes == r ? Color.purple : Color(UIColor.tertiarySystemGroupedBackground))
                                            .cornerRadius(8)
                                    }
                                }
                            }

                            HStack(spacing: 10) {
                                Button(action: { aantalRondes = max(1, aantalRondes - 1) }) {
                                    Label("1 minder", systemImage: "minus")
                                        .font(.caption).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.red.opacity(aantalRondes > 1 ? 0.9 : 0.35))
                                        .cornerRadius(8)
                                }
                                .disabled(aantalRondes <= 1)

                                Button(action: { aantalRondes = min(20, aantalRondes + 1) }) {
                                    Label("1 meer", systemImage: "plus")
                                        .font(.caption).fontWeight(.bold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity).frame(height: 36)
                                        .background(Color.purple)
                                        .cornerRadius(8)
                                }
                            }

                            Text("Na \(aantalRondes) \(aantalRondes == 1 ? "ronde" : "rondes") heeft de speler met de meeste minpunten verloren. Wie de minste strafpunten heeft, wint!")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }
                }

                // Kaartwaarden Spiekbriefje
                VStack(alignment: .leading, spacing: 6) {
                    Text("Strafpunten per achtergebleven kaart")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.purple)

                    HStack(spacing: 8) {
                        waardeBadge(emoji: "🔢", titel: "Cijfer (1–5)", waarde: "+1 pt")
                        waardeBadge(emoji: "🕷️", titel: "Actiekaart", waarde: "+5 pt")
                        waardeBadge(emoji: "🦋", titel: "Valse Mot", waarde: "+10 pt")
                    }
                }
                .padding(12)
                .background(Color.purple.opacity(0.08))
                .cornerRadius(12)
                .padding(.horizontal)

                // Opgeslagen Spelers Quick Chips
                SavedPlayersQuickChipsView(
                    spelers: $spelers,
                    aantalSpelers: aantalSpelers,
                    aantalSpelersBinding: $aantalSpelers,
                    tintColor: .purple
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
                                .foregroundColor(.purple)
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
                            .foregroundColor(.purple)
                        Text("Valse Motten Spelregels & Actiekaarten")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.purple)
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
                    .background(Color.purple)
                    .cornerRadius(12)
                    .shadow(color: Color.purple.opacity(0.35), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Valse Motten")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            ValseMottenRulesSheet()
        }
    }

    private func waardeBadge(emoji: String, titel: String, waarde: String) -> some View {
        VStack(spacing: 3) {
            Text(emoji)
                .font(.title3)
            Text(titel)
                .font(.caption2)
                .foregroundColor(.secondary)
                .lineLimit(1)
            Text(waarde)
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.purple)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(8)
    }

    @ViewBuilder
    private var destinationGameView: some View {
        ValseMottenGameView(
            spelers: activePlayerNames,
            eindModus: eindModus,
            verliesLimiet: verliesLimiet,
            doelRondes: aantalRondes
        )
    }
}

// MARK: - Spelregels Sheet
struct ValseMottenRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Doel van het Spel")) {
                    Text("In **Valse Motten** (999 Games) probeer je zo snel mogelijk al je handkaarten kwijt te raken. Zodra één speler uit is, tellen alle andere spelers hun overgebleven handkaarten als **strafpunten**. De speler met de **meeste strafpunten verliest**; wie de **minste strafpunten** heeft, wint!")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Valsspelen & De Bewakingskever 🪲")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Stiekem kaarten wegmoffelen")
                            .font(.headline)
                        Text("Je **mag (en moet!) valsspelen** om kaarten kwijt te raken — bijv. laten vallen, in je mouw stoppen of over je schouder gooien. De regels:\n• Houd je hand met kaarten **altijd boven tafel**.\n• Laat **maximaal 1 kaart tegelijk** verdwijnen.\n• Je **allerlaatste handkaart** mag je nooit wegmoffelen; die moet je eerlijk uitspelen.\n• **Valse Motten (🦋)** kun je alléén door valsspelen kwijtraken (tenzij je de Bewakingskever bent).")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Betrapt door de Bewakingskever!")
                            .font(.headline)
                        Text("De speler met de **Bewakingskever** mag zelf niet valsspelen, maar moet anderen betrappen. Betrapt? De valsspeler pakt de kaart terug, krijgt 1 strafkaart van de bewaker én wordt de nieuwe Bewakingskever. Vals beschuldigd? Dan pakt de bewaker zelf een strafkaart!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(header: Text("Actiekaarten (+5 strafpunten)")) {
                    Text("• **🐜 Mier:** Alle andere spelers pakken 1 kaart van de trekstapel.\n• **🕷️ Spin:** Geef 1 handkaart (geen mot) aan een medespeler.\n• **🪳 Kakkerlak:** Iedereen mag razendsnel dezelfde waarde opleggen; alleen de snelste blijft liggen.\n• **🦟 Mug:** Iedereen slaat zo snel mogelijk op de mug; de langzaamste krijgt van elke speler 1 kaart!")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Strafpunten aan het einde van elke ronde")) {
                    Text("• **Cijferkaart (1 t/m 5):** 1 strafpunt\n• **Actiekaart (Spin, Mug, Kakkerlak, Mier):** 5 strafpunten\n• **Valse Mot:** 10 strafpunten\n• **Speler die uit is:** 0 strafpunten")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Valse Motten Regels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }
}
