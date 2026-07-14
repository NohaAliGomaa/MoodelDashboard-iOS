import SwiftUI

struct PerformanceOverviewSection: View {
    let performance: UserPerformance?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Performance Overview", showViewAll: false)

            VStack(spacing: 12) {
                MetricRowLayout(
                    systemIcon: "chart.line.uptrend.xyaxis",
                    title: "Overall Progress",
                    subtitle: "Completed learning progress",
                    value: percentageText(performance?.overallProgress)
                )

                MetricRowLayout(
                    systemIcon: "star.fill",
                    title: "Average Grade",
                    subtitle: "Current course average",
                    value: percentageText(performance?.averageGrade)
                )

                MetricRowLayout(
                    systemIcon: "checkmark.circle.fill",
                    title: "Task Completion",
                    subtitle: "Assignments and activities",
                    value: percentageText(performance?.taskCompletion)
                )
            }
            .padding(.horizontal, 20)
        }
    }

    private func percentageText(_ value: Int?) -> String {
        guard let value else { return String(localized: "N/A") }
        return "\(value)%"
    }
}
