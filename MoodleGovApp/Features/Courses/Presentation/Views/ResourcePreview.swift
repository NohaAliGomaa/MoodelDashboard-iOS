import SwiftUI
import QuickLook
import AVKit
import SafariServices

struct ResourcePreview: UIViewControllerRepresentable {
    let url: URL

    func makeCoordinator() -> Coordinator {
        Coordinator(url: url)
    }

    func makeUIViewController(context: Context) -> UIViewController {
        if url.isYouTubeURL || url.isRemoteWebVideoURL {
            return SFSafariViewController(url: url)
        }

        if url.isPlayableVideoFile {
            let player = AVPlayer(url: url)
            let controller = AVPlayerViewController()
            controller.player = player
            controller.showsPlaybackControls = true
            player.play()
            return controller
        }

        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIViewController, context: Context) {}

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL

        init(url: URL) {
            self.url = url
        }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as QLPreviewItem
        }
    }
}

extension URL {
    var isPlayableVideoFile: Bool {
        let ext = pathExtension.lowercased()
        return ["mp4", "mov", "m4v", "avi", "webm", "mkv", "3gp"].contains(ext)
    }

    var isYouTubeURL: Bool {
        guard let host = host?.lowercased() else { return false }
        return host.contains("youtube.com") || host.contains("youtu.be")
    }

    var isRemoteWebVideoURL: Bool {
        guard scheme?.hasPrefix("http") == true else { return false }
        return isPlayableVideoFile
    }
}
