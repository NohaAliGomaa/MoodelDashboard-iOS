import Foundation

/// Central SCORM classification rule shared by routing and offline caching.
/// Keeping it here prevents each screen from inventing its own string checks.
enum ScormLessonClassifier {
    static func isScorm(_ lesson: Lesson?) -> Bool {
        guard let lesson else { return false }
        let values = [
            lesson.routeMode,
            lesson.nativeType,
            lesson.modname,
            lesson.activityType,
            lesson.mediaKind
        ]
        return values.contains { ($0 ?? "").lowercased().contains("scorm") }
    }
}
