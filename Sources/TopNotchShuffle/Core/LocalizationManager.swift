import Foundation
import Combine

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case italian = "it"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .english: return "English"
        case .italian: return "Italiano"
        }
    }
}

final class LocalizationManager: ObservableObject {
    static let shared = LocalizationManager()
    
    private let key = "appLanguage"
    private let defaults = UserDefaults.standard
    
    @Published var currentLanguage: AppLanguage {
        didSet {
            defaults.set(currentLanguage.rawValue, forKey: key)
            NotificationCenter.default.post(name: .languageDidChange, object: nil)
        }
    }
    
    private init() {
        let saved = defaults.string(forKey: key) ?? AppLanguage.english.rawValue
        self.currentLanguage = AppLanguage(rawValue: saved) ?? .english
    }
    
    func tr(_ en: String, _ it: String) -> String {
        switch currentLanguage {
        case .english: return en
        case .italian: return it
        }
    }
}

extension Notification.Name {
    static let languageDidChange = Notification.Name("topnotch.languageDidChange")
}
