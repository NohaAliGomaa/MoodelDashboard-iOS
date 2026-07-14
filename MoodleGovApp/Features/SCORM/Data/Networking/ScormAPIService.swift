import Foundation

enum ScormAPIError: Error {
    case badURL
    case server(message: String)
    case decoding(Error)
    case transport(Error)
}

final class ScormAPIService {

    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    /// Used only to get the lesson/content_url metadata already used by the screen.
    func getLesson(token: String, cmid: Int) async throws -> ScormLessonResponse {
        let data = try await restGET(token: token, wsfunction: "local_mobileapi_get_lesson", query: ["cmid": String(cmid)])
        return try decode(ScormLessonResponse.self, from: data)
    }

    /// Reads the cm metadata so we can resolve the real scorm instance id from a course-module id.
    func getCourseModule(token: String, cmid: Int) async throws -> ScormCourseModuleResponse {
        let data = try await restGET(token: token, wsfunction: "core_course_get_course_module", query: ["cmid": String(cmid)])
        return try decode(ScormCourseModuleResponse.self, from: data)
    }

    /// Native SCORM resolver: returns real scorm.id and coursemodule.
    func getScormsByCourses(token: String, courseId: Int) async throws -> ScormsByCoursesResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorms_by_courses",
            query: ["courseids[0]": String(courseId)]
        )
        return try decode(ScormsByCoursesResponse.self, from: data)
    }

    /// Native SCORM access flags used by the entry screen.
    func getScormAccessInformation(token: String, scormId: Int) async throws -> ScormAccessInformationResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorm_access_information",
            query: ["scormid": String(scormId)]
        )
        return try decode(ScormAccessInformationResponse.self, from: data)
    }

    /// Native SCORM read: latest attempt count for the current user.
    func getScormAttemptCount(token: String, scormId: Int, userId: Int) async throws -> ScormAttemptCountResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorm_attempt_count",
            query: ["scormid": String(scormId), "userid": String(userId)]
        )
        return try decode(ScormAttemptCountResponse.self, from: data)
    }

    /// Native SCORM resolver: returns the playable SCO; prefer scormtype == sco.
    func getScormScoes(token: String, scormId: Int) async throws -> ScormScoesResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorm_scoes",
            query: ["scormid": String(scormId)]
        )
        return try decode(ScormScoesResponse.self, from: data)
    }

    /// Native SCORM launch: returns the real SCO launch URL, not local/mobileapi/scorm_player.php.
    func launchSco(token: String, scormId: Int, scoid: Int) async throws -> ScormLaunchResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_launch_sco",
            query: ["scormid": String(scormId), "scoid": String(scoid)]
        )
        return try decode(ScormLaunchResponse.self, from: data)
    }

    /// Native SCORM read: mod_scorm_get_scorm_user_data.
    func getScormUserData(token: String, scormId: Int, attempt: Int) async throws -> ScormUserDataResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorm_user_data",
            query: ["scormid": String(scormId), "attempt": String(attempt)]
        )
        return try decode(ScormUserDataResponse.self, from: data)
    }

    /// Native SCORM read: mod_scorm_get_scorm_sco_tracks. attempt=0 returns latest attempt in Moodle.
    func getScormSCOTracks(token: String, scoid: Int, userId: Int, attempt: Int = 0) async throws -> ScormScoTracksResponse {
        let data = try await restGET(
            token: token,
            wsfunction: "mod_scorm_get_scorm_sco_tracks",
            query: ["scoid": String(scoid), "userid": String(userId), "attempt": String(attempt)]
        )
        return try decode(ScormScoTracksResponse.self, from: data)
    }

    /// Mobile SCORM save: POST local/mobileapi/scorm_track.php (JSON body, not REST).
    /// This is the endpoint the mobile player uses on slide change / exit.
    /// Body: {"cmid": Int, "scoid": Int, "attempt": Int, "tracks": {"cmi.xxx": "value", ...}}
    /// Response: {"success": true, "scoid": 16, "attempt": 1}
    func saveScormTrack(token: String, cmid: Int, scoid: Int, attempt: Int, tracks: [String: String]) async throws -> ScormTrackSaveResponse {
        let payload: [String: Any] = [
            "cmid": cmid,
            "scoid": scoid,
            "attempt": attempt,
            "tracks": tracks
        ]
        let body = try JSONSerialization.data(withJSONObject: payload, options: [])

        var components = URLComponents(url: baseURL.appendingPathComponent("local/mobileapi/scorm_track.php"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "token", value: token)]
        guard let url = components?.url else { throw ScormAPIError.badURL }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (data, response) = try await performRequest(request)
        try Self.checkHTTPStatus(response)
        #if DEBUG
        print("🟡 [SCORM track] POST scorm_track.php: \(String(data: data, encoding: .utf8) ?? "<non-utf8>")")
        #endif
        return try decode(ScormTrackSaveResponse.self, from: data)
    }

    /// Legacy: Native SCORM write via mod_scorm_insert_scorm_tracks (REST). Superseded by
    /// saveScormTrack(...) above, which mirrors what the mobile player actually calls.
    func insertScormTracks(token: String, scoid: Int, attempt: Int, tracks: [String: String]) async throws -> ScormInsertTracksResponse {
        var body: [URLQueryItem] = [
            URLQueryItem(name: "wstoken", value: token),
            URLQueryItem(name: "wsfunction", value: "mod_scorm_insert_scorm_tracks"),
            URLQueryItem(name: "moodlewsrestformat", value: "json"),
            URLQueryItem(name: "scoid", value: String(scoid)),
            URLQueryItem(name: "attempt", value: String(attempt))
        ]

        for (index, pair) in tracks.enumerated() {
            body.append(URLQueryItem(name: "tracks[\(index)][element]", value: pair.key))
            body.append(URLQueryItem(name: "tracks[\(index)][value]", value: pair.value))
        }

        let data = try await restPOSTForm(body)
        return try decode(ScormInsertTracksResponse.self, from: data)
    }

    private func restGET(token: String, wsfunction: String, query: [String: String]) async throws -> Data {
        var components = URLComponents(url: baseURL.appendingPathComponent("webservice/rest/server.php"), resolvingAgainstBaseURL: false)
        var items = [
            URLQueryItem(name: "wstoken", value: token),
            URLQueryItem(name: "wsfunction", value: wsfunction),
            URLQueryItem(name: "moodlewsrestformat", value: "json")
        ]
        items.append(contentsOf: query.map { URLQueryItem(name: $0.key, value: $0.value) })
        components?.queryItems = items
        guard let url = components?.url else { throw ScormAPIError.badURL }

        let (data, response) = try await performRequest(URLRequest(url: url))
        try Self.checkHTTPStatus(response)
        #if DEBUG
        print("🟡 [SCORM native] GET \(wsfunction): \(String(data: data, encoding: .utf8) ?? "<non-utf8>")")
        #endif
        return data
    }

    private func restPOSTForm(_ body: [URLQueryItem]) async throws -> Data {
        let url = baseURL.appendingPathComponent("webservice/rest/server.php")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var components = URLComponents()
        components.queryItems = body
        request.httpBody = components.percentEncodedQuery?.data(using: .utf8)

        let (data, response) = try await performRequest(request)
        try Self.checkHTTPStatus(response)
        #if DEBUG
        print("🟡 [SCORM native] POST insert tracks: \(String(data: data, encoding: .utf8) ?? "<non-utf8>")")
        #endif
        return data
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do { return try JSONDecoder().decode(T.self, from: data) }
        catch {
            #if DEBUG
            print("🔴 [SCORM native] decode failed for \(T.self): \(error)")
            print("🔴 [SCORM native] raw: \(String(data: data, encoding: .utf8) ?? "<non-utf8>")")
            #endif
            throw ScormAPIError.decoding(error)
        }
    }

    private func performRequest(_ request: URLRequest) async throws -> (Data, URLResponse) {
        guard ConnectivityMonitor.shared.isOnline else {
            throw ScormAPIError.transport(URLError(.notConnectedToInternet))
        }
        do { return try await session.data(for: request) }
        catch { throw ScormAPIError.transport(error) }
    }

    private static func checkHTTPStatus(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { return }
        guard (200..<300).contains(http.statusCode) else { throw ScormAPIError.server(message: "HTTP \(http.statusCode)") }
    }
}
