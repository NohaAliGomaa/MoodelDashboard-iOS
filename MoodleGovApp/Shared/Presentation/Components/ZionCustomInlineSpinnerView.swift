import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct ZionCustomInlineSpinnerView: View {
    var body: some View {
        HStack {
            Spacer()
            ProgressView().tint(SPAColor.navyMid)
            Spacer()
        }
        .padding(.vertical, 12)
    }
}
