import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

struct HTMLText: View {
    let html: String
    init(_ html: String) { self.html = html }
    var body: some View {
        Text(attributed)
            .foregroundColor(SPAColor.textPrimary)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
    private var attributed: AttributedString {
        let wrapped = "<html><head><meta name='viewport' content='width=device-width, initial-scale=1'><style>body{font-family:-apple-system;font-size:16px;line-height:1.5;color:#1f2937;} table{width:100%;border-collapse:collapse;} td,th{border:1px solid #ddd;padding:6px;} img{max-width:100%;height:auto;}</style></head><body>\(html)</body></html>"
        guard let data = wrapped.data(using: .utf8),
              let ns = try? NSMutableAttributedString(data: data, options: [.documentType: NSAttributedString.DocumentType.html, .characterEncoding: String.Encoding.utf8.rawValue], documentAttributes: nil) else {
            return AttributedString(html.strippingHTML)
        }
        return (try? AttributedString(ns, including: \.uiKit)) ?? AttributedString(ns.string)
    }
}
