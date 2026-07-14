import SwiftUI

// MARK: - Search Bar

struct DashboardSearchBar: View {
    @Binding var text: String
    var onSubmit: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary.opacity(0.8))
            TextField("Search training programs...", text: $text)
                .font(.system(size: 15))
                .foregroundColor(SPAColor.textPrimary)
                .submitLabel(.search)
                .onSubmit { onSubmit?() }
        }
        .padding(.horizontal, 16)
        .frame(height: 48)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(SPAColor.divider.opacity(0.5), lineWidth: 1))
        .shadow(color: .black.opacity(0.02), radius: 4, x: 0, y: 2)
    }
}
