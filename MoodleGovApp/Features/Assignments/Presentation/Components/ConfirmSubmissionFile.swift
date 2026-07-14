import SwiftUI
import UniformTypeIdentifiers

// MARK: - Confirm Submission Sheet

struct ConfirmSubmissionFile: Identifiable {
    let id = UUID()
    let name: String
    let sizeLabel: String
    let systemIcon: String
}
