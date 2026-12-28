import Foundation
import SwiftUI
import Combine
import UIKit

/// Speler-entry op het live scorebord (gedeeld JSON-schema tussen iOS en Android)
struct LiveScoreboardPlayer: Codable, Identifiable, Equatable {
    var id: String { name }
    var name: String
    var score: Int
    var subtitle: String?
}

/// Live Scorebord payload opgeslagen onder /vaults/LIVE-XXXX.json
/// Bevat altijd `appVersion` en `lastUpdated` conform firebase-database.rules.json
struct LiveScoreboardPayload: Codable, Equatable {
    var appVersion: String
    var lastUpdated: Int64
    var roomCode: String
    var hostDeviceName: String
    var isActive: Bool
    var gameName: String
    var currentRound: Int
    var summary: String
    var isLowestScoreWins: Bool
    var players: [LiveScoreboardPlayer]
    var dealerIndex: Int
    var starterIndex: Int
    var turnDirectionClockwise: Bool
    var isGameFinished: Bool
    var winnerName: String?

    var safeDealerName: String? {
        guard !players.isEmpty else { return nil }
        let idx = ((dealerIndex % players.count) + players.count) % players.count
        return players[idx].name
    }

    var safeStarterName: String? {
        guard !players.isEmpty else { return nil }
        let idx = ((starterIndex % players.count) + players.count) % players.count
        return players[idx].name
    }

    var safeNextAfterStarterName: String? {
        guard players.count >= 2 else { return nil }
        let step = turnDirectionClockwise ? 1 : -1
        let idx = (((starterIndex + step) % players.count) + players.count) % players.count
        return players[idx].name
    }

    var sortedRanking: [LiveScoreboardPlayer] {
        if isLowestScoreWins {
            return players.sorted {
                if $0.score != $1.score { return $0.score < $1.score }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        } else {
            return players.sorted {
                if $0.score != $1.score { return $0.score > $1.score }
                return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
    }
}

/// Beheerder voor het live koppelen van twee telefoons:
/// - Host-modus: zendt lopende spellen (scores, ronde, deler & starter) realtime uit
/// - Kijker-modus (2e scherm): toont een groot, altijd-wakker live scorebord op de tweede telefoon
final class LiveScoreboardManager: ObservableObject {
    static let shared = LiveScoreboardManager()

    private static let databaseUrl = "https://gamesapp-858bc-default-rtdb.europe-west1.firebasedatabase.app"
    private let lastHostCodeKey = "live_scoreboard_last_host_code_v1"
    private let lastViewerCodeKey = "live_scoreboard_last_viewer_code_v1"

    // MARK: - Host Status
    @Published var isHosting: Bool = false
    @Published var hostRoomCode: String = ""
    @Published var currentHostPayload: LiveScoreboardPayload? = nil
    @Published var hostError: String? = nil
    @Published var lastHostPushDate: Date? = nil
    @Published var autoRotateOnNextRound: Bool = true

    // Delen & Beginnen staat op Host
    @Published var dealerIndex: Int = 0
    @Published var starterIndex: Int = 1
    @Published var turnDirectionClockwise: Bool = true
    @Published var manualLobbyPlayers: [String] = []

    // MARK: - Kijker Status (2e scherm)
    @Published var isViewing: Bool = false
    @Published var isConnectingViewer: Bool = false
    @Published var viewerRoomCode: String = ""
    @Published var remotePayload: LiveScoreboardPayload? = nil
    @Published var viewerError: String? = nil
    @Published var lastViewerRefreshDate: Date? = nil

    private var lastBroadcastGameName: String = ""
    private var lastBroadcastRound: Int = 0
    private var hostPushWorkItem: DispatchWorkItem? = nil
    private var viewerPollTimer: Timer? = nil
    private var isFetchingViewer: Bool = false

    private init() {
        self.viewerRoomCode = UserDefaults.standard.string(forKey: lastViewerCodeKey) ?? ""
        self.manualLobbyPlayers = ScoreManager.shared.fetchTafelschikking()
    }

    // MARK: - Code Hulpmiddelen

    /// Normaliseert korte 4-tekencode (bijv. "7k4m") of volledige code ("LIVE-7K4M") naar "LIVE-7K4M"
    static func normalizeRoomCode(_ raw: String) -> String {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "_", with: "-")

        if cleaned.isEmpty { return "" }
        if cleaned.hasPrefix("LIVE-") {
            return cleaned
        }
        let stripped = cleaned.replacingOccurrences(of: "-", with: "")
        return "LIVE-\(stripped)"
    }

    /// Korte weergavecode voor het voorlezen aan tafel (bijv. "7K4M")
    static func shortDisplayCode(_ fullCode: String) -> String {
        if fullCode.hasPrefix("LIVE-") {
            return String(fullCode.dropFirst(5))
        }
        return fullCode
    }

    static func isValidRoomCode(_ fullCode: String) -> Bool {
        guard fullCode.hasPrefix("LIVE-"), fullCode.count >= 8, fullCode.count <= 32 else { return false }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-")
        guard fullCode.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return false }
        return !fullCode.hasSuffix("-") && !fullCode.contains("--")
    }

    private static func generateRoomCode() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        var rng = SystemRandomNumberGenerator()
        let suffix = String((0..<4).map { _ in alphabet[Int.random(in: 0..<alphabet.count, using: &rng)] })
        return "LIVE-\(suffix)"
    }

