import SwiftUI
import PhotosUI
import SafariServices

struct ProfileHeaderPlaceholderView: View {
    var body: some View {
        VStack {
            ProgressView().tint(.white)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 260)
        .background(SPAColor.navyMid)
        .clipShape(.rect(bottomLeadingRadius: 24, bottomTrailingRadius: 24))
    }
}
