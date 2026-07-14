import Foundation
import SwiftUI
import Combine

@MainActor
final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()

    @Published private(set) var currentLanguage: String

    private init() {
        let saved = UserDefaults.standard.string(forKey: "selected_language")
            ?? UserDefaults.standard.string(forKey: "selectedLanguage")
            ?? Locale.current.language.languageCode?.identifier
            ?? "en"

        self.currentLanguage = saved == "ar" ? "ar" : "en"
        persist(self.currentLanguage)
    }

    func setLanguage(_ languageCode: String) {
        let normalized = languageCode == "ar" ? "ar" : "en"

        currentLanguage = normalized
        persist(normalized)
    }

    private func persist(_ languageCode: String) {
        UserDefaults.standard.set(languageCode, forKey: "selected_language")
        UserDefaults.standard.set(languageCode, forKey: "selectedLanguage")
        UserDefaults.standard.set([languageCode], forKey: "AppleLanguages")
        UserDefaults.standard.synchronize()
    }

    var currentLayoutDirection: LayoutDirection {
        currentLanguage == "ar" ? .rightToLeft : .leftToRight
    }

    var currentLocale: Locale {
        Locale(identifier: currentLanguage)
    }
}
