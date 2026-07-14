import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

extension View {
    func nativeCard() -> some View {
        self.padding(16).frame(maxWidth: .infinity, alignment: .leading).background(Color.white).cornerRadius(18).shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}

extension URL {
    var isDirectVideo: Bool {
        let ext = pathExtension.lowercased()
        // Treat common direct file formats and HLS playlists as direct video so
        // the native AVPlayer/VideoPlayer is used. HLS (.m3u8) was previously
        // handled as "video-like" but not as a direct video which caused it to
        // fall back to a link/other rendering and produce odd behaviour.
        return ["mp4", "mov", "m4v", "webm", "avi", "m3u8"].contains(ext)
    }
    var isVideoLike: Bool { isDirectVideo || absoluteString.lowercased().contains(".m3u8") || absoluteString.lowercased().contains("video") }
    
    var isYouTubeLike: Bool {
        let host = (host ?? "").lowercased()
        return host.contains("youtube.com") || host.contains("youtu.be")
    }
    
    var youtubeVideoID: String? {
        guard isYouTubeLike else { return nil }
        let hostText = (host ?? "").lowercased()
        
        // Handle youtu.be/VIDEO_ID format
        if hostText.contains("youtu.be") {
            return pathComponents.dropFirst().first?.nilIfEmptyForNativeActivity
        }
        
        // Handle youtube.com/embed/VIDEO_ID format
        if let index = pathComponents.firstIndex(where: { $0.lowercased() == "embed" }), pathComponents.indices.contains(index + 1) {
            return pathComponents[index + 1].nilIfEmptyForNativeActivity
        }
        
        // Handle youtube.com/watch?v=VIDEO_ID format
        return URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "v" })?.value?.nilIfEmptyForNativeActivity
    }
}

extension String {
    var strippingHTML: String { replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression).replacingOccurrences(of: "&nbsp;", with: " ") }
    var nilIfEmptyForNativeActivity: String? {
        let value = trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }
}
