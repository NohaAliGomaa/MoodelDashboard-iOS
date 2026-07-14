import Foundation

struct MobileTasksDTO: Decodable {
    let activeTasksCount: Int?
    let certificatesCount: Int?
    let pendingTasksCount: Int?
    let tasks: [MobileTaskDTO]?
    let taskProgress: MobileTaskProgressDTO?
    let upcomingDeadlines: [MobileDeadlineDTO]?
    enum CodingKeys: String, CodingKey { case activeTasksCount = "active_tasks_count", certificatesCount = "certificates_count", pendingTasksCount = "pending_tasks_count", tasks, taskProgress = "task_progress", upcomingDeadlines = "upcoming_deadlines" }
}

struct MobileTaskDTO: Decodable {
    let id: Int?
    let title: String?
    let type: String?
    let status: String?
    let courseName: String?
    let dueDate: FlexibleInt?
    let isOverdue: Bool?
    let isPriority: Bool?
    let gradePercent: FlexibleDouble?
    let gradeLabel: String?
    let assignId: Int?
    let cmid: Int?
    enum CodingKeys: String, CodingKey { case id, title, type, status, courseName = "course_name", dueDate = "due_date", isOverdue = "is_overdue", isPriority = "is_priority", gradePercent = "grade_percent", gradeLabel = "grade_label", assignId = "assign_id", cmid }
}

struct MobileTaskProgressDTO: Decodable { let overallCompletion: Int?; let submittedCount: Int?; let totalCount: Int?; let overdueCount: Int?; let avgGrade: FlexibleDouble?; let xpThisWeek: Int?; enum CodingKeys: String, CodingKey { case overallCompletion = "overall_completion", submittedCount = "submitted_count", totalCount = "total_count", overdueCount = "overdue_count", avgGrade = "avg_grade", xpThisWeek = "xp_this_week" } }

struct MobileDeadlineDTO: Decodable { let title: String?; let dueDate: FlexibleInt?; let daysRemaining: Int?; let status: String?; enum CodingKeys: String, CodingKey { case title, dueDate = "due_date", daysRemaining = "days_remaining", status } }

extension MobileTaskDTO { func toAssignment() -> Assignment { Assignment(id: assignId ?? id ?? 0, courseId: nil, courseName: courseName, title: title ?? "Task", description: nil, status: status ?? "", dueDate: dueDate?.value.map(String.init), maxGrade: nil, maxAttempts: nil, introFiles: nil) }
func toDomain() -> TaskItem { TaskItem(id: id ?? assignId ?? cmid ?? abs((title ?? "task").hashValue), title: title ?? "Task", type: type ?? "", status: status ?? "", courseName: courseName ?? "", dueDate: dueDate?.value, isOverdue: isOverdue ?? false, isPriority: isPriority ?? false, gradePercent: gradePercent?.value.map(Int.init), gradeLabel: gradeLabel, assignId: assignId, cmid: cmid) } }

extension MobileTasksDTO { func toDomain() -> TaskScreenData { TaskScreenData(activeTasksCount: activeTasksCount ?? 0, certificatesCount: certificatesCount ?? 0, pendingTasksCount: pendingTasksCount ?? 0, tasks: (tasks ?? []).map{$0.toDomain()}, progress: TaskProgress(overallCompletion: taskProgress?.overallCompletion ?? 0, submittedCount: taskProgress?.submittedCount ?? 0, totalCount: taskProgress?.totalCount ?? 0, overdueCount: taskProgress?.overdueCount ?? 0, averageGrade: Int(taskProgress?.avgGrade?.value ?? 0), xpThisWeek: taskProgress?.xpThisWeek ?? 0), upcomingDeadlines: (upcomingDeadlines ?? []).map{TaskDeadline(title: $0.title ?? "", dueDate: $0.dueDate?.value, daysRemaining: $0.daysRemaining, status: $0.status ?? "")}) } }
