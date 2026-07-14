import Foundation

enum ScormResult<T> {
    case success(T)
    case failure(message: String)
}

final class ScormRepository: ScormRepositoryProtocol {

    private let api: ScormAPIService
    private let keychainManager: KeychainManager
    private let connectivity: ConnectivityMonitor
    private let readCache: ReadCache
    private let writeQueue: WriteQueue

    /// Always reads the *current* auth token from the keychain rather than
    /// capturing a fixed value at init time. ScormRepository is created once
    /// as a lazy singleton (see AppDependencies) and lives for the whole app
    /// session, so if the stored token rotates (re-login, refresh, session
    /// expiry while the device was offline) a fixed `let token: String`
    /// would silently keep using the stale value forever — every SCORM save
    /// after that point would fail auth, get caught, and re-queued as if it
    /// were an offline write, making progress look like it "never saves"
    /// even though the device is online. Mirrors how RealAPIService reads
    /// the token live via `tokenManager` instead of a captured string.
    private var token: String { keychainManager.getToken() ?? "" }

    /// Same rationale as `token` above: read live so a logout/login as a
    /// different user during the same app session doesn't keep saving
    /// SCORM progress under the previous user's id.
    private var userId: Int? { keychainManager.getUserId() }

    /// wsfunction prefix used to namespace SCORM progress writes inside the
    /// shared WriteQueue (see OfflineStore.swift). The "scorm_" prefix is
    /// what RealAPIService.flushPendingWrites() excludes, and what
    /// flushPendingTracks() below matches, so the two producers never step
    /// on each other's queued items.
    private static let pendingTrackWsfunction = "scorm_track_save"

    // Prevent multiple offline-sync flushes from running at the same time.
    // Without this guard, repository_init_online + prepare_native_session_online
    // can start two flushes over the same queue, causing duplicate API calls and
    // keeping the lesson screen in loading while 1000+ queued writes replay.
    private let flushStateLock = NSLock()
    private var isFlushingPendingTracks = false

    init(
        api: ScormAPIService,
        keychainManager: KeychainManager = .shared,
        connectivity: ConnectivityMonitor = .shared,
        readCache: ReadCache = .shared,
        writeQueue: WriteQueue = .shared
    ) {
        self.api = api
        self.keychainManager = keychainManager
        self.connectivity = connectivity
        self.readCache = readCache
        self.writeQueue = writeQueue

        // Whenever the device comes back online, try to replay any SCORM
        // progress that was saved locally while offline.
        connectivity.addBecameOnlineListener { [weak self] in
            Task { await self?.flushPendingTracks(reason: "became_online") }
        }

        // If the repository is created while the device is already online,
        // start syncing in the background. Do not block the SCORM entry screen.
        if connectivity.isOnline {
            Task { [weak self] in
                await self?.flushPendingTracks(reason: "repository_init_online")
            }
        }
    }

    // MARK: - Last saved scoid (persisted per cmid)
    //
    // scorm_track.php returns the scoid it saved against. We remember it so that
    // the next time the user opens this same SCORM activity (cmid), we can reuse
    // it directly in getScormSCOTracks instead of re-resolving it from scratch.

    private static func savedScoidKey(cmid: Int) -> String { "scorm_last_scoid_cmid_\(cmid)" }
    private static func savedAttemptKey(cmid: Int) -> String { "scorm_last_attempt_cmid_\(cmid)" }

    private static func savedScoid(cmid: Int) -> Int? {
        let value = UserDefaults.standard.integer(forKey: savedScoidKey(cmid: cmid))
        return value > 0 ? value : nil
    }

    private static func savedAttempt(cmid: Int) -> Int? {
        let value = UserDefaults.standard.integer(forKey: savedAttemptKey(cmid: cmid))
        return value > 0 ? value : nil
    }

    private static func saveResumeState(scoid: Int, attempt: Int, cmid: Int) {
        UserDefaults.standard.set(scoid, forKey: savedScoidKey(cmid: cmid))
        UserDefaults.standard.set(max(1, attempt), forKey: savedAttemptKey(cmid: cmid))
    }

