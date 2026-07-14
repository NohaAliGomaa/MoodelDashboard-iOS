import SwiftUI

struct SizeStepProgressHeaderRow: View {
    let isArabic: Bool

    var body: some View {
        HStack {
            Text("step_1_of_2")
                .font(SPFont.labelCategory())
                .foregroundColor(.white.opacity(0.7))
            Spacer()
            Text("50%")
                .font(SPFont.labelCategory())
                .foregroundColor(.white.opacity(0.7))
        }
        .environment(\.layoutDirection, isArabic ? .rightToLeft : .leftToRight)
    }
}
