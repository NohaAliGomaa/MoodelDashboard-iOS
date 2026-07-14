import SwiftUI

// MARK: - Course Filter Tabs

struct CourseFilterTabsView: View {
    @Binding var selected: Int
    let tabs = ["Active", "New", "Completed"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(tabs.indices, id: \.self) { i in
                Button { selected = i } label: {
                    Text(LocalizedStringKey(tabs[i]))
                        .font(.system(size: 14, weight: selected == i ? .semibold : .regular))
                        .foregroundColor(selected == i ? .white : SPAColor.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selected == i ? SPAColor.gold : Color.clear)
                        .clipShape(Capsule())
                }
                .frame(width: 84, height: 44)
                .shadow(radius: 4)
                .padding(6)
            }
        }
        .padding(8)
        .clipShape(Capsule())
        .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
}
