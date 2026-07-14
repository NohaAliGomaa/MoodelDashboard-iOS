import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct AcademyLogoImage: View {
    let size: CGFloat

    var body: some View {
        Image("Rectangle")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(Circle())
    }
}
