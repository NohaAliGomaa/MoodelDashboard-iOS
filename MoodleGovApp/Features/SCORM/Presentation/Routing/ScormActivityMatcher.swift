import Foundation

/// Presentation-facing adapter for the SCORM domain classifier.
enum ScormActivityMatcher {
    static func isScorm(_ lesson: Lesson?) -> Bool {
        ScormLessonClassifier.isScorm(lesson)
    }
}
