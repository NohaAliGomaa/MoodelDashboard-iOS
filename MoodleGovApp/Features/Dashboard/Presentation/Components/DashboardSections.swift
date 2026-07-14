import SwiftUI

struct TrainingScheduleSection: View {
    let events: [ScheduleEvent]

    var body: some View {
        DashboardSection(title: String(localized: "Training Schedule"), trailing: "\(events.count)") {
            if events.isEmpty {
                DashboardEmptySectionRow(message: String(localized: "No upcoming training events"))
            } else {
                VStack(spacing: 10) {
                    ForEach(events.prefix(3)) { event in
                        ScheduleEventRow(event: event)
                    }
                }
            }
        }
        .padding(.horizontal, 20)
    }
}

struct AchievementsSection: View {
    let user: User
    let dashboard: ParticipantDashboard?
    let rankNumber: Int

    private var level: Int { user.level ?? dashboard?.userLevel ?? 0 }
    private var totalXP: Int { user.totalXP ?? dashboard?.totalXP ?? 0 }
    private var xpToNextLevel: Int { user.xpToNextLevel ?? dashboard?.xpToNextLevel ?? 0 }
    private var xpThisWeek: Int { dashboard?.xpThisWeek ?? 0 }
    private var averageGrade: Int { user.performance?.averageGrade ?? dashboard?.averageGrade ?? 0 }
    private var overallProgress: Int {
        min(max(user.performance?.overallProgress ?? dashboard?.overallProgress ?? 0, 0), 100)
    }
    private var assignmentCompletion: Int {
        let rate = dashboard?.assignmentCompletionRate ?? Double(user.performance?.taskCompletion ?? 0)
        return min(max(Int(rate), 0), 100)
    }
    private var badges: [UserBadge] { Array((user.badges ?? dashboard?.badges ?? []).prefix(3)) }
    private var levelXPGoal: Int { max(totalXP + xpToNextLevel, 1) }
    private var levelProgressPercent: Int {
        min(max(Int((Double(totalXP) / Double(levelXPGoal)) * 100), 0), 100)
    }
    private var topRankTarget: Int { rankNumber > 3 ? 3 : max(rankNumber - 1, 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "Your Achievements"))
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)
                .padding(.horizontal, 4)

            VStack(spacing: 12) {
                topPerformerCard
                rankCard
                badgesStatsCard
            }
        }
    }

    private var topPerformerCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                Circle()
                    .fill(SPAColor.gold.opacity(0.15))
                    .frame(width: 48, height: 48)
                    .overlay(
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "Top Performer"))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)

                    Text(String(format: String(localized: "%lld%% Average Grade"), averageGrade))
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: String(localized: "LEVEL %lld"), level))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(SPAColor.gold)
                        .clipShape(Capsule())

                    Text(String(format: String(localized: "%lld XP"), totalXP))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)

                    if xpThisWeek > 0 {
                        Text(String(format: String(localized: "+%lld XP this week"), xpThisWeek))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(SPAColor.success)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(String(format: String(localized: "Level %lld → Level %lld"), level, level + 1))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SPAColor.textPrimary)

                    Spacer()

                    if xpToNextLevel > 0 {
                        Text(String(format: String(localized: "%lld XP left to level up"), xpToNextLevel))
                            .font(.system(size: 11))
                            .foregroundColor(SPAColor.textSecondary)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(SPAColor.divider)
                            .frame(height: 8)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(SPAColor.gold)
                            .frame(width: geo.size.width * CGFloat(levelProgressPercent) / 100, height: 8)
                    }
                }
                .frame(height: 8)

                HStack {
                    Text(String(format: String(localized: "%lld / %lld XP"), totalXP, levelXPGoal))
                        .font(.system(size: 11))
                        .foregroundColor(SPAColor.textSecondary)

                    Spacer()

                    Text("\(levelProgressPercent)%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                }
            }
        }
        .padding(16)
        .background(SPAColor.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
    }

    private var rankCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(SPAColor.gold.opacity(0.15))
                .frame(width: 40, height: 40)
                .overlay(
                    Text(rankNumber > 0 ? "\(rankNumber)" : "—")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.gold)
                )

            VStack(alignment: .leading, spacing: 3) {
                if rankNumber > 0 {
                    Text(String(format: String(localized: "Rank #%lld in cohort"), rankNumber))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                } else {
                    Text(String(localized: "Rank not available"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                }

                if let xpToNextRank = dashboard?.xpToNextRank, xpToNextRank > 0, rankNumber > topRankTarget {
                    Text(String(format: String(localized: "%lld XP to reach top #%lld"), xpToNextRank, topRankTarget))
                        .font(.system(size: 11))
                        .foregroundColor(SPAColor.textSecondary)
                } else {
                    Text(String(localized: "Keep going to reach top 10!"))
                        .font(.system(size: 11))
                        .foregroundColor(SPAColor.textSecondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(SPAColor.textSecondary)
        }
        .padding(14)
        .background(SPAColor.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
    }

    private var badgesStatsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 10) {
                    ForEach(Array(badgeItems.enumerated()), id: \.offset) { index, badge in
                        Circle()
                            .fill(index == 0 ? SPAColor.gold : SPAColor.goldLight)
                            .frame(width: 36, height: 36)
                            .overlay(
                                Image(systemName: badge.icon)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                            )
                    }
                }

                Spacer()

                Button {} label: {
                    HStack(spacing: 4) {
                        Text(String(localized: "View All"))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.gold)
                }
                .buttonStyle(.plain)
            }

            if let nextName = dashboard?.nextAchievementName?.nilIfEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(SPAColor.gold)

                    (
                        Text(String(localized: "Next: "))
                            .font(.system(size: 12))
                            .foregroundColor(SPAColor.textSecondary)
                        + Text(nextName)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(SPAColor.textPrimary)
                        + Text(dashboard?.nextAchievementRequirement.map { " - \($0)" } ?? "")
                            .font(.system(size: 12))
                            .foregroundColor(SPAColor.textSecondary)
                    )
                    .fixedSize(horizontal: false, vertical: true)
                }
            }

            VStack(spacing: 12) {
                AchievementMetricRow(
                    label: String(localized: "Overall Progress"),
                    trailingValue: nil,
                    percentage: overallProgress,
                    color: SPAColor.gold
                )

                AchievementMetricRow(
                    label: String(localized: "Average Grade"),
                    trailingValue: nil,
                    percentage: averageGrade,
                    color: SPAColor.success
                )

                AchievementMetricRow(
                    label: String(localized: "Assignment Completion Rate"),
                    trailingValue: xpThisWeek > 0
                        ? String(format: String(localized: "+%lld XP this week"), xpThisWeek)
                        : nil,
                    percentage: assignmentCompletion,
                    color: SPAColor.gold
                )
            }
        }
        .padding(16)
        .background(SPAColor.cardBG)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
    }

    private var badgeItems: [(icon: String, name: String)] {
        if badges.isEmpty {
            return [
                ("star.fill", "Star"),
                ("trophy.fill", "Trophy"),
                ("shield.fill", "Shield")
            ]
        }

        let icons = ["star.fill", "trophy.fill", "shield.fill"]
        return badges.enumerated().map { index, badge in
            (icons[index % icons.count], badge.name)
        }
    }
}