    func prepareNativeSession(cmid: Int, courseId: Int?, fallbackContentURL: String?) async -> ScormResult<ScormNativeSession> {
        // Offline: skip the network entirely and hand back whatever we last
        // saved for this lesson, so the learner still sees their progress
        // and title/track data instead of an error screen.
        guard connectivity.isOnline else {
            if var cached = loadCachedSession(cmid: cmid) {
                // Offline must never return the remote Moodle scorm_player.php URL.
                // Use the per-cmid local player.html when it exists; otherwise create
                // the friendly offline fallback for this same cmid.
                if let local = OfflineWebContentStore.shared.cachedScormPlayerURL(cmid: cmid, remotePlayerURL: cached.contentURL, scoid: cached.scoid, attempt: cached.attempt)
                    ?? OfflineWebContentStore.shared.offlineScormFallbackURL(cmid: cmid, title: cached.title, remotePlayerURL: cached.contentURL, scoid: cached.scoid, attempt: cached.attempt) {
                    let decoratedLocal = Self.decorateContentURL(
                        local.absoluteString,
                        scoid: cached.scoid,
                        attempt: cached.attempt
                    ) ?? local
                    cached = cached.replacingContentURL(decoratedLocal)
                }
                return .success(cached)
            }
            // No cached session and no cached files — show the friendly offline message
            return .failure(message: String(localized: "This lesson needs to be opened once online to be available offline."))
        }

        let result = await prepareNativeSessionOnline(cmid: cmid, courseId: courseId, fallbackContentURL: fallbackContentURL)
        switch result {
        case .success(let session):
            cacheSession(session, cmid: cmid)

            // Flush queued offline progress only after a real SCORM request has
            // succeeded. NWPathMonitor can briefly still report `online` after Wi-Fi
            // disappears; starting the flush before this proof caused -1009 requests
            // and delayed the cached player from opening.
            if pendingTrackSyncCount > 0 {
                Task { [weak self] in
                    await self?.flushPendingTracks(reason: "prepare_native_session_online")
                }
            }
            return .success(session)

        case .failure(let message):
            // A failed live request is itself proof that the remote player must not
            // be returned, even when the connectivity monitor has not flipped yet.
            // Always replace the cached remote Moodle URL with the local player shell.
            if var cached = loadCachedSession(cmid: cmid) {
                if let local = OfflineWebContentStore.shared.cachedScormPlayerURL(
                    cmid: cmid,
                    remotePlayerURL: cached.contentURL,
                    scoid: cached.scoid,
                    attempt: cached.attempt
                ) ?? OfflineWebContentStore.shared.offlineScormFallbackURL(
                    cmid: cmid,
                    title: cached.title,
                    remotePlayerURL: cached.contentURL,
                    scoid: cached.scoid,
                    attempt: cached.attempt
                ) {
                    let decoratedLocal = Self.decorateContentURL(
                        local.absoluteString,
                        scoid: cached.scoid,
                        attempt: cached.attempt
                    ) ?? local
                    cached = cached.replacingContentURL(decoratedLocal)
                }
                return .success(cached)
            }
            return .failure(message: message)
        }
    }

