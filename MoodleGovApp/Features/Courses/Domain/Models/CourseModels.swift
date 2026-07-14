import Foundation

// MARK: - Course / Course overview
struct Course: Codable, Identifiable {
    let id: Int
    let fullName: String
    let shortName: String?
    let description: String?
    let courseImageUrl: String?
    let category: Int?
    let status: String
    let progress: Int?
    let lastAccessed: String?
    let dueLabel: String?
    let dueTaskName: String?
    let instructor: String?
    let startDate: String?
    let endDate: Int?
    let tasksCompleted: Int?
    let tasksTotal: Int?
    let tasksRemaining: Int?

}

struct CourseDetail: Codable {
    let id: Int
    let title: String

    // Full courseOverview response fields kept on the app/domain model.
    let courseStatus: String
    let courseTitle: String
    let instructorName: String
    let instructorAvatarUrl: String?
    let startDate: Int?
    let endDate: Int?
    let hasCertificate: Bool
    let courseProgress: Int
    let courseImage: String?
    let nextAssignmentName: String?
    let nextAssignmentDue: Int?
    let modulesCount: Int
    let modules: [CourseModule]
    let resources: [CourseResource]

    // Backward-compatible old view field.
    let sections: [CourseSection]

    init(
        id: Int,
        title: String,
        courseStatus: String = "",
        courseTitle: String? = nil,
        instructorName: String = "",
        instructorAvatarUrl: String? = nil,
        startDate: Int? = nil,
        endDate: Int? = nil,
        hasCertificate: Bool = false,
        courseProgress: Int = 0,
        courseImage: String? = nil,
        nextAssignmentName: String? = nil,
        nextAssignmentDue: Int? = nil,
        modulesCount: Int? = nil,
        modules: [CourseModule] = [],
        resources: [CourseResource] = [],
        sections: [CourseSection] = []
    ) {
        self.id = id
        self.title = title
        self.courseStatus = courseStatus
        self.courseTitle = courseTitle ?? title
        self.instructorName = instructorName
        self.instructorAvatarUrl = instructorAvatarUrl
        self.startDate = startDate
        self.endDate = endDate
        self.hasCertificate = hasCertificate
        self.courseProgress = courseProgress
        self.courseImage = courseImage
        self.nextAssignmentName = nextAssignmentName
        self.nextAssignmentDue = nextAssignmentDue
        self.modules = modules
        self.modulesCount = modulesCount ?? modules.count
        self.resources = resources
        self.sections = sections
    }
}

struct CourseSection: Codable, Identifiable {
    // Full module fields from courseOverview.modules
    let moduleId: Int
    let moduleTitle: String
    let moduleDescription: String?
    let moduleStatus: String
    let moduleProgress: Int
    let moduleLocked: Bool
    let availabilityMessage: String?
    let moduleActivitiesCount: Int
    let activities: [CourseActivity]

    // Backward-compatible aliases for existing views.
    var id: Int { moduleId }
    var title: String { moduleTitle }
    var isVisible: Bool { !moduleLocked }

    init(
        moduleId: Int? = nil,
        moduleTitle: String? = nil,
        moduleDescription: String? = nil,
        moduleStatus: String = "not_started",
        moduleProgress: Int = 0,
        moduleLocked: Bool = false,
        availabilityMessage: String? = nil,
        moduleActivitiesCount: Int? = nil,
        activities: [CourseActivity] = [],
        id: Int? = nil,
        title: String? = nil,
        isVisible: Bool? = nil
    ) {
        self.moduleId = moduleId ?? id ?? 0
        self.moduleTitle = moduleTitle ?? title ?? "Module"
        self.moduleDescription = moduleDescription
        self.availabilityMessage = availabilityMessage
        self.moduleStatus = moduleStatus
        self.moduleProgress = moduleProgress
        self.moduleLocked = isVisible.map { !$0 } ?? moduleLocked
        self.activities = activities
        self.moduleActivitiesCount = moduleActivitiesCount ?? activities.count
    }
}

struct CourseActivity: Codable, Identifiable {
    // Full activity fields from courseOverview.modules.activities
    let cmid: Int
    let modname: String?
    let assignid: Int
    let activityTitle: String
    let activityType: String
    let activityDuration: String?
    let activityStatus: String
    let activityDueDate: Int?
    let activityIsCurrent: Bool

