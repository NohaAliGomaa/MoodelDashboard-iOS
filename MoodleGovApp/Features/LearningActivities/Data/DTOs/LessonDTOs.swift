import Foundation

struct MobileLessonDTO: Decodable {
    let cmid: Int?
    let modname: String?
    let activityTitle: String?
    let activityType: String?
    let moduleNumber: Int?
    let moduleTitle: String?
    let lessonPosition: String?
    let durationSeconds: Int?
    let isLiveTraining: Bool?
    let isCompleted: Bool?
    let moduleProgressPercent: Int?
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
    let mediaFiles: [MobileLessonMediaFileDTO]?
    let resumePositionSeconds: Int?
    let instructorName: String?
    let instructorAvatarUrl: String?
    let instructorRole: String?
    let description: String?
    let tags: [String]?
    let learningObjectives: [String]?
    let hasPrevious: Bool?
    let previousCmid: Int?
    let hasNext: Bool?
    let nextCmid: Int?
    let nativeType: String?
    let native: RawJSONValue?
    let processApi: String?
    let routeMode: String?
    let routeApi: String?
    let canMarkComplete: FlexibleBool?
    let markCompleteApi: String?
    let activityCompletion: MobileActivityCompletionInfoDTO?
    enum CodingKeys: String, CodingKey {
        case cmid, modname, activityTitle = "activity_title", activityType = "activity_type", moduleNumber = "module_number", moduleTitle = "module_title", lessonPosition = "lesson_position"
        case durationSeconds = "duration_seconds", isLiveTraining = "is_live_training", isCompleted = "is_completed", moduleProgressPercent = "module_progress_percent"
        case fileAccessNote = "file_access_note", contentUrl = "content_url", mediaKind = "media_kind", videoUrl = "video_url", audioUrl = "audio_url", documentUrl = "document_url", imageUrl = "image_url", launchUrl = "launch_url"
        case packageurl, scormLaunchHTMLURL = "scorm_launch_html_url", scormLaunchFilename = "scorm_launch_filename", scormContentBaseURL = "scorm_content_base_url", mediaFiles = "media_files"
        case resumePositionSeconds = "resume_position_seconds", instructorName = "instructor_name", instructorAvatarUrl = "instructor_avatar_url"
        case instructorRole = "instructor_role", description, tags, learningObjectives = "learning_objectives", hasPrevious = "has_previous", previousCmid = "previous_cmid", hasNext = "has_next", nextCmid = "next_cmid"
        case nativeType = "native_type", native, processApi = "process_api", routeMode = "route_mode", routeApi = "route_api"
        case canMarkComplete = "can_mark_complete", markCompleteApi = "mark_complete_api"
        case activityCompletion = "activity_completion"
    }
}

struct MobileLessonMediaFileDTO: Decodable {
    let filename: String?
    let url: String?
    let mimetype: String?
    let mediaKind: String?
    let filesize: Int?
    enum CodingKeys: String, CodingKey {
        case filename, url, mimetype, mediaKind = "media_kind", filesize
    }
}

struct MobileGenericSuccessDTO: Decodable { let success: Bool?; let message: String? }

struct MobileActivityCompletionWarningDTO: Decodable {
    let item: String?
    let itemId: FlexibleInt?
    let warningCode: String?
    let message: String?

    enum CodingKeys: String, CodingKey {
        case item
        case itemId = "itemid"
        case warningCode = "warningcode"
        case message
    }
}

struct MobileActivityCompletionDTO: Decodable {
    let success: Bool?
    let status: Bool?
    let cmid: Int?
    let isCompleted: Bool?
    let moduleProgressPercent: Int?
    let courseProgressPercent: Int?
    let message: String?
    let warnings: [MobileActivityCompletionWarningDTO]?
    enum CodingKeys: String, CodingKey {
        case success, status, cmid, isCompleted = "is_completed", moduleProgressPercent = "module_progress_percent", courseProgressPercent = "course_progress_percent", message, warnings
    }
}

extension MobileLessonMediaFileDTO { func toDomain() -> LessonMediaFile { LessonMediaFile(filename: filename, url: url, mimetype: mimetype, mediaKind: mediaKind, filesize: filesize) } }

extension MobileLessonDTO {
    func toDomain() -> Lesson {
        Lesson(
            cmid: cmid ?? 0,
            modname: modname,
            activityTitle: activityTitle ?? "Lesson",
            activityType: activityType ?? "",
            moduleNumber: moduleNumber ?? 0,
            moduleTitle: moduleTitle ?? "",
            lessonPosition: lessonPosition ?? "",
            durationSeconds: durationSeconds ?? 0,
            isLiveTraining: isLiveTraining ?? false,
            isCompleted: isCompleted ?? false,
            moduleProgressPercent: moduleProgressPercent ?? 0,
            fileAccessNote: fileAccessNote,
            contentUrl: contentUrl,
            mediaKind: mediaKind,
            videoUrl: videoUrl,
            audioUrl: audioUrl,
            documentUrl: documentUrl,
            imageUrl: imageUrl,
            launchUrl: launchUrl,
            packageurl: packageurl,
            scormLaunchHTMLURL: scormLaunchHTMLURL,
            scormLaunchFilename: scormLaunchFilename,
            scormContentBaseURL: scormContentBaseURL,
            mediaFiles: (mediaFiles ?? []).map { $0.toDomain() },
            resumePositionSeconds: resumePositionSeconds ?? 0,
            instructorName: instructorName ?? "",
            instructorAvatarUrl: instructorAvatarUrl,
            instructorRole: instructorRole,
            description: description,
            tags: tags ?? [],
            learningObjectives: learningObjectives ?? [],
            hasPrevious: hasPrevious ?? false,
            previousCmid: previousCmid,
            hasNext: hasNext ?? false,
            nextCmid: nextCmid,
            nativeType: nativeType,
            nativePayload: native?.jsonString,
            processApi: processApi,
            routeMode: routeMode,
            routeApi: routeApi,
            canMarkComplete: canMarkComplete?.value ?? false,
            markCompleteApi: markCompleteApi,
            activityCompletion: activityCompletion
        )
    }
}

extension MobileActivityCompletionDTO {
    func toDomain(fallbackCmid: Int, fallbackCompleted: Bool) -> ActivityCompletionResult {
        ActivityCompletionResult(
            success: success ?? false,
            status: status,
            cmid: cmid ?? fallbackCmid,
            isCompleted: isCompleted ?? fallbackCompleted,
            moduleProgressPercent: moduleProgressPercent ?? 0,
            courseProgressPercent: courseProgressPercent ?? 0,
            message: message,
            warnings: (warnings ?? []).map {
                ActivityCompletionWarning(
                    item: $0.item,
                    itemId: $0.itemId?.value,
                    warningCode: $0.warningCode,
                    message: $0.message
                )
            }
        )
    }
}
