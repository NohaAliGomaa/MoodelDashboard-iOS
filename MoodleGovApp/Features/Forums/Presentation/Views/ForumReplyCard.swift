import SwiftUI
import Foundation
import UIKit
import AVKit
import WebKit

struct ForumReplyCard: View {
    let post: ForumPost
    let selectedLanguage: String

    private var frameAlignment: Alignment { selectedLanguage == "ar" ? .trailing : .leading }
    private var textAlignment: TextAlignment { selectedLanguage == "ar" ? .trailing : .leading }

    var body: some View {
        VStack(alignment: selectedLanguage == "ar" ? .trailing : .leading, spacing: 10) {
            HStack(spacing: 10) {
                if let image = post.author?.profileImage, let url = URL(string: image) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image): image.resizable().scaledToFill()
                        default: Image(systemName: "person.fill").foregroundColor(SPAColor.textSecondary)
                        }
                    }
                    .frame(width: 38, height: 38)
                    .clipShape(Circle())
                } else {
                    Circle()
                        .fill(SPAColor.navyMid.opacity(0.10))
                        .frame(width: 38, height: 38)
                        .overlay(Image(systemName: "person.fill").foregroundColor(SPAColor.navyMid))
                }

                VStack(alignment: selectedLanguage == "ar" ? .trailing : .leading, spacing: 3) {
                    Text(post.author?.fullname ?? String(localized: "User"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(SPAColor.textPrimary)
                    if let time = post.timeCreated, time > 0 {
                        Text(Date(timeIntervalSince1970: TimeInterval(time)).formatted(date: .abbreviated, time: .shortened))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(SPAColor.textSecondary)
                    }
                }
                Spacer(minLength: 0)
            }

            if let subject = (post.replySubject ?? post.subject)?.nilIfEmptyForNativeActivity {
                Text(subject)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(SPAColor.textPrimary)
                    .frame(maxWidth: .infinity, alignment: frameAlignment)
                    .multilineTextAlignment(textAlignment)
            }

            HTMLText(post.message ?? "")
                .font(.system(size: 14))
                .frame(maxWidth: .infinity, alignment: frameAlignment)
                .multilineTextAlignment(textAlignment)
        }
        .nativeCard()
    }
}
