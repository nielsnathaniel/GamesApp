import SwiftUI

struct LamaCadabraSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var aantalSpelers: Int = 4
    @State private var verliesLimiet: Int = 40
    @State private var startFiches: Int = 3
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
                    if UIImage(named: "LamaCadabra") != nil {
                        Image("LamaCadabra")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 48, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .shadow(color: .pink.opacity(0.35), radius: 5, x: 0, y: 2)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Color.pink, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                                .frame(width: 48, height: 48)
                            Text("🦙")
                                .font(.system(size: 26))
                        }
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Lama Cadabra")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Text("999 Games • Leg Alle Minpunten Af met magie ✨")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.top, 4)
                .frame(maxWidth: .infinity, alignment: .center)

                // Aantal Spelers (2 t/m 6)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Aantal Spelers (2 tot 6)")
                            .font(.headline)
                        Spacer()
                        Text("\(aantalSpelers) spelers")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.pink)
                    }
                    .padding(.horizontal)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                        ForEach(2...6, id: \.self) { number in
                            Button(action: { aantalSpelers = number }) {
                                Text("\(number)")
                                    .font(.headline)
                                    .fontWeight(.bold)
                                    .foregroundColor(aantalSpelers == number ? .white : .pink)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(aantalSpelers == number ? Color.pink : Color(UIColor.secondarySystemGroupedBackground))
                                    .cornerRadius(10)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(Color.pink.opacity(0.25), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Eindlimiet (officieel 40 minpunten)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Eindlimiet (minpunten)")
                            .font(.headline)
                        Spacer()
                        Text("\(verliesLimiet) pt")
                            .font(.title3)
                            .fontWeight(.heavy)
                            .foregroundColor(.pink)
                    }

                    HStack(spacing: 8) {
                        ForEach([30, 40, 50, 60], id: \.self) { val in
                            Button(action: { verliesLimiet = val }) {
                                VStack(spacing: 1) {
                                    Text("\(val) pt")
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                    if val == 40 {
                                        Text("Officieel")
                                            .font(.system(size: 9))
                                    }
                                }
                                .foregroundColor(verliesLimiet == val ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 40)
                                .background(verliesLimiet == val ? Color.pink : Color(UIColor.tertiarySystemGroupedBackground))
                                .cornerRadius(8)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Button(action: { verliesLimiet = max(20, verliesLimiet - 5) }) {
                            Text("-5")
                                .font(.subheadline).fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity).frame(height: 36)
                                .background(Color.red.opacity(0.85))
                                .cornerRadius(8)
                        }
                        Button(action: { verliesLimiet = min(200, verliesLimiet + 5) }) {
                            Text("+5")
                                .font(.subheadline).fontWeight(.bold)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity).frame(height: 36)
                                .background(Color.pink)
                                .cornerRadius(8)
                        }
                    }

                    Text("Zodra een speler \(verliesLimiet) of meer minpunten heeft, eindigt het spel. Wie de minste minpunten heeft, wint!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(12)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(12)
                .padding(.horizontal)

                // Startfiches (officieel 3 witte fiches)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Startfiches per speler")
                        .font(.headline)
                        .padding(.horizontal)

                    HStack(spacing: 10) {
                        Button(action: { startFiches = 3 }) {
                            VStack(spacing: 2) {
                                Text("⚪ 3 witte fiches")
                                    .font(.subheadline).fontWeight(.bold)
                                Text("Officiële start")
                                    .font(.caption2)
                            }
                            .foregroundColor(startFiches == 3 ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(startFiches == 3 ? Color.pink : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                        }

                        Button(action: { startFiches = 0 }) {
                            VStack(spacing: 2) {
                                Text("0 fiches")
                                    .font(.subheadline).fontWeight(.bold)
                                Text("Start op 0 pt")
                                    .font(.caption2)
                            }
                            .foregroundColor(startFiches == 0 ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(startFiches == 0 ? Color.pink : Color(UIColor.secondarySystemGroupedBackground))
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                }

                // Spiekbriefje kaartwaarden
                VStack(alignment: .leading, spacing: 6) {
                    Text("Unieke kaarten tellen 1× per waarde")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.pink)
                    HStack(spacing: 6) {
                        Text("1–6 = gezichtswaarde")
                        Text("•")
                        Text("🦙 Lama = 10")
                        Text("•")
                        Text("✨ Magisch = 10")
                    }
                    .font(.caption2)
                    .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Color.pink.opacity(0.08))
                .cornerRadius(12)
                .padding(.horizontal)

                // Opgeslagen Spelers Quick Chips
                SavedPlayersQuickChipsView(
                    spelers: $spelers,
                    aantalSpelers: aantalSpelers,
                    aantalSpelersBinding: $aantalSpelers,
                    tintColor: .pink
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
                                .foregroundColor(.pink)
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
                            .foregroundColor(.pink)
                        Text("Lama Cadabra Spelregels & Magisch Fiche")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(.pink)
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
                    .background(Color.pink)
                    .cornerRadius(12)
                    .shadow(color: Color.pink.opacity(0.35), radius: 5, x: 0, y: 3)
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .navigationTitle("Lama Cadabra")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            LamaCadabraRulesSheet()
        }
    }

    @ViewBuilder
    private var destinationGameView: some View {
        LamaCadabraGameView(
            spelers: activePlayerNames,
            verliesLimiet: verliesLimiet,
            startFiches: startFiches
        )
    }
}

// MARK: - Spelregels Sheet
struct LamaCadabraRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(header: Text("Doel van het Spel")) {
                    Text("**Lama Cadabra** (999 Games) is een magische variant van L.A.M.A. (Leg Alle Minpunten Af). Probeer zo min mogelijk minpunten (witte fiches = 1 pt, zwarte fiches = 10 pt) te verzamelen. Zodra een speler **40 minpunten** bereikt, eindigt het spel en wint de speler met de **minste minpunten**!")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Kaarten Spelen & Passen")) {
                    Text("• Iedere speler start met **6 handkaarten** en **3 witte fiches**.\n• In je beurt kies je 1 actie:\n  1. **Kaart spelen:** Gelijk aan de bovenste kaart of **1 hoger** (op een 6 mag een 6 of 🦙 Lama; op een 🦙 Lama mag een 🦙 Lama of een 1).\n  2. **Kaart trekken** van de trekstapel.\n  3. **Passen (uitstappen):** Leg je kaarten gedekt neer; je doet de rest van de ronde niet meer mee.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }

                Section(header: Text("Magie & Goochelvoorstelling ✨")) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("✨ Het Blauwe Magische Fiche")
                            .font(.headline)
                        Text("• Je mag het magische fiche inzetten om een beurt over te slaan.\n• Speel je een **1** terwijl je het fiche hebt? Dan geef je het door aan een medespeler.\n• Heb je het magische fiche aan het einde van de ronde nog? Dan kost dat **+10 minpunten**!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("🎩 Fiches Doorgeven & Inleveren")
                            .font(.headline)
                        Text("• Speciale kaarten en de Goochelvoorstelling laten je fiches naar andere spelers schuiven of wegwerken.\n• **Hand helemaal leeggespeeld?** Dan mag je direct **1 fiche naar keuze** inleveren (een wit fiche van 1 pt óf een zwart fiche van 10 pt)!")
                            .font(.footnote)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section(header: Text("Puntentelling (Dubbele kaarten = 1×!)")) {
                    Text("• **Elk uniek getal (1 t/m 6)** op hand telt slechts **één keer** mee! Drie keer een 4 = slechts 4 minpunten.\n• **🦙 Lama-kaarten** op hand: maximaal **10 minpunten** (ook bij meerdere lama's!).\n• **✨ Magisch fiche** in bezit: **+10 minpunten**.\n• 10 witte fiches mag je altijd inwisselen voor 1 zwart fiche.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Lama Cadabra Regels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Klaar") { dismiss() }
                }
            }
        }
    }
}
