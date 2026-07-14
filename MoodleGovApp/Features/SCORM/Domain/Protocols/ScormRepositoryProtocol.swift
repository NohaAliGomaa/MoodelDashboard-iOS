import Foundation

/// The only repository contract exposed by the SCORM feature to its view models.
/// Implementation details such as offline packages, score IDs, queues, and sync
/// remain inside `Features/SCORM/Data`.
protocol ScormRepositoryProtocol {
    func prepareNativeSession(
        cmid: Int,
        courseId: Int?,
        fallbackContentURL: String?
    ) async -> ScormResult<ScormNativeSession>

    func allocateLocalAttempt(
        cmid: Int,
        session: ScormNativeSession
    ) async -> ScormResult<ScormNativeSession>

    func saveNativeTracks(
        cmid: Int,
        scoid: Int,
        attempt: Int,
        tracks: [String: String]
    ) async -> ScormResult<Void>
}