    // MARK: - Host Modus

    func startHosting() {
        let code = Self.generateRoomCode()
        self.hostRoomCode = code
        self.isHosting = true
        self.hostError = nil
        self.lastBroadcastGameName = ""
        self.lastBroadcastRound = 0
        UserDefaults.standard.set(code, forKey: lastHostCodeKey)

        if let active = ActiveGameManager.shared.activeSession {
            publishFromActiveSession(active, immediate: true)
        } else {
            let seating = ScoreManager.shared.fetchTafelschikking()
            let players = !manualLobbyPlayers.isEmpty ? manualLobbyPlayers : seating
            self.manualLobbyPlayers = players
            ensureValidTurnIndices(playerCount: players.count)
            let payload = LiveScoreboardPayload(
                appVersion: "2.0",
                lastUpdated: Int64(Date().timeIntervalSince1970 * 1000),
                roomCode: code,
                hostDeviceName: UIDevice.current.name,
                isActive: true,
                gameName: players.isEmpty ? "Wachten op spel..." : "Klaar om te starten",
                currentRound: 1,
                summary: players.isEmpty
                    ? "Start een spel op telefoon 1 om de live stand te tonen"
                    : "Volgorde geladen • Start een spel om scores live te volgen",
                isLowestScoreWins: false,
                players: players.map { LiveScoreboardPlayer(name: $0, score: 0, subtitle: nil) },
                dealerIndex: dealerIndex,
                starterIndex: starterIndex,
                turnDirectionClockwise: turnDirectionClockwise,
                isGameFinished: false,
                winnerName: nil
            )
            self.currentHostPayload = payload
            pushHostPayload(payload, immediate: true)
        }
    }

    func stopHosting() {
        let codeToDelete = hostRoomCode
        hostPushWorkItem?.cancel()
        self.isHosting = false
        self.hostRoomCode = ""
        self.currentHostPayload = nil
        self.hostError = nil

        guard Self.isValidRoomCode(codeToDelete),
              let url = URL(string: "\(Self.databaseUrl)/vaults/\(codeToDelete).json") else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "DELETE"
        req.timeoutInterval = 10
        URLSession.shared.dataTask(with: req) { _, _, _ in }.resume()
    }

    /// Gebruik huidige tafelschikking of eigen spelerslijst in de lobby (voorafgaand aan een spel)
    func updateLobbyPlayers(_ names: [String]) {
        let cleaned = names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        self.manualLobbyPlayers = cleaned
        ensureValidTurnIndices(playerCount: cleaned.count)
        guard isHosting else { return }

        if var payload = currentHostPayload, ActiveGameManager.shared.activeSession == nil {
            payload.players = cleaned.map { LiveScoreboardPlayer(name: $0, score: 0, subtitle: nil) }
            payload.gameName = cleaned.isEmpty ? "Wachten op spel..." : "Klaar om te starten"
            payload.summary = cleaned.isEmpty
                ? "Start een spel op telefoon 1 om de live stand te tonen"
                : "\(cleaned.count) spelers aan tafel"
            payload.dealerIndex = dealerIndex
            payload.starterIndex = starterIndex
            payload.turnDirectionClockwise = turnDirectionClockwise
            payload.lastUpdated = Int64(Date().timeIntervalSince1970 * 1000)
            currentHostPayload = payload
            pushHostPayload(payload, immediate: true)
        }
    }

