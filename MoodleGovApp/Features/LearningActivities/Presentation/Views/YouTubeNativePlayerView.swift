import SwiftUI
import WebKit

/// Embedded YouTube player without Safari browser chrome.
///
/// This uses YouTube's iframe player inside WKWebView, so the player appears
/// as part of the SwiftUI card instead of presenting SFSafariViewController.
struct YouTubeNativePlayerView: UIViewRepresentable {
    let videoId: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.clipsToBounds = true

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard context.coordinator.loadedVideoId != videoId else {
            return
        }

        context.coordinator.loadedVideoId = videoId

        let safeVideoId = videoId.addingPercentEncoding(
            withAllowedCharacters: .urlPathAllowed
        ) ?? videoId

        let html = """
        <!doctype html>
        <html>
        <head>
          <meta name="viewport"
                content="width=device-width, initial-scale=1.0,
                         maximum-scale=1.0, user-scalable=no">
          <style>
            html, body {
              width: 100%;
              height: 100%;
              margin: 0;
              padding: 0;
              overflow: hidden;
              background: #000;
            }

            .player {
              position: absolute;
              inset: 0;
              width: 100%;
              height: 100%;
              background: #000;
            }

            iframe {
              position: absolute;
              inset: 0;
              width: 100%;
              height: 100%;
              border: 0;
            }
          </style>
        </head>
        <body>
          <div class="player">
            <iframe
              src="https://www.youtube.com/embed/\(safeVideoId)?playsinline=1&rel=0&origin=https%3A%2F%2Fpsa.intellectilearn.net"
              title="YouTube video player"
              allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
              referrerpolicy="strict-origin-when-cross-origin"
              allowfullscreen>
            </iframe>
          </div>
        </body>
        </html>
        """

        webView.loadHTMLString(
            html,
            baseURL: URL(string: "https://psa.intellectilearn.net")
        )
    }

    final class Coordinator {
        var loadedVideoId: String?
    }
}
