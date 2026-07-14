import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

struct ResourceFilePreviewScreen: View {
    let url: URL
    let title: String
    let mimetype: String?
    @Environment(\.dismiss) private var dismiss

    private var mime: String { (mimetype ?? "").lowercased() }
    private var path: String { url.path.lowercased() }
    private var isVideo: Bool { mime.hasPrefix("video/") || path.hasSuffix(".mp4") || path.hasSuffix(".mov") || path.hasSuffix(".m4v") }
    private var isAudio: Bool { mime.hasPrefix("audio/") || path.hasSuffix(".mp3") || path.hasSuffix(".m4a") || path.hasSuffix(".wav") }
    private var isImage: Bool { mime.hasPrefix("image/") || path.hasSuffix(".png") || path.hasSuffix(".jpg") || path.hasSuffix(".jpeg") || path.hasSuffix(".webp") }

    var body: some View {
        ZStack {
            SPAColor.surface.ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    SPAHeaderBackground().ignoresSafeArea(edges: .top)
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 42, height: 42)
                                .background(Color.white.opacity(0.16))
                                .clipShape(Circle())
                        }
                        Spacer()
                        Text(title)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Spacer()
                        Color.clear.frame(width: 42, height: 42)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 24)
                }
                .frame(height: 120)
                .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))

                Group {
                    if isVideo || isAudio {
                        VideoPlayer(player: AVPlayer(url: url))
                            .background(Color.black)
                    } else if isImage {
                        ScrollView([.vertical, .horizontal]) {
                            AsyncImage(url: url) { phase in
                                if case .success(let image) = phase {
                                    image.resizable().scaledToFit()
                                } else if case .failure = phase {
                                    Text(String(localized: "Unable to load file"))
                                        .font(.system(size: 16, weight: .bold))
                                        .foregroundColor(SPAColor.textSecondary)
                                        .padding(40)
                                } else {
                                    ProgressView().padding(40)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(20)
                        }
                    } else {
                        LessonWebView(url: url)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationBarHidden(true)
    }
}
