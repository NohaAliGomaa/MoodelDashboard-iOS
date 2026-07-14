import SwiftUI

// MARK: - Module Accordion Row
struct ModuleAccordionRow: View {
    let module: CourseModule
    let isExpanded: Bool
    let onToggle: () -> Void
    let courseId: Int
    let hasCertificate: Bool
    let courseTitle: String?

    private var isModuleLocked: Bool {
        module.moduleLocked
    }

    private var progress: Int {
        min(max(module.moduleProgress, 0), 100)
    }

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onToggle) {
                HStack(alignment: .center, spacing: 16) {
                    Circle()
                        .fill(isModuleLocked ? SPAColor.textSecondary.opacity(0.10) : SPAColor.gold.opacity(0.10))
                        .frame(width: 58, height: 58)
                        .overlay(
                            Image(systemName: isModuleLocked ? "lock.fill" : "doc.text.fill")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(isModuleLocked ? SPAColor.textSecondary : SPAColor.gold)
                        )

                    VStack(alignment: .leading, spacing: 7) {
                        Text(module.moduleTitle)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(isModuleLocked ? SPAColor.textSecondary : SPAColor.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if isModuleLocked {
                            Text(module.availabilityMessage?.nilIfEmpty ?? String(localized: "Locked"))
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(SPAColor.textSecondary)
                                .lineLimit(2)
                        } else {
                            Text("\(module.moduleActivitiesCount) \(String(localized: "activities"))")
                                .font(.system(size: 14, weight: .regular))
                                .foregroundColor(SPAColor.textSecondary)
                        }
                    }

                    Spacer(minLength: 12)

                    if isModuleLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(SPAColor.textSecondary)
                    } else {
                        VStack(alignment: .trailing, spacing: 10) {
                            Text("\(progress)%")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(SPAColor.gold)

                            Image(systemName: "chevron.down")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(SPAColor.textSecondary)
                                .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded && !isModuleLocked {
                VStack(spacing: 12) {
                    ForEach(module.activities) { activity in
                        ModuleActivityRowItem(
                            activity: activity,
                            courseId: courseId,
                            hasCertificate: hasCertificate,
                            courseTitle: courseTitle
                        )
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 6)
                .padding(.bottom, 20)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(maxWidth: .infinity)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.black.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.025), radius: 8, x: 0, y: 3)
        .opacity(isModuleLocked ? 0.78 : 1)
    }
}