    private func prepareNativeSessionOnline(cmid: Int, courseId: Int?, fallbackContentURL: String?) async -> ScormResult<ScormNativeSession> {
        do {
            let lesson = try await api.getLesson(token: token, cmid: cmid)
            if lesson.hasError { return .failure(message: lesson.message ?? lesson.errorcode ?? "Unknown SCORM error") }

            guard let resolvedUserId = userId else {
                return .failure(message: "Missing Moodle user id. Login again so core_webservice_get_site_info can save userid.")
            }

            let courseModule = try? await api.getCourseModule(token: token, cmid: cmid)
            if let error = courseModule, error.exception != nil || error.errorcode != nil {
                #if DEBUG
                print("🟠 [SCORM native] core_course_get_course_module warning: \(error.message ?? error.errorcode ?? "unknown")")
                #endif
            }

            // IMPORTANT:
            // The user-required flow is split into two separate responsibilities:
            // 1) WebView URL comes ONLY from get_lesson.content_url / launch_url.
            // 2) Resume/save data comes from native mod_scorm_* endpoints.
            // Do not rebuild the WebView URL from launch_sco and do not trust
            // get_lesson.scorm_scoid / scorm_attempt when they are 0.
            let resolvedCourseId = courseId ?? courseModule?.cm?.course ?? lesson.courseid ?? lesson.course
            var resolvedScorm: ScormInfo?

            if let resolvedCourseId {
                let scormsResponse = try await api.getScormsByCourses(token: token, courseId: resolvedCourseId)
                if scormsResponse.exception != nil || scormsResponse.errorcode != nil {
                    #if DEBUG
                    print("🟠 [SCORM native] get_scorms_by_courses warning: \(scormsResponse.message ?? scormsResponse.errorcode ?? "unknown")")
                    #endif
                } else {
                    resolvedScorm = scormsResponse.scorms.first(where: { $0.coursemodule == cmid })
                        ?? scormsResponse.scorms.first(where: { $0.id == courseModule?.cm?.instance })
                        ?? scormsResponse.scorms.first
                }
            }

            let scormId = resolvedScorm?.id ?? courseModule?.cm?.instance ?? lesson.scormId ?? lesson.scormid
            guard let scormId, scormId > 0 else {
                return .failure(message: "Missing real SCORM id")
            }

            let accessInfo = try? await api.getScormAccessInformation(token: token, scormId: scormId)

            let scoesResponse = try await api.getScormScoes(token: token, scormId: scormId)
            if scoesResponse.exception != nil || scoesResponse.errorcode != nil {
                return .failure(message: scoesResponse.message ?? scoesResponse.errorcode ?? "SCORM SCO list failed")
            }

            // Prefer the real playable SCO from mod_scorm_get_scorm_scoes.
            let playableSco = scoesResponse.scoes.first(where: { ($0.scormtype ?? "").lowercased() == "sco" })
                ?? scoesResponse.scoes.first(where: { !($0.launch ?? "").isEmpty })
                ?? scoesResponse.scoes.first(where: { $0.id == resolvedScorm?.launch })
                ?? scoesResponse.scoes.first

            let scoid = playableSco?.id ?? resolvedScorm?.launch ?? lesson.scormScoid
            guard let scoid, scoid > 0 else { return .failure(message: "Missing SCORM scoid") }

            // User-required progress flow:
            // 1) get the latest real user attempt from Moodle native SCORM.
            // 2) call getScormUserData with that attempt.
            // 3) pick the latest/playable scoid from user data.
            // 4) call getScormSCOTracks for that scoid+attempt.
            // 5) load getLesson.content_url, decorated with scoid/attempt so the SCORM file opens the same attempt.
            let attemptCountResponse = try await api.getScormAttemptCount(token: token, scormId: scormId, userId: resolvedUserId)
            let attemptFromCount = attemptCountResponse.latestAttempt
            let lessonAttempt = max(1, lesson.scormAttempt ?? 0)
            let nativeAttempt = max(attemptFromCount, lessonAttempt, 1)

            let userData = try await api.getScormUserData(token: token, scormId: scormId, attempt: nativeAttempt)
            if userData.exception != nil || userData.errorcode != nil {
                return .failure(message: userData.message ?? userData.errorcode ?? "SCORM user data failed")
            }

            // Only accept real playable SCOs, otherwise the parent organization SCO (like 39) may be chosen.
            let playableScoIds = Set(scoesResponse.scoes.filter { ($0.scormtype ?? "").lowercased() == "sco" || !($0.launch ?? "").isEmpty }.map { $0.id })
            let validScoIds = playableScoIds.isEmpty ? Set(scoesResponse.scoes.map { $0.id }) : playableScoIds
            let latestScoidFromUserData = Self.pickLatestScoid(from: userData, validScoIds: validScoIds)

            // Same working Android flow:
            // - Get the newest attempt count from Moodle.
            // - Use get_scorm_user_data for that attempt to find the newest playable SCO with progress.
            // - Prefer the SCOID remembered from scorm_track.php only if it is still a playable SCO.
            // - First read get_scorm_sco_tracks using the remembered attempt if it exists;
            //   if empty, fall back to the Moodle latest/native attempt.
            let rememberedScoid = Self.savedScoid(cmid: cmid)
            let rememberedAttempt = Self.savedAttempt(cmid: cmid)
            let finalScoid = rememberedScoid.flatMap { validScoIds.contains($0) ? $0 : nil } ?? latestScoidFromUserData ?? scoid

            var tracksResponse = try await api.getScormSCOTracks(token: token, scoid: finalScoid, userId: resolvedUserId, attempt: rememberedAttempt ?? 0)
            if (tracksResponse.data?.tracks ?? []).isEmpty && (rememberedAttempt ?? 0) != nativeAttempt {
                tracksResponse = try await api.getScormSCOTracks(token: token, scoid: finalScoid, userId: resolvedUserId, attempt: nativeAttempt)
            }
            let latestAttempt = max(1, tracksResponse.data?.attempt ?? rememberedAttempt ?? nativeAttempt)
            Self.saveResumeState(scoid: finalScoid, attempt: latestAttempt, cmid: cmid)

            #if DEBUG
            if let rememberedScoid {
                print("🟢 [SCORM native] USING_SCOID_FROM_SCORM_TRACK cmid=\(cmid) savedScoid=\(rememberedScoid) savedAttempt=\(rememberedAttempt.map(String.init) ?? "nil") nativeAttempt=\(nativeAttempt) finalAttempt=\(latestAttempt)")
            }
            #endif

            // Same working Android merge: start with get_scorm_user_data values,
            // then overlay get_scorm_sco_tracks values for the selected SCO.
            var initialTracks: [String: String] = [:]
            for item in userData.data.first(where: { $0.scoid == finalScoid })?.allItems ?? [] {
                if !item.element.isEmpty { initialTracks[item.element] = item.value }
            }
            for item in tracksResponse.data?.tracks ?? [] {
                if !item.element.isEmpty { initialTracks[item.element] = item.value }
            }

            // These are local metadata for the Swift/native bridge only. They are stripped before save.
            initialTracks["scoid"] = String(finalScoid)
            initialTracks["cmi.core.entry"] = initialTracks["cmi.core.entry"] ?? (initialTracks["cmi.suspend_data"]?.isEmpty == false ? "resume" : "ab-initio")
            initialTracks["entry"] = initialTracks["entry"] ?? (initialTracks["cmi.core.entry"] ?? "")

            // WebView URL still comes from get_lesson. We only append the native scoid/attempt
            // resolved above so the player opens the same saved attempt instead of starting clean.
            let rawContentURLString = lesson.contentUrl
                ?? lesson.launchUrl
                ?? fallbackContentURL

            guard let rawContentURLString, let contentURL = Self.decorateContentURL(rawContentURLString, scoid: finalScoid, attempt: latestAttempt) else {
                return .failure(message: "Missing SCORM content_url from get_lesson")
            }

            #if DEBUG
            print("🟢 [SCORM native] RESOLVED courseId=\(resolvedCourseId.map(String.init) ?? "nil") originalCmid=\(cmid) realScormId=\(scormId) scoid=\(finalScoid) attempt=\(latestAttempt)")
            print("🟢 [SCORM native] HAS_PROGRESS=\(!initialTracks.isEmpty) keys=\(initialTracks.keys.sorted())")
            print("🟢 [SCORM native] GET_LESSON_WEBVIEW_URL_WITH_PROGRESS=\(contentURL.absoluteString)")
            #endif

            var session = ScormNativeSession(contentURL: contentURL, scormId: scormId, scoid: finalScoid, attempt: latestAttempt, initialTracks: initialTracks)
            session.title = resolvedScorm?.name ?? playableSco?.title
            session.attemptsMade = max(0, attemptCountResponse.attemptscount ?? 0)
            session.maxAttempts = max(0, resolvedScorm?.maxattempt ?? 0)
            session.maxGrade = resolvedScorm?.maxgrade
            session.gradingMethod = resolvedScorm?.grademethod
            session.canSaveTrack = accessInfo?.cansavetrack ?? true
            session.canViewScores = accessInfo?.canviewscores ?? true
            session.canPreview = !(resolvedScorm?.hidebrowse ?? false)
            session.canStartNewAttempt = (resolvedScorm?.maxattempt ?? 0) == 0 || session.attemptsMade < (resolvedScorm?.maxattempt ?? 0)
            session.remoteContentURLString = rawContentURLString
            session.packageURLString = lesson.packageurl ?? resolvedScorm?.packageurl
            session.scormLaunchHTMLURLString = lesson.scormLaunchHTMLURL
            session.scormLaunchFilename = lesson.scormLaunchFilename
            session.scormContentBaseURLString = lesson.scormContentBaseURL

            if !(lesson.mediaFiles ?? []).isEmpty {
                // Await media files caching so offline playback is ready immediately
                await OfflineWebContentStore.shared.cacheScormMediaFiles(
                    cmid: cmid,
                    title: resolvedScorm?.name ?? playableSco?.title,
                    remotePlayerURL: contentURL,
                    mediaFiles: lesson.mediaFiles ?? [],
                    scoLaunchPath: lesson.scormLaunchFilename ?? playableSco?.launch,
                    scormContentBaseURLString: lesson.scormContentBaseURL,
                    scoid: finalScoid,
                    attempt: latestAttempt
                )
            }

            if let packageURLString = (lesson.packageurl ?? resolvedScorm?.packageurl), let packageURL = URL(string: packageURLString) {
                // Await package caching so offline playback is ready immediately
                await OfflineWebContentStore.shared.cacheScormPlayerShell(
                    cmid: cmid,
                    title: resolvedScorm?.name ?? playableSco?.title,
                    remotePlayerURL: contentURL,
                    packageURL: packageURL,
                    scormLaunchHTMLURL: lesson.scormLaunchHTMLURL.flatMap(URL.init(string:)),
                    scormLaunchFilename: lesson.scormLaunchFilename,
                    scormContentBaseURL: lesson.scormContentBaseURL.flatMap(URL.init(string:)),
                    scoLaunchPath: lesson.scormLaunchFilename ?? playableSco?.launch,
                    scoid: finalScoid,
                    attempt: latestAttempt
                )
            } else {
                // Await shell caching even without packageurl (for scorm_launch_html_url path)
                await OfflineWebContentStore.shared.cacheScormPlayerShell(
                    cmid: cmid,
                    title: resolvedScorm?.name ?? playableSco?.title,
                    remotePlayerURL: contentURL,
                    packageURL: nil,
                    scormLaunchHTMLURL: lesson.scormLaunchHTMLURL.flatMap(URL.init(string:)),
                    scormLaunchFilename: lesson.scormLaunchFilename,
                    scormContentBaseURL: lesson.scormContentBaseURL.flatMap(URL.init(string:)),
                    scoLaunchPath: lesson.scormLaunchFilename ?? playableSco?.launch,
                    scoid: finalScoid,
                    attempt: latestAttempt
                )
            }

            return .success(session)
        } catch {
            return .failure(message: Self.describe(error))
        }
    }

