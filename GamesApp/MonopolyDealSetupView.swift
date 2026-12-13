import SwiftUI

enum MonopolyDealModus: String, CaseIterable, Identifiable {
    case enkelPotje = "Enkel potje"
    case serie = "Serie (Meerdere potjes)"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .enkelPotje: return "Eerste speler met 3 complete stratensets wint direct"
        case .serie: return "Speel meerdere potjes; eerste op het doel-aantal zeges wint"
        }
    }
}

struct MonopolyDealSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var aantalSpelers: Int = 3
    @State private var spelModus: MonopolyDealModus = .enkelPotje
    @State private var doelPotjes: Int = 3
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
                headerSection
                playerCountSection
                modusSection
                playersSection
                rulesButtonSection
                startButtonSection
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("Monopoly Deal")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            MonopolyDealRulesSheet()
        }
    }

    // MARK: - Subviews

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "MonopolyDeal") != nil {
                Image("MonopolyDeal")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .green.opacity(0.35), radius: 5, x: 0, y: 2)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Color.green, Color.teal], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 48, height: 48)
                    Text("💵")
                        .font(.system(size: 26))
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Monopoly Deal")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Text("Ruil, steel en win! • Verzamel 3 complete sets")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var playerCountSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Aantal Spelers (officieel 2–5)")
                    .font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.green)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 8) {
                ForEach(2...6, id: \.self) { number in
                    Button(action: {
                        HapticManager.shared.light()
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
                                    .stroke(Color.green.opacity(0.28), lineWidth: 1)
                            )
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var modusSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Spelmodus")
                .font(.headline)
                .padding(.horizontal)

            VStack(spacing: 8) {
                ForEach(MonopolyDealModus.allCases) { modus in
                    modusButton(modus)
                }
            }
            .padding(.horizontal)

            if spelModus == .serie {
                serieTargetRow
            }
        }
    }

    private func modusButton(_ modus: MonopolyDealModus) -> some View {
        let isSelected = spelModus == modus
        let iconName = modus == .enkelPotje ? "rectangle.stack.fill" : "trophy.fill"
        return Button(action: {
            HapticManager.shared.light()
            spelModus = modus
        }) {
            HStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundColor(isSelected ? .white : .green)
                    .frame(width: 34, height: 34)
                    .background(isSelected ? Color.green : Color.green.opacity(0.14))
                    .cornerRadius(8)

                VStack(alignment: .leading, spacing: 2) {
                    Text(modus.rawValue)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    Text(modus.subtitle)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(isSelected ? .green : .secondary)
                    .font(.title3)
            }
            .padding(12)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.green : Color.clear, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
    }

    private var serieTargetRow: some View {
        HStack {
            Text("Winnen bij:")
                .font(.subheadline)
                .fontWeight(.semibold)
            Spacer()
            ForEach([2, 3, 5], id: \.self) { target in
                Button(action: {
                    HapticManager.shared.light()
                    doelPotjes = target
                }) {
                    Text("\(target) potjes")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(doelPotjes == target ? .white : .green)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(doelPotjes == target ? Color.green : Color.green.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedPlayersQuickChipsView(
                spelers: $spelers,
                aantalSpelers: aantalSpelers,
                aantalSpelersBinding: $aantalSpelers,
                tintColor: .green
            )

            HStack {
                Text("Spelersnamen")
                    .font(.headline)
                Spacer()
                Button(action: {
                    HapticManager.shared.light()
                    showStartspelerKiezer = true
                }) {
                    Label("Wie begint?", systemImage: "die.face.5.fill")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.green)
                }
            }
            .padding(.horizontal)

            VStack(spacing: 10) {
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
    }

    private var rulesButtonSection: some View {
        Button(action: {
            HapticManager.shared.light()
            showRulesSheet = true
        }) {
            HStack(spacing: 10) {
                Image(systemName: "book.closed.fill")
                    .foregroundColor(.green)
                Text("Spelregels, Set-groottes & Actiekaarten")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(12)
        }
        .padding(.horizontal)
    }

    private var startButtonSection: some View {
        NavigationLink(destination: destinationGameView) {
            HStack {
                Image(systemName: "play.fill")
                Text("Start Monopoly Deal")
                    .fontWeight(.bold)
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.green, Color.teal],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(14)
            .shadow(color: Color.green.opacity(0.35), radius: 8, x: 0, y: 4)
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    @ViewBuilder
    private var destinationGameView: some View {
        MonopolyDealGameView(
            spelers: activePlayerNames,
            spelModus: spelModus,
            doelPotjes: doelPotjes
        )
    }
}

struct MonopolyDealRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    ruleCard(
                        title: "Doel van het spel",
                        icon: "trophy.fill",
                        color: .green,
                        bullets: [
                            "Wees de eerste speler met 3 complete stratensets (in 3 verschillende kleuren) open voor je op tafel!",
                            "Start met 5 kaarten in je hand. De rest vormt de trekstapel."
                        ]
                    )

                    ruleCard(
                        title: "Jouw beurt in 3 stappen",
                        icon: "123.rectangle.fill",
                        color: .blue,
                        bullets: [
                            "1. Trek 2 kaarten van de trekstapel (heb je 0 kaarten aan het begin van je beurt? Dan pak je er 5!).",
                            "2. Speel maximaal 3 kaarten: leg geld in je bank, straten/jokers op tafel, of speel een actiekaart in het midden.",
                            "3. Einde beurt: houd maximaal 7 kaarten op hand; leg overtollige kaarten af op de aflegstapel."
                        ]
                    )

                    ruleCard(
                        title: "Aantal kaarten per complete set",
                        icon: "square.grid.2x2.fill",
                        color: .orange,
                        bullets: [
                            "2 kaarten: Bruin, Donkerblauw, Nutsbedrijven",
                            "3 kaarten: Lichtblauw, Roze, Oranje, Rood, Geel, Groen",
                            "4 kaarten: Stations"
                        ]
                    )

                    ruleCard(
                        title: "Belangrijkste actiekaarten",
                        icon: "bolt.fill",
                        color: .purple,
                        bullets: [
                            "Huur & Dubbele Huur: Laat andere spelers huur betalen op basis van jouw straten.",
                            "Verjaardag: Iedere andere speler betaalt jou M2M.",
                            "Schuldeiser: Eén gekozen speler betaalt jou M5M.",
                            "Sluwe Deal: Steel 1 losse straat (niet uit een complete set!).",
                            "Gedwongen Deal: Ruil 1 eigen straat met 1 losse straat van een ander (niet uit een complete set).",
                            "Deal Breaker: Steel een héle complete set (inclusief huis/hotel) van een tegenstander!",
                            "Huis (+M3M) & Hotel (+M4M): Alleen op een complete set (niet op Stations of Nutsbedrijven).",
                            "Zeg gewoon Nee!: Blokkeer op elk moment een actie tegen jou — zelfs buiten je beurt (en kan ook een andere 'Nee!' blokkeren!)."
                        ]
                    )

                    ruleCard(
                        title: "Betalen & belangrijke regels",
                        icon: "banknote.fill",
                        color: .red,
                        bullets: [
                            "Geen wisselgeld! Betaal je M5M voor M2M huur, dan krijg je niets terug.",
                            "Betaal altijd vanuit je bank of eigendommen op tafel — nooit met kaarten uit je hand.",
                            "Heb je niets op tafel liggen? Dan hoef je niets te betalen.",
                            "Jokers verplaatsen/omdraaien mag alleen tijdens je eigen beurt (gratis, telt niet als kaartactie)."
                        ]
                    )
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Monopoly Deal Regels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sluiten") { dismiss() }
                }
            }
        }
    }

    private func ruleCard(title: String, icon: String, color: Color, bullets: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(color)
                Text(title)
                    .font(.headline)
                    .fontWeight(.bold)
            }

            ForEach(bullets, id: \.self) { b in
                HStack(alignment: .top, spacing: 6) {
                    Text("•")
                        .fontWeight(.bold)
                        .foregroundColor(color)
                    Text(b)
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
    }
}
