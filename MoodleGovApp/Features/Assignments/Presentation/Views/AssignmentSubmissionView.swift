import SwiftUI
import UniformTypeIdentifiers

struct AssignmentSubmissionView: View {
    @ObservedObject var vm: AssignmentDetailViewModel
    @State private var submissionType: String = "file"
    @Environment(\.dismiss) private var dismiss
    @AppStorage("selected_language") private var selectedLanguage: String = "en"

    @State private var isFilePickerPresented = false
    @State private var localFileName: String = ""
    @State private var localFileSizeLabel: String = ""
    @State private var showConfirmSubmissionSheet = false

    private var prefill: AssignmentSubmitPrefill? { vm.submissionPrefill }

    private var deadlineText: String {
        prefill?.deadlineDisplay?.nilIfEmpty
            ?? prefill?.deadlineTimestamp?.formattedUnixDate
            ?? vm.assignmentDetails?.deadlineDisplay?.nilIfEmpty
            ?? vm.assignment?.dueDate?.formattedUnixDate
            ?? String(localized: "No deadline")
    }

    private var timeRemainingText: String {
        let seconds = prefill?.timeRemainingSeconds ?? vm.assignmentDetails?.timeRemainingSeconds ?? 0
        guard seconds > 0 else { return String(localized: "Expired") }

        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60

        if days > 0 {
            return "\(days)d \(hours)h"
        }

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }

