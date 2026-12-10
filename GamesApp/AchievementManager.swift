import Foundation
import SwiftUI

enum AchievementCategory: String, CaseIterable, Identifiable {
    case winners = "Winnaars"
    case losers = "Pechvogels"
    case party = "Spelavond"
    case games = "Spellen"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .winners: return "🏆"
        case .losers: return "💀"
        case .party: return "🎉"
        case .games: return "🎲"
        }
    }

    var accentColor: Color {
        switch self {
        case .winners: return .yellow
        case .losers: return .pink
        case .party: return .blue
        case .games: return .orange
        }
    }
}

struct BoardgameAchievement: Identifiable {
    let id: String
    let title: String
    let description: String
    let icon: String
    let game: String
    let category: AchievementCategory
}

struct PlayerAchievementProgress: Identifiable {
    var id: String { achievement.id }
    let achievement: BoardgameAchievement
    let isUnlocked: Bool
    let progressText: String
    let unlockedDate: Date?
}

final class AchievementManager {
    static let shared = AchievementManager()

    private init() {}

    let allAchievements: [BoardgameAchievement] = [
        // MARK: - 🏆 Winnaars & Heldendaden (8)
        BoardgameAchievement(
            id: "first_win",
            title: "Eerste Bloed",
            description: "Win je allereerste potje",
            icon: "🏆",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "streak_master",
            title: "Streak Master",
            description: "Behaal een ongeslagen reeks van minstens 3 overwinningen op rij",
            icon: "🔥",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "unstoppable",
            title: "Onstopbaar!",
            description: "Win maar liefst 5 potjes achter elkaar — wie stopt jou?",
            icon: "🚀",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "flying_start",
            title: "De Vliegende Start",
            description: "Win een potje waarbij je vanaf ronde 1 direct aan de leiding stond",
            icon: "🥇",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "comeback_kid",
            title: "Comeback Kid",
            description: "Stond na ronde 1 stijf onderaan, maar won het potje alsnog!",
            icon: "🦸",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "grandmaster",
            title: "Grootmeester",
            description: "Behaal minstens 50% winrate over 10 of meer potjes",
            icon: "💎",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "night_owl",
            title: "Nachtbraker",
            description: "Voltooi en win een gezellig potje na middernacht (00:00 - 05:00)",
            icon: "🌙",
            game: "Algemeen",
            category: .winners
        ),
        BoardgameAchievement(
            id: "all_rounder",
            title: "Alleseter",
            description: "Win minstens 5 verschillende bord- of kaartspellen",
            icon: "🌈",
            game: "Algemeen",
            category: .winners
        ),

        // MARK: - 💀 Pechvogels & Verliezers (10)
        BoardgameAchievement(
            id: "red_lantern",
            title: "De Rode Lantaarn",
            description: "Eindig op de allerlaatste plek in een potje met minstens 3 spelers",
            icon: "🏮",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "bottom_king",
            title: "Koning van de Bodem",
            description: "Eindig 5 keer of vaker helemaal onderaan. Iemand moet het doen!",
            icon: "🪣",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "losing_dip",
            title: "In een Dipje",
            description: "Verlies 3 potjes op rij. Volgende keer beter...",
            icon: "📉",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "loss_streak_legend",
            title: "Verliesreeks-Legende",
            description: "Verlies 5 potjes op rij zonder één keer te winnen. Respect voor je doorzettingsvermogen!",
            icon: "🪦",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "always_second",
            title: "Eeuwige Tweede",
            description: "Eindig 3 keer of vaker op de 2e plek zonder te winnen",
            icon: "🥈",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "so_close",
            title: "Net Niet...",
            description: "Verlies een potje met slechts 1 punt verschil van de winnaar!",
            icon: "🤏",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "the_choke",
            title: "De Weggever",
            description: "Stond na ronde 1 op de 1e plek, maar gaf de winst toch nog uit handen!",
            icon: "🫠",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "zero_points",
            title: "Nul op het Rekest",
            description: "Eindig een punten-spel met 0 (of zelfs minder!) punten",
            icon: "🥚",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "snack_sponsor",
            title: "Spelavond Sponsor",
            description: "Speel 5+ potjes met een winrate van 20% of lager. Jij betaalt de chips!",
            icon: "💸",
            game: "Pechvogel",
            category: .losers
        ),
        BoardgameAchievement(
            id: "participation_trophy",
            title: "Meedoen is Belangrijker",
            description: "Speel minstens 10 potjes met hooguit 1 overwinning. De gezelligheid telt!",
            icon: "🤡",
            game: "Pechvogel",
            category: .losers
        ),

        // MARK: - 🎉 Spelavond & Gezelligheid (4)
        BoardgameAchievement(
            id: "marathon_evening",
            title: "Spelavond Marathon",
            description: "Speel 5 of meer potjes op één enkele dag",
            icon: "☕️",
            game: "Spelavond",
            category: .party
        ),
        BoardgameAchievement(
            id: "table_veteran",
            title: "Tafel Veteraan",
            description: "Speel in totaal minstens 25 potjes",
            icon: "🎖️",
            game: "Spelavond",
            category: .party
        ),
        BoardgameAchievement(
            id: "golden_duo",
            title: "Gouden Duo",
            description: "Win minstens 3 teamspellen (zoals 30 Seconds, Cranium of Keezen)",
            icon: "🤝",
            game: "Teamspellen",
            category: .party
        ),
        BoardgameAchievement(
            id: "game_explorer",
            title: "Spellen-Ontdekker",
            description: "Speel minstens 8 verschillende spellen",
            icon: "🧭",
            game: "Spelavond",
            category: .party
        ),

        // MARK: - 🎲 Spelspecifieke Winnaars & Flops (11)
        BoardgameAchievement(
            id: "balzak_keizer",
            title: "De Balzakken Keizer",
            description: "Roep 3 of meer foutloze Balzakken in één enkel potje",
            icon: "👑",
            game: "Balzakken",
            category: .games
        ),
        BoardgameAchievement(
            id: "false_balzak_magnet",
            title: "Valse Balzak-Magneet",
            description: "Roep in totaal 3 of meer foute Balzakken. Iets te enthousiast!",
            icon: "🚨",
            game: "Balzakken",
            category: .losers
        ),
        BoardgameAchievement(
            id: "worm_magnate",
            title: "Wormenmagnaat",
            description: "Verover 25 of meer wormen in een potje Regenwormen",
            icon: "🪱",
            game: "Regenwormen",
            category: .games
        ),
        BoardgameAchievement(
            id: "no_worms",
            title: "Geen Worm Te Bekennen",
            description: "Eindig een potje Regenwormen met precies 0 wormen!",
            icon: "🏜️",
            game: "Regenwormen",
            category: .losers
        ),
        BoardgameAchievement(
            id: "dice_virtuoso",
            title: "Dobbelvirtuoos",
            description: "Win een potje Qwixx met 75 of meer punten",
            icon: "🎲",
            game: "Qwixx",
            category: .games
        ),
        BoardgameAchievement(
            id: "qwixx_disaster",
            title: "Qwixx Rampjaar",
            description: "Scoor 15 punten of minder (of zelfs in de min!) in Qwixx",
            icon: "💥",
            game: "Qwixx",
            category: .losers
        ),
        BoardgameAchievement(
            id: "railway_baron",
            title: "Spoorwegbaron",
            description: "Win een potje Ticket to Ride met minstens 90 punten",
            icon: "🚂",
            game: "Ticket to Ride",
            category: .games
        ),
        BoardgameAchievement(
            id: "sharpshooter",
            title: "Scherpschutter",
            description: "Scoor 80 of meer punten in een wedstrijd Crockinole",
            icon: "🎯",
            game: "Crockinole",
            category: .games
        ),
        BoardgameAchievement(
            id: "brain_champion",
            title: "Breinkampioen",
            description: "Win een teamwedstrijd in Cranium of 30 Seconds",
            icon: "🧠",
            game: "30 Seconds / Cranium",
            category: .games
        ),
        BoardgameAchievement(
            id: "lightning_fast",
            title: "Bliksemsnel",
            description: "Win een potje Quickstop met 15 of minder strafpunten",
            icon: "⚡️",
            game: "Quickstop",
            category: .games
        ),
        BoardgameAchievement(
            id: "party_flop",
            title: "Motten- & Lama-Drama",
            description: "Verlies een potje Valse Motten, Lama Cadabra of Bokken Schieten",
            icon: "🦙",
            game: "Motten / Lama / Bokken",
            category: .losers
        )
    ]

