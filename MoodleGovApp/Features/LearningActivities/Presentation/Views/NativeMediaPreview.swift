import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

struct NativeMediaPreview: View {
    let url: URL
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if url.isDirectVideo {
                VideoPlayer(player: AVPlayer(url: url))
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else if let videoId = url.youtubeVideoID {
                YouTubeNativePlayerView(videoId: videoId)
                    .aspectRatio(16.0 / 9.0, contentMode: .fit)
                    .background(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    }

                HStack(spacing: 10) {
                    Image(systemName: "play.rectangle.fill")
                        .foregroundColor(SPAColor.gold)

                    Text(String(localized: "YouTube video"))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)

                    Spacer()

                    Link(destination: url) {
                        HStack(spacing: 5) {
                            Text(String(localized: "Open in YouTube"))
                            Image(systemName: "arrow.up.right")
                        }
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(SPAColor.gold)
                    }
                }
            }
        }
        .nativeCard()
    }
}
