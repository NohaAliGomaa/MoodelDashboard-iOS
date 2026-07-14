import Foundation

struct MobileDashboardDTO: Decodable {
    let overallProgress: Int?
    let activeCoursesCount: Int?
    let activitiesDueCount: Int?
    let completedCount: Int?
    let enrolledCount: Int?
    let averageGrade: FlexibleDouble?
    let cohortRank: Int?
    let xpToNextRank: Int?
    let assignmentCompletionRate: Double?
    let nextAchievementName: String?
    let nextAchievementRequirement: String?
    let userLevel: Int?
    let totalXP: Int?
    let xpThisWeek: Int?
    let xpToNextLevel: Int?
    let myRank: Int?
    let userBadges: [MobileBadgeDTO]?
    let inProgressCourses: [MobileDashboardCourseDTO]?
    let upcomingEvents: [MobileEventDTO]?
    let leaderboard: [MobileLeaderboardDTO]?
    let completedCourses: [MobileDashboardCourseDTO]?

    enum CodingKeys: String, CodingKey {
        case overallProgress = "overall_progress"
        case activeCoursesCount = "active_courses_count"
        case activitiesDueCount = "activities_due_count"
        case completedCount = "completed_count"
        case enrolledCount = "enrolled_count"
        case averageGrade = "average_grade"
        case cohortRank = "cohort_rank"
        case xpToNextRank = "xp_to_next_rank"
        case assignmentCompletionRate = "assignment_completion_rate"
        case nextAchievementName = "next_achievement_name"
        case nextAchievementRequirement = "next_achievement_requirement"
        case userLevel = "user_level"
        case totalXP = "total_xp"
        case xpThisWeek = "xp_this_week"
        case xpToNextLevel = "xp_to_next_level"
        case myRank = "my_rank"
        case userBadges = "user_badges"
        case inProgressCourses = "in_progress_courses"
        case upcomingEvents = "upcoming_events"
        case leaderboard
        case completedCourses = "completed_courses"
    }
}

struct MobileBadgeDTO: Decodable {
    let badgeName: String?
    let badgeIcon: String?
    enum CodingKeys: String, CodingKey { case badgeName = "badge_name"; case badgeIcon = "badge_icon" }
}

struct MobileDashboardCourseDTO: Decodable {
    let courseId: Int?
    let courseStatus: String?
    let courseName: String?
    let courseImage: String?
    let instructorName: String?
    let dueDate: Int?
    let dueTaskName: String?
    let progressPercent: Int?
    let tasksCompleted: Int?
    let tasksTotal: Int?
    let tasksRemaining: Int?
    let courseTitle: String?
    let courseInstructor: String?
    let courseDueLabel: String?
    let courseProgress: Int?
    let startDate: FlexibleInt?
    let endDate: FlexibleInt?

    enum CodingKeys: String, CodingKey {
        case courseId = "course_id", courseStatus = "course_status", courseName = "course_name", courseImage = "course_image"
        case instructorName = "instructor_name", dueDate = "due_date", dueTaskName = "due_task_name", progressPercent = "progress_percent"
        case tasksCompleted = "tasks_completed", tasksTotal = "tasks_total", tasksRemaining = "tasks_remaining", courseTitle = "course_title"
        case courseInstructor = "course_instructor", courseDueLabel = "course_due_label", courseProgress = "course_progress"
        case startDate = "start_date", startDateCamel = "startDate", startdate = "startdate", timeStart = "timestart", timeStartSnake = "time_start"
        case endDate = "end_date", endDateCamel = "endDate", enddate = "enddate"
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        courseId = try? c.decode(Int.self, forKey: .courseId)
        courseStatus = try? c.decode(String.self, forKey: .courseStatus)
        courseName = try? c.decode(String.self, forKey: .courseName)
        courseImage = try? c.decode(String.self, forKey: .courseImage)
        instructorName = try? c.decode(String.self, forKey: .instructorName)
        dueDate = try? c.decode(Int.self, forKey: .dueDate)
        dueTaskName = try? c.decode(String.self, forKey: .dueTaskName)
        progressPercent = try? c.decode(Int.self, forKey: .progressPercent)
        tasksCompleted = try? c.decode(Int.self, forKey: .tasksCompleted)
        tasksTotal = try? c.decode(Int.self, forKey: .tasksTotal)
        tasksRemaining = try? c.decode(Int.self, forKey: .tasksRemaining)
        courseTitle = try? c.decode(String.self, forKey: .courseTitle)
        courseInstructor = try? c.decode(String.self, forKey: .courseInstructor)
        courseDueLabel = try? c.decode(String.self, forKey: .courseDueLabel)
        courseProgress = try? c.decode(Int.self, forKey: .courseProgress)
        startDate = (try? c.decode(FlexibleInt.self, forKey: .startDate))
            ?? (try? c.decode(FlexibleInt.self, forKey: .startDateCamel))
            ?? (try? c.decode(FlexibleInt.self, forKey: .startdate))
            ?? (try? c.decode(FlexibleInt.self, forKey: .timeStart))
            ?? (try? c.decode(FlexibleInt.self, forKey: .timeStartSnake))
        endDate = (try? c.decode(FlexibleInt.self, forKey: .endDate))
            ?? (try? c.decode(FlexibleInt.self, forKey: .endDateCamel))
            ?? (try? c.decode(FlexibleInt.self, forKey: .enddate))
    }
}

