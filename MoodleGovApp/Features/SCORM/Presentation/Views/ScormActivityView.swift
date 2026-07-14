import SwiftUI
import UIKit
import Combine

/// Owns the complete SCORM presentation flow: entry/preview, player lifecycle,
/// offline queueing, reconnect synchronization, and the last saved track state.
/// No non-SCORM renderer depends on these details.
struct ScormActivityView: View {
    let cmid: Int
    let courseId: Int?

    @ObservedObject private var vm: LessonVideoViewModel
    @StateObject private var scormVM: ScormEntryViewModel

    @AppStorage("selected_language") private var selectedLanguage: String = "en"
    @State private var liveScormTracks: [String: String] = [:]
    @State private var activeScormSession: ScormNativeSession?
    @State private var isPreviewMode = false
    @State private var showQueuedToast = false
    @State private var showSyncedToast = false
    @State private var hadQueuedOfflineChanges = false
    @State private var lastSavedScormSession: ScormNativeSession?
    @State private var lastSavedScormTracks: [String: String] = [:]
    @State private var lastKnownOnlineState = ConnectivityMonitor.shared.isOnline
    @State private var isCurrentlyOnline = ConnectivityMonitor.shared.isOnline
    @State private var wasSessionModeUsed: String?
    @Environment(\.presentationMode) private var presentationMode

    private let connectivityPollTimer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()

    init(cmid: Int, courseId: Int?, viewModel: LessonVideoViewModel) {
        self.cmid = cmid
        self.courseId = courseId
        _vm = ObservedObject(wrappedValue: viewModel)
        _scormVM = StateObject(
            wrappedValue: AppAssembly.shared.makeScormEntryViewModel(cmid: cmid, courseId: courseId)
        )
    }

    private var lesson: Lesson? { vm.lesson }

    private var isScormLesson: Bool {
        ScormActivityMatcher.isScorm(lesson)
    }

    private var isReadingActivity: Bool {
        guard let lesson else { return false }
        let values = [
            lesson.activityType,
            lesson.mediaKind,
            lesson.nativeType,
            lesson.modname,
            lesson.documentUrl
        ]
        return values.contains { value in
            let normalized = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            return normalized.contains("read")
                || normalized.contains("document")
                || normalized.contains("pdf")
                || normalized.contains("book")
                || normalized.contains("resource")
        }
    }

    private var shouldShowCompletionRequirements: Bool {
        guard let completion = lesson?.activityCompletion else { return false }
        let tracking = completion.tracking?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return completion.hasCompletion?.value == true &&
            tracking == "automatic" &&
            !(completion.criteria ?? []).isEmpty
    }

    private var shouldShowMarkAsCompleted: Bool { false }

