import Foundation

// MARK: - Dashboard

struct ParticipantDashboard: Codable {
    let overallProgress: Int
    let activeCoursesCount: Int
    let activitiesDueCount: Int
    let completedCount: Int
    let enrolledCount: Int
    let averageGrade: Int
    let cohortRank: Int
    let xpToNextRank: Int
    let assignmentCompletionRate: Double
    let nextAchievementName: String?
    let nextAchievementRequirement: String?
    let userLevel: Int
    let totalXP: Int
    let xpThisWeek: Int
    let xpToNextLevel: Int
    let myRank: Int
    let badges: [UserBadge]
    let inProgressCourses: [Course]
    let completedCourses: [Course]
    let upcomingEvents: [ScheduleEvent]
    let leaderboard: [AppLeaderboardEntry]
}

// MARK: - Leaderboard

struct LeaderboardData: Codable {
    let courseId: Int
    let ranking: [AppLeaderboardEntry]
}

struct AppLeaderboardEntry: Codable, Identifiable {
    var id: Int { userId }
    let rank: Int
    let userId: Int
    let fullName: String
    let email: String?
    let avatarUrl: String?
    let courseName: String?
    let finalGrade: Double?
    let percentage: Double?
    let xp: Int?
}

struct ScheduleEvent: Codable, Identifiable {
    let id: Int
    let title: String
    let activityName: String?
    let eventType: String?
    let moduleName: String?
    let courseName: String?
    let courseImageUrl: String?
    let location: String?
    let timestamp: Int
    let timesort: Int
    let formattedTime: String?
    var isRead: Bool
    let isOverdue: Bool
    let url: String?
}
