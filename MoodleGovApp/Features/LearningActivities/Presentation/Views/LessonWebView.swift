import SwiftUI
import WebKit

/// Simple SwiftUI wrapper around WKWebView used by `LessonVideoView` as a
/// lightweight fallback when a lesson exposes a web URL instead of native
/// content. Keeps behavior intentionally minimal; advanced package-player
/// navigation and JavaScript hooks live in their dedicated feature.
struct LessonWebView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.allowsBackForwardNavigationGestures = true
        webView.scrollView.alwaysBounceVertical = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // If the URL changed, navigate to the new one.
        if uiView.url != url {
            uiView.load(URLRequest(url: url))
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator: NSObject, WKNavigationDelegate {
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // no-op by default; can be extended for analytics or loading UI
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            // intentionally no-op; caller views can show error UI if needed
        }
    }
}
