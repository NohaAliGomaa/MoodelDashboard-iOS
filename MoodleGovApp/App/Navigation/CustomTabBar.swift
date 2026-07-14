import SwiftUI

struct CustomTabBar: View {
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.home, system: "default", title: "Home")
            Spacer()
            tabButton(.tasks, system: "task", title: "Tasks")
            Spacer()
            tabButton(.grades, system: "grades", title: "Grades")
            Spacer()
            tabButton(.profile, system: "nav_profile", title: "Me")
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white)
        )
        .ignoresSafeArea(edges: .bottom)
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: -2)
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
    }

    @ViewBuilder
    private func tabButton(_ tab: AppTab, system: String, title: LocalizedStringKey) -> some View {
        Button(action: { withAnimation { selected = tab } }) {
            VStack(spacing: 4) {
                Image(system)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(selected == tab ? SPAColor.navyMid : SPAColor.textSecondary)
                Text(title)
                    .font(.system(size: 11))
                    .foregroundColor(selected == tab ? SPAColor.navyMid : SPAColor.textSecondary)
            }
            .frame(minWidth: 48)
        }
    }
}
