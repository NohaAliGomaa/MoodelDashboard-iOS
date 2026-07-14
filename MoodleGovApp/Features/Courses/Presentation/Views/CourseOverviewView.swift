import SwiftUI

struct CourseOverviewView: View {
    let courseId: Int

    @StateObject private var vm: CourseOverviewViewModel
    @StateObject private var profileVM: ProfileViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var expandedModuleId: Int?
    @State private var availabilityMessage: String?

    init(courseId: Int) {
        self.courseId = courseId
        _vm = StateObject(wrappedValue: AppAssembly.shared.makeCourseOverviewViewModel(courseId: courseId))
        _profileVM = StateObject(wrappedValue: AppAssembly.shared.makeProfileViewModel())
    }

    private var courseDetail: CourseDetail? { vm.courseDetail }
    private var modules: [CourseModule] { courseDetail?.modules ?? [] }
    private var resources: [CourseResource] { courseDetail?.resources ?? [] }

    private var visibleModules: [CourseModule] {
        modules.filter { module in
            !(module.moduleNumber < 1 || (module.activities.isEmpty && module.moduleDescription?.nilIfEmpty != nil))
        }
    }

    private var nextAssignmentActivity: ModuleActivity? {
        vm.nextAssignment
    }

    
    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header

                    VStack(spacing: 18) {
                        moduleOverviewDescriptionSection
                        nextRequiredAssignmentSection
                        resourcesSection
                        modulesAccordionSection
                        Spacer(minLength: 40)
                    }
                    .padding(.top, 22)
                }
            }
            .refreshable {
                await vm.load(courseId: courseId)
            }
        }
        .navigationBarHidden(true)
        .task {
            await vm.load(courseId: courseId)
        }
        .onChange(of: vm.courseDetail?.id) { _, _ in
            expandFirstAvailableModuleIfNeeded()
        }
        .refreshOnReconnect(screenName: "CourseDetails") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load(courseId: courseId)
        }
        .overlay {
            if vm.isLoading { SPALoadingOverlay() }
        }
        .alert(String(localized: "Unavailable"), isPresented: Binding(get: { availabilityMessage != nil }, set: { if !$0 { availabilityMessage = nil } })) {
            Button(String(localized: "OK"), role: .cancel) { availabilityMessage = nil }
        } message: {
            Text(availabilityMessage ?? "")
        }
    }

    private func expandFirstAvailableModuleIfNeeded() {
        guard expandedModuleId == nil else { return }
        let moduleId = visibleModules.first(where: { !$0.moduleLocked })?.moduleId
        guard let moduleId else { return }
        Task { @MainActor in
            if expandedModuleId == nil {
                expandedModuleId = moduleId
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        ZStack(alignment: .top) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                    }

                    Spacer()

                    Button(action: {}) {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.white)
                            .rotationEffect(.degrees(90))
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.15))
                            .clipShape(Circle())
                    }
                }
                .padding(.top, 10)

                Text(String(localized: String.LocalizationValue(courseDetail?.courseStatus ?? vm.derivedStatusLabel)))
                    .font(SPFont.label())
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.18))
                    .cornerRadius(20)

                VStack(alignment: .leading, spacing: 8) {
                    Text(courseDetail?.courseTitle ?? courseDetail?.title ?? String(localized: "Course Overview"))
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                        Text((courseDetail?.instructorName.nilIfEmpty) ?? String(localized: "Course Instructor"))
                    }
                    .font(SPFont.titleCard())
                    .foregroundColor(.white.opacity(0.82))

                    HStack(spacing: 14) {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                            Text(courseDateText)
                        }

                        if courseDetail?.courseStatus == "completed" {
                            HStack(spacing: 4) {
                                Image(systemName: "rosette")
                                Text(String(localized: "certificate"))
                            }
                        }
                    }
                    .font(SPFont.label())
                    .foregroundColor(.white.opacity(0.72))
                }
                .padding(.top, 4)

                VStack(spacing: 8) {
                    HStack {
                        Text(String(localized: "OVERALL COURSE PROGRESS"))
                            .font(SPFont.labelCategory())
                            .tracking(0.5)
                        Spacer()
                        Text("\(courseDetail?.courseProgress ?? vm.overallProgress)%")
                            .font(SPFont.label())
                    }
                    .foregroundColor(.white)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white.opacity(0.2))
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.white)
                                .frame(width: geo.size.width * CGFloat(min(courseDetail?.courseProgress ?? vm.overallProgress, 100)) / 100)
                        }
                    }
                    .frame(height: 6)
                }
                .padding(15)
                .background(Color.white.opacity(0.08))
                .cornerRadius(14)
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.1), lineWidth: 1))
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    private var courseDateText: String {
        let start = courseDetail?.startDate?.formattedUnixDate
        let endValue = courseDetail?.endDate
        let end = (endValue == nil || endValue == 0) ? nil : endValue?.formattedUnixDate

        switch (start, end) {
        case let (.some(start), .some(end)): return "\(start) - \(end)"
        case let (.some(start), nil): return start
        default: return String(localized: "N/A")
        }
    }


    @ViewBuilder
    private var moduleOverviewDescriptionSection: some View {
        if let module = modules.first(where: { $0.moduleNumber < 1 || ($0.activities.isEmpty && $0.moduleDescription?.nilIfEmpty != nil) }) {
            ModuleDescriptionCard(module: module, onUnavailableTap: {})
                .padding(.horizontal, 24)
        }
    }

    // MARK: - 1) Next Assignment

    @ViewBuilder
    private var nextRequiredAssignmentSection: some View {
        if let nextAssign = nextAssignmentActivity {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "NEXT REQUIRED ASSIGNMENT"))
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)
                    .tracking(0.5)

                HStack(spacing: 14) {
                    Circle()
                        .fill(SPAColor.warning.opacity(0.1))
                        .frame(width: 48, height: 48)
                        .overlay(Image(systemName: "doc.text.fill").foregroundColor(SPAColor.warning))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(nextAssign.activityTitle)
                            .font(SPFont.titleCard())
                            .foregroundColor(SPAColor.textPrimary)

                        if let dueDate = nextAssign.activityDueDate {
                            HStack(spacing: 4) {
                                Image(systemName: "clock.fill")
                                Text(dueDate.formattedUnixDate)
                            }
                            .font(SPFont.label())
                            .foregroundColor(SPAColor.warning)
                        }
                    }

                    Spacer()
                }
                .padding(16)
                .background(Color.white)
                .cornerRadius(18)
                .shadow(color: .black.opacity(0.02), radius: 6, y: 3)

                NavigationLink {
                    AssignmentDetailsView(
                        assignmentId: nextAssign.assignid == 0 ? nextAssign.cmid : nextAssign.assignid,
                        courseId: courseId
                    )
                } label: {
                    HStack {
                        Text(String(localized: "Review Assignment"))
                        Image(systemName: "arrow.right")
                    }
                    .font(SPFont.titleCard())
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(SPAColor.gold)
                    .cornerRadius(14)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, 24)
        }
    }

    // MARK: - 2) Horizontal Module Cards

    @ViewBuilder
    private var courseModulesSliderSection: some View {
        // 2) HORIZONTAL COURSE ACTIVITIES SLIDER CARDS
        let modules = (vm.courseDetail?.modules ?? []).filter { module in
            module.moduleProgress > 0
        }

        if !modules.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(String(localized: "Course Modules"))
                        .font(SPFont.headingL())
                        .foregroundColor(SPAColor.textPrimary)

                    Spacer()

                    Text("\(modules.count) \(String(localized: "Modules"))")
                        .font(SPFont.label())
                        .foregroundColor(SPAColor.textSecondary)
                }
                .padding(.horizontal, 24)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(Array(modules.enumerated()), id: \.element.moduleId) { index, module in
                            ModuleSliderCard(module: module, index: index)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 4)
                }
            }
        }
    }

    // MARK: - 3) Accordion

    @ViewBuilder
    private var modulesAccordionSection: some View {
        if !visibleModules.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(visibleModules, id: \.moduleId) { module in
                    ModuleAccordionRow(
                        module: module,
                        isExpanded: expandedModuleId == module.moduleId,
                        onToggle: {
                            guard !module.moduleLocked else {
                                availabilityMessage = module.availabilityMessage?.nilIfEmpty
                                    ?? String(localized: "This module is locked.")
                                return
                            }

                            withAnimation(.easeInOut(duration: 0.22)) {
                                expandedModuleId = expandedModuleId == module.moduleId ? nil : module.moduleId
                            }
                        },
                        courseId: courseId,
                        hasCertificate: courseDetail?.hasCertificate ?? false,
                        courseTitle: courseDetail?.courseTitle ?? courseDetail?.title
                    )
                }
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - 4) Resources

    @ViewBuilder
    private var resourcesSection: some View {
        if !resources.isEmpty {
            NavigationLink {
                CourseResourcesView(courseId: courseId)
            } label: {
                HStack(spacing: 16) {
                    Circle()
                        .fill(SPAColor.gold.opacity(0.10))
                        .frame(width: 58, height: 58)
                        .overlay(
                            Image(systemName: "folder.fill")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundColor(SPAColor.gold)
                        )

                    VStack(alignment: .leading, spacing: 7) {
                        Text(String(localized: "Course Resources"))
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(SPAColor.textPrimary)
                            .lineLimit(2)

                        Text("\(resources.count) \(String(localized: "available resources"))")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundColor(SPAColor.textSecondary)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 12)

                    Image(systemName: "chevron.forward")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 22)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(Color.black.opacity(0.06), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.025), radius: 8, x: 0, y: 3)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
        }
    }
}
