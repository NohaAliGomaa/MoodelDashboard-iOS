import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ResourceFileRow: View {
    let name: String
    let metadata: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(SPAColor.navyMid.opacity(0.08))
                .frame(width: 36, height: 36)
                .overlay(
                    Image(systemName: icon.contains(".") ? icon : "doc.text.fill")
                        .font(.system(size: 14))
                        .foregroundColor(SPAColor.navyMid)
                )
            
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textPrimary)
                    .lineLimit(1)
                Text(metadata)
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
            }
            Spacer()
            
            Circle()
                .fill(Color(.systemGray6))
                .frame(width: 28, height: 28)
                .overlay(
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                )
        }
        .padding(12)
        .background(SPAColor.surface)
        .cornerRadius(12)
    }
}
