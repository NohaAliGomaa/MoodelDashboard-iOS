import Foundation

/// Delegates lesson caching to the first registered feature handler.
/// Registration happens in the app composition root, keeping Core generic.
final class LessonOfflineCachePipeline: LessonOfflineCaching {
    private let handlers: [LessonOfflineCacheHandler]

    init(handlers: [LessonOfflineCacheHandler]) {
        self.handlers = handlers
    }

    func cache(_ lesson: Lesson) {
        guard let handler = handlers.first(where: { $0.canHandle(lesson) }) else { return }
        handler.cache(lesson)
    }
}
