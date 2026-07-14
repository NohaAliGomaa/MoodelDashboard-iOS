import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - Faster cached remote images
final class ImageMemoryCache {
    static let shared = NSCache<NSString, UIImage>()
}

struct FastCourseImage: View {
    let urlString: String?
    let height: CGFloat
    @State private var uiImage: UIImage?
    @State private var isLoading = false

    var body: some View {
        Group {
            if let uiImage {
                Image(uiImage: uiImage)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image("crime")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .overlay {
                        if isLoading { ProgressView().tint(.white) }
                    }
            }
        }
        .frame(height: height)
        .clipped()
        .task(id: urlString) { await loadImage() }
    }

    private func loadImage() async {
        guard let urlString, let url = URL(string: urlString), !urlString.isEmpty else { return }
        let cacheKey = urlString as NSString
        if let cached = ImageMemoryCache.shared.object(forKey: cacheKey) {
            uiImage = cached
            return
        }
        isLoading = true
        defer { isLoading = false }
        var request = URLRequest(url: url)
        request.cachePolicy = .returnCacheDataElseLoad
        request.timeoutInterval = 12
        if let cached = URLCache.shared.cachedResponse(for: request),
           let image = UIImage(data: cached.data) {
            ImageMemoryCache.shared.setObject(image, forKey: cacheKey)
            uiImage = image
            return
        }
        guard ConnectivityMonitor.shared.isOnline else { return }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let image = UIImage(data: data) else { return }
            ImageMemoryCache.shared.setObject(image, forKey: cacheKey)
            if let response = response as? HTTPURLResponse {
                URLCache.shared.storeCachedResponse(CachedURLResponse(response: response, data: data), for: request)
            }
            uiImage = image
        } catch { }
    }
}
