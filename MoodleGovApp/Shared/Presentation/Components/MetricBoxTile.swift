import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct MetricBoxTile: View {
    let icon: String
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                Text(title)
                    .font(SPFont.labelCategory())
            }
            .foregroundColor(SPAColor.navyMid)
            
            Text(value)
                .font(SPFont.titleCard())
                .foregroundColor(SPAColor.textPrimary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.white)
        .cornerRadius(14)
        .shadow(color: .black.opacity(0.01), radius: 4, x: 0, y: 2)
    }
}
