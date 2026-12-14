import SwiftUI

struct FiveTowersSetupView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared

    @State private var aantalSpelers: Int = 3
    @State private var spelers: [String] = Array(repeating: "", count: 5)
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
                quickInfoSection
                playersSection
                rulesButtonSection
                startButtonSection
            }
            .padding(.vertical)
        }
        .background(Color(UIColor.systemGroupedBackground))
        .navigationTitle("5 Torens")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showStartspelerKiezer) {
            StartspelerKiezerView()
        }
        .sheet(isPresented: $showRulesSheet) {
            FiveTowersRulesSheet()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if UIImage(named: "FiveTowers") != nil {
                Image("FiveTowers")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .indigo.opacity(0.35), radius: 5, x: 0, y: 2)
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 48, height: 48)
                    Text("🏰")
                        .font(.system(size: 26))
                }
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("5 Torens")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Text("Bied slim, bouw 5 torens & scoor met torentoppen!")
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
                Text("Aantal Spelers (2 tot 5)")
                    .font(.headline)
                Spacer()
                Text("\(aantalSpelers) spelers")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.indigo)
            }
            .padding(.horizontal)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(2...5, id: \.self) { number in
                    Button(action: {
                        HapticManager.shared.light()
                        aantalSpelers = number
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
                                    .stroke(Color.indigo.opacity(0.28), lineWidth: 1)
                            )
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var quickInfoSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Snelle Puntentelling (automatisch berekend)")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundColor(.indigo)
            Text("• 1 pt per kaart • 0-Torentop = 2× punten • Hoogste toren = +1 extra pt/kaart\n• Afgebroken kaarten: -1, -2, -3, -4… strafpunten")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.indigo.opacity(0.09))
        .cornerRadius(12)
        .padding(.horizontal)
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SavedPlayersQuickChipsView(
                spelers: $spelers,
                aantalSpelers: aantalSpelers,
                aantalSpelersBinding: $aantalSpelers,
                tintColor: .indigo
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
                        .foregroundColor(.indigo)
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
                    .foregroundColor(.indigo)
                Text("5 Torens Spelregels, 8/9/0 & Puntentelling")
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
                Text("Start 5 Torens")
                    .fontWeight(.bold)
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(
                LinearGradient(
                    colors: [Color.indigo, Color.purple],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .cornerRadius(14)
            .shadow(color: Color.indigo.opacity(0.35), radius: 8, x: 0, y: 4)
        }
        .padding(.horizontal)
        .padding(.bottom, 20)
    }

    @ViewBuilder
    private var destinationGameView: some View {
        FiveTowersGameView(spelers: activePlayerNames)
    }
}

struct FiveTowersRulesSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ruleCard(
                        title: "Doel & De 5 Torens",
                        icon: "building.2.fill",
                        color: .indigo,
                        bullets: [
                            "Bouw maximaal 5 verschillende torens: 🍬 Snoep (roze), 👻 Spook (paars), 🌳 Boom (groen), ⚙️ Schroot (grijs) en 🏜️ Zand (geel).",
                            "Je bouwt kaarten van hoog naar laag (15 omlaag richting 0) op de juiste kleur toren.",
                            "Het spel eindigt zodra de trekstapel voor de 2e keer leeg is!"
                        ]
                    )

                    ruleCard(
                        title: "Speciale kaarten: 8, 9 en 0",
                        icon: "sparkles",
                        color: .purple,
                        bullets: [
                            "De 9: mag bovenop élk getal van dezelfde torenkleur gelegd worden, behalve op een 0.",
                            "De 8: bovenop een 8 mag je élk willekeurig getal van dezelfde kleur leggen (ook een hoger getal!).",
                            "De 0 (Torentop): sluit een toren definitief af! Je mag er niets meer op leggen en niets meer van afbreken — maar alle kaarten in die toren tellen dubbel!"
                        ]
                    )

                    ruleCard(
                        title: "Bieden & Afbreken",
                        icon: "hammer.fill",
                        color: .orange,
                        bullets: [
                            "Elke ronde liggen er 5 open kaarten. Spelers bieden hoeveel kaarten (1 t/m 5) zij willen en kunnen bouwen.",
                            "De hoogste bieder kiest zoveel kaarten en moet ze direct aanleggen volgens de bouwregels.",
                            "Lukt het niet of wil je ruimte maken? Je mag kaarten van bovenaf een (niet-afgesloten) toren afbreken naar je afbraakstapel — maar dat kost aan het einde strafpunten!"
                        ]
                    )

                    ruleCard(
                        title: "Puntentelling aan het einde",
                        icon: "sum",
                        color: .green,
                        bullets: [
                            "Standaard: 1 punt per kaart in je torens.",
                            "0-Torentop: elke kaart in een toren met een 0 bovenop is 2 punten waard.",
                            "Hoogste toren bonus: elke kaart in jouw hoogste toren (meeste kaarten) levert +1 extra punt op (dus 2 pt/kaart normaal, of zelfs 3 pt/kaart mét 0-top!).",
                            "Afgebroken kaarten (minpunten): 1e kaart = -1, 2e = -2 (totaal -3), 3e = -3 (totaal -6), 4e = -4 (totaal -10), enz. (-n×(n+1)/2)."
                        ]
                    )
                }
                .padding()
            }
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("5 Torens Regels")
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
