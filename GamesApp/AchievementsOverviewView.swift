import SwiftUI

struct AchievementsOverviewView: View {
    @ObservedObject private var scoreManager = ScoreManager.shared
    @State private var selectedPlayer: String = ""
    @State private var filterMode: AchievementFilter = .all
    @State private var selectedCategory: AchievementCategory? = nil

    enum AchievementFilter: String, CaseIterable, Identifiable {
        case all = "Alle"
        case unlocked = "Ontgrendeld"
        case locked = "Nog te halen"

        var id: String { rawValue }
    }

    private var activePlayerName: String {
        if !selectedPlayer.isEmpty && scoreManager.savedPlayerNames.contains(selectedPlayer) {
            return selectedPlayer
        }
        return scoreManager.savedPlayerNames.first ?? "Speler"
    }

    private var achievements: [PlayerAchievementProgress] {
        AchievementManager.shared.evaluateAchievements(for: activePlayerName, in: scoreManager)
    }

    private var filteredAchievements: [PlayerAchievementProgress] {
        achievements.filter { item in
            let matchesStatus: Bool
            switch filterMode {
            case .all: matchesStatus = true
            case .unlocked: matchesStatus = item.isUnlocked
            case .locked: matchesStatus = !item.isUnlocked
            }
            let matchesCategory = selectedCategory == nil || item.achievement.category == selectedCategory
            return matchesStatus && matchesCategory
        }
    }

    private var unlockedCount: Int {
        achievements.filter { $0.isUnlocked }.count
    }

    private var unlockedLoserCount: Int {
        achievements.filter { $0.isUnlocked && $0.achievement.category == .losers }.count
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                // Spelerkiezer Chips
                playerSelectorChips

                // Voortgang banner
                progressBanner

                // Categorie Chips (Alle / Winnaars / Pechvogels / Spelavond / Spellen)
                categoryFilterChips

                // Status filter switch
                Picker("Filter", selection: $filterMode) {
                    ForEach(AchievementFilter.allCases) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                // Badges Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(filteredAchievements) { item in
                        achievementCard(item)
                    }
                }
                .padding(.horizontal)

                if filteredAchievements.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "medal.star")
                            .font(.system(size: 32))
                            .foregroundColor(.secondary)
                        Text("Geen badges in deze categorie")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 30)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Bordspel Badges")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if selectedPlayer.isEmpty, let first = scoreManager.savedPlayerNames.first {
                selectedPlayer = first
            }
        }
    }

    // MARK: - Player Selector Chips
    private var playerSelectorChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(scoreManager.savedPlayerNames, id: \.self) { name in
                    let isSelected = activePlayerName == name
                    Button(action: {
                        HapticManager.shared.light()
                        selectedPlayer = name
                    }) {
                        HStack(spacing: 6) {
                            PlayerAvatarView(name: name, size: 22)
                            Text(name)
                                .font(.caption)
                                .fontWeight(isSelected ? .bold : .medium)
                                .foregroundColor(isSelected ? .white : .primary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isSelected ? Color.blue : Color(UIColor.secondarySystemBackground))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Category Filter Chips
    private var categoryFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                categoryChip(title: "✨ Alles", isSelected: selectedCategory == nil, color: .blue) {
                    selectedCategory = nil
                }

                ForEach(AchievementCategory.allCases) { cat in
                    categoryChip(
                        title: "\(cat.emoji) \(cat.rawValue)",
                        isSelected: selectedCategory == cat,
                        color: cat.accentColor
                    ) {
                        selectedCategory = cat
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private func categoryChip(title: String, isSelected: Bool, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.shared.light()
            action()
        }) {
            Text(title)
                .font(.caption)
                .fontWeight(isSelected ? .bold : .medium)
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(isSelected ? color : Color(UIColor.secondarySystemBackground))
                .clipShape(Capsule())
        }
    }

    // MARK: - Progress Banner
    private var progressBanner: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 8)
                    .frame(width: 70, height: 70)

                let total = max(1, achievements.count)
                Circle()
                    .trim(from: 0, to: CGFloat(unlockedCount) / CGFloat(total))
                    .stroke(
                        LinearGradient(
                            colors: [Color.yellow, Color.orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 70, height: 70)
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 0) {
                    Text("\(unlockedCount)")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundColor(.primary)
                    Text("/\(achievements.count)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("\(activePlayerName)'s Badges")
                    .font(.headline)
                    .fontWeight(.bold)

                if unlockedCount == achievements.count {
                    Text("🏆 Alle badges ontgrendeld! Zowel grootmeester als top-pechvogel.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if unlockedLoserCount >= 3 {
                    Text("💀 Al \(unlockedLoserCount) pechvogel-badges verzameld — winnen is ook maar bijzaak!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("Verzamel winnaars-, pechvogel- en grappige spelavond-badges!")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()
        }
        .padding()
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(16)
        .padding(.horizontal)
    }

    // MARK: - Achievement Card
    private func achievementCard(_ item: PlayerAchievementProgress) -> some View {
        let accent = item.achievement.category.accentColor
        let isLoser = item.achievement.category == .losers

        return VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(item.isUnlocked ? accent.opacity(0.18) : Color.gray.opacity(0.12))
                    .frame(width: 54, height: 54)

                Text(item.achievement.icon)
                    .font(.system(size: 28))
                    .grayscale(item.isUnlocked ? 0.0 : 0.9)
                    .opacity(item.isUnlocked ? 1.0 : 0.45)

                if item.isUnlocked {
                    Image(systemName: isLoser ? "sparkles" : "checkmark.seal.fill")
                        .font(.system(size: 14))
                        .foregroundColor(accent)
                        .offset(x: 18, y: -18)
                }
            }

            VStack(spacing: 4) {
                Text(item.achievement.title)
                    .font(.system(size: 13, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundColor(item.isUnlocked ? .primary : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Text("\(item.achievement.category.emoji) \(item.achievement.game)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(item.isUnlocked ? accent : .secondary.opacity(0.7))

                Text(item.achievement.description)
                    .font(.system(size: 10))
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
                    .frame(height: 40, alignment: .top)

                Text(item.progressText)
                    .font(.system(size: 9, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .foregroundColor(item.isUnlocked ? (isLoser ? .pink : .green) : .secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(item.isUnlocked ? (isLoser ? Color.pink.opacity(0.12) : Color.green.opacity(0.12)) : Color(UIColor.tertiarySystemFill))
                    .clipShape(Capsule())
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(item.isUnlocked ? accent.opacity(0.45) : Color.clear, lineWidth: 1.5)
        )
        .shadow(color: item.isUnlocked ? accent.opacity(0.14) : Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
    }
}

#Preview {
    NavigationStack {
        AchievementsOverviewView()
    }
}
