import SwiftUI
import QuickLook

extension URL {
    var isYouTubeOrDirectWebVideo: Bool {
        let lowerHost = host?.lowercased() ?? ""
        if lowerHost.contains("youtube.com") || lowerHost.contains("youtu.be") { return true }
        guard scheme?.hasPrefix("http") == true else { return false }
        return ["mp4", "mov", "m4v", "webm", "avi", "mkv", "3gp"].contains(pathExtension.lowercased())
    }
}

struct ResourceRow: View {
    let resource: CourseResource
    let isDownloading: Bool
    let onDownload: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(resourceTypeColor.opacity(0.12))
                .frame(width: 46, height: 46)
                .overlay(
                    Image(systemName: resourceIcon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(resourceTypeColor)
                )

            VStack(alignment: .leading, spacing: 7) {
                Text(resource.name)
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(resourceExtension)
                        .font(SPFont.label())
                        .foregroundColor(resourceTypeColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(resourceTypeColor.opacity(0.12))
                        .clipShape(Capsule())

                    Text("·")
                        .font(SPFont.bodySecondary())
                        .foregroundColor(SPAColor.textSecondary)

                    Text(sizeText)
                        .font(SPFont.bodySecondary())
                        .foregroundColor(SPAColor.textSecondary)
                }
            }

            Spacer(minLength: 8)

            Button(action: onDownload) {
                ZStack {
                    Circle()
                        .fill(SPAColor.navyMid)
                        .frame(width: 44, height: 44)

                    if isDownloading {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Image(systemName: "arrow.down.to.line")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
            }
            .disabled(isDownloading)
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(22)
        .overlay(
            RoundedRectangle(cornerRadius: 22)
                .stroke(SPAColor.divider, lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 2)
    }

    private var resourceExtension: String {
        let name = resource.fileName ?? resource.name
        let ext = URL(fileURLWithPath: name).pathExtension.uppercased()

        if !ext.isEmpty {
            return ext
        }

        if let type = resource.resourceType, !type.isEmpty {
            return type.uppercased()
        }

        return "FILE"
    }

    private var resourceTypeColor: Color {
        if resourceExtension.contains("PDF") { return SPAColor.warning }
        if resourceExtension.contains("DOC") { return SPAColor.navyMid }
        if resourceExtension.contains("PPT") { return SPAColor.gold }
        if resourceExtension.contains("PNG") || resourceExtension.contains("JPG") || resourceExtension.contains("JPEG") { return SPAColor.success }
        return SPAColor.navyMid
    }

    private var resourceIcon: String {
        if resourceExtension.contains("PDF") { return "doc.richtext.fill" }
        if resourceExtension.contains("DOC") { return "doc.text.fill" }
        if resourceExtension.contains("PPT") { return "rectangle.on.rectangle.fill" }
        if resourceExtension.contains("PNG") || resourceExtension.contains("JPG") || resourceExtension.contains("JPEG") { return "photo.fill" }
        return "doc.fill"
    }

    private var sizeText: String {
        guard let bytes = resource.fileSize else {
            return "N/A"
        }

        let mb = Double(bytes) / 1024.0 / 1024.0
        return String(format: "%.1f MB", mb)
    }
}