    // MARK: - Deler & Starter Bediening

    func setDealer(index: Int) {
        let count = currentPlayerCount
        guard count > 0 else { return }
        let safe = ((index % count) + count) % count
        self.dealerIndex = safe
        // Standaard begint de speler links van de deler (in speelrichting)
        if count >= 2 {
            let step = turnDirectionClockwise ? 1 : -1
            self.starterIndex = ((safe + step) % count + count) % count
        } else {
            self.starterIndex = 0
        }
        republishHostTurnState()
    }

    func setStarter(index: Int) {
        let count = currentPlayerCount
        guard count > 0 else { return }
        let safe = ((index % count) + count) % count
        self.starterIndex = safe
        republishHostTurnState()
    }

    func rotateDealerAndStarter() {
        let count = currentPlayerCount
        guard count > 0 else { return }
        let step = turnDirectionClockwise ? 1 : -1
        self.dealerIndex = ((dealerIndex + step) % count + count) % count
        self.starterIndex = ((starterIndex + step) % count + count) % count
        if count >= 2 && self.dealerIndex == self.starterIndex {
            self.starterIndex = ((dealerIndex + step) % count + count) % count
        }
        republishHostTurnState()
    }

    func randomizeStarterAndDealer() {
        let count = currentPlayerCount
        guard count > 0 else { return }
        let randomStarter = Int.random(in: 0..<count)
        self.starterIndex = randomStarter
        if count >= 2 {
            let backStep = turnDirectionClockwise ? -1 : 1
            self.dealerIndex = ((randomStarter + backStep) % count + count) % count
        } else {
            self.dealerIndex = 0
        }
        republishHostTurnState()
    }

    func toggleTurnDirection() {
        turnDirectionClockwise.toggle()
        let count = currentPlayerCount
        if count >= 2 {
            let step = turnDirectionClockwise ? 1 : -1
            self.starterIndex = ((dealerIndex + step) % count + count) % count
        }
        republishHostTurnState()
    }

    private var currentPlayerCount: Int {
        if let p = currentHostPayload?.players, !p.isEmpty { return p.count }
        return manualLobbyPlayers.count
    }

    private func ensureValidTurnIndices(playerCount: Int) {
        guard playerCount > 0 else {
            dealerIndex = 0
            starterIndex = 0
            return
        }
        dealerIndex = ((dealerIndex % playerCount) + playerCount) % playerCount
        if playerCount >= 2 {
            starterIndex = ((starterIndex % playerCount) + playerCount) % playerCount
            if starterIndex == dealerIndex {
                let step = turnDirectionClockwise ? 1 : -1
                starterIndex = ((dealerIndex + step) % playerCount + playerCount) % playerCount
            }
        } else {
            starterIndex = 0
        }
    }

    private func republishHostTurnState() {
        guard isHosting, var payload = currentHostPayload else { return }
        payload.dealerIndex = dealerIndex
        payload.starterIndex = starterIndex
        payload.turnDirectionClockwise = turnDirectionClockwise
        payload.lastUpdated = Int64(Date().timeIntervalSince1970 * 1000)
        self.currentHostPayload = payload
        pushHostPayload(payload, immediate: true)
    }

    // MARK: - Automatische Hook vanuit ActiveGameManager & ScoreManager

