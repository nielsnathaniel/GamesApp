import SwiftUI

struct PrivacyDisclaimerView: View {
    private let privacyPolicyUrl = URL(string: "https://nielsnathaniel.github.io/GamesApp/privacy-policy.html")!

    var body: some View {
        List {
            Section(header: Label("Privacy & Gegevensopslag", systemImage: "hand.raised.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lokaal op jouw toestel")
                        .font(.headline)
                    Text("Standaard worden alle spelersnamen, gespeelde potjes, scores en instellingen uitsluitend lokaal op je eigen apparaat opgeslagen. GamesApp gebruikt geen advertenties, analytics of tracking-SDK's.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Optionele Online Synchronisatie")
                        .font(.headline)
                    Text("Alleen wanneer je zelf een koppelcode aanmaakt of invult bij Online Synchronisatie worden de geselecteerde spelersnamen, scores en potjes versleuteld (HTTPS) opgeslagen in een Firebase Realtime Database in de EU (België, europe-west1) zodat je ze tussen eigen toestellen kunt synchroniseren.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Gegevens verwijderen")
                        .font(.headline)
                    Text("Je kunt lokale gegevens op elk moment wissen via Instellingen > Gegevensbeheer & Back-up. Online cloud-gegevens kun je permanent van de server verwijderen via Instellingen > Online Synchronisatie > Cloud-kluis Definitief Verwijderen.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)

                Link(destination: privacyPolicyUrl) {
                    HStack {
                        Label("Volledig Privacybeleid (Online)", systemImage: "safari")
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }

            Section(header: Label("Onafhankelijke Scoreteller & Merken", systemImage: "info.circle.fill")) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Disclaimer")
                        .font(.headline)
                    Text("GamesApp is een onafhankelijke, niet-officiële digitale scoreteller en hulp-app voor gezelschapsspellen. GamesApp is op geen enkele wijze verbonden met, goedgekeurd door of gesponsord door de uitgevers of merkhouders van de genoemde bord- en kaartspellen. Alle genoemde spelnamen en merken zijn eigendom van hun respectievelijke rechthebbenden en worden uitsluitend gebruikt ter identificatie van de scoretelling voor fysieke spellen.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Privacy & Disclaimer")
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        PrivacyDisclaimerView()
    }
}
