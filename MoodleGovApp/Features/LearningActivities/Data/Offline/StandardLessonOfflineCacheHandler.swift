import Foundation

/// Caches ordinary URL-backed lesson content. Package-based activities are
/// claimed by their own feature handler before this fallback is evaluated.
final class StandardLessonOfflineCacheHandler: LessonOfflineCacheHandler {
    func canHandle(_ lesson: Lesson) -> Bool {
        let route = (lesson.routeMode ?? lesson.nativeType ?? lesson.modname ?? lesson.activityType)
            .lowercased()
        return !route.contains("forum")
    }

    func cache(_ lesson: Lesson) {
        guard let remote = (lesson.contentUrl ?? lesson.launchUrl).flatMap(URL.init(string:)) else {
            return
        }
        Task.detached {
            await OfflineWebContentStore.shared.cacheActivity(remoteURL: remote)
        }
    }
}
