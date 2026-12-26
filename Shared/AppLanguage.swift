import Foundation
import Observation

/// The languages Bonbox speaks. The user picks one in the introduction or in the settings.
enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case de, en, it

    var id: String { rawValue }

    /// The name in the language itself, so everybody finds their own.
    var name: String {
        switch self {
        case .de: "Deutsch"
        case .en: "English"
        case .it: "Italiano"
        }
    }

    static var current: AppLanguage { LanguageStore.shared.current }

    /// Texts of this language only, whatever the device is set to.
    var bundle: Bundle {
        Bundle.main.path(forResource: rawValue, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
    }

    /// This language with the region, calendar and number settings of the device.
    var locale: Locale {
        if Locale.current.language.languageCode?.identifier == rawValue { return .current }
        var components = Locale.Components(locale: .current)
        components.languageComponents = Locale.Language.Components(languageCode: Locale.LanguageCode(rawValue),
                                                                  region: Locale.current.region)
        return Locale(components: components)
    }
}

/// Holds the language in use. Views that read it redraw as soon as it changes.
@Observable
final class LanguageStore {
    static let shared = LanguageStore()

    /// Starts with what iOS chose from the user's preferred languages.
    var current = AppLanguage(rawValue: Bundle.main.preferredLocalizations.first.map { String($0.prefix(2)) } ?? "") ?? .en
}

/// A text in the language chosen in the app. SwiftUI texts follow the locale in the environment;
/// this is for all other places.
func L(_ key: String.LocalizationValue) -> String {
    let language = AppLanguage.current
    return String(localized: key, bundle: language.bundle, locale: language.locale)
}