    func allocateLocalAttempt(cmid: Int, session: ScormNativeSession) async -> ScormResult<ScormNativeSession> {
        let normalizedAttempt = max(1, session.attempt)
        var cachedSession = session

        var seededTracks = session.initialTracks
        let entryValue = seededTracks["cmi.core.entry"]?.trimmingCharacters(in: .whitespacesAndNewlines)
        if entryValue?.isEmpty != false {
            seededTracks["cmi.core.entry"] = "ab-initio"
        }
        cachedSession.initialTracks = seededTracks
        cachedSession.attemptsMade = max(session.attemptsMade, normalizedAttempt)
        cachedSession.servedFromCache = true

        cacheSession(cachedSession, cmid: cmid)
        Self.saveResumeState(scoid: session.scoid, attempt: normalizedAttempt, cmid: cmid)

        let markerTracks = Self.cleanTrackPayload(seededTracks)
        if !markerTracks.isEmpty {
            mergeTracksIntoCache(
                cmid: cmid,
                scoid: session.scoid,
                attempt: normalizedAttempt,
                tracks: markerTracks
            )

            if !connectivity.isOnline {
                await enqueueLatestPendingTracks(
                    cmid: cmid,
                    scoid: session.scoid,
                    attempt: normalizedAttempt,
                    tracks: markerTracks
                )
            }
        }

        guard let persisted = loadCachedSession(cmid: cmid) else {
            return .success(cachedSession)
        }
        return .success(persisted)
    }

