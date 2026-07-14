import SwiftUI

struct TrainingProgramRow: View {
    let course: Course
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                FastCourseImage(urlString: course.imageUrl, height: 110)

                Color.black.opacity(0.45)

                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.white.opacity(0.2)).frame(width: 38, height: 38)
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                        .overlay(Image(systemName: "magnifyingglass").font(.system(size: 14, weight: .bold)).foregroundColor(.white))
                    Text(String(localized: String.LocalizationValue(course.title)))
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                }
                .padding(.horizontal, 14).padding(.bottom, 12)
            }
            .frame(height: 110)
            .clipShape(RoundedCorner(radius: 16, corners: [.topLeft, .topRight]))

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "person.fill").font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
                    Text(String(localized: String.LocalizationValue(course.instructor ?? "")))
                        .font(.system(size: 13)).foregroundColor(SPAColor.textSecondary).lineLimit(1)
                }

                HStack(alignment: .center) {
                    HStack(spacing: 5) {
                        Image(systemName: "clock.fill").font(.system(size: 12)).foregroundColor(SPAColor.warning)
                        Text(course.startDate?.formattedUnixDate ?? String(localized: "No start date"))
                            .font(.system(size: 13, weight: .medium)).foregroundColor(SPAColor.warning)
                            .lineLimit(1)
                    }
                    Spacer()
                    Text("\(course.progress ?? 0)%")
                        .font(.system(size: 13, weight: .bold)).foregroundColor(SPAColor.gold)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2).fill(SPAColor.divider).frame(height: 4)
                        RoundedRectangle(cornerRadius: 2).fill(SPAColor.gold)
                            .frame(width: geo.size.width * CGFloat(min(course.progress ?? 0, 100)) / 100, height: 4)
                    }
                }
                .frame(height: 4).padding(.bottom, 2)

                Divider().background(SPAColor.divider)

                HStack(spacing: 10) {
                    HStack(spacing: 4) {
                        Image(systemName: "book.fill")
                            .font(.system(size: 12))
                            .foregroundColor(SPAColor.textSecondary)
                        Text("\(course.tasksCompleted ?? 0)/\(course.tasksTotal ?? 0)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(SPAColor.textPrimary)
                    }

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "briefcase.fill")
                            .font(.system(size: 11))
                            .foregroundColor(SPAColor.warning)
                        Text("\(course.tasksTotal ?? 0) \(String(localized: "activities"))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(SPAColor.warning)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(SPAColor.textSecondary)
                }
            }
            .padding(.horizontal, 14).padding(.vertical, 14)
            .background(SPAColor.cardBG)
            .clipShape(RoundedCorner(radius: 16, corners: [.bottomLeft, .bottomRight]))
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 3)
    }
}
