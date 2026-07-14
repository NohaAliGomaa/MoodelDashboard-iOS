import SwiftUI

struct TasksView: View {
    @StateObject private var vm: TasksViewModel
    @State private var taskRoute: TaskNavigationRoute?
    @State private var taskMessage: String?
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    init(viewModel: TasksViewModel = AppAssembly.shared.makeTasksViewModel()) {
        _vm = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                SPAColor.surface.ignoresSafeArea()
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        header
                        filters
                        prioritySection
                        allTasksSection
                        progressSection
                        deadlinesSection
                        Spacer(minLength: 90)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
                .refreshable { await vm.load() }
            }
            .navigationBarHidden(true)
            .dynamicLocalization(language: selectedLanguage)
            .enableSwipeBack()
        .task { await vm.load() }
            .refreshOnReconnect(screenName: "Tasks") {
                guard !vm.isLoading else {
                    print("[Connectivity] reconnect refresh skipped: request already running")
                    return
                }
                await vm.load()
            }
            .overlay { if vm.isLoading { SPALoadingOverlay() } }
            .navigationDestination(item: $taskRoute) { route in
                switch route.kind {
                case .assignment:
                    AssignmentDetailsView(assignmentId: route.id, courseId: 0)
                case .quiz:
                    QuizView(quizId: route.id, title: route.title)
                case .survey:
                    SurveyView(feedbackId: route.id, title: route.title)
                case .lesson:
                    LessonVideoView(cmid: route.id, courseId: nil, fallbackWebViewURL: nil, forceReadingMode: true)
                case .scorm:
                    LessonVideoView(cmid: route.id, courseId: nil, fallbackWebViewURL: nil, isScormActivity: true)
                }
            }
            .alert(String(localized: "Unavailable"), isPresented: Binding(get: { taskMessage != nil }, set: { if !$0 { taskMessage = nil } })) {
                Button(String(localized: "OK"), role: .cancel) { taskMessage = nil }
            } message: {
                Text(taskMessage ?? "")
            }
        }
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            Rectangle().fill(SPAColor.navyDark).ignoresSafeArea(edges: .top)
            VStack(alignment: .leading, spacing: 22) {
                HStack(spacing: 10) {
                 
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SHARJAH POLICE ACADEMY")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(.white.opacity(0.65))
                        Text("Taskflow")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.white)
                    }
                }

                HStack(spacing: 0) {
                    stat(value: vm.screenData?.activeTasksCount ?? 0, title: "ACTIVE TASKS")
                    divider
                    stat(value: vm.screenData?.certificatesCount ?? 0, title: "CERTIFICATES")
                    divider
                    stat(value: vm.screenData?.pendingTasksCount ?? 0, title: "PENDING")
                }
                .padding(.vertical, 16)
                .background(Color.white.opacity(0.12))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.18), lineWidth: 1))
                .cornerRadius(14)
            }
            .padding(.horizontal, 24)
            .padding(.top, 42)
            .padding(.bottom, 24)
        }
        .frame(height: 190)
        .clipShape(.rect(bottomLeadingRadius: 26, bottomTrailingRadius: 26))
        .padding(.horizontal, -24)
    }

    private func stat(value: Int, title: String) -> some View {
        VStack(spacing: 6) {
            Text("\(value)")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Text(LocalizedStringKey(title))
                .font(.system(size: 10, weight: .semibold))
                .foregroundColor(.white.opacity(0.65))
        }
        .frame(maxWidth: .infinity)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.16)).frame(width: 1, height: 46)
    }

    private var filters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(TasksViewModel.TaskFilter.allCases, id: \.self) { filter in
                    Button {
                        vm.selectedFilter = filter
                    } label: {
                        Text(LocalizedStringKey(filter.rawValue))
                            .font(.system(size: 13, weight: .semibold))
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                            .foregroundColor(vm.selectedFilter == filter ? .white : SPAColor.textSecondary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(vm.selectedFilter == filter ? SPAColor.gold : Color.white)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .stroke(
                                        SPAColor.divider.opacity(0.7),
                                        lineWidth: vm.selectedFilter == filter ? 0 : 1
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
        .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
    }
    private var prioritySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("Priority Tasks").font(.system(size: 17, weight: .bold)); Spacer(); CountBadgeText(count: vm.priorityTasks.count, suffix: "urgent") }
            ForEach(vm.priorityTasks) { task in
                TaskCard(task: task, isPriority: true) { openTask(task) }
            }
        }
    }

    private var allTasksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text("All Tasks").font(.system(size: 17, weight: .bold)); Spacer(); CountBadgeText(count: vm.filteredBase.count, suffix: "total") }
            ForEach(vm.allTasks) { task in
                TaskCard(task: task, isPriority: false) { openTask(task) }
            }
            if vm.visibleCount < vm.filteredBase.count {
                Button { vm.loadMore() } label: {
                    Label(LocalizedStringKey("Load More Tasks"), systemImage: "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(SPAColor.navyMid)
                        .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity)
                .buttonStyle(.plain)
            }
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "chart.pie.fill")
                Text(LocalizedStringKey("Task Progress"))
            }
            .font(.system(size: 16, weight: .bold))
            ProgressMetric(title: "Overall Completion", value: vm.screenData?.progress.overallCompletion ?? 0, text: "\(vm.screenData?.progress.overallCompletion ?? 0)%")
            ProgressMetric(title: "Submitted", value: submittedPercent, text: "\(vm.screenData?.progress.submittedCount ?? 0) / \(vm.screenData?.progress.totalCount ?? 0)")
            ProgressMetric(title: "Overdue", value: overduePercent, text: "\(vm.screenData?.progress.overdueCount ?? 0) / \(vm.screenData?.progress.totalCount ?? 0)")
            HStack(spacing: 12) {
                SmallMetric(title: "Avg. Grade", value: "\(vm.screenData?.progress.averageGrade ?? 0)%")
                SmallMetric(title: "This Week", value: "+\(vm.screenData?.progress.xpThisWeek ?? 0) XP")
            }
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SPAColor.divider, lineWidth: 1))
    }

    private var submittedPercent: Int {
        let p = vm.screenData?.progress
        guard let total = p?.totalCount, total > 0 else { return 0 }
        return Int(Double(p?.submittedCount ?? 0) / Double(total) * 100)
    }

    private var overduePercent: Int {
        let p = vm.screenData?.progress
        guard let total = p?.totalCount, total > 0 else { return 0 }
        return Int(Double(p?.overdueCount ?? 0) / Double(total) * 100)
    }

    private var deadlinesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "calendar")
                    Text(LocalizedStringKey("Upcoming Deadlines"))
                }
                .font(.system(size: 16, weight: .bold))

                Spacer()

                Text("See All →")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(SPAColor.navyMid)
            }
            ForEach(vm.screenData?.upcomingDeadlines ?? []) { deadline in
                HStack(spacing: 12) {
                    Image(systemName: deadline.status.lowercased().contains("over") ? "exclamationmark.triangle.fill" : "clock.fill")
                        .foregroundColor(deadline.status.lowercased().contains("over") ? .red : SPAColor.warning)
                        .frame(width: 34, height: 34)
                        .background((deadline.status.lowercased().contains("over") ? Color.red : SPAColor.warning).opacity(0.12))
                        .clipShape(Circle())
                    VStack(alignment: .leading, spacing: 3) {
                        Text(deadline.title).font(.system(size: 14, weight: .bold))
                        Text(deadline.status).font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
                    }
                    Spacer()
                    if let days = deadline.daysRemaining { days <= 0 ? AnyView(BadgeText("Past Due")) : AnyView(DaysBadgeText(days: days)) }
                }
                .padding(14)
                .background(Color.white)
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(SPAColor.divider, lineWidth: 1))
            }
        }
        .padding(18)
        .background(Color.white)
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(SPAColor.divider, lineWidth: 1))
    }

    private func openTask(_ task: TaskItem) {
        let type = task.type.lowercased()
        if type.contains("assignment") {
            taskRoute = TaskNavigationRoute(kind: .assignment, id: task.assignId ?? task.id, title: task.title)
        } else if type.contains("exam") || type.contains("quiz") {
            taskRoute = TaskNavigationRoute(kind: .quiz, id: task.assignId ?? task.cmid ?? task.id, title: task.title)
        } else if type.contains("survey") || type.contains("feedback") {
            guard let cmid = task.assignId ?? task.cmid else { taskMessage = String(localized: "This task cannot be opened."); return }
            taskRoute = TaskNavigationRoute(kind: .survey, id: cmid, title: task.title)
        } else if type.contains("certificate") {
            taskMessage = String(localized: "Open the certificate from the course overview after completing the required activities.")
        } else if type.contains("scorm") {
            guard let cmid = task.cmid else { taskMessage = String(localized: "This task cannot be opened."); return }
            taskRoute = TaskNavigationRoute(kind: .scorm, id: cmid, title: task.title)
        } else {
            guard let cmid = task.cmid else { taskMessage = String(localized: "This task cannot be opened."); return }
            taskRoute = TaskNavigationRoute(kind: .lesson, id: cmid, title: task.title)
        }
    }
}

struct TaskNavigationRoute: Identifiable, Hashable {
    enum Kind: Hashable { case assignment, quiz, survey, lesson, scorm }
    let kind: Kind
    let id: Int
    let title: String
    var identity: String { "\(kind)-\(id)-\(title)" }
}
