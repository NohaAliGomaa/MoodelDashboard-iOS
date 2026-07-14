import Foundation

struct MobileCourseOverviewDTO: Decodable {
    let courseStatus: String?
    let courseTitle: String?
    let instructorName: String?
    let instructorAvatarUrl: String?
    let startDate: FlexibleInt?
    let endDate: FlexibleInt?
    let hasCertificate: FlexibleBool?
    let courseProgress: Int?
    let courseImage: String?
    let nextAssignmentName: String?
    let nextAssignmentDue: FlexibleInt?
    let modulesCount: Int?
    let modules: [MobileModuleDTO]?
    let resources: [MobileResourceDTO]?
    enum CodingKeys: String, CodingKey {
        case courseStatus = "course_status", courseTitle = "course_title", instructorName = "instructor_name", instructorAvatarUrl = "instructor_avatar_url"
        case startDate = "start_date", endDate = "end_date", hasCertificate = "has_certificate", courseProgress = "course_progress", courseImage = "course_image"
        case nextAssignmentName = "next_assignment_name", nextAssignmentDue = "next_assignment_due", modulesCount = "modules_count", modules, resources
    }
}

struct MobileModuleDTO: Decodable {
    let moduleId: Int?
    let moduleNumber: Int?
    let moduleTitle: String?
    let moduleDescription: String?
    let moduleStatus: String?
    let moduleProgress: Int?
    let moduleLocked: FlexibleBool?
    let availabilityMessage: String?
    let moduleActivitiesCount: Int?
    let activities: [MobileModuleActivityDTO]?
    enum CodingKeys: String, CodingKey {
        case moduleId = "module_id", moduleTitle = "module_title", moduleDescription = "module_description", moduleStatus = "module_status", moduleProgress = "module_progress"
        case moduleLocked = "module_locked", availabilityMessage = "availability_message", moduleActivitiesCount = "module_activities_count", activities, moduleNumber = "module_number"
    }
}

struct MobileActivityCompletionCriterionDTO: Codable {
    let key: String?
    let label: String?
    let type: String?
    let prefix: String?
    let status: FlexibleInt?
    let met: FlexibleBool?
}

struct MobileActivityCompletionInfoDTO: Codable {
    let hasCompletion: FlexibleBool?
    let tracking: String?
    let state: FlexibleInt?
    let stateLabel: String?
    let isComplete: FlexibleBool?
    let isFailed: FlexibleBool?
    let isIncomplete: FlexibleBool?
    let criteriaHeading: String?
    let criteria: [MobileActivityCompletionCriterionDTO]?

    enum CodingKeys: String, CodingKey {
        case hasCompletion = "has_completion"
        case tracking
        case state
        case stateLabel = "state_label"
        case isComplete = "is_complete"
        case isFailed = "is_failed"
        case isIncomplete = "is_incomplete"
        case criteriaHeading = "criteria_heading"
        case criteria
    }
}

struct MobileModuleActivityDTO: Decodable {
    let activityTitle: String?
    let activityType: String?
    let activityDuration: String?
    let activityStatus: String?
    let activityDueDate: FlexibleInt?
    let cmid: Int?
    let modname: String?
    let assignid: Int?
    let assignId: Int?
    let activityIsCurrent: FlexibleBool?
    let routeApi: String?
    let routeMode: String?
    let routeParamName: String?
    let routeParamValue: FlexibleInt?
    let webviewUrl: String?
    let canMarkComplete: FlexibleBool?
    let markCompleteApi: String?
    let processApi: String?
    let moduleLocked: FlexibleBool?
    let activityAvailable: FlexibleBool?
    let availabilityMessage: String?
    let activityCompletion: MobileActivityCompletionInfoDTO?
    enum CodingKeys: String, CodingKey {
        case activityTitle = "activity_title", activityType = "activity_type", activityDuration = "activity_duration", activityStatus = "activity_status"
        case activityDueDate = "activity_due_date", cmid, modname, assignid, assignId = "assign_id", activityIsCurrent = "activity_is_current"
        case routeApi = "route_api", routeMode = "route_mode", routeParamName = "route_param_name", routeParamValue = "route_param_value"
        case webviewUrl = "webview_url", canMarkComplete = "can_mark_complete", markCompleteApi = "mark_complete_api", processApi = "process_api"
        case moduleLocked = "module_locked", activityAvailable = "activity_available", availabilityMessage = "availability_message"
        case activityCompletion = "activity_completion"
    }
}

