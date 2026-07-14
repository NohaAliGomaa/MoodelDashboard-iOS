import SwiftUI

struct StatCard: View {
    let value: String; let label: String; let image: String; let color: Color
    var body: some View {
        VStack(spacing: 4) {
            Image(image).font(.system(size: 16))
            Text(value).font(.system(size: 14, weight: .bold)).foregroundColor(color)
            Text(LocalizedStringKey(label)).font(.system(size: 11)).foregroundColor(SPAColor.textSecondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(SPAColor.cardBG)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}
