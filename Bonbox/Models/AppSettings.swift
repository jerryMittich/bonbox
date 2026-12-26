import Foundation

/// Lightweight user preferences stored in UserDefaults.
enum AppSettings {
    enum Key {
        static let remindersOn = "remindersOn"
        /// Days before the end of a period for the first reminder.
        static let reminderDays = "reminderDays"
        /// Name under the complaint letter.
        static let senderName = "senderName"
        static let hasOnboarded = "hasOnboarded"
    }

    /// Changes the language at once. iOS keeps the same setting for the next start, so its own
    /// screens (scanner, share sheet) follow then, and the iOS Settings show the choice too.
    static func choose(_ language: AppLanguage) {
        LanguageStore.shared.current = language
        guard !DemoMode.isActive else { return }
        UserDefaults.standard.set([language.rawValue], forKey: "AppleLanguages")
    }

    static let reminderChoices = [14, 30, 60, 90]

    static func registerDefaults() {
        UserDefaults.standard.register(defaults: [
            Key.remindersOn: true,
            Key.reminderDays: 30
        ])
    }

    static var remindersOn: Bool { UserDefaults.standard.bool(forKey: Key.remindersOn) }
    static var reminderDays: Int { UserDefaults.standard.integer(forKey: Key.reminderDays) }
}
