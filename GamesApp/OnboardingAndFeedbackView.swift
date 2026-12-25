import SwiftUI
import UIKit

// MARK: - 1. Interactieve Introductie / Rondleiding

struct OnboardingSlideItem: Identifiable {
    let id: Int
    let icon: String
    let accentColors: [Color]
    let badge: String
    let title: String
    let subtitle: String
    let bullets: [(icon: String, text: String)]
}

struct AppOnboardingView: View {
    let onFinish: () -> Void
    @State private var currentPage: Int = 0

    private let slides: [OnboardingSlideItem] = [
        OnboardingSlideItem(
            id: 0,
            icon: "gamecontroller.fill",
            accentColors: [.blue, .indigo],
            badge: "WELKOM",
            title: "Welkom bij GamesApp!",
            subtitle: "Jouw digitale scoreteller en spelavond-assistent voor ruim 40 bord-, kaart- en dobbelspellen.",
            bullets: [
                ("square.grid.2x2.fill", "Alle 46 spellen staan direct op het tabblad Spellen."),
                ("list.bullet", "Wissel rechtsboven tussen tegels en lijstweergave."),
                ("line.3.horizontal.decrease.circle", "Sorteer op Populair, Toegevoegd of Alfabetisch (zonder lidwoorden).")
            ]
        ),
        OnboardingSlideItem(
            id: 1,
            icon: "checkmark.seal.fill",
            accentColors: [.teal, .green],
            badge: "HOE HET WERKT",
            title: "Snel starten & slim tellen",
            subtitle: "Elk spel heeft zijn eigen officiële puntentelling, doelscores en handige shortcuts.",
            bullets: [
                ("person.2.fill", "Kies spelers met 1 tik uit je opgeslagen spelers of Tafelschikking."),
                ("bolt.fill", "Speel Per Ronde of gebruik Snelle Eindscore om alleen de eindstand te loggen."),
                ("pause.circle.fill", "Lopende potjes worden automatisch bewaard zodat je ze later kunt hervatten.")
            ]
        ),
        OnboardingSlideItem(
            id: 2,
            icon: "wrench.and.screwdriver.fill",
            accentColors: [.orange, .red],
            badge: "TOOLS ONDERAAN",
            title: "Live Scorebord & Tafeltools",
            subtitle: "Scroll onderaan het Spellen-overzicht (of tik rechtsboven op het Live-icoon) voor extra tools.",
            bullets: [
                ("dot.radiowaves.left.and.right", "Live Scorebord (2e telefoon): toon live de stand, wie moet delen en wie begint (ook liggend!)."),
                ("person.3.sequence.fill", "Tafelschikking: stel 1x in wie naast wie zit rond de tafel."),
                ("hand.tap.fill", "Wie begint?: bepaal eerlijk en razendsnel de startspeler.")
            ]
        ),
        OnboardingSlideItem(
            id: 3,
            icon: "arrow.triangle.2.circlepath.circle.fill",
            accentColors: [.cyan, .blue],
            badge: "SAMEN SYNCHRONISEREN",
            title: "Koppelcode met je vrienden",
            subtitle: "Deel één spelerslijst, spelhistorie en statistieken tussen iPhone en Android.",
            bullets: [
                ("gearshape.fill", "Ga naar Instellingen → Online Synchronisatie (Koppelcode)."),
                ("key.fill", "Maak een unieke code aan (SPEL-...) en deel die met je vrienden of je andere toestel."),
                ("lock.shield.fill", "Standaard blijft alles 100% lokaal en privé; Cloud Sync is altijd vrijwillig.")
            ]
        ),
        OnboardingSlideItem(
            id: 4,
            icon: "chart.bar.xaxis",
            accentColors: [.purple, .pink],
            badge: "INZICHT & REGELS",
            title: "Statistieken, Badges & Regels",
            subtitle: "Ontdek wie echt het vaakst wint en los regeldiscussies in seconden op.",
            bullets: [
                ("trophy.fill", "Statistieken-tab: winstpercentages, grafieken, kalenderoverzicht en 33 leuke badges."),
                ("book.closed.fill", "Instellingen → Spelregels & Quick Reference: alle regels met zoekbalk."),
                ("scale.3d", "Wie heeft gelijk?: snelle antwoorden op bekende bordspel-discussies.")
            ]
        ),
        OnboardingSlideItem(
            id: 5,
            icon: "sparkles",
            accentColors: [.indigo, .teal],
            badge: "INSTELLINGEN & VERZOEKJES",
            title: "Stel alles naar wens in",
            subtitle: "In Instellingen pas je thema, geluid, backups en spelers aan — én kun je ons bereiken.",
            bullets: [
                ("paintpalette.fill", "Kies Licht, Donker of Systeemthema en zet geluid/timers aan of uit."),
                ("plus.bubble.fill", "Mis je een spel? Stuur direct een aanvraag via Instellingen → Spel aanvragen."),
                ("text.bubble.fill", "Tips of een foutje gezien? Laat het weten via Instellingen → Feedback geven!")
            ]
        )
    ]