        return "\(minutes)m"
    }

    private var timeRemainingBadgeText: String {
        let seconds = prefill?.timeRemainingSeconds ?? vm.assignmentDetails?.timeRemainingSeconds ?? 0
        guard seconds > 0 else { return String(localized: "Expired") }

        let days = seconds / 86_400
        if days > 0 {
            return String(format: String(localized: "%lld d left"), days)
        }

        let hours = (seconds % 86_400) / 3_600
        if hours > 0 {
            return String(format: String(localized: "%lld h left"), hours)
        }

        let minutes = max((seconds % 3_600) / 60, 1)
        return String(format: String(localized: "%lld m left"), minutes)
    }


    private var confirmSubmissionFiles: [ConfirmSubmissionFile] {
        if submissionType == "text" {
            return [
                ConfirmSubmissionFile(
                    name: String(localized: "Online text submission"),
                    sizeLabel: String(localized: "Text Entry"),
                    systemIcon: "text.alignleft"
                )
            ]
        }

        if !localFileName.isEmpty {
            return [
                ConfirmSubmissionFile(
                    name: localFileName,
                    sizeLabel: localFileSizeLabel.isEmpty ? String(localized: "Ready") : localFileSizeLabel,
                    systemIcon: "doc.fill"
                )
            ]
        }

        if let uploadedFile = vm.uploadedFile {
            return [
                ConfirmSubmissionFile(
                    name: uploadedFile.fileName ?? "submission.pdf",
                    sizeLabel: String(localized: "Uploaded"),
                    systemIcon: "doc.fill"
                )
            ]
        }

        if let draft = prefill?.existingDraft,
           draft.hasDraft,
           let fileName = draft.fileName?.nilIfEmpty {
            return [
                ConfirmSubmissionFile(
                    name: fileName,
                    sizeLabel: draft.fileSizeMB.map { String(format: "%.1f MB", $0) } ?? String(localized: "Draft"),
                    systemIcon: "doc.badge.clock"
                )
            ]
        }

        return []
    }


    private var canSubmitCurrentType: Bool {
        if submissionType == "text" {
            return vm.hasTextSubmission && !vm.onlineText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        return vm.hasFileSubmission && vm.uploadedFile?.draftItemId != nil
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    header

                    VStack(spacing: 20) {
                        deadlineCard

                        if vm.hasFileSubmission || vm.hasTextSubmission {
                            submissionTypeCard
                        }

                        if submissionType == "file", vm.hasFileSubmission {
                            fileUploadCard
                        }

                        if submissionType == "text", vm.hasTextSubmission {
                            textSubmissionCard
                        }

                        if vm.isUploading {
                            loadingUploadCard
                        } else if vm.uploadedFile != nil || !localFileName.isEmpty {
                            uploadedFileCard
                        } else if let draft = prefill?.existingDraft, draft.hasDraft {
                            existingDraftCard(draft)
                        }

                        if !vm.requirements.isEmpty {
                            requirementsCard
                        }

                        if vm.hasCommentsSubmission {
                            commentsCard
                        }

                        integrityCard

                        if let err = vm.errorMessage {
                            Text(err)
                                .font(SPFont.bodySecondary())
                                .foregroundColor(SPAColor.warning)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if let success = vm.successMessage {
                            Text(success)
                                .font(SPFont.bodySecondary())
                                .foregroundColor(SPAColor.success)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        submitButton
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            if !vm.hasFileSubmission && vm.hasTextSubmission {
                submissionType = "text"
            } else {
                submissionType = vm.preferredSubmissionType
            }
        }
        .fileImporter(
            isPresented: $isFilePickerPresented,
            allowedContentTypes: allowedContentTypes,
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
        .sheet(isPresented: $showConfirmSubmissionSheet) {
            ConfirmSubmissionSheet(
                assignmentTitle: prefill?.assignmentTitle ?? vm.assignment?.title ?? String(localized: "Assignment"),
                courseName: prefill?.courseName ?? vm.assignment?.courseName ?? String(localized: "Course"),
                deadlineText: deadlineText,
                timeRemainingBadgeText: timeRemainingBadgeText,
                files: confirmSubmissionFiles,
                onConfirm: {
                    await vm.submitAssignment(submissionType: submissionType)
                    return vm.errorMessage == nil
                },
                onDismiss: {
                    showConfirmSubmissionSheet = false
                    dismiss()
                }
            )
            .environment(\.locale, Locale(identifier: selectedLanguage))
            .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
            .id(selectedLanguage)
            .presentationDetents([.large])
            .presentationDragIndicator(.hidden)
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

                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                        Text(timeRemainingText)
                    }
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(SPAColor.warning)
                    .cornerRadius(10)

                    Spacer()

                    Color.clear.frame(width: 36, height: 36)
                }
                .padding(.top, 10)

                VStack(alignment: .leading, spacing: 4) {
                    if let courseName = prefill?.courseName.nilIfEmpty ?? vm.assignment?.courseName?.nilIfEmpty {
                        Text(String(localized: String.LocalizationValue(courseName.uppercased())))
                            .font(SPFont.labelCategory())
                            .foregroundColor(.white.opacity(0.6))
                    }

                    Text(String(localized: String.LocalizationValue(prefill?.assignmentTitle ?? vm.assignment?.title ?? "Assignment")))
                        .font(SPFont.headingXL())
                        .foregroundColor(.white)
                }
                .padding(.top, 6)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }

    private var deadlineCard: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "hourglass")
                    Text("TIME REMAINING")
                }
                .font(SPFont.labelCategory())
                .foregroundColor(SPAColor.textSecondary)

                Text(timeRemainingText)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("DEADLINE")
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)

                Text(deadlineText)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.01), radius: 4, y: 2)
    }

    private var submissionTypeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Submission Type")
                .font(SPFont.headingL())
                .foregroundColor(SPAColor.textPrimary)

            if vm.hasFileSubmission && vm.hasTextSubmission {
                HStack(spacing: 12) {
                    TypeSelectRowTile(
                        icon: "Container (1)",
                        title: String(localized: "File Upload"),
                        isSelected: submissionType == "file"
                    ) {
                        submissionType = "file"
                    }

                    TypeSelectRowTile(
                        icon: "Keyboard",
                        title: String(localized: "Text Entry"),
                        isSelected: submissionType == "text"
                    ) {
                        submissionType = "text"
                    }
                }
            } else if vm.hasFileSubmission {
                singleTypeRow(icon: "tray.and.arrow.up.fill", title: "File Upload")
            } else if vm.hasTextSubmission {
                singleTypeRow(icon: "keyboard.fill", title: "Text Entry")
            }
        }
    }

    private func singleTypeRow(icon: String, title: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(SPAColor.gold.opacity(0.15))
                .frame(width: 42, height: 42)
                .overlay(
                    Image(systemName: icon)
                        .foregroundColor(SPAColor.gold)
                )

            Text(title)
                .font(SPFont.titleCard())
                .foregroundColor(SPAColor.textPrimary)

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(SPAColor.success)
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
    }

    private var fileUploadCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Upload File")
                .font(SPFont.headingL())
                .foregroundColor(SPAColor.textPrimary)

            VStack(spacing: 12) {
                Circle()
                    .fill(SPAColor.navyMid.opacity(0.12))
                    .frame(width: 44, height: 44)
                    .overlay(
                        Image(systemName: "arrow.up.doc.fill")
                            .foregroundColor(SPAColor.navyDark)
                    )

                Text("Tap to browse file")
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)

                Text("\(vm.acceptedExtensionsText) · Max \(vm.maxFileSizeText)")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(.center)

                Button(action: { isFilePickerPresented = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                        Text("Browse Files")
                    }
                    .font(SPFont.label())
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(SPAColor.navyMid)
                    .cornerRadius(20)
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(SPAColor.divider, style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                    .background(Color.white.cornerRadius(16))
            )
        }
    }

    private var textSubmissionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Submission Text")
                .font(SPFont.headingL())
                .foregroundColor(SPAColor.textPrimary)

            TextField(String(localized: "Write your answer here..."), text: $vm.onlineText, axis: .vertical)
                .font(SPFont.bodyPrimary())
                .padding(14)
                .frame(minHeight: 140, alignment: .topLeading)
                .background(Color.white)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
        }
    }

    private var loadingUploadCard: some View {
        HStack {
            Spacer()
            ProgressView(String(localized: "Uploading to Portal..."))
            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
    }

    private var uploadedFileCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 24))
                .foregroundColor(SPAColor.warning)

            VStack(alignment: .leading, spacing: 2) {
                Text(localFileName.isEmpty ? (vm.uploadedFile?.fileName ?? "submission.pdf") : localFileName)
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(1)

                Text(localFileSizeLabel.isEmpty ? String(localized: "Uploaded") : "\(localFileSizeLabel) \(String(localized: "· Ready"))")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            Spacer()

            Button(action: {
                vm.uploadedFile = nil
                vm.saveResult = nil
                localFileName = ""
                localFileSizeLabel = ""
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(SPAColor.textSecondary)
            }
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
    }

    private func existingDraftCard(_ draft: ExistingDraft) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.badge.clock")
                .font(.system(size: 24))
                .foregroundColor(SPAColor.gold)

            VStack(alignment: .leading, spacing: 2) {
                Text(draft.fileName ?? "Existing draft")
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(1)

                Text(existingDraftMeta(draft))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
    }

    private var requirementsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill")
                Text("REQUIREMENTS")
            }
            .font(SPFont.labelCategory())
            .foregroundColor(SPAColor.gold)

            VStack(alignment: .leading, spacing: 7) {
                ForEach(vm.requirements, id: \.self) { item in
                    Text("•  \(item)")
                }
            }
            .font(SPFont.bodySecondary())
            .foregroundColor(SPAColor.textSecondary)
            .padding(.leading, 4)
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

    private var commentsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Comments (Optional)")
                .font(SPFont.headingL())
                .foregroundColor(SPAColor.textPrimary)

            TextField(String(localized: "Add any notes for your instructor..."), text: $vm.comments, axis: .vertical)
                .font(SPFont.bodyPrimary())
                .padding(14)
                .frame(height: 100, alignment: .topLeading)
                .background(Color.white)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(SPAColor.divider, lineWidth: 1)
                )
        }
    }

    private var integrityCard: some View {
        Button(action: { vm.integrityAccepted.toggle() }) {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(vm.integrityAccepted ? SPAColor.gold : Color.clear)
                        .frame(width: 18, height: 18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(vm.integrityAccepted ? SPAColor.gold : SPAColor.divider, lineWidth: 1.5)
                        )

                    if vm.integrityAccepted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                .padding(.top, 2)

                Text("I confirm this submission follows academy integrity rules and is my original work.")
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.leading)

                Spacer()
            }
            .padding(14)
            .background(Color.white)
            .cornerRadius(14)
        }
        .buttonStyle(.plain)
    }

    private var submitButton: some View {
        Button(action: {
            guard vm.integrityAccepted else {
                vm.errorMessage = "You must accept the integrity statement."
                return
            }

            showConfirmSubmissionSheet = true
        }) {
            HStack(spacing: 6) {
                if vm.isSubmitting {
                    ProgressView().tint(.white)
                } else {
                    Text("Submit Assignment")
                    Image(systemName: "arrow.right")
                }
            }
            .font(SPFont.titleCard())
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background((canSubmitCurrentType && vm.integrityAccepted) ? SPAColor.gold : SPAColor.textSecondary.opacity(0.35))
            .cornerRadius(14)
        }
        .disabled(vm.isSubmitting || vm.isUploading || !canSubmitCurrentType || !vm.integrityAccepted)
        .buttonStyle(.plain)
        .padding(.top, 8)
        .padding(.bottom, 32)
    }

    private var allowedContentTypes: [UTType] {
        let extensions = vm.acceptedExtensions.map { $0.lowercased() }

        var types: [UTType] = []

        for ext in extensions {
            if let type = UTType(filenameExtension: ext) {
                types.append(type)
            }
        }

        return types.isEmpty ? [.pdf, .plainText, .image] : types
    }

    private func existingDraftMeta(_ draft: ExistingDraft) -> String {
        var values: [String] = []

        if let size = draft.fileSizeMB {
            values.append(String(format: "%.1f MB", size))
        }

        if let time = draft.uploadTime {
            values.append(time.formattedUnixDate)
        }

        return values.isEmpty ? String(localized: "Draft available") : values.joined(separator: " · ")
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let selectedURL = urls.first else { return }

            guard selectedURL.startAccessingSecurityScopedResource() else { return }
            defer { selectedURL.stopAccessingSecurityScopedResource() }

            do {
                let fileData = try Data(contentsOf: selectedURL)
                let fileName = selectedURL.lastPathComponent
                let ext = selectedURL.pathExtension.uppercased()

                if !vm.acceptedExtensions.isEmpty,
                   !vm.acceptedExtensions.map({ $0.uppercased() }).contains(ext) {
                    vm.errorMessage = "This file type is not accepted. Allowed: \(vm.acceptedExtensionsText)."
                    return
                }

                let resources = try selectedURL.resourceValues(forKeys: [.fileSizeKey])
                if let fileSize = resources.fileSize {
                    let maxMB = vm.submissionPrefill?.maxFileSizeMB ?? vm.assignmentDetails?.maxFileSizeMB ?? 0
                    let sizeMB = Double(fileSize) / 1024.0 / 1024.0

                    if maxMB > 0, sizeMB > Double(maxMB) {
                        vm.errorMessage = "File is larger than the allowed size: \(vm.maxFileSizeText)."
                        return
                    }

                    let formatter = ByteCountFormatter()
                    formatter.countStyle = .file
                    self.localFileSizeLabel = formatter.string(fromByteCount: Int64(fileSize))
                }

                self.localFileName = fileName

                Task {
                    await vm.uploadFile(
                        data: fileData,
                        fileName: fileName,
                        mimeType: UTType(filenameExtension: selectedURL.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
                    )
                }
            } catch {
                vm.errorMessage = "Failed to access local file: \(error.localizedDescription)"
            }

        case .failure(let error):
            vm.errorMessage = error.localizedDescription
        }
    }
}
