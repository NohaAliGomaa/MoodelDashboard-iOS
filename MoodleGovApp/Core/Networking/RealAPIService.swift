import Foundation
import Security

final class RealAPIService: APIServiceProtocol {
    private let baseURL: String
    private let session: URLSession
    let tokenManager: KeychainManager
    private let connectivity: ConnectivityMonitor
    private let readCache: ReadCache
    private let writeQueue: WriteQueue
    private let pendingWriteMatcher: (PendingWrite) -> Bool
    private let lessonOfflineCache: LessonOfflineCaching?

    private class TLSDelegate: NSObject, URLSessionDelegate {
        func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
            guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
                  let trust = challenge.protectionSpace.serverTrust else {
                completionHandler(.performDefaultHandling, nil); return
            }
            var error: CFError?
            SecTrustEvaluateWithError(trust, &error) ? completionHandler(.useCredential, URLCredential(trust: trust)) : completionHandler(.cancelAuthenticationChallenge, nil)
        }
    }

    init(
        tokenManager: KeychainManager = .shared,
        connectivity: ConnectivityMonitor = .shared,
        readCache: ReadCache = .shared,
        writeQueue: WriteQueue = .shared,
        pendingWriteMatcher: @escaping (PendingWrite) -> Bool = { _ in true },
        lessonOfflineCache: LessonOfflineCaching? = nil
    ) {
        self.tokenManager = tokenManager
        self.baseURL = NetworkConfig.baseURL
        self.connectivity = connectivity
        self.readCache = readCache
        self.writeQueue = writeQueue
        self.pendingWriteMatcher = pendingWriteMatcher
        self.lessonOfflineCache = lessonOfflineCache
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = NetworkConfig.readTimeout
        config.timeoutIntervalForResource = NetworkConfig.connectTimeout
        self.session = URLSession(configuration: config, delegate: TLSDelegate(), delegateQueue: nil)
    }

    private func restRead<T: Decodable>(wsfunction: String, params: [String: String] = [:], method: String = "GET") async -> AppResult<T> {
        guard let token = tokenManager.getToken() ?? NetworkConfig.webserviceToken else { return .failure(.configurationError("Missing Moodle token.")) }
        guard var c = URLComponents(string: baseURL) else { return .failure(.networkError("Invalid base URL")) }
        c.path = NetworkConfig.moodleRestPath
        var all = params
        all["wstoken"] = token
        all["wsfunction"] = wsfunction
        all["moodlewsrestformat"] = "json"
        if let appLanguage = UserDefaults.standard.string(forKey: "selected_language")
            ?? UserDefaults.standard.string(forKey: "pending_api_language") {
            all["moodlewssettinglang"] = appLanguage == "ar" ? "ar" : "en"
        }

        var req: URLRequest
        if method == "GET" {
            c.queryItems = all.map { URLQueryItem(name: $0.key, value: $0.value) }
            guard let url = c.url else { return .failure(.networkError("Invalid URL")) }
            req = URLRequest(url: url)
            req.httpMethod = "GET"
        } else {
            guard let url = c.url else { return .failure(.networkError("Invalid URL")) }
            req = URLRequest(url: url)
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = all.map { "\($0.key.urlEncoded)=\($0.value.urlEncoded)" }.joined(separator: "&").data(using: .utf8)
        }
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        return await executeCacheableRequest(req, wsfunction: wsfunction, params: params)
    }

    private func restWrite<T: Decodable>(
        wsfunction: String,
        params: [String: String],
        label: String,
        method: String = "POST",
        queueWhenOffline: Bool = true,
        decodeAs: T.Type = T.self
    ) async -> AppResult<T> {
        guard let token = tokenManager.getToken() ?? NetworkConfig.webserviceToken else { return .failure(.configurationError("Missing Moodle token.")) }
        if !connectivity.isOnline {
            guard queueWhenOffline else {
                return .failure(.networkError(URLError(.notConnectedToInternet).localizedDescription))
            }
            var queuedParams = params
            queuedParams["_http_method"] = method
            queuedParams["_offline_created_at"] = "\(Date().timeIntervalSince1970)"
            if wsfunction == "local_mobileapi_mark_activity_complete" {
                queuedParams["_offline_progress"] = (params["completed"] == "1") ? "100" : "0"
                queuedParams["_offline_completed"] = params["completed"] ?? "0"
            }
            writeQueue.enqueue(wsfunction: wsfunction, params: queuedParams, label: label)
            return decodeOfflineSuccess(T.self)
        }
        guard var c = URLComponents(string: baseURL) else { return .failure(.networkError("Invalid base URL")) }
        c.path = NetworkConfig.moodleRestPath
        var all = params
        all["wstoken"] = token
        all["wsfunction"] = wsfunction
        all["moodlewsrestformat"] = "json"
        if let appLanguage = UserDefaults.standard.string(forKey: "selected_language")
            ?? UserDefaults.standard.string(forKey: "pending_api_language") {
            all["moodlewssettinglang"] = appLanguage == "ar" ? "ar" : "en"
        }
        var req: URLRequest
        if method == "GET" {
            c.queryItems = all.map { URLQueryItem(name: $0.key, value: $0.value) }
            guard let url = c.url else { return .failure(.networkError("Invalid URL")) }
            req = URLRequest(url: url); req.httpMethod = "GET"
        } else {
            guard let url = c.url else { return .failure(.networkError("Invalid URL")) }
            req = URLRequest(url: url); req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = all.map { "\($0.key.urlEncoded)=\($0.value.urlEncoded)" }.joined(separator: "&").data(using: .utf8)
        }
        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return .failure(.networkError("Invalid response")) }
            if let mErr = try? JSONDecoder().decode(MoodleError.self, from: data), mErr.exception != nil || mErr.errorcode != nil {
                return .failure(.moodleError(mErr.message ?? mErr.errorcode ?? "Moodle error"))
            }
            return decode(data)
        } catch {
            guard queueWhenOffline else {
                return .failure(.networkError(error.localizedDescription))
            }
            var queuedParams = params
            queuedParams["_http_method"] = method
            queuedParams["_offline_created_at"] = "\(Date().timeIntervalSince1970)"
            if wsfunction == "local_mobileapi_mark_activity_complete" {
                queuedParams["_offline_progress"] = (params["completed"] == "1") ? "100" : "0"
                queuedParams["_offline_completed"] = params["completed"] ?? "0"
            }
            writeQueue.enqueue(wsfunction: wsfunction, params: queuedParams, label: label)
            return decodeOfflineSuccess(T.self)
        }
    }

    private func executeCacheableRequest<T: Decodable>(_ req: URLRequest, wsfunction: String, params: [String: String]) async -> AppResult<T> {
        guard connectivity.isOnline else {
            return await fallbackToCacheOrFail(
                .networkError(URLError(.notConnectedToInternet).localizedDescription),
                wsfunction: wsfunction,
                params: params
            )
        }

        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse else { return await fallbackToCacheOrFail(.networkError("Invalid response"), wsfunction: wsfunction, params: params) }
            guard (200...299).contains(http.statusCode) else { return .failure(http.statusCode == 401 ? .unauthorized : .serverError(http.statusCode)) }
            readCache.save(rawData: data, wsfunction: wsfunction, params: params)
            return decode(data)
        } catch {
            return await fallbackToCacheOrFail(.networkError(error.localizedDescription), wsfunction: wsfunction, params: params)
        }
    }

    private func fallbackToCacheOrFail<T: Decodable>(_ originalError: AppError, wsfunction: String, params: [String: String]) async -> AppResult<T> {
        guard let cached = readCache.load(wsfunction: wsfunction, params: params) else { return .failure(originalError) }
        return decode(cached.data)
    }

    private func decode<T: Decodable>(_ data: Data) -> AppResult<T> {
        if let mErr = try? JSONDecoder().decode(MoodleError.self, from: data), mErr.exception != nil || mErr.errorcode != nil {
            return .failure(.moodleError(mErr.message ?? mErr.errorcode ?? "Moodle error"))
        }
        do { return .success(try JSONDecoder().decode(T.self, from: data)) }
        catch {
            #if DEBUG
            print("[RealAPIService] Decode failed for \(T.self): \(error)")
            print(String(data: data, encoding: .utf8)?.prefix(800) ?? "")
            #endif
            return .failure(.decodingError)
        }
    }

    private func decodeOfflineSuccess<T: Decodable>(_ type: T.Type) -> AppResult<T> {
        if T.self == MobileGenericSuccessDTO.self, let value = MobileGenericSuccessDTO(success: true, message: String(localized: "Saved offline. It will sync when back online.")) as? T { return .success(value) }
        if T.self == MobileActivityCompletionDTO.self, let value = MobileActivityCompletionDTO(success: true, status: true, cmid: nil, isCompleted: true, moduleProgressPercent: 100, courseProgressPercent: 0, message: String(localized: "Saved offline. It will sync when back online."), warnings: nil) as? T { return .success(value) }
        if T.self == MobileSubmitAssignmentDTO.self, let value = MobileSubmitAssignmentDTO(success: true, submitted: true, submissionId: nil, submissionStatus: "queued", message: String(localized: "Saved offline. It will sync when back online."), assignid: nil, assignmentTitle: nil, courseName: nil, timeRemainingSeconds: nil, deadlineTimestamp: nil, deadlineDisplay: nil, maxFileSizeMB: nil, acceptedExtensions: nil, requirements: nil, submissionTypes: nil, existingDraft: nil) as? T { return .success(value) }
        return .failure(.networkError("Saved offline. It will sync when back online."))
    }

    var pendingSyncCount: Int { writeQueue.pendingCount }

    @discardableResult
    func flushPendingWrites() async -> Int {
        guard connectivity.isOnline else { return 0 }
        // Feature-owned queue entries are excluded by the matcher injected at
        // the app composition root. The API client remains format-agnostic.
        return await writeQueue.flush(matching: pendingWriteMatcher) { [weak self] item in
            guard let self,
                  let token = self.tokenManager.getToken() ?? NetworkConfig.webserviceToken,
                  var c = URLComponents(string: self.baseURL) else { return false }
            c.path = NetworkConfig.moodleRestPath
            guard let url = c.url else { return false }

            var fields = item.params
            let method = (fields.removeValue(forKey: "_http_method") ?? "POST").uppercased()
            _ = fields.removeValue(forKey: "_offline_created_at")

            // Conflict-safe sync for lesson/activity completion.
            // Before replaying an offline completion write, fetch the latest server lesson state.
            // Completed / higher progress on server wins; offline completed / higher progress wins only
            // when it is ahead, so an older queued write can never overwrite newer web progress.
            if item.wsfunction == "local_mobileapi_mark_activity_complete",
               let cmidText = fields["cmid"],
               let cmid = Int(cmidText) {
                guard let shouldSkip = await self.shouldSkipOfflineActivitySync(cmid: cmid, queuedFields: fields, token: token) else {
                    return false
                }
                if shouldSkip { return true }
            }

            fields.removeValue(forKey: "_offline_progress")
            fields.removeValue(forKey: "_offline_completed")
            fields["wstoken"] = token
            fields["wsfunction"] = item.wsfunction
            fields["moodlewsrestformat"] = "json"
            if let appLanguage = UserDefaults.standard.string(forKey: "selected_language")
                ?? UserDefaults.standard.string(forKey: "pending_api_language") {
                fields["moodlewssettinglang"] = appLanguage == "ar" ? "ar" : "en"
            }

            var req: URLRequest
            if method == "GET" {
                var getComponents = c
                getComponents.queryItems = fields.map { URLQueryItem(name: $0.key, value: $0.value) }
                guard let getURL = getComponents.url else { return false }
                req = URLRequest(url: getURL)
                req.httpMethod = "GET"
            } else {
                req = URLRequest(url: url)
                req.httpMethod = "POST"
                req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
                req.httpBody = fields.map { "\($0.key.urlEncoded)=\($0.value.urlEncoded)" }.joined(separator: "&").data(using: .utf8)
            }
            do {
                let (data, response) = try await self.session.data(for: req)
                guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return false }
                if let mErr = try? JSONDecoder().decode(MoodleError.self, from: data), mErr.exception != nil || mErr.errorcode != nil { return true }
                return true
            } catch { return false }
        }
    }

    /// Returns true when the queued offline write should be skipped/dequeued because the server
    /// already has equal or newer progress. Returns false when the offline write is still ahead.
    /// Returns nil when the latest server state could not be read, so the queue should pause/retry.
    private func shouldSkipOfflineActivitySync(cmid: Int, queuedFields: [String: String], token: String) async -> Bool? {
        guard var c = URLComponents(string: baseURL) else { return nil }
        c.path = NetworkConfig.moodleRestPath
        c.queryItems = [
            URLQueryItem(name: "wstoken", value: token),
            URLQueryItem(name: "wsfunction", value: "local_mobileapi_get_lesson"),
            URLQueryItem(name: "moodlewsrestformat", value: "json"),
            URLQueryItem(name: "cmid", value: "\(cmid)")
        ]
        if let appLanguage = UserDefaults.standard.string(forKey: "selected_language")
            ?? UserDefaults.standard.string(forKey: "pending_api_language") {
            c.queryItems?.append(URLQueryItem(name: "moodlewssettinglang", value: appLanguage == "ar" ? "ar" : "en"))
        }
        guard let url = c.url else { return nil }

        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return nil }
            if let mErr = try? JSONDecoder().decode(MoodleError.self, from: data), mErr.exception != nil || mErr.errorcode != nil { return nil }
            let latest = try JSONDecoder().decode(MobileLessonDTO.self, from: data).toDomain()
            let serverProgress = min(max(latest.moduleProgressPercent, 0), 100)
            let offlineProgress = Int(queuedFields["_offline_progress"] ?? "0") ?? 0
            let serverCompleted = latest.isCompleted || serverProgress >= 100
            let offlineCompleted = (queuedFields["_offline_completed"] ?? queuedFields["completed"] ?? "0") == "1"

            if serverCompleted { return true }
            if serverProgress > offlineProgress { return true }
            if serverProgress == offlineProgress && !offlineCompleted { return true }
            return false
        } catch {
            return nil
        }
    }

    // MARK: Auth
    func login(username: String, password: String) async -> AppResult<User> {
        guard connectivity.isOnline else {
            return .failure(.networkError(URLError(.notConnectedToInternet).localizedDescription))
        }
        guard var c = URLComponents(string: baseURL) else { return .failure(.networkError("Invalid base URL")) }
        c.path = "/login/token.php"
        guard let url = c.url else { return .failure(.networkError("Invalid URL")) }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = ["username": username, "password": password, "service": "govlms_mobile"]
            .map { "\($0.key.urlEncoded)=\($0.value.urlEncoded)" }.joined(separator: "&")
        req.httpBody = body.data(using: .utf8)
        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return .failure(.unauthorized) }
            let token = try JSONDecoder().decode(TokenResponse.self, from: data)
            guard let wsToken = token.token, !wsToken.isEmpty else { return .failure(.moodleError(token.error ?? "Login failed")) }
            tokenManager.saveToken(wsToken)
            let site = await getSiteInfo()
            if case .success(let info) = site {
                tokenManager.saveUserId(info.userId)
                if let contextId = info.userContextId { tokenManager.saveUserContextId(contextId) }
            }

            // Apply the language chosen on RoleView immediately after token login
            // and before the first profile/dashboard reads. This makes Moodle return
            // localized API strings for the selected user locale.
            let selectedLanguage = UserDefaults.standard.string(forKey: "pending_api_language")
                ?? UserDefaults.standard.string(forKey: "selected_language")
                ?? UserDefaults.standard.string(forKey: "selectedLanguage")
            if let selectedLanguage, ["en", "ar"].contains(selectedLanguage) {
                _ = await setLanguage(selectedLanguage)
                UserDefaults.standard.removeObject(forKey: "pending_api_language")
            }

            return await getUserProfile()
        } catch { return .failure(.networkError(error.localizedDescription)) }
    }

    func requestPasswordReset(
        username: String?,
        email: String
    ) async -> AppResult<PasswordResetResult> {

        let identifier = (username?.isEmpty == false ? username! : email)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !identifier.isEmpty else {
            return .failure(.configurationError("Please enter your username or email."))
        }

        if identifier.isValidEmailAddress {
            let result: AppResult<PasswordResetResult> = await restRead(
                wsfunction: "core_auth_request_password_reset",
                params: ["email": identifier],
                method: "POST"
            )
            return result
        }

        return await requestPasswordResetByIdentifier(identifier)
    }

    func requestPasswordReset(email: String) async -> AppResult<PasswordResetResult> {
        await requestPasswordReset(username: nil, email: email)
    }

    private func requestPasswordResetByIdentifier(_ identifier: String) async -> AppResult<PasswordResetResult> {
        guard connectivity.isOnline else {
            return .failure(.networkError(URLError(.notConnectedToInternet).localizedDescription))
        }
        guard var c = URLComponents(string: baseURL) else {
            return .failure(.networkError("Invalid base URL"))
        }
        c.path = "/local/mobileapi/forgot_password.php"
        guard let url = c.url else {
            return .failure(.networkError("Invalid URL"))
        }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.httpBody = "identifier=\(identifier.urlEncoded)".data(using: .utf8)

        do {
            let (data, response) = try await session.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return .failure(.networkError("Invalid response"))
            }
            if let mErr = try? JSONDecoder().decode(MoodleError.self, from: data), mErr.exception != nil || mErr.errorcode != nil {
                return .failure(.moodleError(mErr.message ?? mErr.errorcode ?? "Moodle error"))
            }
            return decode(data)
        } catch {
            return .failure(.networkError(error.localizedDescription))
        }
    }
    func logout() async -> AppResult<Void> { tokenManager.clearAll(); readCache.clearAll(); writeQueue.clearAll(); return .success(()) }
    func getSiteInfo() async -> AppResult<SiteInfo> { let r: AppResult<MobileSiteInfoDTO> = await restRead(wsfunction: "core_webservice_get_site_info"); return r.map { $0.toDomain() } }
    func getSignupSettings() async -> AppResult<SignupSettings> { .success(SignupSettings(nameFields: [], passwordPolicy: nil, defaultCity: nil, country: nil)) }

    // MARK: New API
    func getParticipantDashboard(filter: String = "all") async -> AppResult<ParticipantDashboard> { let r: AppResult<MobileDashboardDTO> = await restRead(wsfunction: "local_mobileapi_get_participant_dashboard", params: ["filter": filter]); return r.map { $0.toDomain() } }
    func getCourseOverview(courseId: Int) async -> AppResult<CourseOverview> { let r: AppResult<MobileCourseOverviewDTO> = await restRead(wsfunction: "local_mobileapi_get_course_overview", params: ["courseid": "\(courseId)"]); return r.map { $0.toDomain(courseId: courseId) } }
    func getCourseResources(courseId: Int) async -> AppResult<CourseResourcesScreenData> { let r: AppResult<MobileCourseResourcesDTO> = await restRead(wsfunction: "local_mobileapi_get_course_resources", params: ["courseid": "\(courseId)"]); return r.map { $0.toDomain() } }
    func getCalendarEvents(limit: Int = 50, timeStart: Int? = nil, timeEnd: Int? = nil) async -> AppResult<[ScheduleEvent]> { var p=["limit":"\(limit)"]; if let timeStart { p["timestart"]="\(timeStart)" }; if let timeEnd { p["timeend"]="\(timeEnd)" }; let r: AppResult<MobileCalendarEventsDTO> = await restRead(wsfunction: "local_mobileapi_get_calendar_events", params: p); return r.map { ($0.events ?? []).map { $0.toDomain() } } }
    func getLibrary() async -> AppResult<LibraryData> { let r: AppResult<MobileLibraryDTO> = await restRead(wsfunction: "local_mobileapi_get_library"); return r.map{$0.toDomain()} }
    func getActivity(cmid: Int) async -> AppResult<Lesson> {
        let params = ["cmid": "\(cmid)"]
        let activityResult: AppResult<MobileLessonDTO> = await restRead(
            wsfunction: "local_mobileapi_get_activity",
            params: params
        )
        let result: AppResult<MobileLessonDTO>
        switch activityResult {
        case .success:
            result = activityResult
        case .failure:
            result = await restRead(
                wsfunction: "local_mobileapi_get_lesson",
                params: params
            )
        case .loading:
            result = .loading
        }

        let mapped = result.map { $0.toDomain() }
        if case .success(let lesson) = mapped {
            lessonOfflineCache?.cache(lesson)
        }
        return mapped
    }

    func getLesson(cmid: Int) async -> AppResult<Lesson> {
        let r: AppResult<MobileLessonDTO> = await restRead(wsfunction: "local_mobileapi_get_lesson", params: ["cmid": "\(cmid)"])
        let mapped = r.map { $0.toDomain() }
        if case .success(let lesson) = mapped {
            lessonOfflineCache?.cache(lesson)
        }
        return mapped
    }

    func processActivity(cmid: Int, action: String, data: String) async -> AppResult<AttendanceProcessResult> {
        await restWrite(
            wsfunction: "local_mobileapi_process_activity",
            params: ["cmid": "\(cmid)", "action": action, "data": data],
            label: "process_activity_\(action)",
            method: "POST"
        )
    }
    func markActivityComplete(
        cmid: Int,
        completed: Bool
    ) async -> AppResult<ActivityCompletionResult> {

        let result: AppResult<MobileActivityCompletionDTO> = await restWrite(
            wsfunction: "local_mobileapi_mark_activity_complete",
            params: [
                "cmid": String(cmid),
                "completed": completed ? "1" : "0"
            ],
            label: "Mark activity complete",
            method: "GET",
            queueWhenOffline: false
        )

        return result.map {
            $0.toDomain(
                fallbackCmid: cmid,
                fallbackCompleted: completed
            )
        }
    }
    func getAssignmentDetails(assignId: Int) async -> AppResult<AssignmentDetails> { let r: AppResult<MobileAssignmentDetailsDTO> = await restRead(wsfunction: "local_mobileapi_get_assignment_details", params: ["assignid":"\(assignId)"]); return r.map{$0.toDomain(assignId: assignId)} }
    func getTasks() async -> AppResult<TaskScreenData> { let r: AppResult<MobileTasksDTO> = await restRead(wsfunction: "local_mobileapi_get_tasks"); return r.map{$0.toDomain()} }
    func getGradesScreenData() async -> AppResult<GradesScreenData> { let r: AppResult<MobileGradesDTO> = await restRead(wsfunction: "local_mobileapi_get_grades"); return r.map{$0.toDomain()} }
    func getAssignmentSubmitPrefill(assignId: Int) async -> AppResult<AssignmentSubmitPrefill> {
        let r: AppResult<MobileSubmitAssignmentDTO> = await restWrite(
            wsfunction: "local_mobileapi_submit_assignment",
            params: ["assignid":"\(assignId)", "submit":"0"],
            label: "Load assignment submit prefill"
        )
        return r.map { $0.toPrefill() }
    }
    func submitAssignmentFile(assignId: Int, draftItemId: Int) async -> AppResult<AssignmentSubmitResult> { let r: AppResult<MobileSubmitAssignmentDTO> = await restWrite(wsfunction: "local_mobileapi_submit_assignment", params: ["assignid":"\(assignId)", "submit":"1", "submission_type":"file_upload", "file_draft_itemid":"\(draftItemId)"], label: "Submit assignment file"); return r.map{$0.toSubmitResult()} }
    func submitAssignmentOnlineText(assignId: Int, text: String) async -> AppResult<AssignmentSubmitResult> { let r: AppResult<MobileSubmitAssignmentDTO> = await restWrite(wsfunction: "local_mobileapi_submit_assignment", params: ["assignid":"\(assignId)", "submit":"1", "submission_type":"online_text", "online_text": text], label: "Submit assignment text"); return r.map{$0.toSubmitResult()} }
    func getUserProfile() async -> AppResult<User> { let r: AppResult<MobileProfileDTO> = await restRead(wsfunction: "local_mobileapi_get_user_profile"); let id = tokenManager.getUserId() ?? 0; return r.map{$0.toUser(id: id)} }
    func loadEditableProfile() async -> AppResult<ProfileEditForm> { let r: AppResult<MobileProfileDTO> = await restRead(wsfunction: "local_mobileapi_update_user_profile", params: ["save":"0"]); return r.map{$0.toEditForm()} }
    func updateUserProfile(_ request: ProfileUpdateRequest) async -> AppResult<ProfileEditForm> { var p=["save":"1"]; if let v=request.mobileNumber{p["mobile_number"]=v}; if let v=request.emergencyContactName{p["emergency_contact_name"]=v}; if let v=request.emergencyContactRelationship{p["emergency_contact_relationship"]=v}; if let v=request.emergencyContactMobile{p["emergency_contact_mobile"]=v}; if let v=request.userLocale{p["user_locale"]=v}; if let v=request.notifAssignments{p["notif_assignments"]=v ? "1":"0"}; if let v=request.notifCourses{p["notif_courses"]=v ? "1":"0"}; if let v=request.notifAnnouncements{p["notif_announcements"]=v ? "1":"0"}; if let v=request.notifCertificates{p["notif_certificates"]=v ? "1":"0"}; let r: AppResult<MobileProfileDTO> = await restWrite(wsfunction: "local_mobileapi_update_user_profile", params: p, label: "Update profile"); return r.map{$0.toEditForm()} }

    /// Set language endpoint used by onboarding/settings.
    /// Postman name: "Set Language". Moodle function:
    /// local_mobileapi_update_user_profile with save=1&user_locale=en/ar.
    func setLanguage(_ language: String) async -> AppResult<Void> {
        let normalized = language == "ar" ? "ar" : "en"
        let r: AppResult<MobileProfileDTO> = await restWrite(
            wsfunction: "local_mobileapi_update_user_profile",
            params: ["save": "1", "user_locale": normalized],
            label: "Set language"
        )
        return r.asVoid()
    }

    func getNotifications(unreadOnly: Bool = false) async -> AppResult<NotificationsResponse> { let r: AppResult<MobileNotificationsDTO> = await restRead(wsfunction: "local_mobileapi_get_notifications", params: unreadOnly ? ["unread_only":"1"] : [:]); return r.map{$0.toDomain()} }
    func markAllNotificationsRead() async -> AppResult<Void> { let r: AppResult<MobileGenericSuccessDTO> = await restWrite(wsfunction: "local_mobileapi_mark_notifications_read", params: ["mark_all":"1"], label: "Mark all notifications read", method: "GET"); return r.asVoid() }
    func uploadFileBase64(
        fileData: Data,
        fileName: String,
        mimeType: String,
        contextId: Int?
    ) async -> AppResult<FileUploadResponse> {

        var resolvedContextId = contextId ?? tokenManager.getUserContextId() ?? NetworkConfig.userContextId
        if resolvedContextId == nil {
            let profile = await loadEditableProfile()
            if case .success(let form) = profile,
               let parsed = Self.extractContextId(fromFileUrl: form.avatarUrl) {
                resolvedContextId = parsed
                tokenManager.saveUserContextId(parsed)
            }
        }
        guard let resolvedContextId else {
            return .failure(.configurationError("Missing Moodle user context id for file upload. Add UserContextID to AppConfig.plist or make sure profile avatar URL is available."))
        }

        print("UPLOAD DEBUG contextId:", resolvedContextId)
        print("UPLOAD DEBUG fileName:", fileName)
        print("UPLOAD DEBUG size:", fileData.count)

        let params: [String: String] = [
            "contextid": "\(resolvedContextId)",
            "component": "user",
            "filearea": "draft",
            "itemid": "0",
            "filepath": "/",
            "filename": fileName,
            "filecontent": fileData.base64EncodedString()
        ]

        let result: AppResult<MobileUploadDTO> = await restWrite(
            wsfunction: "core_files_upload",
            params: params,
            label: "Upload file"
        )

        print("UPLOAD DEBUG result:", result)

        return result.map { $0.toDomain() }
    }
    /// Uploads an image via the Moodle multipart endpoint (/webservice/upload.php).
    /// This is the correct way to upload a profile photo because core_user_update_picture
    /// reliably finds files placed by this endpoint, unlike the base64 REST route.
    private func uploadProfileImageMultipart(imageData: Data, fileName: String) async -> AppResult<FileUploadResponse> {
        guard connectivity.isOnline else {
            return .failure(.networkError(URLError(.notConnectedToInternet).localizedDescription))
        }
        guard let token = tokenManager.getToken() ?? NetworkConfig.webserviceToken else {
            return .failure(.configurationError("Missing Moodle token."))
        }
        guard var components = URLComponents(string: baseURL) else {
            return .failure(.networkError("Invalid base URL"))
        }
        components.path = NetworkConfig.moodleUploadPath
        components.queryItems = [
            URLQueryItem(name: "token", value: token),
            URLQueryItem(name: "filearea", value: "draft")
        ]
        guard let url = components.url else {
            return .failure(.networkError("Invalid upload URL"))
        }

        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()

        // -- file field
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode) else {
                return .failure(.networkError("Upload HTTP error"))
            }
            // upload.php returns a JSON array: [{"itemid":123,"filename":"avatar.jpg",...}]
            struct UploadItem: Decodable { let itemid: Int?; let filename: String?; let filesize: Int?; let fileurl: String? }
            if let items = try? JSONDecoder().decode([UploadItem].self, from: data),
               let first = items.first {
                print("PROFILE PHOTO DEBUG multipart upload itemid:", first.itemid as Any)
                return .success(FileUploadResponse(draftItemId: first.itemid, fileName: first.filename, fileSize: first.filesize, url: first.fileurl))
            }
            // Fallback: try the REST DTO shape in case the server wraps it
            if let dto = try? JSONDecoder().decode(MobileUploadDTO.self, from: data) {
                return .success(dto.toDomain())
            }
            return .failure(.decodingError)
        } catch {
            return .failure(.networkError(error.localizedDescription))
        }
    }

    func uploadProfilePicture(imageData: Data, fileName: String) async -> AppResult<ProfilePictureUpdateResult> {
        // Use /webservice/upload.php (multipart) instead of core_files_upload (base64 REST).
        // core_files_upload places the draft in the user\'s personal context, but
        // core_user_update_picture on many Moodle builds looks for the draft in the
        // system-assigned draft context — so the file isn\'t found and Moodle silently
        // resets the avatar to the default. The multipart endpoint correctly binds the
        // draft so update_picture can always retrieve it (this is what the official
        // Moodle Mobile app does).
        let upload = await uploadProfileImageMultipart(imageData: imageData, fileName: "avatar.jpg")

        guard case .success(let file) = upload,
              let itemId = file.draftItemId else {
            if case .failure(let error) = upload {
                return .failure(error)
            }
            return .failure(.decodingError)
        }

        print("PROFILE PHOTO DEBUG draftItemId:", itemId)

        // Build apply params — always include draftitemid.
        // Also pass userid so Moodle knows which account to update;
        // some Moodle builds silently return success=false when userid is absent.
        var applyParams: [String: String] = ["draftitemid": "\(itemId)"]
        if let userId = tokenManager.getUserId() {
            applyParams["userid"] = "\(userId)"
        }

        let result: AppResult<MobileProfilePictureDTO> = await restWrite(
            wsfunction: "core_user_update_picture",
            params: applyParams,
            label: "Apply profile picture"
        )

        print("PROFILE PHOTO DEBUG apply result:", result)

        switch result {
        case .success(let dto):
            // Some Moodle builds return success=false even on a real success
            // (e.g. when the userid param was absent). We treat the response as
            // successful if either:
            //   • success != false, OR
            //   • a profileimageurl was returned (proof the picture was applied)
            let wasApplied = (dto.success != false) || (dto.profileimageurl != nil)
            guard wasApplied else {
                return .failure(.moodleError("Profile photo was uploaded but Moodle did not apply it."))
            }

            // When profileimageurl is nil in the apply response, fall back to
            // fetching it from the profile endpoint so the caller always gets a URL.
            var resolvedImageUrl = dto.profileimageurl
            if resolvedImageUrl == nil {
                if case .success(let form) = await loadEditableProfile() {
                    resolvedImageUrl = form.avatarUrl
                }
            }

            return .success(
                ProfilePictureUpdateResult(
                    success: true,
                    profileImageUrl: resolvedImageUrl
                )
            )

        case .failure(let error):
            return .failure(error)

        case .loading:
            return .loading
        }
    }


    // MARK: Exams / Feedback / Certificate
    func getQuizDetails(quizId: Int) async -> AppResult<MobileRawResponseDTO> {
        await restRead(
            wsfunction: "local_mobileapi_get_quiz_details",
            params: ["quizid": "\(quizId)"]
        )
    }

    func processQuiz(
        action: String,
        quizId: Int? = nil,
        attemptId: Int? = nil,
        page: Int? = nil,
        answers: [String: String] = [:]
    ) async -> AppResult<MobileRawResponseDTO> {
        var params: [String: String] = ["action": action]
        if let quizId { params["quizid"] = "\(quizId)" }
        if let attemptId { params["attemptid"] = "\(attemptId)" }
        if let page { params["page"] = "\(page)" }
        for (index, pair) in answers.enumerated() {
            params["answers[\(index)][name]"] = pair.key
            params["answers[\(index)][value]"] = pair.value
        }
        return await restWrite(
            wsfunction: "local_mobileapi_process_quiz",
            params: params,
            label: "Process quiz"
        )
    }

    func getFeedbackDetails(feedbackId: Int) async -> AppResult<MobileRawResponseDTO> {
        await restRead(
            wsfunction: "local_mobileapi_get_feedback_details",
            params: ["feedbackid": "\(feedbackId)"]
        )
    }

    func submitFeedback(
        action: String,
        feedbackId: Int,
        page: Int? = nil,
        responses: [String: String] = [:]
    ) async -> AppResult<MobileRawResponseDTO> {
        var params: [String: String] = [
            "action": action,
            "feedbackid": "\(feedbackId)"
        ]
        if let page { params["page"] = "\(page)" }
        for (index, pair) in responses.enumerated() {
            params["responses[\(index)][name]"] = pair.key
            params["responses[\(index)][value]"] = pair.value
        }
        return await restWrite(
            wsfunction: "local_mobileapi_submit_feedback",
            params: params,
            label: "Submit feedback"
        )
    }

    func getCertificate(cmid: Int) async -> AppResult<MobileRawResponseDTO> {
        await restRead(
            wsfunction: "local_mobileapi_get_certificate",
            params: ["cmid": "\(cmid)"]
        )
    }

    func downloadCertificateURL(cmid: Int) -> URL? {
        guard let token = tokenManager.getToken() ?? NetworkConfig.webserviceToken,
              var components = URLComponents(string: baseURL) else { return nil }
        components.path = "/local/mobileapi/certificate_download.php"
        components.queryItems = [
            URLQueryItem(name: "token", value: token),
            URLQueryItem(name: "wstoken", value: token),
            URLQueryItem(name: "cmid", value: "\(cmid)")
        ]
        return components.url
    }


    private static func extractContextId(fromFileUrl value: String?) -> Int? {
        guard let value else { return nil }
        let patterns = ["/pluginfile.php/", "/draftfile.php/"]
        for marker in patterns {
            guard let range = value.range(of: marker) else { continue }
            let suffix = value[range.upperBound...]
            let digits = suffix.prefix { $0.isNumber }
            if let id = Int(digits) { return id }
        }
        return nil
    }
    private static func cacheBustedAvatarUrl(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return value }

        let separator = value.contains("?") ? "&" : "?"
        return "\(value)\(separator)t=\(Int(Date().timeIntervalSince1970))"
    }
}
