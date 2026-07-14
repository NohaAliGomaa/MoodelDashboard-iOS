import SwiftUI
import PhotosUI
import SafariServices

// MARK: - Shared UI

struct SectionHeader: View {
    let title: LocalizedStringKey
    var showViewAll: Bool = true

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 19, weight: .bold))
                .foregroundColor(SPAColor.textPrimary)

            Spacer()

            if showViewAll {
                Button("View All") {}
                    .font(.system(size: 12))
                    .foregroundColor(SPAColor.navyMid)
            }
        }
        .padding(.horizontal, 20)
    }
}
