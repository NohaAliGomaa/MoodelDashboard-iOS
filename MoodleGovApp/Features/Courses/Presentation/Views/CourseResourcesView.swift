import SwiftUI
import QuickLook

struct CourseResourcesView: View {
    let courseId: Int
    @StateObject private var vm: CourseResourcesViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var previewURL: URL?
    @State private var downloadMessage: String?
    @State private var downloadingResourceId: Int?

    init(courseId: Int, viewModel: CourseResourcesViewModel? = nil) {
        self.courseId = courseId
        _vm = StateObject(wrappedValue: viewModel ?? AppAssembly.shared.makeCourseResourcesViewModel(courseId: courseId))
    }

    var body: some View {
        ZStack(alignment: .top) {
            SPAColor.surface.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    searchBar

                    if vm.groups.isEmpty {
                        emptyState
                    } else {
                        ForEach(vm.groups) { group in
                            resourceGroup(group)
                        }
                    }

                    Spacer(minLength: 30)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .task { await vm.load(courseId: courseId) }
        .refreshOnReconnect(screenName: "CourseResources") {
            guard !vm.isLoading else {
                print("[Connectivity] reconnect refresh skipped: request already running")
                return
            }
            await vm.load(courseId: courseId)
        }
        .overlay {
            if vm.isLoading {
                SPALoadingOverlay()
            }
        }
        .alert(String(localized: "Download"), isPresented: Binding(
            get: { downloadMessage != nil },
            set: { if !$0 { downloadMessage = nil } }
        )) {
            Button(String(localized: "OK"), role: .cancel) {
                downloadMessage = nil
            }
        } message: {
            Text(downloadMessage ?? "")
        }
        .sheet(isPresented: Binding(
            get: { previewURL != nil },
            set: { if !$0 { previewURL = nil } }
        )) {
            if let previewURL {
                ResourcePreview(url: previewURL)
            }
        }
    }

    private var header: some View {
        ZStack(alignment: .topLeading) {
            SPAHeaderBackground()
                .ignoresSafeArea(edges: .top)

            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.white.opacity(0.14))
                            .clipShape(Circle())
                    }

                    Spacer()

                    Text("Course Resources")
                        .font(SPFont.titleCard())
                        .foregroundColor(.white)

                    Spacer()

                    Color.clear.frame(width: 44, height: 44)
                }

                Text(vm.screenData?.courseTitle ?? "Course Resources")
                    .font(SPFont.headingXL())
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 18) {
                    Label(vm.screenData?.instructorName.nilIfEmpty ?? "Instructor", systemImage: "person.fill")
                    Label("\(vm.screenData?.totalResourcesCount ?? 0) Resources", systemImage: "doc.fill")
                }
                .font(SPFont.bodySecondary())
                .foregroundColor(.white.opacity(0.78))
            }
            .padding(.horizontal, 20)
            .padding(.top, 24)
            .padding(.bottom, 28)
        }
        .frame(height: 226)
        .clipShape(.rect(bottomLeadingRadius: 26, bottomTrailingRadius: 26))
        .padding(.horizontal, -20)
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)

            TextField("Search resources", text: $vm.searchText)
                .font(SPFont.bodyPrimary())
                .foregroundColor(SPAColor.textPrimary)

            if !vm.searchText.isEmpty {
                Button {
                    vm.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(SPAColor.textSecondary.opacity(0.7))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color.white)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 5, x: 0, y: 2)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Circle()
                .fill(SPAColor.navyMid.opacity(0.08))
                .frame(width: 58, height: 58)
                .overlay(
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundColor(SPAColor.navyMid)
                )

            Text(vm.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? String(localized: "No resources available") : String(localized: "No matching resources"))
                .font(SPFont.titleCard())
                .foregroundColor(SPAColor.textPrimary)

            Text(String(localized: "Try searching with another file name or resource type."))
                .font(SPFont.bodySecondary())
                .foregroundColor(SPAColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(Color.white)
        .cornerRadius(18)
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
    }

    private func resourceGroup(_ group: CourseResourceGroup) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(group.groupName)
                    .font(SPFont.headingL())
                    .foregroundColor(SPAColor.textPrimary)

                Spacer()

                Text("\(group.filesCount) files")
                    .font(SPFont.label())
                    .foregroundColor(SPAColor.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Color.white)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(SPAColor.divider, lineWidth: 1)
                    )
            }

            ForEach(group.files) { file in
                ResourceRow(
                    resource: file,
                    isDownloading: downloadingResourceId == file.id,
                    onDownload: {
                        Task {
                            await downloadAndPreview(file)
                        }
                    }
                )
            }
        }
    }

    @MainActor
    private func downloadAndPreview(_ resource: CourseResource) async {
        guard let remoteString = resource.fileUrl?.trimmingCharacters(in: .whitespacesAndNewlines),
              !remoteString.isEmpty,
              let remoteURL = URL(string: remoteString) else {
            downloadMessage = "File URL is not available."
            return
        }

        if remoteURL.isYouTubeOrDirectWebVideo {
            previewURL = remoteURL
            return
        }

        downloadingResourceId = resource.id
        defer { downloadingResourceId = nil }

        do {
            let (temporaryURL, response) = try await URLSession.shared.download(from: remoteURL)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                downloadMessage = "Download failed. Please try again."
                return
            }

            let fileName = sanitizedFileName(for: resource, fallbackURL: remoteURL)
            let destinationFolder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("CourseResources", isDirectory: true)

            try FileManager.default.createDirectory(
                at: destinationFolder,
                withIntermediateDirectories: true
            )

            let destinationURL = destinationFolder.appendingPathComponent(fileName)

            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }

            try FileManager.default.moveItem(at: temporaryURL, to: destinationURL)
            previewURL = destinationURL
        } catch {
            downloadMessage = "Could not download this file now."
        }
    }

    private func sanitizedFileName(for resource: CourseResource, fallbackURL: URL) -> String {
        let rawName = resource.fileName ?? resource.name
        let fallbackName = fallbackURL.lastPathComponent.isEmpty ? "resource" : fallbackURL.lastPathComponent
        let originalName = rawName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallbackName : rawName

        let invalidCharacters = CharacterSet(charactersIn: "/\\?%*|\"<>:")
        let safeName = originalName
            .components(separatedBy: invalidCharacters)
            .joined(separator: "-")

        let currentExtension = URL(fileURLWithPath: safeName).pathExtension
        if !currentExtension.isEmpty {
            return safeName
        }

        let urlExtension = fallbackURL.pathExtension
        if !urlExtension.isEmpty {
            return safeName + "." + urlExtension
        }

        return safeName
    }
}
