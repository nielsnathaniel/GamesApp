import SwiftUI

struct SettingsView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @ObservedObject private var soundManager = SoundManager.shared
    @State private var showOnboardingSheet: Bool = false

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

                // 2. Wie heeft gelijk? & Spelregels Quick Reference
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

                    NavigationLink(destination: SpelregelsQuickReferenceView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.indigo.opacity(0.14))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "book.closed.fill")
                                    .foregroundColor(.indigo)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Spelregels & Quick Reference")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Alle 43 spellen overzichtelijk met zoekbalk")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    NavigationLink(destination: KippenAITrainerView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.purple.opacity(0.15))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "brain.head.profile")
                                    .foregroundColor(.purple)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Kippen Schikken AI Trainen")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Train de offline kaartscanner op jouw echte kaarten")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                // 2b. Introductie, Spel aanvragen & Feedback (los van elkaar)
                Section(header: Label("Hulp, Verzoekjes & Feedback", systemImage: "sparkles")) {
                    Button(action: {
                        HapticManager.shared.light()
                        showOnboardingSheet = true
                    }) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.blue.opacity(0.14))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "sparkles")
                                    .foregroundColor(.blue)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Introductie & Rondleiding")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Uitleg over spellen, tools, koppelcode & instellingen")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.bold())
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 4)
                    }

                    NavigationLink(destination: GameRequestView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.teal.opacity(0.16))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "plus.bubble.fill")
                                    .foregroundColor(.teal)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Spel aanvragen")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Mis je een spel? Stuur direct een spelverzoek")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }

                    NavigationLink(destination: AppFeedbackView()) {
                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.indigo.opacity(0.15))
                                    .frame(width: 40, height: 40)
                                Image(systemName: "text.bubble.fill")
                                    .foregroundColor(.indigo)
                                    .font(.system(size: 18))
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text("Feedback geven")
                                    .font(.headline)
                                    .foregroundColor(.primary)

                                Text("Tips, ideeën, vragen of een foutje melden")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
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
                        Text("\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.5.0") (iOS 18+)")
                            .foregroundColor(.secondary)
                    }
                    HStack {
                        Text("Ondersteunde Spellen")
                        Spacer()
                        Text("43 spellen (+ 3 tools)")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Instellingen")
            .onAppear {
                scoreManager.refresh()
            }
            .fullScreenCover(isPresented: $showOnboardingSheet) {
                AppOnboardingView {
                    showOnboardingSheet = false
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
