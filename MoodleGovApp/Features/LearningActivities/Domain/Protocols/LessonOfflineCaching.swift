import Foundation

/// Optional post-fetch cache hook for lesson content.
/// The API layer invokes this abstraction without knowing which feature owns
/// a lesson's offline format.
protocol LessonOfflineCaching {
    func cache(_ lesson: Lesson)
}

protocol LessonOfflineCacheHandler {
    func canHandle(_ lesson: Lesson) -> Bool
    func cache(_ lesson: Lesson)
}