    func saveNativeTracks(cmid: Int, scoid: Int, attempt: Int, tracks: [String: String]) async -> ScormResult<Void> {
        let cleanTracks = Self.cleanTrackPayload(tracks)
        guard !cleanTracks.isEmpty else { return .success(()) }

        // Normalize attempt to ensure consistency in cache, queue, and online saves
        let normalizedAttempt = max(1, attempt)

        // Always merge into the local snapshot first — the learner's device
        // should reflect the change immediately regardless of connectivity,
        // and this is what makes prepareNativeSession(offline) show the
        // change right back if they reopen the lesson before syncing.
        mergeTracksIntoCache(cmid: cmid, scoid: scoid, attempt: normalizedAttempt, tracks: cleanTracks)

        guard connectivity.isOnline else {
            await enqueueLatestPendingTracks(cmid: cmid, scoid: scoid, attempt: normalizedAttempt, tracks: cleanTracks)
            return .success(())
        }

        // Connectivity can flip offline -> online while the SCORM player is
        // still open (e.g. walking back into Wi-Fi range mid-lesson). If an
        // earlier offline stretch already queued a snapshot for this exact
        // cmid/scoid/attempt, drain it and merge it under the tracks we're
        // about to save now. Without this, that stale queued row keeps
        // sitting in the WriteQueue and a later reconnect-flush can replay
        // it and silently overwrite the fresher progress we're saving here.
        let queuedTracks = await drainPendingTracks(cmid: cmid, scoid: scoid, attempt: normalizedAttempt)
        var tracksToSend = queuedTracks
        for (key, value) in cleanTracks { tracksToSend[key] = value }

        switch await saveNativeTracksOnline(cmid: cmid, scoid: scoid, attempt: normalizedAttempt, tracks: tracksToSend) {
        case .success:
            return .success(())
        case .failure:
            // Connectivity looked "online" but the save round-trip failed
            // (dropped mid-save, server hiccup, etc.). Don't lose the
            // learner's progress — queue it the same as an offline save and
            // retry automatically once the connection is healthy again.
            await enqueueLatestPendingTracks(cmid: cmid, scoid: scoid, attempt: normalizedAttempt, tracks: tracksToSend)
            return .success(())
        }
    }

    /// Saves progress the same way the mobile player does: POST local/mobileapi/scorm_track.php
    /// (JSON body, not the legacy mod_scorm_insert_scorm_tracks REST call).
    /// On success the server echoes back {"success": true, "scoid": ..., "attempt": ...};
    /// we remember that scoid for this cmid so the next time the learner opens this SCORM
    /// activity we can hand it straight to getScormSCOTracks instead of re-resolving it.
    private func saveNativeTracksOnline(cmid: Int, scoid: Int, attempt: Int, tracks: [String: String]) async -> ScormResult<Void> {
        do {
            guard let resolvedUserId = userId else {
                return .failure(message: "Missing Moodle user id. Login again so SCORM progress can be saved.")
            }

            let requestedAttempt = max(1, attempt)
            let cleanTracks = Self.cleanTrackPayload(tracks)
            guard !cleanTracks.isEmpty else { return .success(()) }

            #if DEBUG
            print("🟣 [SCORM track] FORCE SAVE START cmid=\(cmid) scoid=\(scoid) attempt=\(requestedAttempt) tracks=\(cleanTracks)")
            #endif

            // 1) Always save to the same local/mobileapi endpoint used by the SCORM player.
            // The response can correct the real scoid/attempt; persist those immediately.
            let response = try await api.saveScormTrack(token: token, cmid: cmid, scoid: scoid, attempt: requestedAttempt, tracks: cleanTracks)
            guard response.isOK else {
                return .failure(message: response.message ?? response.errorcode ?? "SCORM save failed")
            }

            // Source of truth: use the SCOID/attempt returned by scorm_track.php.
            // This is the exact pair that must be persisted and used later in get_scorm_sco_tracks.
            let savedScoid = response.scoid ?? scoid
            let savedAttempt = max(1, response.attempt ?? requestedAttempt)
            Self.saveResumeState(scoid: savedScoid, attempt: savedAttempt, cmid: cmid)
            #if DEBUG
            print("🟢 [SCORM track] SAVED_SCOID_FROM_SCORM_TRACK cmid=\(cmid) savedScoid=\(savedScoid) savedAttempt=\(savedAttempt)")
            #endif

            // 2) Immediately mirror the same data through mod_scorm_insert_scorm_tracks.
            // This is required so mod_scorm_get_scorm_sco_tracks returns the latest progress
            // the next time the user opens the activity.
            let insertResponse = try await api.insertScormTracks(token: token, scoid: savedScoid, attempt: savedAttempt, tracks: cleanTracks)
            guard insertResponse.isOK else {
                return .failure(message: insertResponse.message ?? insertResponse.errorcode ?? "SCORM insert tracks failed")
            }

            // 3) Verify/read back the saved progress every time after save+insert.
            let readBack = try await api.getScormSCOTracks(token: token, scoid: savedScoid, userId: resolvedUserId, attempt: savedAttempt)
            let returnedTracks = readBack.data?.tracks ?? []
            Self.saveResumeState(scoid: savedScoid, attempt: readBack.data?.attempt ?? savedAttempt, cmid: cmid)

            #if DEBUG
            print("🟢 [SCORM track] FORCE SAVE DONE scorm_track.php + insert + get_sco_tracks cmid=\(cmid) scoid=\(savedScoid) attempt=\(readBack.data?.attempt ?? savedAttempt) returnedKeys=\(returnedTracks.map { $0.element }.sorted())")
            #endif
            return .success(())
        } catch {
            return .failure(message: Self.describe(error))
        }
    }

