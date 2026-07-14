import SwiftUI
import PhotosUI
import SafariServices

struct SectionTitleOnly: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.system(size: 19, weight: .bold))
            .foregroundColor(SPAColor.textPrimary)
            .padding(.horizontal, 20)
    }
}