    func publishFromActiveSession(_ session: ActiveGameSession, immediate: Bool = false) {
        guard isHosting, !hostRoomCode.isEmpty else { return }

        let orderedNames = orderPlayersBySeatingIfMatching(session.playerNames)
        let extractedScores = Self.extractScores(
            for: session.playerNames,
            gameName: session.gameName,
            stateData: session.stateData
        )
        let scoreByName = Dictionary(uniqueKeysWithValues: zip(session.playerNames, extractedScores))

        let players: [LiveScoreboardPlayer] = orderedNames.map { name in
            let score = scoreByName[name] ?? 0
            return LiveScoreboardPlayer(name: name, score: score, subtitle: nil)
        }

        // Roteer deler & starter automatisch zodra een nieuwe ronde start in hetzelfde spel
        if session.gameName != lastBroadcastGameName {
            lastBroadcastGameName = session.gameName
            lastBroadcastRound = session.currentRound
            ensureValidTurnIndices(playerCount: players.count)
        } else if session.currentRound > lastBroadcastRound && autoRotateOnNextRound && players.count >= 2 {
            let diff = session.currentRound - lastBroadcastRound
            let step = (turnDirectionClockwise ? 1 : -1) * diff
            dealerIndex = ((dealerIndex + step) % players.count + players.count) % players.count
            starterIndex = ((starterIndex + step) % players.count + players.count) % players.count
            lastBroadcastRound = session.currentRound
        } else {
            lastBroadcastRound = session.currentRound
            ensureValidTurnIndices(playerCount: players.count)
        }

        let payload = LiveScoreboardPayload(
            appVersion: "2.0",
            lastUpdated: Int64(Date().timeIntervalSince1970 * 1000),
            roomCode: hostRoomCode,
            hostDeviceName: UIDevice.current.name,
            isActive: true,
            gameName: session.gameName,
            currentRound: max(1, session.currentRound),
            summary: session.summary,
            isLowestScoreWins: Self.isLowestScoreWins(gameName: session.gameName),
            players: players,
            dealerIndex: dealerIndex,
            starterIndex: starterIndex,
            turnDirectionClockwise: turnDirectionClockwise,
            isGameFinished: false,
            winnerName: nil
        )

        self.currentHostPayload = payload
        pushHostPayload(payload, immediate: immediate)
    }

    func publishDirectGameUpdate(
        gameName: String,
        currentRound: Int,
        summary: String,
        playerScores: [(name: String, score: Int)],
        isLowestScoreWins: Bool? = nil,
        explicitDealerIndex: Int? = nil,
        explicitStarterIndex: Int? = nil
    ) {
        guard isHosting, !hostRoomCode.isEmpty else { return }

        let players = playerScores.map { LiveScoreboardPlayer(name: $0.name, score: $0.score, subtitle: nil) }
        if let d = explicitDealerIndex { dealerIndex = d }
        if let s = explicitStarterIndex { starterIndex = s }
        if explicitDealerIndex == nil && explicitStarterIndex == nil {
            if gameName != lastBroadcastGameName {
                lastBroadcastGameName = gameName
                lastBroadcastRound = currentRound
            } else if currentRound > lastBroadcastRound && autoRotateOnNextRound && players.count >= 2 {
                let step = turnDirectionClockwise ? 1 : -1
                dealerIndex = ((dealerIndex + step) % players.count + players.count) % players.count
                starterIndex = ((starterIndex + step) % players.count + players.count) % players.count
                lastBroadcastRound = currentRound
            }
        }
        ensureValidTurnIndices(playerCount: players.count)

        let payload = LiveScoreboardPayload(
            appVersion: "2.0",
            lastUpdated: Int64(Date().timeIntervalSince1970 * 1000),
            roomCode: hostRoomCode,
            hostDeviceName: UIDevice.current.name,
            isActive: true,
            gameName: gameName,
            currentRound: max(1, currentRound),
            summary: summary,
            isLowestScoreWins: isLowestScoreWins ?? Self.isLowestScoreWins(gameName: gameName),
            players: players,
            dealerIndex: dealerIndex,
            starterIndex: starterIndex,
            turnDirectionClockwise: turnDirectionClockwise,
            isGameFinished: false,
            winnerName: nil
        )
        self.currentHostPayload = payload
        pushHostPayload(payload, immediate: false)
    }