struct MobileCourseResourcesDTO: Decodable {
    let courseTitle: String?
    let instructorName: String?
    let totalResourcesCount: Int?
    let resourceGroups: [MobileResourceGroupDTO]?
    enum CodingKeys: String, CodingKey { case courseTitle = "course_title", instructorName = "instructor_name", totalResourcesCount = "total_resources_count", resourceGroups = "resource_groups" }
}

struct MobileResourceGroupDTO: Decodable {
    let groupName: String?
    let filesCount: Int?
    let files: [MobileResourceDTO]?
    enum CodingKeys: String, CodingKey { case groupName = "group_name", filesCount = "files_count", files }
}

struct MobileResourceDTO: Decodable {
    let resourceName: String?
    let resourceType: String?
    let resourceUrl: String?
    let name: String?
    let type: String?
    let sizeMB: Double?
    let fileName: String?
    let fileUrl: String?
    let filename: String?
    let url: String?
    let filesize: Int?
    enum CodingKeys: String, CodingKey {
        case resourceName = "resource_name", resourceType = "resource_type", resourceUrl = "resource_url"
        case name, type, sizeMB = "size_mb"
        case fileName = "file_name", fileUrl = "file_url", filename, url, filesize
    }
}

struct MobileCalendarEventsDTO: Decodable { let totalCount: Int?; let events: [MobileEventDTO]?; enum CodingKeys: String, CodingKey { case totalCount = "total_count", events } }

struct MobileLibraryDTO: Decodable { let totalResourcesCount: Int?; let courses: [MobileLibraryCourseDTO]?; enum CodingKeys: String, CodingKey { case totalResourcesCount = "total_resources_count", courses } }

struct MobileLibraryCourseDTO: Decodable { let courseId: Int?; let courseName: String?; let courseImage: String?; let resources: [MobileResourceDTO]?; enum CodingKeys: String, CodingKey { case courseId = "course_id", courseName = "course_name", courseImage = "course_image", resources } }

extension MobileResourceDTO {
    func toDomain(courseId: Int? = nil) -> CourseResource {
        CourseResource(
            resourceName: resourceName ?? name ?? fileName ?? filename ?? "Resource",
            resourceType: resourceType ?? type,
            resourceUrl: resourceUrl ?? fileUrl ?? url,
            sizeMB: sizeMB,
            courseModuleId: nil,
            courseId: courseId,
            section: nil,
            fileName: fileName ?? filename ?? name ?? resourceName,
            mimeType: nil,
            fileSize: filesize
        )
    }
}

extension MobileActivityCompletionCriterionDTO {
    func toDomain(index: Int) -> ActivityCompletionCriterion {
        let resolvedKey = key?.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedLabel = label?.trimmingCharacters(in: .whitespacesAndNewlines)

        return ActivityCompletionCriterion(
            key: (resolvedKey?.isEmpty == false) ? resolvedKey! : "criterion_\(index)",
            label: (resolvedLabel?.isEmpty == false) ? resolvedLabel! : "",
            type: type ?? (met?.value == true ? "done" : "todo"),
            prefix: prefix ?? "",
            status: status?.value ?? (met?.value == true ? 1 : 0),
            met: met?.value ?? (status?.value == 1)
        )
    }
}

