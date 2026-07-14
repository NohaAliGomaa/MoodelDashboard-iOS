import SwiftUI

// MARK: - Loading Overlay

struct SPALoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView().progressViewStyle(.circular).tint(.white).scaleEffect(1.4)
                Text("Loading...").font(.system(size: 14, weight: .medium)).foregroundColor(.white)
            }
            .padding(32).background(SPAColor.navyDark.opacity(0.9)).cornerRadius(16)
        }
    }
}