    func publishFinishedGame(
        gameName: String,
        playerScores: [(name: String, score: Int)],
        winnerName: String,
        isLowestScoreWins: Bool
    ) {
        guard isHosting, !hostRoomCode.isEmpty else { return }
        let players = playerScores.map { LiveScoreboardPlayer(name: $0.name, score: $0.score, subtitle: nil) }
        ensureValidTurnIndices(playerCount: players.count)

        let payload = LiveScoreboardPayload(
            appVersion: "2.0",
            lastUpdated: Int64(Date().timeIntervalSince1970 * 1000),
            roomCode: hostRoomCode,
            hostDeviceName: UIDevice.current.name,
            isActive: true,
            gameName: gameName,
            currentRound: max(1, lastBroadcastRound),
            summary: "Afgelopen! Winnaar: \(winnerName)",
            isLowestScoreWins: isLowestScoreWins,
            players: players,
            dealerIndex: dealerIndex,
            starterIndex: starterIndex,
            turnDirectionClockwise: turnDirectionClockwise,
            isGameFinished: true,
            winnerName: winnerName
        )
        self.currentHostPayload = payload
        pushHostPayload(payload, immediate: true)
    }

    private func orderPlayersBySeatingIfMatching(_ names: [String]) -> [String] {
        let seating = ScoreManager.shared.fetchTafelschikking()
        guard !seating.isEmpty, seating.count >= names.count else { return names }
        let lowerNames = Set(names.map { $0.lowercased() })
        let filteredSeating = seating.filter { lowerNames.contains($0.lowercased()) }
        if filteredSeating.count == names.count {
            return filteredSeating
        }
        return names
    }

