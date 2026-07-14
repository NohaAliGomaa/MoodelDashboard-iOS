import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct TypeSelectRowTile: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HStack {
                    Spacer()
                    Circle()
                        .fill(isSelected ? SPAColor.gold : Color.clear)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().stroke(SPAColor.divider, lineWidth: 1))
                        .overlay(Image(systemName: "checkmark").font(.system(size: 8, weight: .bold)).foregroundColor(.white))
                }
                
                Image(icon)
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? SPAColor.gold : SPAColor.textSecondary)
                
                Text(title)
                    .font(SPFont.bodyPrimary())
                    .foregroundColor(SPAColor.textPrimary)
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(Color.white)
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isSelected ? SPAColor.gold : Color.clear, lineWidth: 1.5))
            .shadow(color: .black.opacity(0.01), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
    }
}
