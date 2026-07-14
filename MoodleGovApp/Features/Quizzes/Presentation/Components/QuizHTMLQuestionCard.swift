import Foundation
import SwiftUI
import Combine
import WebKit

struct QuizHTMLQuestionCard: View {
    let question: QuizQuestion
    let reviewMode: Bool
    @Binding var selectedAnswers: [String: String]
    @State private var htmlHeight: CGFloat = 330

    private var preferredMinHeight: CGFloat {
        question.html.lowercased().contains("dropbackground") ? 520 : 260
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(format: String(localized: "Question %@"), question.number))
                    .font(SPFont.labelCategory())
                    .foregroundColor(SPAColor.textSecondary)

                Spacer()

                if let mark = question.maxMark {
                    Text(String(format: String(localized: "%d pts"), Int(mark)))
                        .font(SPFont.label())
                        .foregroundColor(SPAColor.gold)
                }
            }

            QuizInteractiveHTMLView(
                html: question.html,
                readOnly: reviewMode,
                onAnswersChanged: { answers in
                    guard !reviewMode else { return }
                    for (key, value) in answers where !key.lowercased().contains("sequencecheck") && !key.lowercased().contains("flagged") {
                        selectedAnswers[key] = value
                    }
                },
                onHeightChanged: { height in
                    let safeHeight = min(max(height, preferredMinHeight), 1400)
                    if abs(htmlHeight - safeHeight) > 8 {
                        htmlHeight = safeHeight
                    }
                }
            )
            .frame(height: htmlHeight)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .padding(18)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(SPAColor.textSecondary.opacity(0.08), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.045), radius: 14, x: 0, y: 7)
    }
}
