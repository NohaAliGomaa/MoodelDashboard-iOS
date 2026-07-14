import SwiftUI
import PhotosUI
import SafariServices

struct CertificateCard: View {
    let certificate: UserCertificate?
    let profileVM: ProfileViewModel

    @State private var safariURL: URL?
    @State private var downloadedFileURL: URL?
    @State private var showShareSheet = false
    @State private var isDownloading = false

    private var isAvailable: Bool { certificate?.isAvailable ?? false }
    private var title: String { certificate?.courseName.nilIfEmpty ?? String(localized: "Course") }
    private var dateText: String { certificate?.completedAtFormatted?.nilIfEmpty ?? String(localized: "Pending Date") }
    private var statusText: String { isAvailable ? String(localized: "Completed") : String(localized: "Certificate pending") }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(statusText)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(isAvailable ? SPAColor.gold : SPAColor.textSecondary)

                    Text(title)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(SPAColor.textPrimary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                            .font(.system(size: 14, weight: .semibold))
                        Text(dateText)
                    }
                    .font(.system(size: 14))
                    .foregroundColor(SPAColor.textSecondary)
                }

                Spacer(minLength: 8)
            }

            Divider()

            HStack(spacing: 12) {
                Button { openCertificate() } label: {
                    HStack(spacing: 8) {
                        Text(String(localized: "View Certificate"))
                        Image(systemName: "arrow.right")
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(isAvailable ? SPAColor.gold : Color(.systemGray4))
                    .clipShape(Capsule())
                }
                .disabled(!isAvailable)

                Button { downloadCertificate() } label: {
                    HStack(spacing: 8) {
                        if isDownloading {
                            ProgressView().scaleEffect(0.75)
                        } else {
                            Text(isDownloading ? String(localized: "Downloading...") : String(localized: "Download"))
                            Image(systemName: "arrow.right")
                        }
                    }
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(SPAColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color(.systemGray6))
                    .clipShape(Capsule())
                }
                .disabled(!isAvailable || isDownloading)
            }
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .trailing) {
            Rectangle()
                .fill(isAvailable ? SPAColor.gold : Color.clear)
                .frame(width: 5)
                .clipShape(.rect(bottomTrailingRadius: 20, topTrailingRadius: 20))
        }
        .shadow(color: .black.opacity(0.07), radius: 8, x: 0, y: 3)
        .padding(.horizontal, 20)
        .sheet(isPresented: Binding(
            get: { safariURL != nil },
            set: { if !$0 { safariURL = nil } }
        )) {
            if let safariURL { InAppSafariView(url: safariURL) }
        }
        .sheet(isPresented: $showShareSheet) {
            if let downloadedFileURL { ShareSheet(items: [downloadedFileURL]) }
        }
    }

    private func openCertificate() {
        guard let certificate, isAvailable else { return }

        Task {
            await profileVM.viewCertificate(cmid: certificate.id)

            if let urlString = profileVM.certificateViewResult?.downloadUrl,
               let url = URL(string: urlString) {
                safariURL = url
            } else if let urlString = certificate.viewUrl,
                      let url = URL(string: urlString) {
                safariURL = url
            }
        }
    }

    private func downloadCertificate() {
        guard let certificate, isAvailable else { return }

        Task {
            await profileVM.viewCertificate(cmid: certificate.id)

            if let urlString = profileVM.certificateViewResult?.downloadUrl,
               let url = URL(string: urlString) {
                await downloadCertificateFile(from: url)
            } else if let urlString = certificate.viewUrl,
                      let url = URL(string: urlString) {
                await downloadCertificateFile(from: url)
            }
        }
    }

    private func downloadCertificateFile(from url: URL) async {
        await MainActor.run { isDownloading = true }

        do {
            let (tempURL, _) = try await URLSession.shared.download(from: url)
            let safeName = "\(title).pdf".replacingOccurrences(of: "/", with: "-")
            let destinationURL = FileManager.default.temporaryDirectory.appendingPathComponent(safeName)

            if FileManager.default.fileExists(atPath: destinationURL.path) {
                try FileManager.default.removeItem(at: destinationURL)
            }

            try FileManager.default.moveItem(at: tempURL, to: destinationURL)

            await MainActor.run {
                downloadedFileURL = destinationURL
                showShareSheet = true
                isDownloading = false
            }
        } catch {
            await MainActor.run { isDownloading = false }
        }
    }
}