extension MobileActivityCompletionInfoDTO {
    func toDomain() -> ActivityCompletionInfo {
        ActivityCompletionInfo(
            hasCompletion: hasCompletion?.value ?? false,
            tracking: tracking ?? "",
            state: state?.value ?? 0,
            stateLabel: stateLabel ?? "",
            isComplete: isComplete?.value ?? false,
            isFailed: isFailed?.value ?? false,
            isIncomplete: isIncomplete?.value ?? !(isComplete?.value ?? false),
            criteriaHeading: criteriaHeading ?? "",
            criteria: (criteria ?? []).enumerated().map { index, criterion in
                criterion.toDomain(index: index)
            }
        )
    }
}

extension MobileModuleActivityDTO {
    func toDomain() -> ModuleActivity {
        ModuleActivity(
            cmid: cmid,
            modname: modname,
            assignid: assignId ?? assignid,
            activityTitle: activityTitle ?? "Activity",
            activityType: activityType ?? "activity",
            activityDuration: activityDuration,
            activityStatus: activityStatus ?? "not_started",
            activityDueDate: activityDueDate?.value,
            activityIsCurrent: activityIsCurrent?.value ?? false,
            routeApi: routeApi,
            routeMode: routeMode,
            routeParamName: routeParamName,
            routeParamValue: routeParamValue?.value,
            webviewUrl: webviewUrl,
            canMarkComplete: canMarkComplete?.value ?? false,
            markCompleteApi: markCompleteApi,
            processApi: processApi,
            moduleLocked: moduleLocked?.value ?? false,
            activityAvailable: activityAvailable?.value ?? true,
            availabilityMessage: availabilityMessage,
            activityCompletion: activityCompletion?.toDomain()
        )
    }
}

extension MobileModuleDTO { func toDomain() -> CourseModule { CourseModule(moduleId: moduleId ?? 0, moduleNumber: moduleNumber ?? 0, moduleTitle: moduleTitle ?? "Module", moduleDescription: moduleDescription, moduleStatus: moduleStatus ?? "not_started", moduleProgress: moduleProgress ?? 0, moduleLocked: moduleLocked?.value ?? false, availabilityMessage: availabilityMessage, moduleActivitiesCount: moduleActivitiesCount ?? (activities?.count ?? 0), activities: (activities ?? []).map{$0.toDomain()}) } }

extension MobileCourseOverviewDTO { func toDomain(courseId: Int) -> CourseOverview { CourseOverview(courseStatus: courseStatus ?? "", courseTitle: courseTitle ?? "Course", instructorName: instructorName ?? "", instructorAvatarUrl: instructorAvatarUrl, startDate: startDate?.value, endDate: endDate?.value, hasCertificate: hasCertificate?.value ?? false, courseProgress: courseProgress ?? 0, courseImage: courseImage, nextAssignmentName: nextAssignmentName, nextAssignmentDue: nextAssignmentDue?.value, modulesCount: modulesCount ?? (modules?.count ?? 0), modules: (modules ?? []).map{$0.toDomain()}, resources: (resources ?? []).map{$0.toDomain(courseId: courseId)}) } }

extension MobileCourseResourcesDTO { func toDomain() -> CourseResourcesScreenData { CourseResourcesScreenData(courseTitle: courseTitle ?? "Course", instructorName: instructorName ?? "", totalResourcesCount: totalResourcesCount ?? 0, groups: (resourceGroups ?? []).map{CourseResourceGroup(groupName: $0.groupName ?? "Resources", filesCount: $0.filesCount ?? ($0.files?.count ?? 0), files: ($0.files ?? []).map{$0.toDomain()})}) } }

extension MobileLibraryCourseDTO { func toDomain() -> LibraryCourse { LibraryCourse(id: courseId ?? 0, courseName: courseName ?? "Course", courseImage: courseImage, resources: (resources ?? []).map{$0.toDomain(courseId: courseId)}) } }

extension MobileLibraryDTO { func toDomain() -> LibraryData { LibraryData(totalResourcesCount: totalResourcesCount ?? 0, courses: (courses ?? []).map{$0.toDomain()}) } }