    // MARK: - Offline support
    //
    // Mirrors the ReadCache/WriteQueue pattern RealAPIService already uses
    // for the rest of the app (see OfflineStore.swift), applied to SCORM:
    //   - The resolved ScormNativeSession (including current tracks) is
    //     cached on every successful prepare, keyed by cmid, so reopening
    //     the same lesson offline still shows the learner's progress.
    //   - Every saveNativeTracks call updates that cached snapshot
    //     immediately, online or offline, so the UI never regresses.
    //   - When offline (or when an online save still fails), the write is
    //     queued in the shared WriteQueue and replayed in order once
    //     connectivity returns.

    private static func sessionCacheParams(cmid: Int) -> [String: String] { ["cmid": String(cmid)] }

    private func cacheSession(_ session: ScormNativeSession, cmid: Int) {
        var toCache = session
        toCache.servedFromCache = false
        toCache.cachedAt = nil
        guard let data = try? JSONEncoder().encode(toCache) else { return }
        readCache.save(rawData: data, wsfunction: "scorm_native_session", params: Self.sessionCacheParams(cmid: cmid))
    }

    private func loadCachedSession(cmid: Int) -> ScormNativeSession? {
        guard let cached = readCache.load(wsfunction: "scorm_native_session", params: Self.sessionCacheParams(cmid: cmid)),
              var session = try? JSONDecoder().decode(ScormNativeSession.self, from: cached.data) else { return nil }
        session.servedFromCache = true
        session.cachedAt = cached.cachedAt
        return session
    }

    /// Folds newly-set track values into whatever session snapshot is
    /// already cached for this cmid, so a reopen (online or offline) shows
    /// the change immediately without waiting on the server round-trip.
    private func mergeTracksIntoCache(cmid: Int, scoid: Int, attempt: Int, tracks: [String: String]) {
        guard let existing = loadCachedSession(cmid: cmid) else { return }
        var mergedTracks = existing.initialTracks
        for (key, value) in tracks { mergedTracks[key] = value }
        var updated = ScormNativeSession(
            contentURL: existing.contentURL,
            scormId: existing.scormId,
            scoid: scoid,
            attempt: attempt,
            initialTracks: mergedTracks
        )
        updated.title = existing.title
        updated.attemptsMade = max(existing.attemptsMade, attempt)
        updated.maxAttempts = existing.maxAttempts
        updated.maxGrade = existing.maxGrade
        updated.gradingMethod = existing.gradingMethod
        updated.canSaveTrack = existing.canSaveTrack
        updated.canViewScores = existing.canViewScores
        updated.canPreview = existing.canPreview
        updated.canStartNewAttempt = existing.canStartNewAttempt
        updated.remoteContentURLString = existing.remoteContentURLString ?? existing.contentURL.absoluteString
        updated.packageURLString = existing.packageURLString
        updated.scormLaunchHTMLURLString = existing.scormLaunchHTMLURLString
        updated.scormLaunchFilename = existing.scormLaunchFilename
        updated.scormContentBaseURLString = existing.scormContentBaseURLString
        cacheSession(updated, cmid: cmid)
        Self.saveResumeState(scoid: scoid, attempt: attempt, cmid: cmid)
    }

    /// Removes any already-queued SCORM write for this exact cmid/scoid/attempt
    /// and returns its merged tracks. Called right before a *direct* online
    /// save so a stale snapshot queued during an earlier offline stretch can
    /// never sit around and later replay over progress we're saving right now.
    /// Returns an empty dictionary (and touches nothing) if nothing is queued.
    private func drainPendingTracks(cmid: Int, scoid: Int, attempt: Int) async -> [String: String] {
        let normalizedAttempt = max(1, attempt)
        func matches(_ item: PendingWrite) -> Bool {
            item.wsfunction == Self.pendingTrackWsfunction &&
            item.params["cmid"] == String(cmid) &&
            item.params["scoid"] == String(scoid) &&
            item.params["attempt"] == String(normalizedAttempt)
        }

        let existingItems = writeQueue.allItems.filter(matches)
        guard !existingItems.isEmpty else { return [:] }

        var merged: [String: String] = [:]
        for item in existingItems {
            guard let tracksJSON = item.params["tracks_json"],
                  let tracksData = tracksJSON.data(using: .utf8),
                  let oldTracks = try? JSONDecoder().decode([String: String].self, from: tracksData)
            else { continue }
            for (key, value) in oldTracks { merged[key] = value }
        }

        // Local deletion pass only — no network call.
        _ = await writeQueue.flush(matching: matches) { _ in true }

        #if DEBUG
        print("🧹 [SCORM] Drained \(existingItems.count) stale queued item(s) before direct online save cmid=\(cmid) scoid=\(scoid) attempt=\(normalizedAttempt) keys=\(merged.keys.sorted())")
        #endif

        return merged
    }

