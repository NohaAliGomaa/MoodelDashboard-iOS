import SwiftUI

// MARK: - Stats Row

struct StatsRowView: View {
    let active: Int; let due: Int; let completed: Int
    var body: some View {
        HStack(spacing: 12) {
            StatCard(value: "\(active)",    label: "Active",         image: "notbook", color: SPAColor.textSecondary)
            StatCard(value: "\(due)",       label: "Activities Due", image: "clib",    color: SPAColor.textSecondary)
            StatCard(value: "\(completed)", label: "Completed",      image: "trophy",  color: SPAColor.textSecondary)
        }
    }
}
