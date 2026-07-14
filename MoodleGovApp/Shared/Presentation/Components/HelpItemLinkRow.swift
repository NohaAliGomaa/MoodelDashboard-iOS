import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct HelpItemLinkRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(SPAColor.textSecondary)
                .frame(width: 24)
            Text(title)
                .font(SPFont.bodyPrimary())
                .foregroundColor(SPAColor.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(SPAColor.textSecondary)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}