    var body: some View {
        ZStack {
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Bovenbalk met stap-teller en Overslaan knop
                HStack {
                    Text("\(currentPage + 1) / \(slides.count)")
                        .font(.caption.bold())
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .clipShape(Capsule())

                    Spacer()

                    Button("Overslaan") {
                        HapticManager.shared.light()
                        onFinish()
                    }
                    .font(.subheadline.bold())
                    .foregroundColor(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)

                // Swipebare pagina's
                TabView(selection: $currentPage) {
                    ForEach(slides) { slide in
                        slideView(slide)
                            .tag(slide.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Pagina-bolletjes + Navigatieknoppen
                VStack(spacing: 16) {
                    HStack(spacing: 8) {
                        ForEach(slides) { slide in
                            Capsule()
                                .fill(slide.id == currentPage ? slides[currentPage].accentColors.first ?? .blue : Color.gray.opacity(0.3))
                                .frame(width: slide.id == currentPage ? 22 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }

                    HStack(spacing: 12) {
                        if currentPage > 0 {
                            Button(action: {
                                HapticManager.shared.light()
                                withAnimation { currentPage -= 1 }
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "chevron.left")
                                    Text("Vorige")
                                }
                                .font(.headline)
                                .foregroundColor(.primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color(UIColor.secondarySystemGroupedBackground))
                                .cornerRadius(14)
                            }
                        }

                        Button(action: {
                            HapticManager.shared.medium()
                            if currentPage < slides.count - 1 {
                                withAnimation { currentPage += 1 }
                            } else {
                                onFinish()
                            }
                        }) {
                            HStack(spacing: 6) {
                                Text(currentPage < slides.count - 1 ? "Volgende" : "Aan de slag!")
                                    .fontWeight(.bold)
                                Image(systemName: currentPage < slides.count - 1 ? "chevron.right" : "checkmark.circle.fill")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                LinearGradient(
                                    colors: slides[currentPage].accentColors,
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .cornerRadius(14)
                            .shadow(color: (slides[currentPage].accentColors.first ?? .blue).opacity(0.3), radius: 6, x: 0, y: 3)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 22)
            }
        }
    }

    private func slideView(_ slide: OnboardingSlideItem) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: slide.accentColors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 96)
                        .shadow(color: (slide.accentColors.first ?? .blue).opacity(0.35), radius: 12, x: 0, y: 6)

                    Image(systemName: slide.icon)
                        .font(.system(size: 42, weight: .bold))
                        .foregroundColor(.white)
                }
                .padding(.top, 16)

                Text(slide.badge)
                    .font(.caption2.weight(.black))
                    .tracking(1.2)
                    .foregroundColor(slide.accentColors.first ?? .blue)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background((slide.accentColors.first ?? .blue).opacity(0.14))
                    .clipShape(Capsule())

                VStack(spacing: 8) {
                    Text(slide.title)
                        .font(.title2.bold())
                        .multilineTextAlignment(.center)
                        .foregroundColor(.primary)

                    Text(slide.subtitle)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                }

                VStack(spacing: 10) {
                    ForEach(Array(slide.bullets.enumerated()), id: \.offset) { _, bullet in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: bullet.icon)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundColor(slide.accentColors.first ?? .blue)
                                .frame(width: 28, height: 28)
                                .background((slide.accentColors.first ?? .blue).opacity(0.12))
                                .cornerRadius(8)

                            Text(bullet.text)
                                .font(.subheadline)
                                .foregroundColor(.primary)
                                .fixedSize(horizontal: false, vertical: true)

                            Spacer(minLength: 0)
                        }
                        .padding(12)
                        .background(Color(UIColor.secondarySystemGroupedBackground))
                        .cornerRadius(14)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 4)
            }
            .padding(.bottom, 16)
        }
    }
}

// MARK: - Server Helper (Firebase Realtime Database - Write-Only Inbox)

private enum ServerInboxClient {
    private static let databaseUrl = "https://gamesapp-858bc-default-rtdb.europe-west1.firebasedatabase.app"

    private static func makeEntryId() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Europe/Amsterdam") ?? .current
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: Date())
        let suffix = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(6)).uppercased()
        return "\(stamp)-\(suffix)"
    }

    static func makeReadableDate() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "Europe/Amsterdam") ?? .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        return formatter.string(from: Date())
    }

    static func submit(collection: String, payload: [String: Any]) async throws {
        let entryId = makeEntryId()
        guard let url = URL(string: "\(databaseUrl)/\(collection)/\(entryId).json") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            throw NSError(
                domain: "GamesAppInbox",
                code: http.statusCode,
                userInfo: [NSLocalizedDescriptionKey: "Server gaf foutcode \(http.statusCode) terug."]
            )
        }
    }
}

