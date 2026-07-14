import SwiftUI

// MARK: - Module Slider Card
struct ModuleSliderCard: View {
    let module: CourseModule
    let index: Int

    private var isLocked: Bool {
        module.moduleLocked || (module.activities.first?.moduleLocked ?? false)
    }

    private var isInProgress: Bool {
        module.moduleStatus.lowercased() == "in_progress"
    }

    private var isCompleted: Bool {
        module.moduleStatus.lowercased() == "completed" || module.moduleProgress >= 100
    }

    private var progress: Int {
        min(max(module.moduleProgress, 0), 100)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Text("\(String(localized: "Module")) \(index + 1)")
                    .font(SPFont.label())
                    .foregroundColor(isLocked ? SPAColor.textSecondary : ((isInProgress || isCompleted) ? SPAColor.success : SPAColor.textSecondary))

                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12))
                        .foregroundColor(SPAColor.textSecondary)
                } else if isInProgress || isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(SPAColor.success)
                }

                Spacer()
            }

            Text(module.moduleTitle)
                .font(SPFont.titleCard())
                .foregroundColor(isLocked ? SPAColor.textSecondary : SPAColor.textPrimary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(height: 42, alignment: .topLeading)

            Spacer(minLength: 0)

            if isLocked {
                HStack(spacing: 6) {
                    Image(systemName: "lock.fill")
                    Text(String(localized: "Locked"))
                }
                .font(SPFont.label())
                .foregroundColor(SPAColor.textSecondary)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(SPAColor.divider)
                                .frame(height: 5)

                            RoundedRectangle(cornerRadius: 3)
                                .fill(SPAColor.success)
                                .frame(width: geo.size.width * CGFloat(progress) / 100, height: 5)
                        }
                    }
                    .frame(height: 5)

                    Text("\(progress)%")
                        .font(SPFont.label())
                        .foregroundColor(progress > 0 ? SPAColor.success : SPAColor.textSecondary)
                }
            }
        }
        .padding(.horizontal, 15)
        .padding(.top, 15)
        .padding(.bottom, 12)
        .frame(width: 180, height: 130)
        .background(Color.white)
        .cornerRadius(18)
        .shadow(color: .black.opacity(0.025), radius: 7, x: 0, y: 3)
        .opacity(isLocked ? 0.65 : 1)
    }
}