    private func pushHostPayload(_ payload: LiveScoreboardPayload, immediate: Bool) {
        hostPushWorkItem?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.performUpload(payload)
        }
        hostPushWorkItem = work
        if immediate {
            DispatchQueue.global(qos: .userInitiated).async(execute: work)
        } else {
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 0.35, execute: work)
        }
    }

    private func performUpload(_ payload: LiveScoreboardPayload) {
        guard Self.isValidRoomCode(payload.roomCode),
              let url = URL(string: "\(Self.databaseUrl)/vaults/\(payload.roomCode).json") else { return }

        guard let body = try? JSONEncoder().encode(payload) else { return }

        var req = URLRequest(url: url)
        req.httpMethod = "PUT"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        req.timeoutInterval = 10

        URLSession.shared.dataTask(with: req) { [weak self] _, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    self.hostError = "Verbindingsfout: \(error.localizedDescription)"
                    return
                }
                if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                    self.hostError = "Serverfout (HTTP \(http.statusCode))"
                    return
                }
                self.hostError = nil
                self.lastHostPushDate = Date()
            }
        }.resume()
    }

    // MARK: - Kijker Modus (2e Scherm)

    func startViewing(rawCode: String) {
        let normalized = Self.normalizeRoomCode(rawCode)
        guard Self.isValidRoomCode(normalized) else {
            self.viewerError = "Ongeldige code. Vul de 4 tekens in van telefoon 1 (bijv. 7K4M)."
            return
        }

        stopViewing(clearCode: false)
        self.viewerRoomCode = normalized
        self.viewerError = nil
        self.isViewing = true
        self.isConnectingViewer = true
        UserDefaults.standard.set(normalized, forKey: lastViewerCodeKey)

        fetchViewerPayloadOnce()

        let timer = Timer(timeInterval: 1.5, repeats: true) { [weak self] _ in
            self?.fetchViewerPayloadOnce()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.viewerPollTimer = timer
    }

    func stopViewing(clearCode: Bool = false) {
        viewerPollTimer?.invalidate()
        viewerPollTimer = nil
        isViewing = false
        isConnectingViewer = false
        isFetchingViewer = false
        remotePayload = nil
        viewerError = nil
        if clearCode {
            viewerRoomCode = ""
        }
    }

    func fetchViewerPayloadOnce() {
        guard isViewing, !isFetchingViewer else { return }
        let code = viewerRoomCode
        guard Self.isValidRoomCode(code),
              let url = URL(string: "\(Self.databaseUrl)/vaults/\(code).json") else { return }

        isFetchingViewer = true
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.cachePolicy = .reloadIgnoringLocalCacheData
        req.timeoutInterval = 8

        URLSession.shared.dataTask(with: req) { [weak self] data, response, error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.isFetchingViewer = false
                self.isConnectingViewer = false

                guard self.isViewing else { return }

                if let error = error {
                    self.viewerError = "Geen verbinding: \(error.localizedDescription)"
                    return
                }
                if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
                    self.viewerError = "Serverfout (HTTP \(http.statusCode))"
                    return
                }
                guard let data = data, !data.isEmpty else {
                    self.viewerError = "Geen actieve uitzending gevonden voor code \(Self.shortDisplayCode(code))."
                    self.remotePayload = nil
                    return
                }

                let rawStr = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if rawStr == "null" || rawStr.isEmpty {
                    self.viewerError = "De uitzending op telefoon 1 is gestopt of code \(Self.shortDisplayCode(code)) bestaat niet."
                    self.remotePayload = nil
                    return
                }

                do {
                    let decoded = try JSONDecoder().decode(LiveScoreboardPayload.self, from: data)
                    if self.remotePayload?.lastUpdated != decoded.lastUpdated {
                        self.remotePayload = decoded
                    }
                    self.viewerError = nil
                    self.lastViewerRefreshDate = Date()
                } catch {
                    self.viewerError = "Onleesbare live data voor deze code."
                }
            }
        }.resume()
    }

    // MARK: - Slimme Score-Extractor voor alle 42 spellen

    static func isLowestScoreWins(gameName: String) -> Bool {
        let lower = gameName.lowercased()
        let lowestGames = [
            "beverbende", "take 5", "l.a.m.a", "valse motten",
            "lama cadabra", "balzakken", "pig hole", "bokken schieten",
            "jokeren", "schoppenvrouwen", "schoppen vrouwen", "janken"
        ]
        return lowestGames.contains { lower.contains($0) }
    }

    static func extractScores(
        for playerNames: [String],
        gameName: String,
        stateData: [String: String]
    ) -> [Int] {
        let count = playerNames.count
        guard count > 0 else { return [] }

        // 1. Crokinole (2 teams: setPointsWit / setPointsZwart of setsWonWit / setsWonZwart)
        if gameName.lowercased().contains("crok") && count == 2 {
            if let sw = Int(stateData["setPointsWit"] ?? ""), let sz = Int(stateData["setPointsZwart"] ?? "") {
                return [sw, sz]
            }
            if let sw = Int(stateData["setsWonWit"] ?? ""), let sz = Int(stateData["setsWonZwart"] ?? "") {
                return [sw, sz]
            }
        }

        // 2. Directe komma-gescheiden score-arrays (dekt ~90% van alle spellen)
        let candidateKeys = [
            "totaalScores", "totaleScores", "scores", "punten",
            "munten", "gewonnenPotjes", "totaal", "eindscore",
            "strafpunten", "rondeScores", "score"
        ]
        for key in candidateKeys {
            if let raw = stateData[key], !raw.isEmpty {
                let parsed = parseCommaInts(raw)
                if parsed.count == count {
                    return parsed
                }
            }
        }

        // 3. Per-speler sleutels zoals "score_0" of "player_0_score"
        var indexed: [Int] = []
        for i in 0..<count {
            if let v = stateData["score_\(i)"].flatMap(Int.init)
                ?? stateData["p\(i)"].flatMap(Int.init)
                ?? stateData["speler_\(i)"].flatMap(Int.init) {
                indexed.append(v)
            }
        }
        if indexed.count == count {
            return indexed
        }

        // 4. Fallback: zoek enige komma-gescheiden int-reeks met lengte == count
        for (key, value) in stateData {
            let lowerKey = key.lowercased()
            if lowerKey.contains("ronde") || lowerKey.contains("index") || lowerKey.contains("limiet") || lowerKey.contains("doel") {
                continue
            }
            let parsed = parseCommaInts(value)
            if parsed.count == count {
                return parsed
            }
        }

        return Array(repeating: 0, count: count)
    }

    private static func parseCommaInts(_ raw: String) -> [Int] {
        let cleaned = raw
            .replacingOccurrences(of: "[", with: "")
            .replacingOccurrences(of: "]", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return [] }
        let parts = cleaned.split(separator: ",").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let ints = parts.compactMap { Int($0) }
        return ints.count == parts.count ? ints : []
    }
}
