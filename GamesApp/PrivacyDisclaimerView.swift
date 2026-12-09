import SwiftUI

struct PrivacyDisclaimerView: View {
    private let privacyPolicyUrl = URL(string: "https://nielsnathaniel.github.io/GamesApp/privacy-policy.html")!

    var body: some View {
        List {
            Section(header: Label("1. Geen account, tracking of advertenties", systemImage: "checkmark.shield.fill")) {
                Text("GamesApp (van NNtertainment) werkt volledig zonder gebruikersaccount of login. De app bevat geen advertenties, geen analytics, geen crash-tracking en geen tracking-SDK's van derden.")
                    .font(.footnote)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 4)
            }

            Section(header: Label("2. Lokale opslag & toestemmingen", systemImage: "iphone")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Standaard lokaal op jouw toestel")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("Alle spelersnamen, profielen, gespeelde potjes, scores, statistieken, tafelschikking en instellingen worden standaard uitsluitend lokaal op je eigen apparaat opgeslagen.")
                        .font(.footnote)
                        .foregroundColor(.secondary)

                    Text("Geen gevoelige permissies")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.top, 4)
                    Text("GamesApp vraagt geen toegang tot je camera, microfoon, locatie, contacten, foto's, bluetooth of meldingen.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section(header: Label("3. Optionele Cloud Synchronisatie", systemImage: "icloud.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Koppelcode (iOS & Android)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("Alleen wanneer je zelf actief een koppelcode aanmaakt of invoert bij Online Synchronisatie, worden de door jou aangevinkte spelersnamen, potjes, scores en tafelschikking via een versleutelde HTTPS-verbinding opgeslagen in een Google Firebase Realtime Database in de EU (België, europe-west1). Je kunt per speler kiezen of die wordt uitgesloten van synchronisatie.")
                        .font(.footnote)
                        .foregroundColor(.secondary)

                    Text("Apple iCloud (optioneel)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .padding(.top, 4)
                    Text("Op iOS kan optioneel synchronisatie via je eigen persoonlijke iCloud-account worden gebruikt (in- of uit te schakelen bij Gegevensbeheer & Back-up).")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section(header: Label("4. Exporteren & verwijderen", systemImage: "trash.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Volledige controle over jouw gegevens")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("• Lokale back-up & wissen: via Instellingen > Gegevensbeheer & Back-up kun je al je gegevens als JSON exporteren of volledig verwijderen.\n• Cloud-gegevens definitief wissen: via Instellingen > Online Synchronisatie > Cloud-kluis Definitief Verwijderen worden alle gegevens onder jouw koppelcode direct en permanent van de server verwijderd.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)

                Link(destination: privacyPolicyUrl) {
                    HStack {
                        Label("Bekijk Privacyverklaring Online", systemImage: "safari")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Privacyverklaring")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DisclaimerView: View {
    var body: some View {
        List {
            Section(header: Label("Onafhankelijke Scoreteller", systemImage: "exclamationmark.shield.fill")) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Geen enkele verbondenheid met spelmakers")
                        .font(.headline)
                    Text("GamesApp (ontwikkeld door NNtertainment) is een volledig onafhankelijke, niet-officiële digitale scoreteller en hulpmiddel voor fysieke bord- en kaartspellen.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text("Wij zijn op geen enkele manier verbonden met, gelieerd aan, goedgekeurd door of gesponsord door de makers, bedenkers, ontwerpers, uitgevers of merkhouders van de spellen die in deze app worden ondersteund.")
                        .font(.footnote)
                        .fontWeight(.medium)
                        .foregroundColor(.primary)
                }
                .padding(.vertical, 4)
            }

            Section(header: Label("Merknamen & Auteursrechten", systemImage: "c.circle.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Eigendom van rechthebbenden")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("Alle genoemde spelnamen, termen en handelsmerken zijn uitsluitend eigendom van hun respectievelijke makers, uitgevers en rechthebbenden. Deze namen worden in GamesApp uitsluitend gebruikt ter identificatie, zodat spelers de juiste scoretelling kunnen kiezen bij het spelen van hun eigen fysieke spellen.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }

            Section(header: Label("Gebruik & Spelregels", systemImage: "book.closed.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Hulpmiddel voor fysieke spellen")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text("GamesApp bevat geen digitaal speelbare versies van de genoemde bord- en kaartspellen en is geen vervanging van het fysieke spel of de officiële spelregels. Aan de beknopte regeloverzichten, scheidsrechter-tips en scoreberekeningen in de app kunnen geen rechten worden ontleend.")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Disclaimer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        DisclaimerView()
    }
}
