import SwiftUI
import UIKit

/// Hoofdscherm voor het koppelen van twee telefoons:
/// - Telefoon 1 (Host): zendt live stand, deler en starter uit terwijl je gewoon speelt
/// - Telefoon 2 (2e Scherm): toont een groot, altijd-wakker live scorebord op tafel
struct LiveScoreboardHubView: View {
    @ObservedObject private var liveManager = LiveScoreboardManager.shared
    @ObservedObject private var scoreManager = ScoreManager.shared
    @ObservedObject private var activeGameManager = ActiveGameManager.shared

    @State private var selectedMode: Int = 0 // 0 = Uitzenden (Host), 1 = Meekijken (2e scherm)
    @State private var codeInput: String = ""
    @State private var copiedFeedback: Bool = false
    @State private var showFullscreenViewer: Bool = false
    @State private var newLobbyPlayerName: String = ""
    @State private var assigningRole: Int = 0 // 0 = Deler, 1 = Starter

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerBanner

                Picker("Modus", selection: $selectedMode) {
                    Text("Telefoon 1: Uitzenden").tag(0)
                    Text("Telefoon 2: 2e Scherm").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                if selectedMode == 0 {
                    hostSection
                } else {
                    viewerJoinSection
                }
            }
            .padding(.vertical, 12)
        }
        .navigationTitle("Live Scorebord")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if liveManager.isViewing {
                selectedMode = 1
            } else if liveManager.isHosting {
                selectedMode = 0
            }
            if codeInput.isEmpty && !liveManager.viewerRoomCode.isEmpty {
                codeInput = LiveScoreboardManager.shortDisplayCode(liveManager.viewerRoomCode)
            }
        }
        .fullScreenCover(isPresented: $showFullscreenViewer) {
            LiveScoreboardDisplayView(onClose: {
                showFullscreenViewer = false
            })
        }
    }

    // MARK: - Header

    private var headerBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [.blue, .indigo],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 52, height: 52)
                Image(systemName: "dot.radiowaves.left.and.right")
                    .font(.title2.bold())
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("2e Telefoon Live Scorebord")
                    .font(.headline)
                Text("Houd op 1 telefoon de score bij en bekijk live de stand, deler en startspeler op een 2e telefoon (iOS & Android).")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Telefoon 1: Host Sectie

    private var hostSection: some View {
        VStack(spacing: 14) {
            if !liveManager.isHosting {
                VStack(spacing: 14) {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                        .font(.system(size: 46))
                        .foregroundColor(.blue)
                        .padding(.top, 6)

                    Text("Zet deze telefoon in Host-modus")
                        .font(.title3.bold())
                        .multilineTextAlignment(.center)

                    Text("Zodra je uitzendt, krijgt je spel een korte 4-tekencode. Alle scores die je in welk spel dan ook invoert worden automatisch live doorgestuurd naar de tweede telefoon.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)

                    Button(action: {
                        HapticManager.shared.medium()
                        liveManager.startHosting()
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                            Text("Start Live Uitzending")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                    }
                }
                .padding(18)
                .background(Color(UIColor.secondarySystemBackground))
                .cornerRadius(16)
                .padding(.horizontal)
            } else {
                activeHostCodeCard
                dealerAndStarterControlCard
                if activeGameManager.activeSession == nil {
                    lobbyPlayersCard
                }
                hostStopCard
            }
        }
    }

    private var activeHostCodeCard: some View {
        let shortCode = LiveScoreboardManager.shortDisplayCode(liveManager.hostRoomCode)

        return VStack(spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 10, height: 10)
                    Text("LIVE UITZENDING ACTIEF")
                        .font(.caption.bold())
                        .foregroundColor(.green)
                }
                Spacer()
                if let pushed = liveManager.lastHostPushDate {
                    Text("Gesynct \(pushed.formatted(date: .omitted, time: .shortened))")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }

            Text("Vul deze code in op de 2e telefoon:")
                .font(.caption)
                .foregroundColor(.secondary)

            Text(shortCode.map { String($0) }.joined(separator: " "))
                .font(.system(size: 40, weight: .black, design: .monospaced))
                .tracking(4)
                .foregroundColor(.primary)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(Color(UIColor.tertiarySystemBackground))
                .cornerRadius(14)

            HStack(spacing: 10) {
                Button(action: {
                    UIPasteboard.general.string = shortCode
                    HapticManager.shared.light()
                    copiedFeedback = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        copiedFeedback = false
                    }
                }) {
                    Label(copiedFeedback ? "Gekopieerd!" : "Kopieer code", systemImage: copiedFeedback ? "checkmark" : "doc.on.doc")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.14))
                        .foregroundColor(.blue)
                        .cornerRadius(10)
                }

                ShareLink(item: "Kijk live mee met ons spel in GamesApp! Open Live Scorebord → 2e Scherm en vul code \(shortCode) in.") {
                    Label("Deel code", systemImage: "square.and.arrow.up")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.indigo.opacity(0.14))
                        .foregroundColor(.indigo)
                        .cornerRadius(10)
                }
            }

            if let payload = liveManager.currentHostPayload {
                HStack(spacing: 6) {
                    Image(systemName: "gamecontroller.fill")
                        .foregroundColor(.orange)
                    Text("\(payload.gameName) • Ronde \(payload.currentRound)")
                        .font(.caption.bold())
                    Spacer()
                }
                .padding(.top, 2)
            }

            if let err = liveManager.hostError {
                Text(err)
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.green.opacity(0.35), lineWidth: 1.5)
        )
        .padding(.horizontal)
    }

    private var dealerAndStarterControlCard: some View {
        let players = liveManager.currentHostPayload?.players ?? liveManager.manualLobbyPlayers.map {
            LiveScoreboardPlayer(name: $0, score: 0, subtitle: nil)
        }

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Wie deelt & Wie begint", systemImage: "person.2.wave.2.fill")
                    .font(.headline)
                Spacer()
                Button(action: {
                    HapticManager.shared.light()
                    liveManager.toggleTurnDirection()
                }) {
                    Label(
                        liveManager.turnDirectionClockwise ? "Met klok mee" : "Tegen klok in",
                        systemImage: liveManager.turnDirectionClockwise ? "arrow.clockwise" : "arrow.counterclockwise"
                    )
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color(UIColor.tertiarySystemBackground))
                    .clipShape(Capsule())
                }
            }

            if players.isEmpty {
                Text("Voeg hieronder spelers toe (of start een spel) om deler en startspeler live op het 2e scherm te tonen.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                // Huidige deler & starter overzicht
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("🃏 MOET DELEN")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.orange)
                        Text(liveManager.currentHostPayload?.safeDealerName ?? players[liveManager.dealerIndex % players.count].name)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.orange.opacity(0.12))
                    .cornerRadius(12)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("🎯 BEGINT")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundColor(.green)
                        Text(liveManager.currentHostPayload?.safeStarterName ?? players[liveManager.starterIndex % players.count].name)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.green.opacity(0.12))
                    .cornerRadius(12)
                }

                // Snelle actieknoppen
                HStack(spacing: 10) {
                    Button(action: {
                        HapticManager.shared.light()
                        liveManager.rotateDealerAndStarter()
                    }) {
                        Label("Schuif 1 door", systemImage: "forward.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                    }

                    Button(action: {
                        HapticManager.shared.medium()
                        liveManager.randomizeStarterAndDealer()
                    }) {
                        Label("Willekeurig", systemImage: "dice.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.purple.opacity(0.16))
                            .foregroundColor(.purple)
                            .cornerRadius(10)
                    }
                }

                // Direct aanwijzen van Deler of Starter
                Picker("Kies handmatig", selection: $assigningRole) {
                    Text("Tik speler = Deler").tag(0)
                    Text("Tik speler = Begint").tag(1)
                }
                .pickerStyle(.segmented)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(players.enumerated()), id: \.offset) { idx, player in
                            let isDealer = idx == (liveManager.dealerIndex % players.count)
                            let isStarter = idx == (liveManager.starterIndex % players.count)
                            Button(action: {
                                HapticManager.shared.light()
                                if assigningRole == 0 {
                                    liveManager.setDealer(index: idx)
                                } else {
                                    liveManager.setStarter(index: idx)
                                }
                            }) {
                                HStack(spacing: 5) {
                                    if isDealer { Text("🃏").font(.caption) }
                                    if isStarter { Text("🎯").font(.caption) }
                                    Text(player.name)
                                        .font(.caption.bold())
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    isStarter ? Color.green.opacity(0.22) :
                                    (isDealer ? Color.orange.opacity(0.22) : Color(UIColor.tertiarySystemBackground))
                                )
                                .foregroundColor(.primary)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(
                                        isStarter ? Color.green : (isDealer ? Color.orange : Color.clear),
                                        lineWidth: 1.5
                                    )
                                )
                            }
                        }
                    }
                }

                Toggle("Automatisch doorschuiven bij nieuwe ronde", isOn: $liveManager.autoRotateOnNextRound)
                    .font(.caption)
            }
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    private var lobbyPlayersCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Spelers in wachtruimte")
                    .font(.subheadline.bold())
                Spacer()
                let seating = scoreManager.fetchTafelschikking()
                if !seating.isEmpty {
                    Button("Laad Tafelschikking") {
                        liveManager.updateLobbyPlayers(seating)
                    }
                    .font(.caption.bold())
                }
            }

            HStack {
                TextField("Naam speler toevoegen...", text: $newLobbyPlayerName)
                    .textFieldStyle(.roundedBorder)
                Button(action: {
                    let trimmed = newLobbyPlayerName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    var list = liveManager.manualLobbyPlayers
                    if !list.contains(trimmed) {
                        list.append(trimmed)
                        liveManager.updateLobbyPlayers(list)
                    }
                    newLobbyPlayerName = ""
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                }
            }

            if !liveManager.manualLobbyPlayers.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(liveManager.manualLobbyPlayers, id: \.self) { name in
                            HStack(spacing: 4) {
                                Text(name).font(.caption)
                                Button(action: {
                                    let updated = liveManager.manualLobbyPlayers.filter { $0 != name }
                                    liveManager.updateLobbyPlayers(updated)
                                }) {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(UIColor.tertiarySystemBackground))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(14)
        .padding(.horizontal)
    }

    private var hostStopCard: some View {
        Button(role: .destructive, action: {
            HapticManager.shared.medium()
            liveManager.stopHosting()
        }) {
            HStack {
                Image(systemName: "stop.circle.fill")
                Text("Stop Live Uitzending")
                    .fontWeight(.bold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 13)
            .background(Color.red.opacity(0.14))
            .foregroundColor(.red)
            .cornerRadius(14)
        }
        .padding(.horizontal)
    }

    // MARK: - Telefoon 2: Kijker Koppelen

    private var viewerJoinSection: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                Image(systemName: "tv.and.mediabox")
                    .font(.system(size: 44))
                    .foregroundColor(.indigo)
                    .padding(.top, 4)

                Text("Koppel als 2e Scherm")
                    .font(.title3.bold())

                Text("Vul de 4-tekencode in die op telefoon 1 staat (bijv. 7K4M). Dit scherm blijft automatisch wakker op tafel.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                TextField("Code (bijv. 7K4M)", text: $codeInput)
                    .font(.system(size: 28, weight: .black, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .disableAutocorrection(true)
                    .padding(.vertical, 12)
                    .background(Color(UIColor.tertiarySystemBackground))
                    .cornerRadius(12)

                Button(action: {
                    HapticManager.shared.medium()
                    liveManager.startViewing(rawCode: codeInput)
                    showFullscreenViewer = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.tv.fill")
                        Text("Open Live Scorebord")
                            .fontWeight(.bold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(codeInput.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4 ? Color.indigo : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                }
                .disabled(codeInput.trimmingCharacters(in: .whitespacesAndNewlines).count < 4)

                if let err = liveManager.viewerError {
                    Text(err)
                        .font(.caption)
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(18)
            .background(Color(UIColor.secondarySystemBackground))
            .cornerRadius(16)
            .padding(.horizontal)

            if liveManager.isViewing, liveManager.remotePayload != nil {
                Button(action: { showFullscreenViewer = true }) {
                    Label("Terug naar volledig Live Scorebord", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.green.opacity(0.16))
                        .foregroundColor(.green)
                        .cornerRadius(12)
                }
                .padding(.horizontal)
            }
        }
    }
}

// MARK: - Volledig 2e Scherm Live Scorebord (Blijft Wakker op Tafel!)

struct LiveScoreboardDisplayView: View {
    @ObservedObject private var liveManager = LiveScoreboardManager.shared
    let onClose: () -> Void

    @State private var pulse: Bool = false
    @State private var forcedLandscape: Bool = false

    private func setOrientation(landscape: Bool) {
        forcedLandscape = landscape
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        let mask: UIInterfaceOrientationMask = landscape ? .landscapeRight : .portrait
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
    }

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height

            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.06, green: 0.08, blue: 0.14), Color(red: 0.10, green: 0.13, blue: 0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: isLandscape ? 8 : 14) {
                    topStatusBar(isLandscape: isLandscape)

                    if let payload = liveManager.remotePayload {
                        if isLandscape {
                            landscapeContent(payload: payload, totalWidth: geo.size.width)
                        } else {
                            portraitContent(payload: payload)
                        }
                    } else {
                        disconnectedOrLoadingView
                    }
                }
                .padding(.top, isLandscape ? 6 : 8)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            pulse = true
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            if forcedLandscape {
                setOrientation(landscape: false)
            }
        }
    }

    private func portraitContent(payload: LiveScoreboardPayload) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                gameHeaderCard(payload, compact: false)

                if payload.isGameFinished, let winner = payload.winnerName, !winner.isEmpty {
                    winnerBanner(winner)
                }

                if !payload.players.isEmpty {
                    dealerStarterCards(payload, stacked: false)
                    liveRankingBoard(payload)
                } else {
                    waitingForPlayersBox
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func landscapeContent(payload: LiveScoreboardPayload, totalWidth: CGFloat) -> some View {
        let leftWidth = max(250, min(360, totalWidth * 0.40))

        return HStack(alignment: .top, spacing: 16) {
            // Linkerpaneel: Spelnaam, Ronde, Winnaar & Deler/Starter
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    gameHeaderCard(payload, compact: true)

                    if payload.isGameFinished, let winner = payload.winnerName, !winner.isEmpty {
                        winnerBanner(winner)
                    }

                    if !payload.players.isEmpty {
                        dealerStarterCards(payload, stacked: true)
                    } else {
                        waitingForPlayersBox
                    }
                }
                .padding(.bottom, 12)
            }
            .frame(width: leftWidth)

            // Rechterpaneel: Groot Live Scorebord
            if !payload.players.isEmpty {
                ScrollView {
                    liveRankingBoard(payload)
                        .padding(.bottom, 16)
                }
                .frame(maxWidth: .infinity)
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, 16)
    }

    private var disconnectedOrLoadingView: some View {
        VStack {
            Spacer()
            if liveManager.isConnectingViewer {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.4)
                Text("Verbinden met live scorebord...")
                    .foregroundColor(.white.opacity(0.8))
                    .padding(.top, 12)
            } else {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 48))
                    .foregroundColor(.orange)
                Text(liveManager.viewerError ?? "Wachten op uitzending van telefoon 1...")
                    .font(.headline)
                    .foregroundColor(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)
                    .padding(.top, 8)

                Button("Opnieuw proberen") {
                    liveManager.fetchViewerPayloadOnce()
                }
                .buttonStyle(.borderedProminent)
                .padding(.top, 12)
            }
            Spacer()
        }
    }

    private func topStatusBar(isLandscape: Bool) -> some View {
        HStack {
            HStack(spacing: 6) {
                Circle()
                    .fill(liveManager.remotePayload != nil ? Color.green : Color.orange)
                    .frame(width: 10, height: 10)
                    .scaleEffect(pulse ? 1.25 : 0.85)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: pulse)
                Text("LIVE")
                    .font(.caption.black)
                    .foregroundColor(.white)
                Text("• \(LiveScoreboardManager.shortDisplayCode(liveManager.viewerRoomCode))")
                    .font(.caption.monospaced().bold())
                    .foregroundColor(.white.opacity(0.75))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.12))
            .clipShape(Capsule())

            Spacer()

            Button(action: {
                HapticManager.shared.light()
                setOrientation(landscape: !isLandscape)
            }) {
                HStack(spacing: 5) {
                    Image(systemName: isLandscape ? "iphone" : "iphone.landscape")
                        .font(.caption.bold())
                    Text(isLandscape ? "Staand" : "Liggend")
                        .font(.caption.bold())
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.blue.opacity(0.35))
                .clipShape(Capsule())
            }

            Button(action: { liveManager.fetchViewerPayloadOnce() }) {
                Image(systemName: "arrow.clockwise")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Circle())
            }

            Button(action: {
                if forcedLandscape {
                    setOrientation(landscape: false)
                }
                liveManager.stopViewing(clearCode: false)
                onClose()
            }) {
                Image(systemName: "xmark")
                    .font(.subheadline.bold())
                    .foregroundColor(.white)
                    .padding(8)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 16)
    }

    private func gameHeaderCard(_ payload: LiveScoreboardPayload, compact: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(payload.gameName)
                .font(.system(size: compact ? 24 : 30, weight: .black, design: .rounded))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.75)

            HStack(spacing: 8) {
                Text("Ronde \(payload.currentRound)")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Color.blue.opacity(0.35))
                    .foregroundColor(.white)
                    .clipShape(Capsule())

                if !payload.summary.isEmpty && !compact {
                    Text(payload.summary)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                }
            }

            if compact && !payload.summary.isEmpty {
                Text(payload.summary)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, compact ? 4 : 10)
    }

    private func winnerBanner(_ winner: String) -> some View {
        HStack(spacing: 12) {
            Text("🏆")
                .font(.system(size: 36))
            VStack(alignment: .leading, spacing: 2) {
                Text("SPEL AFGELOPEN")
                    .font(.caption.bold())
                    .foregroundColor(.yellow)
                Text("\(winner) wint!")
                    .font(.title2.black)
                    .foregroundColor(.white)
            }
            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.yellow.opacity(0.30), Color.orange.opacity(0.22)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .cornerRadius(18)
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.yellow.opacity(0.6), lineWidth: 1.5))
    }

    private func dealerStarterCards(_ payload: LiveScoreboardPayload, stacked: Bool = false) -> some View {
        VStack(spacing: 8) {
            if stacked {
                // In Landscape: twee ruime horizontale kaarten onder elkaar in het linkerpaneel
                HStack(spacing: 12) {
                    if let dealer = payload.safeDealerName {
                        PlayerAvatarView(name: dealer, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("🃏 MOET DELEN")
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(.orange)
                            Text(dealer)
                                .font(.title3.bold())
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color.orange.opacity(0.18))
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.55), lineWidth: 1.5))

                HStack(spacing: 12) {
                    if let starter = payload.safeStarterName {
                        PlayerAvatarView(name: starter, size: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("🎯 BEGINT")
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(.green)
                            Text(starter)
                                .font(.title3.bold())
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    Spacer()
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(Color.green.opacity(0.18))
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.green.opacity(0.55), lineWidth: 1.5))
            } else {
                HStack(spacing: 12) {
                    // Wie moet delen
                    VStack(spacing: 6) {
                        Text("🃏 MOET DELEN")
                            .font(.system(size: 11, weight: .black))
                            .foregroundColor(.orange)

                        if let dealer = payload.safeDealerName {
                            PlayerAvatarView(name: dealer, size: 42)
                            Text(dealer)
                                .font(.title3.bold())
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 10)
                    .background(Color.orange.opacity(0.18))
                    .cornerRadius(18)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.orange.opacity(0.55), lineWidth: 1.5))

                    // Wie begint
                    VStack(spacing: 6) {
                        Text("🎯 BEGINT")
                            .font(.system(size: 11, weight: .black))
                            .foregroundColor(.green)

                        if let starter = payload.safeStarterName {
                            PlayerAvatarView(name: starter, size: 42)
                            Text(starter)
                                .font(.title3.bold())
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 10)
                    .background(Color.green.opacity(0.18))
                    .cornerRadius(18)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.green.opacity(0.55), lineWidth: 1.5))
                }
            }

            if let nextPlayer = payload.safeNextAfterStarterName {
                HStack(spacing: 6) {
                    Image(systemName: payload.turnDirectionClockwise ? "arrow.clockwise" : "arrow.counterclockwise")
                        .font(.caption)
                        .foregroundColor(.cyan)
                    Text("Daarna aan de beurt: \(nextPlayer)")
                        .font(.caption.bold())
                        .foregroundColor(.white.opacity(0.8))
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func liveRankingBoard(_ payload: LiveScoreboardPayload) -> some View {
        let ranked = payload.sortedRanking
        let dealerName = payload.safeDealerName
        let starterName = payload.safeStarterName

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("LIVE STAND")
                    .font(.caption.black)
                    .foregroundColor(.white.opacity(0.65))
                Spacer()
                Text(payload.isLowestScoreWins ? "Laagste score wint" : "Hoogste score wint")
                    .font(.caption2.bold())
                    .foregroundColor(.white.opacity(0.55))
            }

            ForEach(Array(ranked.enumerated()), id: \.element.id) { rankIdx, player in
                let isLeader = rankIdx == 0
                let medalColor: Color = {
                    switch rankIdx {
                    case 0: return .yellow
                    case 1: return Color(white: 0.78)
                    case 2: return .orange
                    default: return .white.opacity(0.35)
                    }
                }()

                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(medalColor.opacity(isLeader ? 0.28 : 0.14))
                            .frame(width: 36, height: 36)
                        Text(isLeader ? "👑" : "#\(rankIdx + 1)")
                            .font(isLeader ? .body : .subheadline.bold())
                            .foregroundColor(medalColor)
                    }

                    PlayerAvatarView(name: player.name, size: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(player.name)
                            .font(.title3.bold())
                            .foregroundColor(.white)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            if player.name == dealerName {
                                Text("🃏 DELER")
                                    .font(.system(size: 9, weight: .black))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.orange.opacity(0.32))
                                    .foregroundColor(.orange)
                                    .clipShape(Capsule())
                            }
                            if player.name == starterName {
                                Text("🎯 BEGINT")
                                    .font(.system(size: 9, weight: .black))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.green.opacity(0.32))
                                    .foregroundColor(.green)
                                    .clipShape(Capsule())
                            }
                        }
                    }

                    Spacer()

                    Text("\(player.score)")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(isLeader ? .yellow : .white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(isLeader ? Color.white.opacity(0.14) : Color.white.opacity(0.07))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(isLeader ? Color.yellow.opacity(0.55) : Color.white.opacity(0.08), lineWidth: 1.5)
                )
            }
        }
    }

    private var waitingForPlayersBox: some View {
        VStack(spacing: 10) {
            Image(systemName: "hourglass")
                .font(.largeTitle)
                .foregroundColor(.cyan)
            Text("Gekoppeld met telefoon 1!")
                .font(.headline)
                .foregroundColor(.white)
            Text("Start een spel op telefoon 1 om hier direct het live scorebord, de deler en de startspeler te zien.")
                .font(.subheadline)
                .foregroundColor(.white.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.08))
        .cornerRadius(18)
    }
}

private extension Font {
    var black: Font { self.weight(.black) }
}