    /// Keeps only the latest offline SCORM progress for the same cmid/scoid/attempt.
    ///
    /// Offline SCORM sends many tiny writes (`exit`, `lesson_status`, `session_time`,
    /// `suspend_data`, etc.). If we enqueue every one, reconnecting later can create
    /// hundreds/thousands of API calls and keep the lesson screen busy.
    ///
    /// This method merges the new tracks with any existing queued tracks for the same
    /// attempt, deletes those older queued rows, then enqueues exactly one latest
    /// snapshot. The queued payload becomes the source of truth for that attempt until
    /// it is synced.
    private func enqueueLatestPendingTracks(cmid: Int, scoid: Int, attempt: Int, tracks: [String: String]) async {
        let normalizedAttempt = max(1, attempt)
        var latestTracks = tracks

        let existingItems = writeQueue.allItems.filter { item in
            item.wsfunction == Self.pendingTrackWsfunction &&
            item.params["cmid"] == String(cmid) &&
            item.params["scoid"] == String(scoid) &&
            item.params["attempt"] == String(normalizedAttempt)
        }

        // Merge older queued values first, then overlay the newest values.
        // That keeps a complete SCORM snapshot while still preserving the latest value
        // for each track element.
        for item in existingItems {
            guard let tracksJSON = item.params["tracks_json"],
                  let tracksData = tracksJSON.data(using: .utf8),
                  let oldTracks = try? JSONDecoder().decode([String: String].self, from: tracksData)
            else { continue }

            for (key, value) in oldTracks where latestTracks[key] == nil {
                latestTracks[key] = value
            }
        }

        for (key, value) in tracks {
            latestTracks[key] = value
        }

        // Remove all older queue rows for this same attempt before adding the one
        // compacted latest row. This uses WriteQueue.flush as a local deletion pass;
        // no network call is made here.
        if !existingItems.isEmpty {
            _ = await writeQueue.flush(matching: { item in
                item.wsfunction == Self.pendingTrackWsfunction &&
                item.params["cmid"] == String(cmid) &&
                item.params["scoid"] == String(scoid) &&
                item.params["attempt"] == String(normalizedAttempt)
            }) { _ in
                true
            }
        }

        guard let tracksData = try? JSONEncoder().encode(latestTracks),
              let tracksJSON = String(data: tracksData, encoding: .utf8) else { return }

        writeQueue.enqueue(
            wsfunction: Self.pendingTrackWsfunction,
            params: [
                "cmid": String(cmid),
                "scoid": String(scoid),
                "attempt": String(normalizedAttempt),
                "tracks_json": tracksJSON
            ],
            label: String(localized: "Save lesson progress")
        )

        #if DEBUG
        print("🟡 [SCORM offline queue] LATEST ONLY cmid=\(cmid) scoid=\(scoid) attempt=\(normalizedAttempt) removed=\(existingItems.count) keys=\(latestTracks.keys.sorted()) pending=\(pendingTrackSyncCount)")
        #endif
    }

    /// Number of SCORM progress saves currently waiting to sync. Exposed so
    /// a view model / UI badge can show "N lesson updates waiting to sync"
    /// without reaching into WriteQueue directly.
    var pendingTrackSyncCount: Int {
        writeQueue.allItems.filter { $0.wsfunction == Self.pendingTrackWsfunction }.count
    }