    // Extra fields used by old screens.
    let url: String?
    let fileUrl: String?
    let mimeType: String?

    // Backward-compatible aliases for existing views.
    var id: Int { cmid }
    var instance: Int? { assignid == 0 ? nil : assignid }
    var title: String { activityTitle }
    var type: String { activityType }
    var isVisible: Bool { true }
    var dueDate: String? { activityDueDate.map(String.init) }

    init(
        cmid: Int? = nil,
        modname: String? = nil,
        assignid: Int? = nil,
        activityTitle: String? = nil,
        activityType: String? = nil,
        activityDuration: String? = nil,
        activityStatus: String = "not_started",
        activityDueDate: Int? = nil,
        activityIsCurrent: Bool = false,
        id: Int? = nil,
        instance: Int? = nil,
        title: String? = nil,
        type: String? = nil,
        url: String? = nil,
        isVisible: Bool = true,
        dueDate: String? = nil,
        fileUrl: String? = nil,
        mimeType: String? = nil
    ) {
        self.cmid = cmid ?? id ?? 0
        self.modname = modname
        self.assignid = assignid ?? instance ?? 0
        self.activityTitle = activityTitle ?? title ?? "Activity"
        self.activityType = activityType ?? type ?? "Activity"
        self.activityDuration = activityDuration
        self.activityStatus = activityStatus
        self.activityDueDate = activityDueDate ?? dueDate.flatMap(Int.init)
        self.activityIsCurrent = activityIsCurrent
        self.url = url
        self.fileUrl = fileUrl
        self.mimeType = mimeType
    }
}

struct CourseOverview: Codable {
    let courseStatus: String
    let courseTitle: String
    let instructorName: String
    let instructorAvatarUrl: String?
    let startDate: Int?
    let endDate: Int?
    let hasCertificate: Bool
    let courseProgress: Int
    let courseImage: String?
    let nextAssignmentName: String?
    let nextAssignmentDue: Int?
    let modulesCount: Int
    let modules: [CourseModule]
    let resources: [CourseResource]

    init(
        courseStatus: String,
        courseTitle: String,
        instructorName: String,
        instructorAvatarUrl: String? = nil,
        startDate: Int? = nil,
        endDate: Int? = nil,
        hasCertificate: Bool = false,
        courseProgress: Int = 0,
        courseImage: String? = nil,
        nextAssignmentName: String? = nil,
        nextAssignmentDue: Int? = nil,
        modulesCount: Int? = nil,
        modules: [CourseModule] = [],
        resources: [CourseResource] = []
    ) {
        self.courseStatus = courseStatus
        self.courseTitle = courseTitle
        self.instructorName = instructorName
        self.instructorAvatarUrl = instructorAvatarUrl
        self.startDate = startDate
        self.endDate = endDate
        self.hasCertificate = hasCertificate
        self.courseProgress = courseProgress
        self.courseImage = courseImage
        self.nextAssignmentName = nextAssignmentName
        self.nextAssignmentDue = nextAssignmentDue
        self.modules = modules
        self.modulesCount = modulesCount ?? modules.count
        self.resources = resources
    }
}

struct CourseModule: Codable, Identifiable {
    // Full module fields from the response.
    let moduleId: Int
    let moduleNumber: Int
    let moduleTitle: String
    let moduleDescription: String?
    let moduleStatus: String
    let moduleProgress: Int
    let moduleLocked: Bool
    let availabilityMessage: String?
    let moduleActivitiesCount: Int
    let activities: [ModuleActivity]

    // Backward-compatible aliases for current views.
    var id: Int { moduleId }
    var number: Int { moduleNumber }
    var title: String { moduleTitle }
    var status: String { moduleStatus }
    var progress: Int { moduleProgress }
    var locked: Bool { moduleLocked }
    var activitiesCount: Int { moduleActivitiesCount }

