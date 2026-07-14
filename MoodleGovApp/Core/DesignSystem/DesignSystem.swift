import SwiftUI
import Foundation

enum SPAColor {
    static let navyDark      = Color(hex: "#C6960E")   // Bronze / gradient end
    static let navyMid       = Color(hex: "#C2A96A")   // Primary Gold / gradient start

    static let gold          = Color(hex: "#C6960E")   // Primary Gold
    static let goldLight     = Color(hex: "#C2A96A")   // Bronze Accent

    static let success       = Color(hex: "#22C55E")   // Green Success
    static let warning       = Color(hex: "#EF4444")   // Red Error

    static let surface       = Color(hex: "#F7F6F4")   // Warm Light Gray Background
    static let cardBG        = Color(hex: "#FFFFFF")   // White Cards / Surfaces

    static let textPrimary   = Color(hex: "#66625A")   // Charcoal Primary Text
    static let textSecondary = Color(hex: "#6B6661")   // Charcoal Light Secondary Text
    static let divider       = Color(hex: "#E6E4E1")   // Warm Light Gray Border
}

extension Color {
   init(hex: String) {
       let h = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
       var int: UInt64 = 0
       Scanner(string: h).scanHexInt64(&int)
       let a, r, g, b: UInt64
       switch h.count {
       case 6: (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
       case 8: (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
       default:(a, r, g, b) = (255, 0, 0, 0)
       }
       self.init(.sRGB, red: Double(r)/255, green: Double(g)/255, blue: Double(b)/255, opacity: Double(a)/255)
   }
}

// MARK: - Typography  (Urbanist via custom font registration)
// Add Urbanist.ttf variants to your Xcode project and register them in Info.plist
struct SPFont {
    // Heading / XL  – 28pt Semibold
    static func headingXL() -> Font {
        Font.custom("Urbanist-SemiBold", size: 28, relativeTo: .title)
    }
    // Heading / L  – 18pt Semibold
    static func headingL() -> Font {
        Font.custom("Urbanist-SemiBold", size: 18, relativeTo: .title2)
    }
    // Title / Card  – 16pt Medium
    static func titleCard() -> Font {
        Font.custom("Urbanist-Medium", size: 16, relativeTo: .headline)
    }
    // Body / Primary  – 14pt Regular
    static func bodyPrimary() -> Font {
        Font.custom("Urbanist-Regular", size: 14, relativeTo: .body)
    }
    // Body / Secondary  – 12pt Regular
    static func bodySecondary() -> Font {
        Font.custom("Urbanist-Regular", size: 12, relativeTo: .footnote)
    }
    // Text / Label  – 13pt Medium
    static func label() -> Font {
        Font.custom("Urbanist-Medium", size: 13, relativeTo: .caption)
    }
    // Text / Label Category  – 13pt Medium (uppercase tracked)
    static func labelCategory() -> Font {
        Font.custom("Urbanist-Medium", size: 13, relativeTo: .caption)
    }
}

// MARK: - Shared Header Gradient
/// Reusable header background that uses the app navy gradient and can ignore the top safe area.
public struct SPAHeaderBackground: View {
    public var ignoresTopSafeArea: Bool = true
    public init(ignoresTopSafeArea: Bool = true) { self.ignoresTopSafeArea = ignoresTopSafeArea }

    public var body: some View {
        SPAColor.navyDark
    }
}

