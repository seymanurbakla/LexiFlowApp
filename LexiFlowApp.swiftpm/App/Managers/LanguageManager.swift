import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case turkish = "tr"
    case english = "en"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }
}

final class LanguageManager: ObservableObject {
    static let shared = LanguageManager()
    
    private let languageDefaultsKey = "lexiflow_app_language"
    
    @Published var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: languageDefaultsKey)
        }
    }
    
    private init() {
        if let saved = UserDefaults.standard.string(forKey: languageDefaultsKey),
           let language = AppLanguage(rawValue: saved) {
            self.currentLanguage = language
        } else {
            self.currentLanguage = .turkish
        }
    }
    
    var isTurkish: Bool {
        currentLanguage == .turkish
    }
    
    func text(_ tr: String, _ en: String) -> String {
        isTurkish ? tr : en
    }
}

/// Global shorthand for bilingual localization based on `LanguageManager.shared`.
func L(_ tr: String, _ en: String) -> String {
    LanguageManager.shared.text(tr, en)
}