    private func goBackToCourseOverview() {
        presentationMode.wrappedValue.dismiss()
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    lessonHeader
                    scormPlayerSection
                    scormOfflineIndicator

                    VStack(spacing: 18) {
                        if lesson?.description?.nilIfEmpty != nil {
                            aboutCard
                        }
                        if hasObjectives {
                            objectivesCard
                        }
                        if lesson?.fileAccessNote?.nilIfEmpty != nil {
                            fileAccessNoteCard
                        }
//                        completionRequirementsCard
                        progressBottomCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 46)
                }
            }
            .refreshable {
                await vm.load()
                await scormVM.prepare(fallbackContentURL: lesson?.contentUrl)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task {
            let online = ConnectivityMonitor.shared.isOnline
            await MainActor.run {
                lastKnownOnlineState = online
                isCurrentlyOnline = online
                if online { showQueuedToast = false }
            }
            if vm.lesson == nil { await vm.load() }
            await scormVM.prepare(fallbackContentURL: lesson?.contentUrl)
            await MainActor.run {
                liveScormTracks = scormVM.nativeSession?.initialTracks ?? [:]
            }
        }
        .overlay {
            if vm.isLoading || scormVM.isLoading {
                SPALoadingOverlay()
            }
        }
        .overlay(alignment: .top) {
            syncToastOverlay
        }
        .onReceive(connectivityPollTimer) { _ in
            handleConnectivityPoll()
        }
        .onDisappear {
            guard let session = activeScormSession else { return }
            let tracks = mergedTracks(for: session, with: liveScormTracks)
            let mode = wasSessionModeUsed ?? "unknown"
            Task { await saveLatestAttemptProgress(session: session, tracks: tracks, mode: "\(mode)_exit") }
        }
        .alert(
            String(localized: "Unable to complete activity"),
            isPresented: Binding(
                get: { vm.errorMessage != nil },
                set: { if !$0 { vm.errorMessage = nil } }
            )
        ) {
            Button(String(localized: "OK"), role: .cancel) { vm.errorMessage = nil }
        } message: {
            Text(vm.errorMessage ?? "")
        }
        .environment(\.locale, Locale(identifier: selectedLanguage))
        .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
        .id(selectedLanguage)
    }

    @ViewBuilder
    private var completionRequirementsCard: some View {
        if shouldShowCompletionRequirements, let completion = lesson?.activityCompletion {
            VStack(alignment: .leading, spacing: 16) {
                if let heading = completion.criteriaHeading?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !heading.isEmpty {
                    Text(heading)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                }

                if let stateLabel = completion.stateLabel?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !stateLabel.isEmpty {
                    Text(stateLabel)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(completion.isComplete?.value == true ? SPAColor.success : SPAColor.warning)
                }

                ForEach(Array((completion.criteria ?? []).enumerated()), id: \.offset) { _, criterion in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: criterion.met?.value == true ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(criterion.met?.value == true ? SPAColor.success : SPAColor.textSecondary)

                        VStack(alignment: .leading, spacing: 3) {
                            if let prefix = criterion.prefix?.trimmingCharacters(in: .whitespacesAndNewlines),
                               !prefix.isEmpty {
                                Text(prefix)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(SPAColor.textSecondary)
                            }
                            if let label = criterion.label?.trimmingCharacters(in: .whitespacesAndNewlines),
                               !label.isEmpty {
                                Text(label)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(SPAColor.textPrimary)
                            }
                        }
                        Spacer()
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(22)
            .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
        }
    }

    private var syncToastOverlay: some View {
        VStack(spacing: 8) {
            if showQueuedToast {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.warning)
                    Text(String(localized: "You're offline. We'll sync your progress once you're back online."))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(SPAColor.textPrimary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(SPAColor.warning.opacity(0.12))
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(SPAColor.warning.opacity(0.25), lineWidth: 1))
            }

            if showSyncedToast {
                HStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.success)
                    Text(String(localized: "Your progress is synced"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(SPAColor.textPrimary)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(SPAColor.success.opacity(0.14))
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(SPAColor.success.opacity(0.25), lineWidth: 1))
            }
        }
        .padding(.top, 12)
        .padding(.horizontal, 20)
    }

    private func handleConnectivityPoll() {
        let isOnline = ConnectivityMonitor.shared.isOnline
        if isCurrentlyOnline != isOnline { isCurrentlyOnline = isOnline }
        guard isOnline != lastKnownOnlineState else { return }
        lastKnownOnlineState = isOnline
        guard isOnline else { return }

        showQueuedToast = false
        Task {
            await syncLastOfflineScormProgressIfNeeded()
            scormVM.onReturnedFromPlayer(fallbackContentURL: lesson?.contentUrl)
            await scormVM.prepare(fallbackContentURL: lesson?.contentUrl)
            await MainActor.run {
                liveScormTracks = scormVM.nativeSession?.initialTracks ?? liveScormTracks
            }
        }
    }

    private var lessonHeader: some View {
        VStack(alignment: .leading, spacing: 18) {
            Button { goBackToCourseOverview() } label: {
                Image(systemName: selectedLanguage == "ar" ? "chevron.right" : "chevron.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Circle())
            }
            .padding(.top, 22)

            HStack(spacing: 10) {
                if let badge = moduleBadgeText.nilIfEmpty {
                    Text(badge.uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.20))
                        .clipShape(Capsule())
                }

                if let moduleTitle = lesson?.moduleTitle.nilIfEmpty {
                    Text(moduleTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.76))
                        .lineLimit(1)
                }
            }

            if let title = lesson?.activityTitle.nilIfEmpty {
                Text(title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 15) {
                if let type = lesson?.activityType.nilIfEmpty {
                    Label(localizedLessonActivityType(type), systemImage: isReadingActivity ? "book.fill" : "play.fill")
                }

                if !durationText.isEmpty {
                    Label(durationText, systemImage: "clock.fill")
                }

                if let position = lesson?.lessonPosition.nilIfEmpty {
                    Label(position, systemImage: "checklist")
                }
            }
            .font(.system(size: 12, weight: .medium))
            .foregroundColor(.white)

            if displayProgressPercent > 0 {
                HStack(spacing: 12) {
                    ProgressView(value: Double(displayProgressPercent), total: 100)
                        .tint(SPAColor.gold)

                    Text("\(displayProgressPercent)% \(String(localized: "done"))")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.62))
                }
                .padding(.top, 4)
            }
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SPAHeaderBackground().ignoresSafeArea(edges: .top))
    }

    private var scormPlayerSection: some View {
        ZStack {
            SPAColor.navyDark

              if hasScormContent, let session = activeScormSession {
                  ScormPlayerView(session: session) { scoid, attempt, tracks in
                      let savingSession = activeScormSession ?? session
                      let merged = mergedTracks(for: savingSession, with: tracks)

                      await MainActor.run {
                          liveScormTracks = merged
                          lastSavedScormSession = savingSession
                          lastSavedScormTracks = merged
                      }

                      // Save the FULL merged track snapshot, not only the last changed keys.
                      // This is important offline because Enter and Preview must hear each
                      // other's latest cached suspend/location/status values.
                      let mode = wasSessionModeUsed ?? (isPreviewMode ? "preview" : "enter")
                      await saveLatestAttemptProgress(
                          session: savingSession,
                          tracks: merged,
                          mode: "\(mode)_player_update"
                      )
                  } onDismiss: {
                      Task {
                          let closingSession = activeScormSession ?? session
                          let closingTracks = mergedTracks(for: closingSession, with: liveScormTracks)

                          // Always flush the latest accumulated SCORM data before leaving.
                          // Offline writes are queued by scormVM.saveTracks and will sync later.
                          let mode = wasSessionModeUsed ?? (isPreviewMode ? "preview" : "enter")
                          await saveLatestAttemptProgress(
                              session: closingSession,
                              tracks: closingTracks,
                              mode: "\(mode)_player_close"
                          )

                         // Reset state and refresh
                         await MainActor.run {
                             activeScormSession = nil
                             isPreviewMode = false
                             liveScormTracks = [:]
                         }

                         // Refresh session and UI
                         scormVM.onReturnedFromPlayer(fallbackContentURL: lesson?.contentUrl)
                         await scormVM.prepare(fallbackContentURL: lesson?.contentUrl)

                         // If we had queued offline changes and are now online, show a synced toast
                         if hadQueuedOfflineChanges && ConnectivityMonitor.shared.isOnline {
                             await MainActor.run {
                                 showSyncedToast = true
                                 hadQueuedOfflineChanges = false
                             }
                             DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                                 showSyncedToast = false
                             }
                         }
                         await vm.load()
                     }
                 }
              } else if hasScormContent, let session = scormVM.nativeSession {
                  scormEntryScreen(session: session)
              } else if isScormLesson, let errorMsg = scormVM.errorMessage {
                  // Display SCORM error message (e.g., offline without cached session)
                  scormErrorScreen(message: errorMsg)

            } else {
                ProgressView()
                    .tint(.white)
            }
        }
        .frame(height: max(UIScreen.main.bounds.height * 0.72, 620))
        .clipped()
    }

    private func scormEntryScreen(session: ScormNativeSession) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                VStack(alignment: selectedLanguage == "ar" ? .trailing : .leading, spacing: 14) {
                    HStack {
                        Text("\(displayProgressPercent)%")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                        Spacer()
                        Text(String(localized: "Your progress"))
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(SPAColor.gold)
                    }

                    ProgressView(value: Double(displayProgressPercent), total: 100)
                        .tint(SPAColor.gold)

                    VStack(alignment: selectedLanguage == "ar" ? .trailing : .leading, spacing: 12) {
                        scormInfoLine(title: String(localized: "Allowed attempts"), value: localizedScormValue(session.maxAttemptsLabel))
                        scormInfoLine(title: String(localized: "Attempts made"), value: String(session.attemptsMade))

                        if session.canViewScores {
                            let startAttempt = max(1, session.attemptsMade - 4)
                            let endAttempt = session.attemptsMade
                            
                            if startAttempt > 1 {
                                scormInfoLine(title: String(localized: "Attempt grade"), value: "... (\(startAttempt - 1) \(String(localized: "earlier attempts")))")
                            }
                            
                            ForEach(startAttempt...max(startAttempt, endAttempt), id: \.self) { index in
                                scormInfoLine(title: "\(String(localized: "Attempt grade")) \(index)", value: index == session.attempt ? session.currentGradeLabel : "0%")
                            }
                            scormInfoLine(title: String(localized: "Grading method"), value: localizedScormValue(session.gradingMethodLabel))
                            scormInfoLine(title: String(localized: "Reported grade"), value: session.currentGradeLabel)
                        }
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(SPAColor.textSecondary)
                }
                .padding(18)
                .background(Color.white)
                .cornerRadius(18)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.black.opacity(0.08), lineWidth: 1))


                Button {
                     Task {
                         // ENTER = create/open the attempt that should be tracked.
                         // It must save offline exactly like online, so we open a saveable
                         // session and immediately persist its cached state before the WebView starts.
                         // Enter must always start a new SCORM attempt when the activity allows it,
                         // even offline. Offline attempts are saved locally first, queued, then synced
                         // through scorm_track.php + mod_scorm_insert_scorm_tracks when the network returns.
                         let startNew = session.canStartNewAttempt
                         if var selected = scormVM.playerSession(startNewAttempt: startNew) {
                             // Ensure tracks can be saved/queued even when offline
                             selected.canSaveTrack = true

                             if !ConnectivityMonitor.shared.isOnline {
                                 if let materialized = await scormVM.allocateLocalAttemptIfNeeded(
                                     session: selected,
                                     mode: ScormLaunchMode.enter
                                 ) {
                                     selected = materialized
                                 }

                                 await saveLatestAttemptProgress(
                                     session: selected,
                                     tracks: selected.initialTracks,
                                     mode: "enter_offline_bootstrap"
                                 )
                             }

                             await MainActor.run {
                                 isPreviewMode = false
                                 activeScormSession = selected
                                 liveScormTracks = selected.initialTracks
                                 wasSessionModeUsed = "enter" // Track that Enter was used
                                 lastSavedScormSession = selected
                                 lastSavedScormTracks = selected.initialTracks
                             }

                              #if DEBUG
                              print("🟢 [SCORM] ENTER button clicked - creating session cmid=\(cmid) scoid=\(selected.scoid) attempt=\(selected.attempt) offline=\(!ConnectivityMonitor.shared.isOnline) canSaveTrack=\(selected.canSaveTrack) initialTracksCount=\(selected.initialTracks.count)")
                              #endif
                         } else {
                             #if DEBUG
                             print("🔴 [SCORM] ENTER button - playerSession returned nil!")
                             #endif
                         }
                     }
                 } label: {
                     Text(String(localized: "Enter"))
                         .font(.system(size: 20, weight: .bold))
                         .foregroundColor(.white)
                         .frame(maxWidth: .infinity)
                         .padding(.vertical, 18)
                         .background(SPAColor.gold)
                         .clipShape(Capsule())
                 }


                if true {
                    Button {
                        Task {
                            // PREVIEW = resume the latest/current attempt, but it MUST be saveable.
                            // Do NOT open browse/no-credit mode here; browse/no-credit disables writes.
                            // This now follows the exact same save pipeline as Enter while keeping
                            // startNewAttempt = false so it does not create a new attempt.
                            var preview = makeSaveablePreviewSession(from: session)

                            if !ConnectivityMonitor.shared.isOnline {
                                if let materialized = await scormVM.allocateLocalAttemptIfNeeded(
                                    session: preview,
                                    mode: ScormLaunchMode.preview
                                ) {
                                    preview = materialized
                                }
                            }

                            let previewTracks = mergedTracks(for: preview, with: preview.initialTracks)

                            await MainActor.run {
                                isPreviewMode = true
                                activeScormSession = preview
                                liveScormTracks = previewTracks
                                lastSavedScormSession = preview
                                lastSavedScormTracks = previewTracks
                                wasSessionModeUsed = "preview" // Track that Preview was used
                            }

                            #if DEBUG
                            print("🟡 [SCORM] PREVIEW button clicked - creating session cmid=\(cmid) scoid=\(preview.scoid) attempt=\(preview.attempt) offline=\(!ConnectivityMonitor.shared.isOnline) canSaveTrack=\(preview.canSaveTrack) initialTracksCount=\(previewTracks.count)")
                            #endif
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(String(localized: "Preview"))
                            Image(systemName: "eye.fill")
                        }
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(SPAColor.gold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .overlay(Capsule().stroke(SPAColor.gold, lineWidth: 1.4))
                    }
                }
            }
            .padding(20)
        }
        .background(SPAColor.surface)
    }

    private func scormInfoLine(title: String, value: String) -> some View {
        HStack {
            Text(title)

            Spacer()

            Text(value)
                .multilineTextAlignment(selectedLanguage == "ar" ? .trailing : .leading)
        }
    }

    private func localizedScormValue(_ value: String) -> String {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch normalized {
        case "unlimited", "غير محدود":
            return String(localized: "Unlimited")
        case "highest attempt", "highest attempts", "أعلى محاولة":
            return String(localized: "Highest attempt")
        case "average attempt", "average attempts", "متوسط المحاولات":
            return String(localized: "Average attempt")
        case "first attempt", "first attempts", "أول محاولة":
            return String(localized: "First attempt")
        case "last attempt", "last attempts", "آخر محاولة":
            return String(localized: "Last attempt")
        default:
            return value
        }
    }

    /// Shown only for SCORM lessons currently displaying cached (offline)
    /// progress instead of a live server response. Takes no space at all
    /// otherwise, so it never affects layout for non-SCORM or online cases.
    @ViewBuilder
    private var scormOfflineIndicator: some View {
        if isScormLesson && !isCurrentlyOnline && scormVM.isShowingOfflineProgress {
            HStack(spacing: 10) {
                Image(systemName: "wifi.slash")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(SPAColor.warning)

                Text(String(localized: "You're offline. Showing your last saved progress — any changes you make now will sync automatically once you're back online."))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(SPAColor.warning.opacity(0.12))
            .cornerRadius(14)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(SPAColor.warning.opacity(0.25), lineWidth: 1))
            .padding(.horizontal, 20)
            .padding(.top, 14)
        }
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "About this Lesson"))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            if let description = lesson?.description?.nilIfEmpty {
                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(SPAColor.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(spacing: 8) {
                if let type = lesson?.activityType.nilIfEmpty {
                    lessonTag(localizedLessonActivityType(type))
                }

                if let mod = lesson?.modname?.nilIfEmpty {
                    lessonTag(mod)
                }

                if !durationText.isEmpty {
                    lessonTag(durationText)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private func lessonTag(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(SPAColor.navyMid)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(SPAColor.navyMid.opacity(0.10))
            .clipShape(Capsule())
    }

    private var objectivesCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(String(localized: "Learning Objectives"))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            ForEach(Array(validObjectives.enumerated()), id: \.offset) { _, obj in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(SPAColor.success)

                    Text(obj)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(SPAColor.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer()
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
    }

    private var progressBottomCard: some View {
        VStack(spacing: 16) {
            if displayProgressPercent > 0 {
                HStack(spacing: 12) {
                    Text(String(localized: "MODULE PROGRESS"))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)

                    ProgressView(
                        value: Double(displayProgressPercent),
                        total: 100
                    )
                    .tint(SPAColor.gold)

                    Text("\(displayProgressPercent)%")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.navyMid)
                }
            }

            if let lesson {
                HStack(spacing: 12) {
                    Button {
                        if let previousCmid = lesson.previousCmid,
                           lesson.hasPrevious == true {

                            Task {
                                await vm.load(cmid: previousCmid)
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "chevron.left")
                            Text(String(localized: "Previous"))
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SPAColor.navyMid)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    Color.black.opacity(0.06),
                                    lineWidth: 1
                                )
                        )
                    }
                    .disabled(lesson.hasPrevious != true)

                    Button {
                        if let nextCmid = lesson.nextCmid,
                           lesson.hasNext == true {

                            Task {
                                await vm.load(cmid: nextCmid)
                            }
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Text(String(localized: "Next Lesson"))
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SPAColor.gold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    SPAColor.gold,
                                    lineWidth: 1.4
                                )
                        )
                    }
                    .disabled(lesson.hasNext != true)
                }

                if shouldShowMarkAsCompleted {
                    Button {
                        Task {
                            await vm.markCompleted()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if vm.isMarkingComplete {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "checkmark")

                                Text(
                                    vm.isCompleted
                                    ? String(localized: "Completed")
                                    : String(localized: "Mark as Completed")
                                )
                            }
                        }
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            vm.isCompleted
                            ? SPAColor.success
                            : SPAColor.gold
                        )
                        .cornerRadius(16)
                    }
                    .disabled(
                        vm.isMarkingComplete ||
                        vm.isCompleted
                    )
                }
            }
        }
        .padding(20)
        .background(Color.white)
        .cornerRadius(22)
        .shadow(
            color: .black.opacity(0.08),
            radius: 18,
            x: 0,
            y: 8
        )
    }

    @ViewBuilder
    private var fileAccessNoteCard: some View {
        if let note = lesson?.fileAccessNote?.nilIfEmpty {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(SPAColor.gold)
                    .padding(.top, 2)

                Text(note)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .lineSpacing(3)

                Spacer(minLength: 0)
            }
            .padding(16)
            .background(SPAColor.gold.opacity(0.06))
            .cornerRadius(18)
        }
    }

    private var displayProgressPercent: Int {
        let allTracks = mergedScormTracks

        if isScormLesson {
            if let completed = scormCompletionProgress(from: allTracks) {
                return completed
            }
        }

        return clampPercent(vm.progressPercent)
    }

    private var mergedScormTracks: [String: String] {
        var result = scormVM.nativeSession?.initialTracks ?? [:]
        for (key, value) in liveScormTracks {
            result[key] = value
        }
        return result
    }

    private func scormCompletionProgress(from tracks: [String: String]) -> Int? {
        let statusKeys = [
            "cmi.core.lesson_status",
            "cmi.completion_status",
            "cmi.success_status",
            "lesson_status",
            "status"
        ]

        for key in statusKeys {
            let status = tracks[key]?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
            if ["completed", "passed"].contains(status) { return 100 }
            if ["incomplete", "failed", "not attempted", "unknown"].contains(status) { break }
        }

        if let progress = decimalTrackValue(tracks["cmi.progress_measure"]) {
            return clampPercent(Int(round(progress * 100)))
        }

        if let scaled = decimalTrackValue(tracks["cmi.score.scaled"]) {
            return clampPercent(Int(round(scaled * 100)))
        }

        if let raw = decimalTrackValue(tracks["cmi.core.score.raw"] ?? tracks["cmi.score.raw"] ?? "score_raw") {
            return clampPercent(Int(round(raw)))
        }

        return nil
    }

    private func decimalTrackValue(_ value: String?) -> Double? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else { return nil }
        return Double(value)
    }

    private func clampPercent(_ value: Int) -> Int {
        min(max(value, 0), 100)
    }

    private var moduleBadgeText: String {
        let moduleNumber = lesson?.moduleNumber ?? 0
        if moduleNumber > 0 {
            return "\(String(localized: "Module")) \(moduleNumber)"
        }
        if let type = lesson?.activityType.nilIfEmpty { return localizedLessonActivityType(type) }
        return ""
    }

    private func localizedLessonActivityType(_ value: String) -> String {
        let lowered = value.lowercased()
        let key: String
        if lowered.contains("reading") { key = "reading" }
        else if lowered.contains("resource") { key = "resource" }
        else if lowered.contains("file") { key = "file" }
        else if lowered.contains("quiz") || lowered.contains("exam") { key = "quiz" }
        else if lowered.contains("survey") || lowered.contains("feedback") { key = "survey" }
        else if lowered.contains("assignment") || lowered.contains("assign") { key = "assignment" }
        else if lowered.contains("certificate") { key = "certificate" }
        else if lowered.contains("attendance") { key = "attendance" }
        else if lowered.contains("scorm") { key = "scorm" }
        else if lowered.contains("video") { key = "video" }
        else if lowered.contains("lesson") { key = "lesson" }
        else { return value }
        return String(localized: String.LocalizationValue(key))
    }

    private var validObjectives: [String] {
        lesson?.learningObjectives.compactMap { $0.nilIfEmpty } ?? []
    }

    private var hasObjectives: Bool {
        !validObjectives.isEmpty
    }

    private var durationText: String {
        let seconds = lesson?.durationSeconds ?? 0
        guard seconds > 0 else { return "" }

        let minutes = seconds / 60
        let rest = seconds % 60

        return rest == 0
        ? "\(minutes) \(String(localized: "min"))"
        : String(format: "%d:%02d", minutes, rest)
    }

    private func mergedTracks(
        for session: ScormNativeSession,
        with changedTracks: [String: String]
    ) -> [String: String] {
        var result = session.initialTracks

        // Keep anything already captured while this player is open.
        for (key, value) in liveScormTracks {
            result[key] = value
        }

        // Apply the latest WebView callback values last.
        for (key, value) in changedTracks {
            result[key] = value
        }

        return result
    }

    private func makeSaveablePreviewSession(from session: ScormNativeSession) -> ScormNativeSession {
        var preview = scormVM.playerSession(startNewAttempt: false) ?? session
        preview.canSaveTrack = true

        // If an older Preview path left the URL in browse mode, strip that mode out.
        // Browse/no-credit is Moodle preview behavior and it prevents progress writes.
        if let normalizedURL = normalizedSaveableScormURL(preview.contentURL, scoid: preview.scoid, attempt: preview.attempt) {
            preview = preview.replacingContentURL(normalizedURL)
            preview.canSaveTrack = true
        }

        return preview
    }

    private func normalizedSaveableScormURL(_ url: URL, scoid: Int, attempt: Int) -> URL? {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        var items = components.queryItems ?? []

        items.removeAll { item in
            let name = item.name.lowercased()
            return name == "mode" || name == "newattempt"
        }

        func upsert(_ name: String, _ value: String) {
            if let index = items.firstIndex(where: { $0.name == name }) {
                items[index] = URLQueryItem(name: name, value: value)
            } else {
                items.append(URLQueryItem(name: name, value: value))
            }
        }

        if scoid > 0 { upsert("scoid", String(scoid)) }
        upsert("attempt", String(max(1, attempt)))
        upsert("play", "1")

        components.queryItems = items
        return components.url
    }

    private func syncLastOfflineScormProgressIfNeeded() async {
        guard hadQueuedOfflineChanges,
              let session = lastSavedScormSession,
              !lastSavedScormTracks.isEmpty else { return }

        let mode = wasSessionModeUsed ?? "unknown"
        await saveLatestAttemptProgress(session: session, tracks: lastSavedScormTracks, mode: "\(mode)_sync_comeback")

        await MainActor.run {
            showSyncedToast = true
            hadQueuedOfflineChanges = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            showSyncedToast = false
        }
    }

    /// Saves the current session progress for the latest attempt, ensuring tracks are merged
     /// into the cache and queued offline if needed. This is called before entering the player
     /// or preview mode to capture the latest state.
     private func saveLatestAttemptProgress(
         session: ScormNativeSession,
         tracks: [String: String],
         mode: String = "unknown"
     ) async {
         // Only save meaningful track values — but if there are no explicit
         // SCORM track elements to persist yet (common when Enter/Preview open a
         // fresh attempt), still enqueue a minimal marker so the attempt is
         // materialized offline and will be synced later. This ensures Enter
         // and Preview behave the same offline as they do online (create/record
         // an attempt so later player writes have a target and the server can
         // return the saved scoid/attempt when synced).
         var tracksToSave = tracks.filter { !$0.value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

         #if DEBUG
         print("💾 [SCORM] saveLatestAttemptProgress START cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt) mode=\(mode) canSaveTrack=\(session.canSaveTrack) inputTracksCount=\(tracks.count) nonEmptyTracksCount=\(tracksToSave.count)")
         for (key, value) in tracksToSave {
             print("   📝 Track: \(key)=\(value)")
         }
         #endif

         if tracksToSave.isEmpty {
             // Use a lightweight SCORM marker the server accepts and repository
             // cleanTrackPayload allows: cmi.core.entry (or 'cmi.core.lesson_status'
             // could be used). Prefer to reuse any existing entry value from the
             // session snapshot, otherwise default to 'ab-initio' to indicate a
             // fresh attempt start.
             let markerKey = "cmi.core.entry"
             let markerValue = session.initialTracks[markerKey]?.trimmingCharacters(in: .whitespacesAndNewlines)
             tracksToSave = [markerKey: markerValue?.isEmpty == false ? markerValue! : "ab-initio"]
             
             #if DEBUG
             print("⚠️ [SCORM] No non-empty tracks, using marker: \(markerKey)=\(tracksToSave[markerKey] ?? "nil")")
             #endif
         }

         let isOnline = ConnectivityMonitor.shared.isOnline
         #if DEBUG
         print("💾 [SCORM] About to save cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt) mode=\(mode) online=\(isOnline) trackCount=\(tracksToSave.count)")
         for (key, value) in tracksToSave {
             print("   💾 Saving: \(key)=\(value)")
         }
         #endif

         // Save tracks for the current session attempt
         // This will:
         // 1. Merge tracks into the local cache immediately (so reopening offline shows changes)
         // 2. If online, save to server via scorm_track.php + insert + verify
         // 3. If offline, queue the write to replay when connectivity returns
         await MainActor.run {
             lastSavedScormSession = session
             for (key, value) in tracksToSave { lastSavedScormTracks[key] = value }
         }

         #if DEBUG
         print("🔵 [SCORM] About to call scormVM.saveTracks with cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt) tracks=\(tracksToSave)")
         #endif
         
         await scormVM.saveTracks(scoid: session.scoid, attempt: session.attempt, tracks: tracksToSave)

         #if DEBUG
         print("🔷 [SCORM] saveTracks call completed for cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt) mode=\(mode) - data queued for \(isOnline ? "immediate sync" : "offline save")")
         if let errorMsg = scormVM.errorMessage {
             print("🔴 [SCORM] ERROR in saveTracks: \(errorMsg)")
         }
         #endif

         await MainActor.run {
             if !isOnline {
                 hadQueuedOfflineChanges = true
                 showQueuedToast = true
                 #if DEBUG
                 print("📦 [SCORM] Offline save queued - cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt)")
                 #endif
                 DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                     showQueuedToast = false
                 }
             } else {
                 showSyncedToast = true
                 #if DEBUG
                 print("✅ [SCORM] Online save succeeded - cmid=\(cmid) scoid=\(session.scoid) attempt=\(session.attempt)")
                 #endif
                 DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                     showSyncedToast = false
                 }
             }
         }
     }

    private func scormErrorScreen(message: String) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                VStack(spacing: 16) {
                    Circle()
                        .fill(SPAColor.warning.opacity(0.18))
                        .frame(width: 92, height: 92)
                        .overlay(
                            Image(systemName: "wifi.slash")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundColor(SPAColor.warning)
                        )

                    Text(lesson?.activityTitle ?? String(localized: "SCORM"))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                        .multilineTextAlignment(.center)

                    Text(message)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(SPAColor.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
                .padding(22)
                .frame(maxWidth: .infinity)
                .background(Color.white)
                .cornerRadius(22)
                .shadow(color: .black.opacity(0.06), radius: 14, x: 0, y: 6)
            }
            .padding(20)
        }
        .background(SPAColor.surface)
    }

    private var hasScormContent: Bool {
        lesson?.contentUrl?.nilIfEmpty != nil ||
            lesson?.launchUrl?.nilIfEmpty != nil ||
            scormVM.nativeSession?.contentURL.absoluteString.nilIfEmpty != nil
    }
}

