import Foundation

// MARK: - Lesson

struct Lesson: Codable, Identifiable {
    var id: Int { cmid }
    let cmid: Int
    let modname: String?
    let activityTitle: String
    let activityType: String
    let moduleNumber: Int
    let moduleTitle: String
    let lessonPosition: String
    let durationSeconds: Int
    let isLiveTraining: Bool
    let isCompleted: Bool
    let moduleProgressPercent: Int
    let fileAccessNote: String?
    let contentUrl: String?
    let mediaKind: String?
    let videoUrl: String?
    let audioUrl: String?
    let documentUrl: String?
    let imageUrl: String?
    let launchUrl: String?
    let packageurl: String?
    let scormLaunchHTMLURL: String?
    let scormLaunchFilename: String?
    let scormContentBaseURL: String?
    let mediaFiles: [LessonMediaFile]
    let resumePositionSeconds: Int
    let instructorName: String
    let instructorAvatarUrl: String?
    let instructorRole: String?
    let description: String?
    let tags: [String]
    let learningObjectives: [String]
    let hasPrevious: Bool
    let previousCmid: Int?
    let hasNext: Bool
    let nextCmid: Int?
    let nativeType: String?
    let nativePayload: String?
    let processApi: String?
    let routeMode: String?
    let routeApi: String?
    let canMarkComplete: Bool
    let markCompleteApi: String?
    let activityCompletion: MobileActivityCompletionInfoDTO?
}

extension Lesson {
    var resolvedNativeKind: String {
        (nativeType ?? modname ?? routeMode ?? activityType).lowercased().replacingOccurrences(of: "native_", with: "")
    }

    var shouldRenderNative: Bool {
        guard let payload = nativePayload?.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
        return !payload.isEmpty
    }
}