// MARK: - 2. Spel Aanvragen (Verzoekjes -> Direct naar Server)

struct GameRequestView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var gameName: String = ""
    @State private var gameCategory: String = "Kaartspel"
    @State private var winCondition: String = "Hoogste score"
    @State private var scoringNotes: String = ""
    @State private var senderName: String = ""

    @State private var isSending: Bool = false
    @State private var didSendSuccess: Bool = false
    @State private var errorMessage: String? = nil

    private let categories = ["Kaartspel", "Bordspel", "Dobbelspel", "Partyspel", "Anders"]
    private let winTypes = ["Hoogste score", "Laagste score", "Eerste bij doel", "Weet ik niet"]

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0"
    }

    private var canSubmit: Bool {
        !gameName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    var body: some View {
        if didSendSuccess {
            VStack(spacing: 18) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.15))
                        .frame(width: 96, height: 96)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 56))
                        .foregroundColor(.green)
                }

                Text("Spelverzoek ontvangen!")
                    .font(.title2.bold())

                Text("Bedankt! Jouw aanvraag voor \"\(gameName.trimmingCharacters(in: .whitespacesAndNewlines))\" is direct binnengekomen op de server. We kijken of we dit spel in een volgende update kunnen toevoegen.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                VStack(spacing: 10) {
                    Button(action: {
                        gameName = ""
                        scoringNotes = ""
                        errorMessage = nil
                        didSendSuccess = false
                    }) {
                        Text("Nog een spel aanvragen")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.teal)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                    }

                    Button(action: { dismiss() }) {
                        Text("Terug naar Instellingen")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 8)

                Spacer()
            }
            .navigationTitle("Spel aanvragen")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            Form {
                Section {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.teal.opacity(0.16))
                                .frame(width: 44, height: 44)
                            Image(systemName: "plus.bubble.fill")
                                .font(.title3)
                                .foregroundColor(.teal)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mis je een spel?")
                                .font(.headline)
                            Text("Dien een verzoek in, dan komt het direct binnen op de GamesApp-server!")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Welk spel wil je graag?")) {
                    TextField("Naam van het spel (bijv. Skyjo, Skip-Bo)", text: $gameName)

                    Picker("Soort spel", selection: $gameCategory) {
                        ForEach(categories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }

                    Picker("Wie wint?", selection: $winCondition) {
                        ForEach(winTypes, id: \.self) { wt in
                            Text(wt).tag(wt)
                        }
                    }
                }

                Section(header: Text("Extra uitleg (optioneel)")) {
                    TextField("Bijv. hoeveel rondes, speciale bonuspunten of doelscore...", text: $scoringNotes, axis: .vertical)
                        .lineLimit(3...6)

                    TextField("Jouw naam (optioneel)", text: $senderName)
                }

                if let errorMessage = errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }

                Section {
                    Button(action: sendRequest) {
                        HStack {
                            Spacer()
                            if isSending {
                                ProgressView()
                                    .padding(.trailing, 6)
                                Text("Versturen...")
                                    .fontWeight(.bold)
                            } else {
                                Image(systemName: "paperplane.fill")
                                Text("Verstuur spelverzoek")
                                    .fontWeight(.bold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(!canSubmit)
                } footer: {
                    Text("Wordt direct en anoniem (zonder e-mailadres) verzonden naar de GamesApp-server.")
                }
            }
            .navigationTitle("Spel aanvragen")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func sendRequest() {
        let trimmedName = String(gameName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(120))
        guard !trimmedName.isEmpty else { return }

        HapticManager.shared.medium()
        isSending = true
        errorMessage = nil

        var payload: [String: Any] = [
            "gameName": trimmedName,
            "category": String(gameCategory.prefix(40)),
            "winCondition": String(winCondition.prefix(40)),
            "platform": String("iOS \(UIDevice.current.systemVersion)".prefix(40)),
            "appVersion": String(appVersion.prefix(32)),
            "createdAt": Int64(Date().timeIntervalSince1970 * 1000),
            "createdDate": ServerInboxClient.makeReadableDate(),
            "status": "nieuw"
        ]

        let trimmedNotes = String(scoringNotes.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1500))
        if !trimmedNotes.isEmpty {
            payload["notes"] = trimmedNotes
        }

        let trimmedSender = String(senderName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        if !trimmedSender.isEmpty {
            payload["senderName"] = trimmedSender
        }

        Task {
            do {
                try await ServerInboxClient.submit(collection: "game_requests", payload: payload)
                await MainActor.run {
                    isSending = false
                    HapticManager.shared.success()
                    didSendSuccess = true
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    errorMessage = "Versturen mislukt. Controleer je internetverbinding en probeer het opnieuw."
                }
            }
        }
    }
}

// MARK: - 3. Feedback Geven (Los van Spelverzoeken -> Direct naar Server)

struct AppFeedbackView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var category: String = "💡 Idee / Verbetering"
    @State private var rating: Int = 5
    @State private var message: String = ""
    @State private var senderName: String = ""

    @State private var isSending: Bool = false
    @State private var didSendSuccess: Bool = false
    @State private var errorMessage: String? = nil

    private let feedbackCategories = [
        "💡 Idee / Verbetering",
        "🐛 Foutje / Bug",
        "⭐ Compliment",
        "❓ Vraag"
    ]

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0"
    }

    private var canSubmit: Bool {
        !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isSending
    }

    var body: some View {
        if didSendSuccess {
            VStack(spacing: 18) {
                Spacer()
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.15))
                        .frame(width: 96, height: 96)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 56))
                        .foregroundColor(.blue)
                }

                Text("Bedankt voor je feedback!")
                    .font(.title2.bold())

                Text("Jouw bericht is direct opgeslagen op de GamesApp-server. Zo helpen we samen de app steeds beter te maken.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                VStack(spacing: 10) {
                    Button(action: { dismiss() }) {
                        Text("Terug naar Instellingen")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                    }

                    Button(action: {
                        message = ""
                        errorMessage = nil
                        didSendSuccess = false
                    }) {
                        Text("Nog een bericht sturen")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 8)

                Spacer()
            }
            .navigationTitle("Feedback geven")
            .navigationBarTitleDisplayMode(.inline)
        } else {
            Form {
                Section {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12)
                                .fill(Color.blue.opacity(0.15))
                                .frame(width: 44, height: 44)
                            Image(systemName: "text.bubble.fill")
                                .font(.title3)
                                .foregroundColor(.blue)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Help GamesApp beter te maken")
                                .font(.headline)
                            Text("Deel een tip, verbetering, vraag of meld een foutje (los van spelverzoeken).")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Waar gaat je feedback over?")) {
                    Picker("Categorie", selection: $category) {
                        ForEach(feedbackCategories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Hoe bevalt GamesApp?")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        HStack(spacing: 10) {
                            ForEach(1...5, id: \.self) { star in
                                Button(action: {
                                    HapticManager.shared.light()
                                    rating = star
                                }) {
                                    Image(systemName: star <= rating ? "star.fill" : "star")
                                        .font(.title2)
                                        .foregroundColor(star <= rating ? .yellow : .gray.opacity(0.4))
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                            Text("\(rating)/5")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(header: Text("Jouw bericht")) {
                    TextField("Typ hier je feedback, tip of bugmelding...", text: $message, axis: .vertical)
                        .lineLimit(4...8)

                    TextField("Jouw naam (optioneel)", text: $senderName)
                }

                if let errorMessage = errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }

                Section {
                    Button(action: sendFeedback) {
                        HStack {
                            Spacer()
                            if isSending {
                                ProgressView()
                                    .padding(.trailing, 6)
                                Text("Versturen...")
                                    .fontWeight(.bold)
                            } else {
                                Image(systemName: "paperplane.fill")
                                Text("Verstuur feedback")
                                    .fontWeight(.bold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(!canSubmit)
                } footer: {
                    Text("Wordt direct en anoniem (zonder e-mailadres) verzonden naar de GamesApp-server.")
                }
            }
            .navigationTitle("Feedback geven")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func sendFeedback() {
        let trimmedMessage = String(message.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000))
        guard !trimmedMessage.isEmpty else { return }

        HapticManager.shared.medium()
        isSending = true
        errorMessage = nil

        var payload: [String: Any] = [
            "category": String(category.prefix(50)),
            "rating": min(max(rating, 1), 5),
            "message": trimmedMessage,
            "platform": String("iOS \(UIDevice.current.systemVersion)".prefix(40)),
            "appVersion": String(appVersion.prefix(32)),
            "createdAt": Int64(Date().timeIntervalSince1970 * 1000),
            "createdDate": ServerInboxClient.makeReadableDate(),
            "status": "nieuw"
        ]

        let trimmedSender = String(senderName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        if !trimmedSender.isEmpty {
            payload["senderName"] = trimmedSender
        }

        Task {
            do {
                try await ServerInboxClient.submit(collection: "feedback", payload: payload)
                await MainActor.run {
                    isSending = false
                    HapticManager.shared.success()
                    didSendSuccess = true
                }
            } catch {
                await MainActor.run {
                    isSending = false
                    errorMessage = "Versturen mislukt. Controleer je internetverbinding en probeer het opnieuw."
                }
            }
        }
    }
}
