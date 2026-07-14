import SwiftUI

// MARK: - Module Description Card
// MARK: - Module Description Card
struct ModuleDescriptionCard: View {
    let module: CourseModule
    let onUnavailableTap: () -> Void
    @State private var isDescriptionExpanded = false

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                Text(module.moduleTitle)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil)
                    .frame(maxWidth: .infinity)

                if let description = module.moduleDescription?.nilIfEmpty {
                    VStack(spacing: 6) {
                        HTMLText(description)
                            .font(.system(size: 8))
                            .foregroundColor(SPAColor.textSecondary)
                            .multilineTextAlignment(.center)
                            .lineSpacing(10)
                            .lineLimit(isDescriptionExpanded ? nil : 3)
                            .frame(maxWidth: .infinity)

                        Button {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                isDescriptionExpanded.toggle()
                            }
                        } label: {
                            Text(isDescriptionExpanded ? String(localized: "See less") : String(localized: "See more"))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(SPAColor.gold)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 8)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.black.opacity(0.10), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.015), radius: 3, x: 0, y: 1)
        .environment(\.layoutDirection, .rightToLeft)
    }
}
