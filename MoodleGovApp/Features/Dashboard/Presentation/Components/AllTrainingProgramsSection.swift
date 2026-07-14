import SwiftUI

// MARK: - All Training Programs

struct AllTrainingProgramsSection: View {
    let courses: [Course]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 8) {
                    Rectangle().fill(SPAColor.navyDark).frame(width: 3, height: 18)
                    Text("All Training Programs")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(SPAColor.textPrimary)
                }
                Spacer()
                Text("\(courses.count) \(String(localized: "Enrolled"))")
                    .font(.system(size: 12)).foregroundColor(SPAColor.textSecondary)
            }
            .padding(.horizontal, 4)

            ForEach(courses) { course in
                ContinueTrainingCard(course: course)
            }
        }
    }
}