    // MARK: - Helper Berekeningen

    private func lossStreak(for playerName: String, games: [PlayedGame], in scoreManager: ScoreManager) -> (current: Int, best: Int) {
        let chronological = games
            .filter { $0.playerNamesList.contains(where: { $0.caseInsensitiveCompare(playerName) == .orderedSame }) }
            .sorted { $0.date < $1.date }

        var current = 0
        var best = 0
        for g in chronological {
            if !scoreManager.didPlayerWin(game: g, playerName: playerName) {
                current += 1
                best = max(best, current)
            } else {
                current = 0
            }
        }
        return (current, best)
    }

    private func isLastPlace(playerName: String, in game: PlayedGame, scoreManager: ScoreManager) -> Bool {
        guard game.scores.count >= 3 else { return false }
        guard !scoreManager.didPlayerWin(game: game, playerName: playerName) else { return false }
        guard let pScore = game.scores.first(where: { $0.playerName.caseInsensitiveCompare(playerName) == .orderedSame }) else {
            return false
        }
        let lowestWins = scoreManager.isLowestScoreWins(for: game.gameName)
        let allScores = game.scores.map { $0.score }
        guard let minVal = allScores.min(), let maxVal = allScores.max(), minVal != maxVal else {
            return false
        }
        let worstScore = lowestWins ? maxVal : minVal
        return pScore.score == worstScore
    }