    init(
        moduleId: Int? = nil,
        moduleNumber: Int? = nil,
        moduleTitle: String? = nil,
        moduleDescription: String? = nil,
        moduleStatus: String = "not_started",
        moduleProgress: Int = 0,
        moduleLocked: Bool = false,
        availabilityMessage: String? = nil,
        moduleActivitiesCount: Int? = nil,
        activities: [ModuleActivity] = [],
        id: Int? = nil,
        title: String? = nil,
        status: String? = nil,
        progress: Int? = nil,
        locked: Bool? = nil,
        activitiesCount: Int? = nil
    ) {
        self.moduleId = moduleId ?? id ?? 0
        self.moduleNumber = moduleNumber ?? 0
        self.moduleTitle = moduleTitle ?? title ?? "Module"
        self.moduleDescription = moduleDescription
        self.moduleStatus = status ?? moduleStatus
        self.moduleProgress = progress ?? moduleProgress
        self.moduleLocked = locked ?? moduleLocked
        self.availabilityMessage = availabilityMessage
        self.activities = activities
        self.moduleActivitiesCount = moduleActivitiesCount ?? activitiesCount ?? activities.count
    }
}

struct ModuleActivity: Codable, Identifiable {
    // Full activity fields from the response.
    let cmid: Int
    let modname: String?
    let assignid: Int
    let activityTitle: String
    let activityType: String
    let activityDuration: String?
    let activityStatus: String
    let activityDueDate: Int?
    let activityIsCurrent: Bool
    let routeApi: String?
    let routeMode: String?
    let routeParamName: String?
    let routeParamValue: Int?
    let webviewUrl: String?
    let canMarkComplete: Bool
    let markCompleteApi: String?
    let processApi: String?
    let moduleLocked: Bool
    let activityAvailable: Bool
    let availabilityMessage: String?
    let activityCompletion: ActivityCompletionInfo?
    // Backward-compatible aliases for current views.
    var id: Int { cmid }
    var title: String { activityTitle }
    var type: String { activityType }
    var duration: String? { activityDuration }
    var status: String { activityStatus }
    var dueDate: Int? { activityDueDate }
    var assignId: Int? { assignid == 0 ? nil : assignid }
    var isCurrent: Bool { activityIsCurrent }
    var locked: Bool { moduleLocked || !activityAvailable }

    init(
        cmid: Int? = nil,
        modname: String? = nil,
        assignid: Int? = nil,
        activityTitle: String? = nil,
        activityType: String? = nil,
        activityDuration: String? = nil,
        activityStatus: String = "not_started",
        activityDueDate: Int? = nil,
        activityIsCurrent: Bool = false,
        title: String? = nil,
        type: String? = nil,
        duration: String? = nil,
        status: String? = nil,
        dueDate: Int? = nil,
        assignId: Int? = nil,
        isCurrent: Bool? = nil,
        routeApi: String? = nil,
        routeMode: String? = nil,
        routeParamName: String? = nil,
        routeParamValue: Int? = nil,
        webviewUrl: String? = nil,
        canMarkComplete: Bool = false,
        markCompleteApi: String? = nil,
        processApi: String? = nil,
        moduleLocked: Bool = false,
        activityAvailable: Bool = true,
        availabilityMessage: String? = nil,
        activityCompletion: ActivityCompletionInfo? = nil
    ) {
        self.cmid = cmid ?? 0
        self.modname = modname
        self.assignid = assignid ?? assignId ?? 0
        self.activityTitle = activityTitle ?? title ?? "Activity"
        self.activityType = activityType ?? type ?? "Activity"
        self.activityDuration = activityDuration ?? duration
        self.activityStatus = status ?? activityStatus
        self.activityDueDate = activityDueDate ?? dueDate
        self.activityIsCurrent = isCurrent ?? activityIsCurrent
        self.routeApi = routeApi
        self.routeMode = routeMode
        self.routeParamName = routeParamName
        self.routeParamValue = routeParamValue
        self.webviewUrl = webviewUrl
        self.canMarkComplete = canMarkComplete
        self.markCompleteApi = markCompleteApi
        self.processApi = processApi
        self.moduleLocked = moduleLocked
        self.activityAvailable = activityAvailable
        self.availabilityMessage = availabilityMessage
        self.activityCompletion = activityCompletion
    }
}

struct CourseCompletion: Codable {
    let courseId: Int
    let completed: Bool
    let hasCriteria: Bool
    let timeCompleted: Int?
}

struct CourseActivitiesData: Codable {
    let courseId: Int
    let activities: [FlatActivity]
}

struct FlatActivity: Codable, Identifiable {
    let id: Int
    let courseId: Int?
    let name: String
    let type: String
    let section: Int?
    let isVisible: Bool
    let url: String?
}
