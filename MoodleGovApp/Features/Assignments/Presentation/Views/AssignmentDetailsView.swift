//
//  AssignmentDetailsView.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 12/06/2026.
//

import SwiftUI

struct AssignmentDetailsView: View {
    let assignmentId: Int
    let courseId: Int

    @StateObject private var vm: AssignmentDetailViewModel
    @State private var navigateToSubmission = false
    @Environment(\.dismiss) private var dismiss

    init(assignmentId: Int, courseId: Int) {
        self.assignmentId = assignmentId
        self.courseId = courseId
        _vm = StateObject(wrappedValue: AppAssembly.shared.makeAssignmentDetailsViewModel(assignmentId: assignmentId))
    }

    private var details: AssignmentDetails? { vm.assignmentDetails }

    private var formattedStatus: String {
        let value = details?.submissionStatusText?.nilIfEmpty
            ?? details?.submissionStatus?.nilIfEmpty
            ?? details?.assignmentStatus.nilIfEmpty
            ?? "Pending"
        return value.replacingOccurrences(of: "_", with: " ").capitalized
    }

    private var dueDateText: String? {
        if let deadline = details?.deadlineDisplay?.nilIfEmpty {
            return deadline
        }
        if let due = details?.dueDate {
            return due.formattedUnixDate
        }
        return nil
    }

    private var hasOverview: Bool {
        details?.description?.nilIfEmpty != nil
    }

    private var hasLearningObjective: Bool {
        details?.learningObjective?.nilIfEmpty != nil
    }

    private var hasInstructions: Bool {
        details?.instructions?.nilIfEmpty != nil
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header

                    VStack(spacing: 16) {
                        if let dueDateText {
                            dueCard(dueDateText)
                        }

                        if hasOverview {
                            infoCard(
                                icon: "doc.text.magnifyingglass",
                                title: "Overview",
                                text: details?.description ?? ""
                            )
                        }

                        LazyVGrid(
                            columns: [
                                GridItem(.flexible(), spacing: 12),
                                GridItem(.flexible(), spacing: 12)
                            ],
                            spacing: 12
                        ) {
                            if details?.gradingPoints ?? 0 > 0 {
                                MetricBoxTile(
                                    icon: "star",
                                    title: String(localized: "POINTS"),
                                    value: "\(Int(details?.gradingPoints ?? 0))"
                                )
                            }

                            if details?.courseWeightPercent ?? 0 > 0 {
                                MetricBoxTile(
                                    icon: "percent",
                                    title: String(localized: "WEIGHT"),
                                    value: "\(Int(details?.courseWeightPercent ?? 0))%"
                                )
                            }

                            if details?.attemptsAllowed ?? 0 > 0 {
                                MetricBoxTile(
                                    icon: "arrow.counterclockwise",
                                    title: String(localized: "ATTEMPTS"),
                                    value: "\(details?.attemptsUsed ?? 0)/\(details?.attemptsAllowed ?? 0)"
                                )
                            }

                            if !vm.acceptedExtensions.isEmpty {
                                MetricBoxTile(
                                    icon: "doc.badge.gearshape",
                                    title: String(localized: "ACCEPTED"),
                                    value: vm.acceptedExtensionsText
                                )
                            }

                            if details?.maxFileSizeMB ?? 0 > 0 {
                                MetricBoxTile(
                                    icon: "tray.and.arrow.up",
                                    title: String(localized: "MAX FILE"),
                                    value: vm.maxFileSizeText
                                )
                            }

                            MetricBoxTile(
                                icon: "tag",
                                title: String(localized: "STATUS"),
                                value: formattedStatus
                            )
                        }

                        if hasLearningObjective {
                            infoCard(
                                icon: "target",
                                title: "Learning Objective",
                                text: details?.learningObjective ?? ""
                            )
                        }

                        if hasInstructions {
                            infoCard(
                                icon: "list.bullet.indent",
                                title: "Instructions",
                                text: details?.instructions ?? ""
                            )
                        }

                        if !vm.requirements.isEmpty {
                            requirementsCard
                        }

                        if let formats = details?.submissionFormats.nilIfEmpty {
                            infoCard(
                                icon: "square.and.pencil",
                                title: "Submission Formats",
                                text: formats
                            )
                        }

                        if let resources = details?.resources, !resources.isEmpty {
                            resourcesCard(resources)
                        }

                        statusCard

                        if !vm.isSubmitted {
                            Button(action: { navigateToSubmission = true }) {
                                HStack(spacing: 6) {
                                    Text("Start Assignment")
                                    Image(systemName: "arrow.right")
                                }
                                .font(SPFont.titleCard())
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(SPAColor.gold)
                                .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 8)
                            .padding(.bottom, 24)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .task {
            await vm.load(assignmentId: assignmentId, courseId: courseId)
        }
        .refreshOnReconnect(screenName: "AssignmentDetails") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load(assignmentId: assignmentId, courseId: courseId)
        }
        .overlay {
            if vm.isLoading {
                SPALoadingOverlay()
            }
        }
        .navigationDestination(isPresented: $navigateToSubmission) {
            AssignmentSubmissionView(vm: vm)
        }
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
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

                    Text("Assignments Details")
                        .font(SPFont.headingL())
                        .foregroundColor(.white)

                    Spacer()

                    Color.clear
                        .frame(width: 36, height: 36)
                }
                .padding(.top, 10)

                HStack(spacing: 8) {
                    Text(String(localized: String.LocalizationValue(formattedStatus)))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(SPAColor.navyMid.opacity(0.6))
                        .cornerRadius(20)

                    if let courseName = details?.courseName.nilIfEmpty {
                        Text(String(localized: String.LocalizationValue(courseName)))
                            .font(SPFont.bodySecondary())
                            .foregroundColor(.white.opacity(0.8))
                    }
                }
                .padding(.top, 4)

                Text(String(localized: String.LocalizationValue(details?.assignmentTitle ?? vm.assignment?.title ?? "Assignment")))
                    .font(SPFont.headingXL())
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    private func dueCard(_ dueDateText: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "clock")
                .foregroundColor(SPAColor.warning)
                .font(.system(size: 16, weight: .medium))

            VStack(alignment: .leading, spacing: 1) {
                Text("\(String(localized: "Due:")) \(dueDateText)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(SPAColor.warning)

                if let label = details?.dueLabel?.nilIfEmpty {
                    Text(String(localized: String.LocalizationValue(label)))
                        .font(.system(size: 11))
                        .foregroundColor(SPAColor.textSecondary)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(SPAColor.warning.opacity(0.05))
        .cornerRadius(14)
    }

    private func infoCard(icon: String, title: LocalizedStringKey, text: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundColor(SPAColor.gold)

                Text(title)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
            }

            Text(String(localized: String.LocalizationValue(text)))
                .font(SPFont.bodyPrimary())
                .foregroundColor(SPAColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .cornerRadius(18)
    }

    private var requirementsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "checklist")
                    .foregroundColor(SPAColor.gold)

                Text("Requirements")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(vm.requirements, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundColor(SPAColor.gold)
                        Text(String(localized: String.LocalizationValue(item)))
                            .font(SPFont.bodyPrimary())
                            .foregroundColor(SPAColor.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(SPAColor.gold.opacity(0.04))
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.gold.opacity(0.15), lineWidth: 1)
        )
    }

    private func resourcesCard(_ resources: [CourseResource]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "folder")
                    .foregroundColor(SPAColor.navyDark)

                Text("Resources")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
            }