    private func isSecondPlace(playerName: String, in game: PlayedGame, scoreManager: ScoreManager) -> Bool {
        guard game.scores.count >= 3 else { return false }
        guard !scoreManager.didPlayerWin(game: game, playerName: playerName) else { return false }
        guard let pScore = game.scores.first(where: { $0.playerName.caseInsensitiveCompare(playerName) == .orderedSame }) else {
            return false
        }
        let lowestWins = scoreManager.isLowestScoreWins(for: game.gameName)
        let sortedUnique = Array(Set(game.scores.map { $0.score })).sorted(by: { lowestWins ? $0 < $1 : $0 > $1 })
        guard sortedUnique.count >= 2 else { return false }
        return pScore.score == sortedUnique[1]
    }

    // MARK: - Evaluatie

    func evaluateAchievements(for playerName: String, in scoreManager: ScoreManager) -> [PlayerAchievementProgress] {
        let pName = playerName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let games = scoreManager.playedGames
        let playerGames = games.filter { g in
            g.playerNamesList.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == pName })
        }

        let totalGames = playerGames.count
        let wonGames = playerGames.filter { scoreManager.didPlayerWin(game: $0, playerName: playerName) }
        let totalWins = wonGames.count
        let winRate = totalGames > 0 ? (Double(totalWins) / Double(totalGames)) * 100.0 : 0.0
        let winStreaks = scoreManager.playerWinStreak(for: playerName)
        let lossStreaks = lossStreak(for: playerName, games: games, in: scoreManager)

        let lastPlaceGames = playerGames.filter { isLastPlace(playerName: playerName, in: $0, scoreManager: scoreManager) }
        let secondPlaceGames = playerGames.filter { isSecondPlace(playerName: playerName, in: $0, scoreManager: scoreManager) }

        let distinctPlayedGames = Set(playerGames.map { $0.gameName.lowercased() })
        let distinctWonGames = Set(wonGames.map { $0.gameName.lowercased() })

        let teamWins = wonGames.filter { g in
            if let teams = g.teams, !teams.isEmpty { return true }
            let n = g.gameName.lowercased()
            return n.contains("30 second") || n.contains("cranium") || n.contains("keezen")
        }

        let dayCounts: [String: Int] = Dictionary(grouping: playerGames) { g in
            let comps = Calendar.current.dateComponents([.year, .month, .day], from: g.date)
            return "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
        }.mapValues { $0.count }
        let maxGamesInOneDay = dayCounts.values.max() ?? 0

        let totalFouteBalzakken = playerGames
            .filter { $0.gameName.lowercased().contains("balzak") }
            .compactMap { $0.scores.first(where: { $0.playerName.lowercased() == pName })?.fouteBalzakken }
            .reduce(0, +)

        return allAchievements.map { badge in
            var unlocked = false
            var progress = "Nog niet behaald"
            var date: Date? = nil

            switch badge.id {
            // --- WINNAARS ---
            case "first_win":
                if totalWins >= 1 {
                    unlocked = true
                    date = wonGames.last?.date
                    progress = "\(totalWins)x gewonnen!"
                } else {
                    progress = "0 / 1 winst"
                }

            case "streak_master":
                let maxStreak = winStreaks.best
                if maxStreak >= 3 {
                    unlocked = true
                    progress = "\(maxStreak) op rij gewonnen!"
                } else {
                    progress = "\(maxStreak) / 3 op rij"
                }

            case "unstoppable":
                let maxStreak = winStreaks.best
                if maxStreak >= 5 {
                    unlocked = true
                    progress = "\(maxStreak) op rij! 🔥"
                } else {
                    progress = "\(maxStreak) / 5 op rij"
                }

            case "flying_start":
                for g in wonGames {
                    guard let points = g.scoreProgression, !points.isEmpty else { continue }
                    let r1 = points.filter { $0.round == 1 }
                    guard r1.count >= 2 else { continue }
                    let lowestWins = scoreManager.isLowestScoreWins(for: g.gameName)
                    let leader = lowestWins
                        ? r1.min(by: { $0.cumulativeScore < $1.cumulativeScore })
                        : r1.max(by: { $0.cumulativeScore < $1.cumulativeScore })
                    if let leader = leader, leader.playerName.lowercased() == pName {
                        unlocked = true
                        date = g.date
                        progress = "Ronde 1 aan kop in \(g.gameName)!"
                        break
                    }
                }

            case "comeback_kid":
                for g in wonGames {
                    guard let points = g.scoreProgression, !points.isEmpty else { continue }
                    let r1 = points.filter { $0.round == 1 }
                    guard r1.count >= 2 else { continue }
                    let lowestWins = scoreManager.isLowestScoreWins(for: g.gameName)
                    let scoresR1 = r1.map { $0.cumulativeScore }
                    guard let minR1 = scoresR1.min(), let maxR1 = scoresR1.max(), minR1 != maxR1 else { continue }
                    let worstR1 = lowestWins ? maxR1 : minR1
                    if let myR1 = r1.first(where: { $0.playerName.lowercased() == pName }), myR1.cumulativeScore == worstR1 {
                        unlocked = true
                        date = g.date
                        progress = "Comeback in \(g.gameName)!"
                        break
                    }
                }

            case "grandmaster":
                if totalGames >= 10 && winRate >= 50.0 {
                    unlocked = true
                    progress = "\(Int(winRate.rounded()))% over \(totalGames) potjes!"
                } else {
                    progress = "\(totalGames)/10 potjes • \(Int(winRate.rounded()))%"
                }

            case "night_owl":
                for g in wonGames {
                    let hour = Calendar.current.component(.hour, from: g.date)
                    if hour >= 0 && hour < 5 {
                        unlocked = true
                        date = g.date
                        progress = "Middernacht-zege!"
                        break
                    }
                }

            case "all_rounder":
                if distinctWonGames.count >= 5 {
                    unlocked = true
                    progress = "\(distinctWonGames.count) spellen gewonnen!"
                } else {
                    progress = "\(distinctWonGames.count) / 5 spellen"
                }

            // --- PECHVOGELS & VERLIEZERS ---
            case "red_lantern":
                if let first = lastPlaceGames.first {
                    unlocked = true
                    date = first.date
                    progress = "\(lastPlaceGames.count)x laatste plek!"
                } else {
                    progress = "Nog nooit laatste!"
                }

            case "bottom_king":
                if lastPlaceGames.count >= 5 {
                    unlocked = true
                    date = lastPlaceGames.first?.date
                    progress = "\(lastPlaceGames.count)x onderaan geëindigd!"
                } else {
                    progress = "\(lastPlaceGames.count) / 5x laatste"
                }

            case "losing_dip":
                if lossStreaks.best >= 3 {
                    unlocked = true
                    progress = "\(lossStreaks.best)x op rij verloren"
                } else {
                    progress = "\(lossStreaks.best) / 3 op rij"
                }

            case "loss_streak_legend":
                if lossStreaks.best >= 5 {
                    unlocked = true
                    progress = "\(lossStreaks.best)x op rij verloren 💀"
                } else {
                    progress = "\(lossStreaks.best) / 5 op rij"
                }

            case "always_second":
                if secondPlaceGames.count >= 3 {
                    unlocked = true
                    date = secondPlaceGames.first?.date
                    progress = "\(secondPlaceGames.count)x net tweede!"
                } else {
                    progress = "\(secondPlaceGames.count) / 3x tweede"
                }

            case "so_close":
                for g in playerGames where g.scores.count >= 2 && !scoreManager.didPlayerWin(game: g, playerName: playerName) {
                    if let myScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       let winScore = g.scores.first(where: { $0.isWinner }) {
                        if abs(myScore.score - winScore.score) == 1 {
                            unlocked = true
                            date = g.date
                            progress = "1 pt tekort in \(g.gameName)!"
                            break
                        }
                    }
                }

            case "the_choke":
                for g in playerGames where !scoreManager.didPlayerWin(game: g, playerName: playerName) {
                    guard let points = g.scoreProgression, !points.isEmpty else { continue }
                    let r1 = points.filter { $0.round == 1 }
                    guard r1.count >= 2 else { continue }
                    let lowestWins = scoreManager.isLowestScoreWins(for: g.gameName)
                    let scoresR1 = r1.map { $0.cumulativeScore }
                    guard let minR1 = scoresR1.min(), let maxR1 = scoresR1.max(), minR1 != maxR1 else { continue }
                    let bestR1 = lowestWins ? minR1 : maxR1
                    if let myR1 = r1.first(where: { $0.playerName.lowercased() == pName }), myR1.cumulativeScore == bestR1 {
                        unlocked = true
                        date = g.date
                        progress = "Weggegeven in \(g.gameName)!"
                        break
                    }
                }

            case "zero_points":
                for g in playerGames where !scoreManager.isLowestScoreWins(for: g.gameName) && g.scores.count >= 2 {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }), pScore.score <= 0 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.score) pt in \(g.gameName)!"
                        break
                    }
                }

            case "snack_sponsor":
                if totalGames >= 5 && winRate <= 20.0 {
                    unlocked = true
                    progress = "\(Int(winRate.rounded()))% over \(totalGames) potjes 💸"
                } else {
                    progress = "\(totalGames)/5 potjes • \(Int(winRate.rounded()))%"
                }

            case "participation_trophy":
                if totalGames >= 10 && totalWins <= 1 {
                    unlocked = true
                    progress = "\(totalWins) winst uit \(totalGames) potjes!"
                } else {
                    progress = "\(totalGames)/10 potjes (\(totalWins) winst)"
                }

            // --- SPELAVOND ---
            case "marathon_evening":
                if maxGamesInOneDay >= 5 {
                    unlocked = true
                    progress = "\(maxGamesInOneDay) potjes op 1 dag!"
                } else {
                    progress = "\(maxGamesInOneDay) / 5 op 1 dag"
                }

            case "table_veteran":
                if totalGames >= 25 {
                    unlocked = true
                    progress = "\(totalGames) potjes gespeeld!"
                } else {
                    progress = "\(totalGames) / 25 potjes"
                }

            case "golden_duo":
                if teamWins.count >= 3 {
                    unlocked = true
                    date = teamWins.first?.date
                    progress = "\(teamWins.count) teamzeges!"
                } else {
                    progress = "\(teamWins.count) / 3 teamzeges"
                }

            case "game_explorer":
                if distinctPlayedGames.count >= 8 {
                    unlocked = true
                    progress = "\(distinctPlayedGames.count) spellen gespeeld!"
                } else {
                    progress = "\(distinctPlayedGames.count) / 8 spellen"
                }

            // --- SPELSPECIFIEK ---
            case "balzak_keizer":
                for g in playerGames where g.gameName.lowercased().contains("balzak") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       (pScore.juisteBalzakken ?? 0) >= 3 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.juisteBalzakken ?? 0) juiste in 1 potje!"
                        break
                    }
                }

            case "false_balzak_magnet":
                if totalFouteBalzakken >= 3 {
                    unlocked = true
                    progress = "\(totalFouteBalzakken)x Valse Balzak! 🚨"
                } else {
                    progress = "\(totalFouteBalzakken) / 3 foute Balzakken"
                }

            case "worm_magnate":
                for g in playerGames where g.gameName.lowercased().contains("regenworm") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.score >= 25 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.score) wormen veroverd!"
                        break
                    }
                }

            case "no_worms":
                for g in playerGames where g.gameName.lowercased().contains("regenworm") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.score == 0 {
                        unlocked = true
                        date = g.date
                        progress = "0 wormen gevangen! 🏜️"
                        break
                    }
                }

            case "dice_virtuoso":
                for g in playerGames where g.gameName.lowercased().contains("qwixx") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.isWinner && pScore.score >= 75 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.score) pt in Qwixx!"
                        break
                    }
                }

            case "qwixx_disaster":
                for g in playerGames where g.gameName.lowercased().contains("qwixx") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.score <= 15 {
                        unlocked = true
                        date = g.date
                        progress = "Slechts \(pScore.score) pt in Qwixx!"
                        break
                    }
                }

            case "railway_baron":
                for g in playerGames where g.gameName.lowercased().contains("ticket") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.isWinner && pScore.score >= 90 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.score) pt gescoord!"
                        break
                    }
                }

            case "sharpshooter":
                for g in playerGames where g.gameName.lowercased().contains("crok") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.score >= 80 {
                        unlocked = true
                        date = g.date
                        progress = "\(pScore.score) pt in Crockinole!"
                        break
                    }
                }

            case "brain_champion":
                for g in wonGames where g.gameName.contains("30 Seconds") || g.gameName.contains("Cranium") {
                    unlocked = true
                    date = g.date
                    progress = "Gewonnen in \(g.gameName)!"
                    break
                }

            case "lightning_fast":
                for g in playerGames where g.gameName.lowercased().contains("quickstop") {
                    if let pScore = g.scores.first(where: { $0.playerName.lowercased() == pName }),
                       pScore.isWinner && pScore.score <= 15 {
                        unlocked = true
                        date = g.date
                        progress = "Gewonnen met \(pScore.score) strafpt!"
                        break
                    }
                }

            case "party_flop":
                for g in playerGames where !scoreManager.didPlayerWin(game: g, playerName: playerName) {
                    let n = g.gameName.lowercased()
                    if n.contains("valse motten") || n.contains("lama") || n.contains("bokken") {
                        unlocked = true
                        date = g.date
                        progress = "Verloren in \(g.gameName)!"
                        break
                    }
                }

            default:
                break
            }

            return PlayerAchievementProgress(
                achievement: badge,
                isUnlocked: unlocked,
                progressText: progress,
                unlockedDate: date
            )
        }
    }
}
