import SwiftUI

enum SessionViewMode: String, CaseIterable, Identifiable {
    case lijst = "Lijst"
    case kalender = "Kalender"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .lijst: return "list.bullet"
        case .kalender: return "calendar"
        }
    }
}

struct SpelsessiesBeheerView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @AppStorage("sessions_view_mode") private var viewMode: SessionViewMode = .lijst
    @State private var selectedGameFilter: String = "Alle Spellen"
    @State private var expandedSessionIds: Set<UUID> = []

    // Kalender staat
    @State private var displayedMonth: Date = SpelsessiesBeheerView.startOfMonth(for: Date())
    @State private var selectedDay: Date = Calendar.current.startOfDay(for: Date())
    @State private var hasInitializedCalendarDate: Bool = false

    // Alerts voor bevestiging
    @State private var gameToDelete: PlayedGame?
    @State private var showDeleteSingleGameAlert: Bool = false

    @State private var dayToDelete: DayGroup?
    @State private var showDeleteDayAlert: Bool = false

    @State private var showDeleteGameTypeAlert: Bool = false

    struct DayGroup: Identifiable {
        var id: Date
        let date: Date
        let title: String
        var games: [PlayedGame]
    }

    private var availableGameFilters: [String] {
        var list = ["Alle Spellen"]
        let distinct = Set(scoreManager.playedGames.map { $0.gameName }).sorted()
        list.append(contentsOf: distinct)
        return list
    }

    private var filteredGames: [PlayedGame] {
        if selectedGameFilter == "Alle Spellen" {
            return scoreManager.playedGames
        } else {
            return scoreManager.playedGames.filter {
                $0.gameName.caseInsensitiveCompare(selectedGameFilter) == .orderedSame
            }
        }
    }

    private var gamesByDayMap: [Date: [PlayedGame]] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredGames) { game in
            calendar.startOfDay(for: game.date)
        }
        return grouped.mapValues { $0.sorted(by: { $0.date > $1.date }) }
    }

    private var groupedByDay: [DayGroup] {
        let grouped = gamesByDayMap
        let sortedDates = grouped.keys.sorted(by: >)
        return sortedDates.map { dayDate in
            let dayGames = grouped[dayDate] ?? []
            return DayGroup(
                id: dayDate,
                date: dayDate,
                title: dayTitle(for: dayDate),
                games: dayGames
            )
        }
    }

    private var selectedDayGroup: DayGroup? {
        let day = Calendar.current.startOfDay(for: selectedDay)
        guard let games = gamesByDayMap[day], !games.isEmpty else { return nil }
        return DayGroup(id: day, date: day, title: dayTitle(for: day), games: games)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                // 0. Weergave schakelaar (Lijst / Kalender)
                Picker("Weergave", selection: $viewMode) {
                    ForEach(SessionViewMode.allCases) { mode in
                        Label(mode.rawValue, systemImage: mode.icon).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // 1. Spelfilter Chips
                if availableGameFilters.count > 1 {
                    filterChipsBar
                }

                // 2. Actieve filters melding & snelle wis-knop voor dat specifieke spel
                if selectedGameFilter != "Alle Spellen" {
                    activeFilterBanner
                }

                // 3. Overzicht (Lijst of Kalender)
                if viewMode == .kalender {
                    calendarOverviewSection
                } else if groupedByDay.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 20) {
                        ForEach(groupedByDay) { group in
                            daySection(group)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Opgeslagen Spelsessies")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewMode = (viewMode == .lijst) ? .kalender : .lijst
                    }
                }) {
                    Image(systemName: viewMode == .lijst ? "calendar" : "list.bullet")
                        .font(.system(size: 16, weight: .semibold))
                }
                .accessibilityLabel(viewMode == .lijst ? "Toon kalenderweergave" : "Toon lijstweergave")
            }
        }
        .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
        .onAppear {
            scoreManager.refresh()
            if !hasInitializedCalendarDate {
                hasInitializedCalendarDate = true
                selectMostRecentPlayDateIfNeeded()
            }
        }
        .onChange(of: selectedGameFilter) { _, _ in
            if viewMode == .kalender {
                let cal = Calendar.current
                let currentSelected = cal.startOfDay(for: selectedDay)
                if gamesByDayMap[currentSelected] == nil,
                   let latest = filteredGames.max(by: { $0.date < $1.date }) {
                    let day = cal.startOfDay(for: latest.date)
                    selectedDay = day
                    displayedMonth = Self.startOfMonth(for: day)
                }
            }
        }
        // Alert 1: Enkel potje verwijderen
        .alert("Spelsessie verwijderen", isPresented: $showDeleteSingleGameAlert) {
            Button("Verwijder", role: .destructive) {
                if let g = gameToDelete {
                    withAnimation {
                        scoreManager.deleteGame(id: g.id)
                    }
                }
            }
            Button("Annuleer", role: .cancel) {}
        } message: {
            if let g = gameToDelete {
                Text("Weet je zeker dat je '\(g.sessionTitle)' wilt verwijderen? De statistieken worden direct bijgewerkt.")
            } else {
                Text("Weet je zeker dat je dit potje wilt verwijderen?")
            }
        }
        // Alert 2: Hele dag verwijderen
        .alert("Alle potjes van de dag wissen", isPresented: $showDeleteDayAlert) {
            Button("Wis hele dag", role: .destructive) {
                if let d = dayToDelete {
                    withAnimation {
                        scoreManager.deleteGames(on: d.date)
                    }
                }
            }
            Button("Annuleer", role: .cancel) {}
        } message: {
            if let d = dayToDelete {
                Text("Weet je zeker dat je alle \(d.games.count) potjes van \(d.title) wilt verwijderen? Potjes van andere dagen blijven bewaard.")
            } else {
                Text("Weet je zeker dat je deze dag wilt wissen?")
            }
        }
        // Alert 3: Alle potjes van geselecteerd spel wissen
        .alert("Alle potjes van \(selectedGameFilter) wissen", isPresented: $showDeleteGameTypeAlert) {
            Button("Wis alle \(selectedGameFilter) potjes", role: .destructive) {
                withAnimation {
                    scoreManager.deleteGames(forGame: selectedGameFilter)
                    selectedGameFilter = "Alle Spellen"
                }
            }
            Button("Annuleer", role: .cancel) {}
        } message: {
            Text("Weet je zeker dat je alle opgeslagen potjes van \(selectedGameFilter) wilt wissen?")
        }
    }

    // MARK: - Filter Chips

    private var filterChipsBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(availableGameFilters, id: \.self) { g in
                    let isSelected = selectedGameFilter == g
                    let color = g == "Alle Spellen" ? Color.blue : gameColor(for: g)

                    Button(action: {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            selectedGameFilter = g
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: gameIcon(for: g))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(isSelected ? .white : color)
                            Text(g)
                                .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background {
                            ZStack {
                                if isSelected {
                                    color
                                        .clipShape(Capsule())
                                        .shadow(color: color.opacity(0.35), radius: 5, x: 0, y: 2)
                                } else {
                                    Color(UIColor.secondarySystemGroupedBackground)
                                        .clipShape(Capsule())
                                        .overlay(
                                            Capsule()
                                                .stroke(Color.gray.opacity(0.18), lineWidth: 1)
                                        )
                                }
                            }
                        }
                        .foregroundColor(isSelected ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 2)
        }
    }

    // MARK: - Actieve Filter Banner

    private var activeFilterBanner: some View {
        HStack {
            Image(systemName: "line.3.horizontal.decrease.circle.fill")
                .foregroundColor(gameColor(for: selectedGameFilter))
            Text("Gefilterd op: \(selectedGameFilter) (\(filteredGames.count) potjes)")
                .font(.caption)
                .fontWeight(.semibold)

            Spacer()

            Button(role: .destructive, action: {
                showDeleteGameTypeAlert = true
            }) {
                HStack(spacing: 4) {
                    Image(systemName: "trash")
                    Text("Wis alle \(selectedGameFilter)")
                }
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundColor(.red)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(10)
        .padding(.horizontal)
    }

    // MARK: - Kalenderweergave

    private var calendarOverviewSection: some View {
        let cal = Calendar.current
        let monthDays = daysInMonthGrid(for: displayedMonth)
        let monthSessionsCount = monthDays.compactMap { $0 }.reduce(0) { acc, day in
            acc + (gamesByDayMap[day]?.count ?? 0)
        }
        let monthActiveDays = monthDays.compactMap { $0 }.filter { (gamesByDayMap[$0]?.count ?? 0) > 0 }.count
        let isCurrentMonth = cal.isDate(displayedMonth, equalTo: Date(), toGranularity: .month)
        let weekdays = ["Ma", "Di", "Wo", "Do", "Vr", "Za", "Zo"]

        return VStack(spacing: 16) {
            // Maandkalender Kaart
            VStack(spacing: 12) {
                // Maand Header + navigatie
                HStack {
                    Button(action: { shiftMonth(by: -1) }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    VStack(spacing: 2) {
                        Text(monthYearTitle(for: displayedMonth))
                            .font(.headline)
                            .foregroundColor(.primary)
                        Text(monthSessionsCount == 0
                             ? "Geen potjes deze maand"
                             : "\(monthSessionsCount) \(monthSessionsCount == 1 ? "potje" : "potjes") • \(monthActiveDays) \(monthActiveDays == 1 ? "speeldag" : "speeldagen")")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    Button(action: { shiftMonth(by: 1) }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }

                if !isCurrentMonth {
                    HStack {
                        Spacer()
                        Button(action: {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.easeInOut(duration: 0.2)) {
                                let today = cal.startOfDay(for: Date())
                                displayedMonth = Self.startOfMonth(for: today)
                                selectedDay = today
                            }
                        }) {
                            Label("Naar vandaag", systemImage: "calendar.badge.clock")
                                .font(.caption2)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color.blue.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        Spacer()
                    }
                }

                // Weekdagen
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                    ForEach(weekdays, id: \.self) { wd in
                        Text(wd)
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }

                // Dagen grid
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                    ForEach(Array(monthDays.enumerated()), id: \.offset) { _, dateOpt in
                        if let dayDate = dateOpt {
                            let dayGames = gamesByDayMap[dayDate] ?? []
                            let hasGames = !dayGames.isEmpty
                            let isSelected = cal.isDate(dayDate, inSameDayAs: selectedDay)
                            let isToday = cal.isDateInToday(dayDate)
                            let dayNum = cal.component(.day, from: dayDate)

                            Button(action: {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                                    selectedDay = dayDate
                                }
                            }) {
                                VStack(spacing: 3) {
                                    Text("\(dayNum)")
                                        .font(.system(size: 14, weight: isSelected || hasGames ? .bold : .regular))
                                        .foregroundColor(
                                            isSelected ? .white : (hasGames ? .primary : .secondary)
                                        )

                                    // Gekleurde stipjes voor gespeelde spellen op deze dag
                                    if hasGames {
                                        HStack(spacing: 2.5) {
                                            ForEach(Array(dayGames.prefix(3).enumerated()), id: \.offset) { _, g in
                                                Circle()
                                                    .fill(isSelected ? Color.white : gameColor(for: g.gameName))
                                                    .frame(width: 5, height: 5)
                                            }
                                            if dayGames.count > 3 {
                                                Text("+")
                                                    .font(.system(size: 8, weight: .black))
                                                    .foregroundColor(isSelected ? .white : .blue)
                                            }
                                        }
                                        .frame(height: 6)
                                    } else {
                                        Spacer()
                                            .frame(height: 6)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(
                                            isSelected
                                                ? Color.blue
                                                : (hasGames ? Color.blue.opacity(0.11) : Color.clear)
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(
                                            isToday && !isSelected ? Color.blue.opacity(0.75) : Color.clear,
                                            lineWidth: 1.5
                                        )
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear
                                .frame(height: 44)
                        }
                    }
                }
            }
            .padding(14)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.05), radius: 6, x: 0, y: 2)
            .padding(.horizontal)

            // Sessies op de geselecteerde dag
            if let group = selectedDayGroup {
                daySection(group)
                    .padding(.horizontal)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "calendar.badge.exclamationmark")
                        .font(.system(size: 30))
                        .foregroundColor(.secondary.opacity(0.6))

                    Text("Geen spelsessies op \(dayTitle(for: selectedDay))")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.center)

                    if let latestInMonth = monthDays.compactMap({ $0 }).filter({ (gamesByDayMap[$0]?.count ?? 0) > 0 }).max() {
                        Button(action: {
                            withAnimation {
                                selectedDay = latestInMonth
                            }
                        }) {
                            Text("Toon laatste speeldag deze maand (\(formattedDayMonth(latestInMonth)))")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    } else if let latestOverall = filteredGames.max(by: { $0.date < $1.date }) {
                        Button(action: {
                            withAnimation {
                                let d = cal.startOfDay(for: latestOverall.date)
                                selectedDay = d
                                displayedMonth = Self.startOfMonth(for: d)
                            }
                        }) {
                            Text("Spring naar laatste speeldag (\(formattedDayMonth(latestOverall.date)))")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.blue.opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .background(Color(UIColor.secondarySystemGroupedBackground))
                .cornerRadius(14)
                .padding(.horizontal)
            }
        }
    }

    private func shiftMonth(by value: Int) {
        let cal = Calendar.current
        guard let nextMonth = cal.date(byAdding: .month, value: value, to: displayedMonth) else { return }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeInOut(duration: 0.2)) {
            let monthStart = Self.startOfMonth(for: nextMonth)
            displayedMonth = monthStart
            // Selecteer automatisch de laatste speeldag in de nieuwe maand als die bestaat
            let days = daysInMonthGrid(for: monthStart).compactMap { $0 }
            if let lastActive = days.filter({ (gamesByDayMap[$0]?.count ?? 0) > 0 }).max() {
                selectedDay = lastActive
            } else if cal.isDate(monthStart, equalTo: Date(), toGranularity: .month) {
                selectedDay = cal.startOfDay(for: Date())
            } else {
                selectedDay = monthStart
            }
        }
    }

    private func selectMostRecentPlayDateIfNeeded() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        if gamesByDayMap[today] != nil {
            selectedDay = today
            displayedMonth = Self.startOfMonth(for: today)
        } else if let latest = filteredGames.max(by: { $0.date < $1.date }) {
            let latestDay = cal.startOfDay(for: latest.date)
            selectedDay = latestDay
            displayedMonth = Self.startOfMonth(for: latestDay)
        }
    }

    private static func startOfMonth(for date: Date) -> Date {
        let cal = Calendar.current
        let comps = cal.dateComponents([.year, .month], from: date)
        return cal.date(from: comps) ?? cal.startOfDay(for: date)
    }

    private func daysInMonthGrid(for monthStart: Date) -> [Date?] {
        let cal = Calendar.current
        guard let range = cal.range(of: .day, in: .month, for: monthStart) else { return [] }
        let firstWeekday = cal.component(.weekday, from: monthStart) // 1 = zondag, 2 = maandag, ..., 7 = zaterdag
        let leadingEmpty = (firstWeekday + 5) % 7 // Maandag = 0, Zondag = 6

        var cells: [Date?] = Array(repeating: nil, count: leadingEmpty)
        for day in range {
            if let date = cal.date(byAdding: .day, value: day - 1, to: monthStart) {
                cells.append(cal.startOfDay(for: date))
            }
        }
        return cells
    }

    private func monthYearTitle(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "nl_NL")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date).capitalized
    }

    // MARK: - Dag Sectie

    private func daySection(_ group: DayGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Dag Header
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text(group.title)
                        .font(.headline)
                        .foregroundColor(.primary)

                    Text("\(group.games.count) \(group.games.count == 1 ? "spelsessie" : "spelsessies")")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: {
                    dayToDelete = group
                    showDeleteDayAlert = true
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "trash")
                        Text("Wis deze dag")
                    }
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal, 4)

            // Sessies van deze dag
            ForEach(group.games) { game in
                sessionCard(game)
            }
        }
    }

    // MARK: - Spelsessie Kaart

    private func sessionCard(_ game: PlayedGame) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                // Spel icoontje
                let assetKey = game.gameName.replacingOccurrences(of: " ", with: "")
                if let uiImg = UIImage(named: game.gameName) ?? UIImage(named: assetKey) ?? (game.gameName.caseInsensitiveCompare("Nmbr9") == .orderedSame ? (UIImage(named: "Nmbr9") ?? UIImage(named: "NMbr9")) : nil) {
                    Image(uiImage: uiImg)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 40, height: 40)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(gameColor(for: game.gameName).opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: gameIcon(for: game.gameName))
                            .foregroundColor(gameColor(for: game.gameName))
                            .font(.system(size: 20))
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    // Duidelijke titel conform verzoek: "Spelsessie [Spelnaam] met [Spelers]"
                    Text(game.sessionTitle)
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        Text(timeString(game.date))
                            .font(.caption2)
                            .foregroundColor(.secondary)

                        if !game.winner.isEmpty {
                            let displayWinner: String = {
                                if let teams = game.teams, let winTeam = teams.first(where: { $0.isWinner }) {
                                    let players = winTeam.playerNames.joined(separator: " & ")
                                    if winTeam.teamName.isEmpty || ScoreManager.isDefaultTeamName(winTeam.teamName) {
                                        return players.isEmpty ? game.winner : players
                                    } else {
                                        return "\(winTeam.teamName) (\(players))"
                                    }
                                }
                                return game.winner
                            }()

                            HStack(spacing: 3) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 9))
                                    .foregroundColor(.yellow)
                                Text(displayWinner)
                                    .font(.caption2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.primary)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.yellow.opacity(0.2))
                            .cornerRadius(6)
                        }
                    }
                }

                Spacer()

                // Verwijder knop voor individuele sessie
                Button(role: .destructive, action: {
                    gameToDelete = game
                    showDeleteSingleGameAlert = true
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.red)
                        .padding(8)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Circle())
                }
            }

            // Scores per speler
            if !game.scores.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(game.scores) { sc in
                            HStack(spacing: 4) {
                                Text(sc.playerName)
                                    .fontWeight(.medium)
                                Text("\(sc.score) pt")
                                    .fontWeight(.bold)
                                    .foregroundColor(sc.isWinner ? .green : .secondary)

                                if let j = sc.juisteBalzakken, j > 0 {
                                    Text("🎯\(j)")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.green)
                                }
                                if let f = sc.fouteBalzakken, f > 0 {
                                    Text("⚠️\(f)")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.red)
                                }
                            }
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .cornerRadius(8)
                        }
                    }
                }
            }

            // Scoreverloop toggle & weergave
            HStack {
                Spacer()
                Button(action: {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                        if expandedSessionIds.contains(game.id) {
                            expandedSessionIds.remove(game.id)
                        } else {
                            expandedSessionIds.insert(game.id)
                        }
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chart.xyaxis.line")
                        Text(expandedSessionIds.contains(game.id) ? "Verberg verloop" : "Toon scoreverloop")
                    }
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
                }
                .buttonStyle(.plain)
            }

            if expandedSessionIds.contains(game.id) {
                ScoreProgressionChartView(
                    title: "\(game.sessionTitle)",
                    dataPoints: game.effectiveScoreProgression,
                    playerNames: game.playerNamesList
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding()
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.04), radius: 5, x: 0, y: 2)
    }

    // MARK: - Lege Staat

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray.fill")
                .font(.system(size: 48))
                .foregroundColor(.secondary.opacity(0.5))
                .padding(.top, 40)

            Text("Geen spelsessies gevonden")
                .font(.headline)
                .foregroundColor(.primary)

            Text("Er zijn geen potjes die overeenkomen met de huidige selectie.")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity)
    }

    // MARK: - Datum & Tijd Formattering (Nederlands)

    private func dayTitle(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Vandaag (\(formattedDayMonth(date)))"
        } else if calendar.isDateInYesterday(date) {
            return "Gisteren (\(formattedDayMonth(date)))"
        } else {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "nl_NL")
            formatter.dateFormat = "EEEE d MMMM yyyy"
            return formatter.string(from: date).capitalized
        }
    }

    private func formattedDayMonth(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "nl_NL")
        formatter.dateFormat = "d MMM"
        return formatter.string(from: date)
    }

    private func timeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "nl_NL")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }

    private func gameIcon(for game: String) -> String {
        switch game {
        case "Alle Spellen": return "line.3.horizontal.decrease.circle.fill"
        case "Crockinole": return "circle.circle.fill"
        case "Regenwormen": return "circle.hexagongrid.fill"
        case "Jatten": return "hand.raised.fill"
        case "Balzakken": return "flame.fill"
        case "Beverbende": return "pawprint.fill"
        case "Nmbr9": return "number.square.fill"
        case "Duizenden": return "suit.spade.fill"
        case "Love Letter": return "heart.fill"
        case "Qwixx": return "dice.fill"
        case "Pig Hole": return "circle.circle.fill"
        case "Ticket to Ride": return "tram.fill"
        case "Quickstop": return "bolt.fill"
        case "30 Seconds": return "timer"
        case "Cranium": return "brain.head.profile"
        default: return "gamecontroller.fill"
        }
    }

    private func gameColor(for game: String) -> Color {
        switch game {
        case "Crockinole": return .blue
        case "Regenwormen": return .orange
        case "Jatten": return .purple
        case "Balzakken": return .red
        case "Beverbende": return .green
        case "Nmbr9": return .indigo
        case "Love Letter": return .pink
        case "Qwixx": return .orange
        case "Pig Hole": return .pink
        case "Ticket to Ride": return .blue
        case "Quickstop": return .yellow
        case "30 Seconds": return .orange
        case "Cranium": return .purple
        default: return .teal
        }
    }
}

#Preview {
    NavigationStack {
        SpelsessiesBeheerView()
    }
}