private struct AchievementMetricRow: View {
    let label: String
    let trailingValue: String?
    let percentage: Int
    let color: Color

    private var safePercentage: Int { min(max(percentage, 0), 100) }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.textPrimary)

                Spacer()

                if let trailingValue {
                    Text(trailingValue)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(color == SPAColor.success ? SPAColor.success : SPAColor.textSecondary)
                }

                Text("\(safePercentage)%")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(color == SPAColor.success ? SPAColor.success : SPAColor.textPrimary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(SPAColor.divider)
                        .frame(height: 5)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(safePercentage) / 100, height: 5)
                }
            }
            .frame(height: 5)
        }
    }
}

struct LeaderboardSection: View {
    let entries: [LeaderboardEntry]
    let currentUserRank: Int
    let totalParticipants: Int

    var body: some View {
        DashboardSection(title: String(localized: "Leaderboard"), trailing: participantText) {
            if entries.isEmpty {
                DashboardEmptySectionRow(message: String(localized: "No leaderboard entries"))
            } else {
                VStack(spacing: 10) {
                    ForEach(entries.prefix(5)) { entry in
                        LeaderboardRow(entry: entry)
                    }
                }
            }
        }
    }

    private var participantText: String {
        if currentUserRank > 0 {
            return "#\(currentUserRank) / \(totalParticipants)"
        }
        return "\(totalParticipants)"
    }
}

struct CertificatesSection: View {
    let certificates: [UserCertificate]

    var body: some View {
        DashboardSection(title: String(localized: "Certificates"), trailing: "\(certificates.count)") {
            VStack(spacing: 10) {
                ForEach(certificates.prefix(3)) { certificate in
                    CertificateCardRow(cert: certificate)
                }
            }
        }
    }
}

private struct DashboardSection<Content: View>: View {
    let title: String
    let trailing: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    Rectangle()
                        .fill(SPAColor.navyDark)
                        .frame(width: 3, height: 18)

                    Text(title)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                }

                Spacer()

                if !trailing.isEmpty {
                    Text(trailing)
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                }
            }
            .padding(.horizontal, 4)

            content
        }
    }
}

private struct DashboardEmptySectionRow: View {
    let message: String

    var body: some View {
        Text(message)
            .font(.system(size: 13))
            .foregroundColor(SPAColor.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(SPAColor.cardBG)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(SPAColor.divider, lineWidth: 1)
            )
    }
}
