import Foundation

struct TaskScreenData: Codable {
    let activeTasksCount: Int
    let certificatesCount: Int
    let pendingTasksCount: Int
    let tasks: [TaskItem]
    let progress: TaskProgress
    let upcomingDeadlines: [TaskDeadline]
}

struct TaskItem: Codable, Identifiable {
    let id: Int
    let title: String
    let type: String
    let status: String
    let courseName: String
    let dueDate: Int?
    let isOverdue: Bool
    let isPriority: Bool
    let gradePercent: Int?
    let gradeLabel: String?
    let assignId: Int?
    let cmid: Int?
}

struct TaskProgress: Codable {
    let overallCompletion: Int
    let submittedCount: Int
    let totalCount: Int
    let overdueCount: Int
    let averageGrade: Int
    let xpThisWeek: Int
}

struct TaskDeadline: Codable, Identifiable {
    var id: Int { abs((title + String(dueDate ?? 0)).hashValue) }
    let title: String
    let dueDate: Int?
    let daysRemaining: Int?
    let status: String
}
