import Foundation

struct ScormNativeSession: Codable {
    let contentURL: URL
    let scormId: Int?
    let scoid: Int
    let attempt: Int
    var initialTracks: [String: String]

    // Data for the native entry screen, resolved from mod_scorm_* endpoints.
    var title: String? = nil
    var attemptsMade: Int = 0
    var maxAttempts: Int = 0
    var maxGrade: Double? = nil
    var gradingMethod: Int? = nil
    var canSaveTrack: Bool = true
    var canViewScores: Bool = true
    var canPreview: Bool = true
    var canStartNewAttempt: Bool = true

    /// Remote SCORM launch/content URL resolved from get_lesson before any
    /// local/offline changes. This is saved explicitly so offline reopen and
    /// future sync logic still know the original SCORM URL.
    var remoteContentURLString: String? = nil

    /// Optional package URL metadata returned by mod_scorm_get_scorms_by_courses.
    /// This is metadata only; progress still saves through scorm_track.php +
    /// mod_scorm_insert_scorm_tracks.
    var packageURLString: String? = nil
    var scormLaunchHTMLURLString: String? = nil
    var scormLaunchFilename: String? = nil
    var scormContentBaseURLString: String? = nil

    /// True when this session was reconstructed from the on-device offline
    /// cache (no live network round-trip), so the UI can show a
    /// "showing your saved progress" indicator instead of pretending the
    /// data is fresh from the server.
    var servedFromCache: Bool = false

    /// When this snapshot was last written to the offline cache. Set only
    /// on cached sessions; nil for a session that just came back live.
    var cachedAt: Date? = nil

    var currentGradeLabel: String {
        let raw = initialTracks["cmi.core.score.raw"] ?? initialTracks["cmi.score.raw"] ?? initialTracks["score_raw"] ?? ""
        guard let value = Double(raw.trimmingCharacters(in: .whitespacesAndNewlines)) else { return "0%" }
        if let maxGrade, maxGrade > 0 { return "\(Int(round((value / maxGrade) * 100)))%" }
        return "\(Int(round(value)))%"
    }

    var maxAttemptsLabel: String {
        maxAttempts > 0 ? String(maxAttempts) : String(localized: "Unlimited")
    }

    var gradingMethodLabel: String {
        switch gradingMethod {
        case 1: return String(localized: "Highest attempt")
        case 2: return String(localized: "Average attempts")
        case 3: return String(localized: "First attempt")
        case 4: return String(localized: "Last attempt")
        default: return String(localized: "Highest attempt")
        }
    }

    var hasProgress: Bool {
        let suspend = initialTracks["cmi.suspend_data"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let location = initialTracks["cmi.core.lesson_location"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let status = initialTracks["cmi.core.lesson_status"]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !suspend.isEmpty || !location.isEmpty || ["incomplete", "completed", "passed", "failed"].contains(status.lowercased())
    }

    func replacingContentURL(_ url: URL) -> ScormNativeSession {
        var copy = ScormNativeSession(contentURL: url, scormId: scormId, scoid: scoid, attempt: attempt, initialTracks: initialTracks)
        copy.title = title
        copy.attemptsMade = attemptsMade
        copy.maxAttempts = maxAttempts
        copy.maxGrade = maxGrade
        copy.gradingMethod = gradingMethod
        copy.canSaveTrack = canSaveTrack
        copy.canViewScores = canViewScores
        copy.canPreview = canPreview
        copy.canStartNewAttempt = canStartNewAttempt
        copy.remoteContentURLString = remoteContentURLString
        copy.packageURLString = packageURLString
        copy.scormLaunchHTMLURLString = scormLaunchHTMLURLString
        copy.scormLaunchFilename = scormLaunchFilename
        copy.scormContentBaseURLString = scormContentBaseURLString
        copy.servedFromCache = servedFromCache
        copy.cachedAt = cachedAt
        return copy
    }
}
