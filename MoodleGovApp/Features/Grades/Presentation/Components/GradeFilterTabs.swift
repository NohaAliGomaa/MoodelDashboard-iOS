import SwiftUI

struct GradeFilterTabs: View {

    @Binding var selected: GradeFilter

    var body: some View {
        HStack(spacing: 10) {
            ForEach(GradeFilter.allCases, id: \.self) { filter in
                Button {
                    selected = filter
                } label: {
                    Text(LocalizedStringKey(filter.rawValue))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(selected == filter ? .white : SPAColor.textSecondary)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(selected == filter ? SPAColor.gold : Color.white)
                        .clipShape(Capsule())
                        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
