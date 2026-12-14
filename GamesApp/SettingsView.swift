import SwiftUI

struct SettingsView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var soundManager = SoundManager.shared

    var body: some View {
        NavigationStack {
            List {
                // Vormgeving & Beleving
                Section(header: Label("Vormgeving & Audio", systemImage: "paintpalette.fill")) {
                    Picker("Thema", selection: $themeManager.selectedTheme) {
                        ForEach(AppTheme.allCases) { theme in
                            Label(theme.rawValue, systemImage: theme.icon).tag(theme)
                        }
                    }
                    .pickerStyle(.menu)

                    Toggle(isOn: $soundManager.isSoundEnabled) {
                        Label("Geluidseffecten & Timers", systemImage: soundManager.isSoundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                    }

                    NavigationLink(destination: AchievementsOverviewView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.yellow.opacity(0.15))
                                    .frame(width: 40, height: 40)
                                Text("🏅")
                                    .font(.system(size: 20))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Bordspel Badges")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("33 winnaars-, verliezers- & fun-badges")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // 1. Gegevensbeheer (Navigeer naar dedicated GegevensbeheerView)
                Section(header: Label("Gegevens & Synchronisatie", systemImage: "cylinder.split.1x2.fill")) {
                    NavigationLink(destination: CloudSyncView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(LinearGradient(colors: [Color.blue.opacity(0.2), Color.cyan.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.system(size: 20))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Online Synchronisatie (Koppelcode)")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Live sync tussen iOS en Android met één code")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            if CloudSyncManager.shared.isConnected {
                                Text(CloudSyncManager.shared.cleanSyncCode)
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(.blue)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.blue.opacity(0.12))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    NavigationLink(destination: GegevensbeheerView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.blue.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "externaldrive.fill.badge.person.crop")
                                    .foregroundColor(.blue)
                                    .font(.system(size: 20))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Gegevensbeheer & Back-up")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Opgeslagen spelers, sessies & JSON export")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }

                            Spacer()

                            Text("\(scoreManager.fetchPlayerNames().count) spelers")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }

                // 2. Wie heeft gelijk? & Scheidsrechter
                Section(header: Label("Spelregels & Scheidsrechter", systemImage: "scale.3d")) {
                    NavigationLink(destination: GameRulesKnowledgeView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.orange.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "magnifyingglass.circle.fill")
                                    .foregroundColor(.orange)
                                    .font(.system(size: 20))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Wie heeft gelijk?")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Discussie-oplosser, uitzonderingen & zoekbalk")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // 3. Speluitleg & Regels Quick Reference
                Section(header: Label("Spelregels Quick Reference", systemImage: "book.closed.fill")) {
                    DisclosureGroup("Balzakken Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Minste punten overhouden (einde bij 100 strafpunten)")
                            Text("• Kaarten: Balzakken van -1 (Bruisbal) t/m 11 (Blauwe Bal)")
                            Text("• De Swinger: Ruil je hand met een tegenspeler (0 pt als een ander Balzak roept)")
                            Text("• De Lul: Tegenstander pakt 2 kaarten (10 strafpunten als een ander Balzak roept!)")
                            Text("• BALZAK! roepen: Alleen tijdens je beurt met 5 punten of minder (zonder actiekaart)")
                            Text("• Goeie Balzak!: Roeper noteert 0 punten, overige spelers noteren handpunten")
                            Text("• Valse Balzak!: Roeper krijgt 25 strafpunten! Laagste speler noteert 0 punten")
                            Text("• Precies 69 punten: Strafpunten gaan terug naar 50!")
                            Text("• Precies 99 punten: Strafpunten gaan terug naar 75!")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Jatten Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Als eerste 6 kaarten van dezelfde waarde verzamelen!")
                            Text("• Einde: Het spel stopt direct zodra iemand 6 dezelfde heeft")
                            Text("• Beurt 1: Leg 1 kaart uit je hand open in je verzameling")
                            Text("• Beurt 2: Steel kaarten blind uit de hand van 1 tegenstander")
                            Text("• Pas op: Trek je 2 dezelfde waarden tijdens het jatten? Beurt voorbij en buit terug!")
                            Text("• Oplichter: Steel 1 open kaart naar keuze uit de verzameling van het slachtoffer")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Duizenden Kaartwaardes") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Joker = 25 punten")
                            Text("• Aas = 20 punten")
                            Text("• Heer / Vrouw / Boer / 10 = 10 punten")
                            Text("• Kaarten 4 t/m 9 = 5 punten")
                            Text("• Schoppen 3 = 100 strafpunten (bij verlies)")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Beverbende Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Laagste totaalscore na alle rondes wint")
                            Text("• Waarde van kaarten: 0 t/m 9")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Crockinole Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Puntenverschil per ronde gaat naar de rondewinnaar")
                            Text("• 100 punten nodig om een set te winnen")
                            Text("• Wie als eerste 3 sets wint, wint de wedstrijd!")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Love Letter Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Zorg dat jouw liefdesbrief de Prinses bereikt!")
                            Text("• Beurt: Trek 1 kaart en speel 1 van je 2 kaarten uit")
                            Text("• Ronde winnen: Enige overgebleven speler OF hoogste handkaart als de trekstapel leeg is")
                            Text("• Sets: Kies bij setup uit Standaard (21 kaarten), Premium (25 kaarten), Premium+ (26 kaarten) of stel je eigen set samen")
                            Text("• 9: Bisschop (1x) - Raad handkaart van medespeler; juist levert +1 token op (speler trekt nieuw)")
                            Text("• 9: Prinses (1x) - Uitgeschakeld als je haar speelt of aflegt")
                            Text("• 8: Gravin (1x) - Verplicht spelen als je Koning of Prins hebt")
                            Text("• 7: Koning (1x) - Ruil je handkaart met een medespeler")
                            Text("• 7: Koningin (1x) - Vergelijk handkaarten; hoogste nummer ligt uit de ronde")
                            Text("• 6: Kanonnier (1x) - Uitgeschakeld met deze in je aflegstapel levert +1 token op")
                            Text("• 6: Kanselier (2x) - Trek 2 kaarten, houd er 1 en leg er 2 onderop de trekstapel")
                            Text("• 5: Graaf (2x) - +1 waarde per graaf in je aflegstapel bij eindtelling van de handkaart")
                            Text("• 5: Prins (2x) - Handkaart afleggen en een nieuwe kaart pakken")
                            Text("• 4: Kamermeisje (2x) - Biedt bescherming tegen acties tot je volgende beurt")
                            Text("• 3: Baron (2x) - Vergelijk handkaarten; laagste getal ligt uit de ronde")
                            Text("• 2: Kardinaal (2x) - 2 spelers ruilen van hand, bekijk er stiekem één van")
                            Text("• 2: Priester (2x) - Bekijk stiekem de handkaart van een medespeler")
                            Text("• 1: Wachter (6x) - Raad de handkaart van een speler; juist = speler ligt eruit")
                            Text("• 0: Joker / Nar (1x) - Kies een speler; wint die speler dan verdien jij ook +1 token")
                            Text("• 0: Moordenaar (1x) - Een speler die een Wachter op jou speelt ligt er direct uit")
                            Text("• 0: Spion (2x) - +1 token als niemand anders een spion speelt of aflegt tot volgende beurt")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("30 Seconds Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Teamspel: 2, 3 of 4 teams met minimaal 2 spelers per team")
                            Text("• Beurt: 1 speler omschrijft 5 begrippen in 30 seconden, teamgenoten raden")
                            Text("• Omschrijver rouleert automatisch elke beurt binnen het team")
                            Text("• Dobbelsteen (0, 1 of 2): Deze worp wordt afgetrokken van je aantal goed geraden namen")
                            Text("• Stappen: max(0, geraden - dobbelsteen)")
                            Text("• Winnaar: Het eerste team dat de finish (bijv. 35 punten) bereikt!")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Cranium Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Teamspel: 2 tot 4 teams strijden op 4 verschillende breingebieden")
                            Text("• 🟡 Data Head: Trivia, weetjes, feiten & wetenschap")
                            Text("• 🔵 Creative Cat: Tekenen, kleien & sculpturen boetseren")
                            Text("• 🔴 Word Worm: Woordpuzzels, anagrammen & achterstevoren spellen")
                            Text("• 🟢 Star Performer: Uitbeelden, zingen, neuriën & typetjes nadoen")
                            Text("• 🟣 Club Cranium: Alle teams strijden tegelijk; winnaar pakt een bonuspunt!")
                            Text("• Timer: 60 seconden per opdracht")
                            Text("• Winnaar: Eerste team in Cranium Centrale dat alle 4 de categorieën heeft voltooid!")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Qwixx Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Rijen: Rood & Geel lopen op (2 ➔ 12), Groen & Blauw lopen af (12 ➔ 2)")
                            Text("• Aankruisen: Altijd van links naar rechts; overgeslagen getallen mag je niet meer aankruisen")
                            Text("• Rij sluiten: Minstens 5 kruisjes in die rij + het laatste getal (12 of 2) aankruisen")
                            Text("• Misworp: -5 punten als je tijdens je beurt als actieve speler niets kunt of wilt aankruisen")
                            Text("• Puntentelling per rij: 1x=1pt, 2x=3pt, 3x=6pt, 4x=10pt, ..., 12x=78pt (n*(n+1)/2)")
                            Text("• Einde: Zodra 2 rijen gesloten zijn of iemand 4 misworpen heeft")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Pig Hole Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Start: Totaal 60 varkentjes verdeeld over het aantal spelers (bijv. 4 spelers = 15 elk, 3 = 20 elk)")
                            Text("• Doel: Als eerste al je varkentjes kwijtraken!")
                            Text("• Ronde 1: Iedereen gooit maximaal 1x met de dobbelsteen")
                            Text("• Ronde 2: Iedereen gooit maximaal 2x met de dobbelsteen")
                            Text("• Ronde 3+: Gooi zovaak door als je durft!")
                            Text("• Gooi 1 t/m 5: Zet 1 varkentje in het bijbehorende vakje")
                            Text("• Vakje bezet? Pech! Pak alle varkentjes op dat vakje op, beurt voorbij!")
                            Text("• Gooi een 6 (Varkensgat): Gooi 1 varkentje door het gat, permanent kwijt!")
                            Text("• Winnaar: Degene die als eerste al zijn varkentjes kwijt is (0 varkentjes) wint")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Ticket to Ride Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Meeste punten scoren met treinroutes en bestemmingskaarten")
                            Text("• Routepunten: 1 wagon=1pt, 2=2pt, 3=4pt, 4=7pt, 5=10pt, 6=15pt, 8=21pt")
                            Text("• Voltooide tickets: Leveren de aangegeven punten op")
                            Text("• Mislukte tickets: Punten worden als strafpunten afgetrokken")
                            Text("• Langste aaneengesloten route: +10 bonuspunten")
                            Text("• Globetrotter (meeste voltooide tickets): +10 bonuspunten")
                            Text("• Ongebruikte stations: 4 punten per station (max 12 pt)")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }

                    DisclosureGroup("Quickstop Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Zo min mogelijk strafpunten (bliksemschichten ⚡️) verzamelen; minste strafpunten wint!")
                            Text("• Kaarten: Elke speler start elke ronde met 5 letterkaarten")
                            Text("• Spelverloop: Roep zo snel mogelijk een passend woord bij het openliggende thema en leg je letter af")
                            Text("• Wissel van thema: Na 3 goede antwoorden wordt het volgende thema voorgelezen")
                            Text("• Rondewinst: Wie als eerste al zijn handkaarten kwijt is, krijgt 0 strafpunten")
                            Text("• Strafpunten: De andere spelers tellen de bliksems ⚡️ op hun overgebleven handkaarten")
                            Text("• Einde spel: Zodra iemand 40 strafpunten (of de gekozen limiet) bereikt. De speler met de laagste score wint!")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }
                    DisclosureGroup("Monopoly Deal Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Verzamel als eerste 3 complete stratensets in verschillende kleuren!")
                            Text("• Beurt: Trek 2 kaarten (of 5 bij lege hand), speel max. 3 kaarten, houd max. 7 kaarten over")
                            Text("• Set-groottes: 2 kaarten (Bruin, Donkerblauw, Nuts), 3 kaarten (Lichtblauw, Roze, Oranje, Rood, Geel, Groen), 4 kaarten (Stations)")
                            Text("• Betalen: Alleen vanaf tafel (bank of straten) — nooit uit je hand en nooit wisselgeld terug!")
                            Text("• Deal Breaker: Steel een complete set van een tegenstander")
                            Text("• Zeg gewoon Nee!: Blokkeert op elk moment een actiekaart (ook buiten je beurt en ook een andere 'Nee!')")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }
                    DisclosureGroup("5 Torens Regels") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("• Doel: Bouw maximaal 5 torens (Snoep, Spook, Boom, Schroot, Zand) van 15 omlaag naar 0")
                            Text("• Bieden: Elke ronde liggen 5 kaarten open; de hoogste bieder moet zijn geboden aantal direct bouwen")
                            Text("• 9-kaart: Mag op elk getal van dezelfde kleur (behalve op een 0)")
                            Text("• 8-kaart: Elk getal van dezelfde kleur mag bovenop een 8 gelegd worden")
                            Text("• 0 (Torentop): Sluit een toren definitief af en verdubbelt alle punten in die toren (2 pt/kaart)")
                            Text("• Hoogste toren: +1 extra punt per kaart in je hoogste toren (3 pt/kaart met 0-top!)")
                            Text("• Afgebroken kaarten: -1, -2, -3, -4… strafpunten (-n×(n+1)/2)")
                        }
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.vertical, 4)
                    }
                }

                // 3. Over GamesApp, Privacyverklaring & Disclaimer
                Section(
                    header: Label("Privacy & Juridisch", systemImage: "hand.raised.fill"),
                    footer: Text("GamesApp is een onafhankelijke scoreteller van NNtertainment en is op geen enkele manier verbonden met de makers of uitgevers van de spellen.")
                ) {
                    NavigationLink(destination: PrivacyDisclaimerView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.green.opacity(0.14))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "hand.raised.fill")
                                    .foregroundColor(.green)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Privacyverklaring")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Gegevensopslag, Cloud Sync & verwijderen")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    NavigationLink(destination: DisclaimerView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.orange.opacity(0.14))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "exclamationmark.shield.fill")
                                    .foregroundColor(.orange)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Disclaimer")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Onafhankelijke app — geen band met spelmakers")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    HStack {
                        Text("Versie")
                        Spacer()
                        Text("\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.9") (iOS 18+)")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Ondersteunde Spellen")
                        Spacer()
                        Text("40 spellen (+ 2 tools)")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Instellingen")
            .onAppear {
                scoreManager.refresh()
            }
        }
    }
}

#Preview {
    SettingsView()
}
