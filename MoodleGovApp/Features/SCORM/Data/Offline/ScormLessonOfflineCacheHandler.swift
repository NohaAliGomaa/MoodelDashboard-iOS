import Foundation

/// Owns all SCORM-specific package and launch-shell caching.
final class ScormLessonOfflineCacheHandler: LessonOfflineCacheHandler {
    func canHandle(_ lesson: Lesson) -> Bool {
        ScormLessonClassifier.isScorm(lesson)
    }

    func cache(_ lesson: Lesson) {
        let remote = (lesson.contentUrl ?? lesson.launchUrl).flatMap(URL.init(string:))
        Task.detached {
            await OfflineWebContentStore.shared.cacheScormMediaFiles(
                cmid: lesson.cmid,
                title: lesson.activityTitle,
                remotePlayerURL: remote,
                mediaFiles: lesson.mediaFiles,
                scoLaunchPath: lesson.scormLaunchFilename,
                scormContentBaseURLString: lesson.scormContentBaseURL,
                scoid: 0,
                attempt: 0
            )
            await OfflineWebContentStore.shared.cacheScormPlayerShell(
                cmid: lesson.cmid,
                title: lesson.activityTitle,
                remotePlayerURL: remote ?? URL(string: "http://127.0.0.1/")!,
                packageURL: lesson.packageurl.flatMap(URL.init(string:)),
                scormLaunchHTMLURL: lesson.scormLaunchHTMLURL.flatMap(URL.init(string:)),
                scormLaunchFilename: lesson.scormLaunchFilename,
                scormContentBaseURL: lesson.scormContentBaseURL.flatMap(URL.init(string:)),
                scoLaunchPath: lesson.scormLaunchFilename,
                scoid: 0,
                attempt: 0
            )
        }
    }
}
