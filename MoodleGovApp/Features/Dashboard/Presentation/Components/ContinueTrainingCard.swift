import SwiftUI

struct ContinueTrainingCard: View {
    let course: Course

    private var progress: Int {
        min(max(course.progress ?? 0, 0), 100)
    }

    var body: some View {
        NavigationLink(destination: CourseOverviewView(courseId: course.id)) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    FastCourseImage(urlString: course.imageUrl, height: 110)

                    Color.black.opacity(0.38)

                    Text(String(localized: String.LocalizationValue(course.title)))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                        .padding(.horizontal, 14)
                        .padding(.bottom, 12)
                }
                .frame(height: 110)
                .clipShape(RoundedCorner(radius: 16, corners: [.topLeft, .topRight]))

                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 11))
                            .foregroundColor(SPAColor.textSecondary)

                        Text(course.instructor.map { String(localized: String.LocalizationValue($0)) } ?? String(localized: "Instructor"))
                            .font(.system(size: 12))
                            .foregroundColor(SPAColor.textSecondary)
                            .lineLimit(1)
                    }

                    if let dueLabel = course.dueLabel?.nilIfEmpty {
                        HStack(spacing: 10) {
                            Circle()
                                .fill(SPAColor.warning)
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Image(systemName: "clock.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.white)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: String.LocalizationValue(dueLabel)))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(SPAColor.warning)

                                if let taskName = course.dueTaskName?.nilIfEmpty {
                                    Text(String(localized: String.LocalizationValue(taskName)))
                                        .font(.system(size: 11))
                                        .foregroundColor(SPAColor.warning.opacity(0.75))
                                }
                            }

                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(maxWidth: 150, alignment: .leading)
                        .background(SPAColor.warning.opacity(0.08))
                        .cornerRadius(8)
                    } else if let startDate = course.startDate?.formattedUnixDate.nilIfEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "start_date"))
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(SPAColor.warning)

                            HStack(spacing: 6) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 11))
                                    .foregroundColor(SPAColor.warning)

                                Text(startDate)
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(SPAColor.warning)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(SPAColor.goldLight.opacity(0.05))
                        .cornerRadius(8)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(String(localized: "Progress"))
                                .font(.system(size: 11))
                                .foregroundColor(SPAColor.textSecondary)

                            Spacer()

                            Text("\(progress)%")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(SPAColor.textPrimary)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(SPAColor.divider)
                                    .frame(height: 5)

                                RoundedRectangle(cornerRadius: 2)
                                    .fill(.black)
                                    .frame(width: geo.size.width * CGFloat(progress) / 100, height: 5)
                            }
                        }
                        .frame(height: 5)
                    }
                    .padding(.top, 2)

                    Divider()
                        .background(SPAColor.divider)
                        .padding(.top, 2)

                    HStack {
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
                    .padding(.top, 2)
                }
                .padding(14)
                .background(SPAColor.cardBG)
                .clipShape(RoundedCorner(radius: 16, corners: [.bottomLeft, .bottomRight]))
            }
        }
        .buttonStyle(.plain)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 4)
    }
}