struct MobileLeaderboardDTO: Decodable {
    let leaderboardRank: Int?
    let leaderboardUserName: String?
    let leaderboardUserAvatar: String?
    let leaderboardCourseName: String?
    let leaderboardXP: Int?
    enum CodingKeys: String, CodingKey {
        case leaderboardRank = "leaderboard_rank", leaderboardUserName = "leaderboard_user_name", leaderboardUserAvatar = "leaderboard_user_avatar"
        case leaderboardCourseName = "leaderboard_course_name", leaderboardXP = "leaderboard_xp"
    }
}

struct MobileEventDTO: Decodable {
    let eventId: Int?
    let eventTitle: String?
    let eventType: String?
    let eventDatetime: FlexibleInt?
    let eventEnd: FlexibleInt?
    let eventLocation: String?
    let eventInstructor: String?
    let courseId: Int?
    let courseName: String?
    enum CodingKeys: String, CodingKey {
        case eventId = "event_id", eventTitle = "event_title", eventType = "event_type", eventDatetime = "event_datetime"
        case eventEnd = "event_end", eventLocation = "event_location", eventInstructor = "event_instructor", courseId = "course_id", courseName = "course_name"
    }
}

extension MobileBadgeDTO { func toDomain() -> UserBadge { UserBadge(name: badgeName ?? "Badge", imageUrl: badgeIcon, earnedAt: nil) } }

extension MobileDashboardCourseDTO {
    func toDomain(defaultStatus: String? = nil) -> Course {
        Course(
            id: courseId ?? 0,
            fullName: courseTitle ?? courseName ?? "Course",
            shortName: nil,
            description: nil,
            courseImageUrl: courseImage,
            category: nil,
            status: (courseStatus ?? defaultStatus ?? "active").lowercased().replacingOccurrences(of: " ", with: "_"),
            progress: courseProgress ?? progressPercent,
            lastAccessed: nil,
            dueLabel: courseDueLabel,
            dueTaskName: dueTaskName,
            instructor: courseInstructor ?? instructorName,
            startDate: startDate?.value.map(String.init),
            endDate: endDate?.value ?? dueDate,
            tasksCompleted: tasksCompleted,
            tasksTotal: tasksTotal,
            tasksRemaining: tasksRemaining
        )
    }
}

extension MobileLeaderboardDTO { func toDomain(index: Int) -> AppLeaderboardEntry { AppLeaderboardEntry(rank: leaderboardRank ?? index + 1, userId: leaderboardRank ?? index + 1, fullName: leaderboardUserName ?? "User", email: nil, avatarUrl: leaderboardUserAvatar, courseName: leaderboardCourseName, finalGrade: nil, percentage: nil, xp: leaderboardXP) } }

extension MobileEventDTO { func toDomain(read: Bool = false) -> ScheduleEvent { let ts = eventDatetime?.value ?? 0; return ScheduleEvent(id: eventId ?? abs((eventTitle ?? "event").hashValue), title: eventTitle ?? "Event", activityName: eventTitle, eventType: eventType, moduleName: nil, courseName: courseName, courseImageUrl: nil, location: eventLocation, timestamp: ts, timesort: ts, formattedTime: ts > 0 ? DateFormatter.mobileDateTime.string(from: Date(timeIntervalSince1970: TimeInterval(ts))) : nil, isRead: read, isOverdue: ts > 0 && ts < Int(Date().timeIntervalSince1970), url: nil) } }

extension MobileDashboardDTO { func toDomain() -> ParticipantDashboard { ParticipantDashboard(overallProgress: overallProgress ?? 0, activeCoursesCount: activeCoursesCount ?? 0, activitiesDueCount: activitiesDueCount ?? 0, completedCount: completedCount ?? 0, enrolledCount: enrolledCount ?? 0, averageGrade: Int(averageGrade?.value ?? 0), cohortRank: cohortRank ?? 0, xpToNextRank: xpToNextRank ?? 0, assignmentCompletionRate: assignmentCompletionRate ?? 0, nextAchievementName: nextAchievementName, nextAchievementRequirement: nextAchievementRequirement, userLevel: userLevel ?? 0, totalXP: totalXP ?? 0, xpThisWeek: xpThisWeek ?? 0, xpToNextLevel: xpToNextLevel ?? 0, myRank: myRank ?? 0, badges: (userBadges ?? []).map{$0.toDomain()}, inProgressCourses: (inProgressCourses ?? []).map{$0.toDomain(defaultStatus: "active")}, completedCourses: (completedCourses ?? []).map{$0.toDomain(defaultStatus: "completed")}, upcomingEvents: (upcomingEvents ?? []).map{$0.toDomain()}, leaderboard: (leaderboard ?? []).enumerated().map{$0.element.toDomain(index:$0.offset)}) } }