            ForEach(resources) { resource in
                ResourceFileRow(
                    name: resource.name,
                    metadata: resourceMeta(resource),
                    icon: resourceIcon(resource)
                )
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(18)
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(vm.isSubmitted ? SPAColor.success.opacity(0.12) : SPAColor.surface)
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: vm.isSubmitted ? "checkmark.circle.fill" : "doc.badge.arrow.up")
                        .font(.system(size: 14))
                        .foregroundColor(vm.isSubmitted ? SPAColor.success : SPAColor.textSecondary)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("Status")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)

                Text(String(localized: String.LocalizationValue(formattedStatus)))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.01), radius: 4, x: 0, y: 2)
    }
}

private func resourceMeta(_ resource: CourseResource) -> String {
    let name = resource.fileName ?? resource.name
    let ext = URL(fileURLWithPath: name).pathExtension.uppercased()

    if !ext.isEmpty {
        return ext
    }

    if let mime = resource.mimeType, !mime.isEmpty {
        return mime.uppercased()
    }

    if let type = resource.resourceType, !type.isEmpty {
        return type.uppercased()
    }

    return "FILE"
}

private func resourceIcon(_ resource: CourseResource) -> String {
    let meta = resourceMeta(resource)

    if meta.contains("PDF") {
        return "doc.fill"
    }

    if meta.contains("DOC") {
        return "doc.richtext.fill"
    }

    if meta.contains("JPG") || meta.contains("PNG") || meta.contains("IMAGE") {
        return "photo.fill"
    }

    return "doc.text.fill"
}