    /// Replays queued SCORM progress saves in order once connectivity is
    /// back, stopping at the first failure so later saves for the same
    /// lesson don't leapfrog an earlier one that didn't make it yet.
    @discardableResult
    func flushPendingTracks(reason: String = "manual") async -> Int {
        guard connectivity.isOnline else {
            #if DEBUG
            print("⚪️ [SCORM offline sync] SKIP reason=\(reason) device_offline pending=\(pendingTrackSyncCount)")
            #endif
            return 0
        }

        flushStateLock.lock()
        if isFlushingPendingTracks {
            flushStateLock.unlock()
            #if DEBUG
            print("🟠 [SCORM offline sync] SKIP reason=\(reason) already_flushing pending=\(pendingTrackSyncCount)")
            #endif
            return 0
        }
        isFlushingPendingTracks = true
        flushStateLock.unlock()

        defer {
            flushStateLock.lock()
            isFlushingPendingTracks = false
            flushStateLock.unlock()
        }

        let queuedItems = writeQueue.allItems.filter { $0.wsfunction == Self.pendingTrackWsfunction }
        guard !queuedItems.isEmpty else {
            #if DEBUG
            print("⚪️ [SCORM offline sync] SKIP reason=\(reason) no_pending_items")
            #endif
            return 0
        }

        // Important:
        // Offline SCORM can create hundreds of tiny writes for the same cmid/scoid/attempt
        // (exit, status, session_time, suspend_data, etc.). Replaying all of them causes
        // extremely long loading and duplicated POSTs. We compact them in memory:
        // - older queue entries are marked as flushed without API calls
        // - the last queue entry for each cmid/scoid/attempt sends one merged payload
        var lastIndexByKey: [String: Int] = [:]
        var mergedTracksByKey: [String: [String: String]] = [:]

        for (index, item) in queuedItems.enumerated() {
            guard let cmid = Int(item.params["cmid"] ?? ""),
                  let scoid = Int(item.params["scoid"] ?? ""),
                  let attempt = Int(item.params["attempt"] ?? ""),
                  let tracksJSON = item.params["tracks_json"],
                  let tracksData = tracksJSON.data(using: .utf8),
                  let tracks = try? JSONDecoder().decode([String: String].self, from: tracksData)
            else {
                continue
            }

            let key = "\(cmid)|\(scoid)|\(attempt)"
            lastIndexByKey[key] = index

            var merged = mergedTracksByKey[key] ?? [:]
            for (trackKey, value) in tracks {
                merged[trackKey] = value
            }
            mergedTracksByKey[key] = merged
        }

        #if DEBUG
        print("🔵 [SCORM offline sync] START reason=\(reason) pending=\(queuedItems.count) compacted=\(lastIndexByKey.count)")
        #endif

        var currentIndex = -1

        let synced = await writeQueue.flush(matching: { $0.wsfunction == Self.pendingTrackWsfunction }) { [weak self] item in
            currentIndex += 1

            guard let self else { return false }
            guard let cmid = Int(item.params["cmid"] ?? ""),
                  let scoid = Int(item.params["scoid"] ?? ""),
                  let attempt = Int(item.params["attempt"] ?? ""),
                  let tracksJSON = item.params["tracks_json"],
                  let tracksData = tracksJSON.data(using: .utf8),
                  let tracks = try? JSONDecoder().decode([String: String].self, from: tracksData)
            else {
                // Malformed/legacy entry — drop it rather than block every
                // later queued save forever.
                #if DEBUG
                print("🟠 [SCORM offline sync] DROP malformed queued item")
                #endif
                return true
            }

            let key = "\(cmid)|\(scoid)|\(attempt)"

            // Drop older entries for the same attempt after merging their tracks into
            // the final payload. This is the part that stops 1000+ API calls.
            if lastIndexByKey[key] != currentIndex {
                #if DEBUG
                print("🟡 [SCORM offline sync] DROP superseded item cmid=\(cmid) scoid=\(scoid) attempt=\(attempt) keys=\(tracks.keys.sorted())")
                #endif
                return true
            }

            let mergedTracks = mergedTracksByKey[key] ?? tracks

            #if DEBUG
            print("🔵 [SCORM offline sync] FLUSH COMPACTED ITEM cmid=\(cmid) scoid=\(scoid) attempt=\(attempt) keys=\(mergedTracks.keys.sorted())")
            #endif

            switch await self.saveNativeTracksOnline(cmid: cmid, scoid: scoid, attempt: attempt, tracks: mergedTracks) {
            case .success:
                #if DEBUG
                print("🟢 [SCORM offline sync] ITEM SYNCED cmid=\(cmid) scoid=\(scoid) attempt=\(attempt)")
                #endif
                return true
            case .failure(let message):
                #if DEBUG
                print("🔴 [SCORM offline sync] ITEM FAILED cmid=\(cmid) scoid=\(scoid) attempt=\(attempt) message=\(message)")
                #endif
                return false
            }
        }

        #if DEBUG
        print("🟢 [SCORM offline sync] DONE reason=\(reason) flushed=\(synced) remaining=\(pendingTrackSyncCount)")
        #endif

        return synced
    }

    private static func cleanTrackPayload(_ tracks: [String: String]) -> [String: String] {
        var cleaned: [String: String] = [:]
        let blockedKeys: Set<String> = ["scoid", "attempt", "userid", "cmid", "scormid"]
        for (key, value) in tracks {
            let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)
            let loweredKey = trimmedKey.lowercased()
            guard !trimmedKey.isEmpty, !blockedKeys.contains(loweredKey) else { continue }
            // mod_scorm_insert_scorm_tracks should receive SCORM track elements only.
            // get_scorm_user_data also returns metadata/default values such as student_id,
            // mode, credit and entry; do not send those back as track elements.
            guard loweredKey.hasPrefix("cmi.") || loweredKey.hasPrefix("adl.") else { continue }
            cleaned[trimmedKey] = value
        }
        return cleaned
    }

    private static func pickLatestScoid(from response: ScormUserDataResponse, validScoIds: Set<Int>) -> Int? {
        let preferredKeys = ["cmi.suspend_data", "cmi.core.lesson_location", "cmi.core.lesson_status", "status", "timemodified"]
        let candidates = response.data.filter { validScoIds.contains($0.scoid) }
        return candidates.last(where: { sco in
            sco.allItems.contains { item in
                preferredKeys.contains(item.element) && !item.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            }
        })?.scoid ?? candidates.last(where: { sco in
            sco.allItems.contains { $0.element == "isvisible" && $0.value.lowercased() == "true" }
        })?.scoid ?? candidates.last?.scoid
    }

    private static func decorateContentURL(_ raw: String, scoid: Int, attempt: Int) -> URL? {
        guard var components = URLComponents(string: raw) else { return URL(string: raw) }
        var items = components.queryItems ?? []
        func upsert(_ name: String, _ value: String) {
            if let index = items.firstIndex(where: { $0.name == name }) {
                items[index] = URLQueryItem(name: name, value: value)
            } else {
                items.append(URLQueryItem(name: name, value: value))
            }
        }
        upsert("scoid", String(scoid))
        upsert("attempt", String(max(1, attempt)))
        components.queryItems = items
        return components.url
    }

    private static func describe(_ error: Error) -> String {
        if let apiError = error as? ScormAPIError {
            switch apiError {
            case .badURL: return "Bad URL"
            case .server(let message): return message
            case .decoding: return "Failed to parse server response"
            case .transport(let underlying): return underlying.localizedDescription
            }
        }
        return error.localizedDescription
    }
}


