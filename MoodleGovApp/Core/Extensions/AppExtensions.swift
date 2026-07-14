//
//  Extentions.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 11/06/2026.
//
import Foundation
import UniformTypeIdentifiers
import SwiftUI
//
//extension String {
//    var localized: String {
//        return NSLocalizedString(self, comment: "")
//    }
//}
// MARK: - App Storage for Language State
// Adding this extension ensures selectedLanguage compiles anywhere you drop the environment modifier
extension View {
    func dynamicLocalization(language: String) -> some View {
        self.environment(\.locale, Locale(identifier: language))
            .environment(\.layoutDirection, language == "ar" ? .rightToLeft : .leftToRight)
    }
}

extension SubmissionSaveResponse {
    enum CodingKeys: String, CodingKey {
        case submissionId, status, savedAt
    }
    
//    init(submissionId: Int?, status: String?, savedAt: String?) {
//        self.submissionId = submissionId
//        self.status = status
//        self.savedAt = savedAt
//    }
}
 extension String {
    var stripHTML: String {
        replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
        .replacingOccurrences(of: "&nbsp;", with: " ")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
extension String {
    var htmlStripped: String {
        replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
    }

    func ifEmpty(_ fallback: String) -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? fallback : self
    }
}
extension Int {
    var formattedUnixDate: String {
        let date = Date(timeIntervalSince1970: TimeInterval(self))

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale.current

        return formatter.string(from: date)
    }
}
extension String {
    var formattedUnixDate: String {
        guard let timestamp = TimeInterval(self) else {
            return self
        }

        let date = Date(timeIntervalSince1970: timestamp)

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale.current

        return formatter.string(from: date)
    }
}
extension String {
        var nilIfEmpty: String? {
            let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : self
        }
    }

extension String {
    /// Uses the in-app selected language instead of waiting for a full app relaunch.
    var localized: String {
        let language = LocalizationManager.shared.currentLanguage
        if let path = Bundle.main.path(forResource: language, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return NSLocalizedString(self, tableName: nil, bundle: bundle, value: self, comment: "")
        }
        return NSLocalizedString(self, comment: "")
    }
}


extension String {
    var isValidEmailAddress: Bool {
        let pattern = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return range(of: pattern, options: .regularExpression) != nil
    }
}
