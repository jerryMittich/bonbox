import Foundation

/// Compact list the app publishes for its widgets through the shared App Group.
/// The widget never opens the database; it computes the remaining time from the dates.
struct WidgetSnapshot: Codable, Equatable {
    static let appGroup = "group.app.ivelo.bonbox"
    static let widgetKind = "BonboxDeadlines"
    private static let key = "widgetSnapshot"

    struct Item: Codable, Equatable, Identifiable {
        var id: UUID
        var name: String
        var kind: CoverageKind
        var start: Date
        var end: Date

        var coverage: Coverage { Coverage(kind: kind, provider: "", start: start, end: end) }
        var url: URL { URL(string: "bonbox://item/\(id.uuidString)")! }
    }

    /// Items still covered, the next to end first.
    var items: [Item]
    /// The language chosen in the app, which the widget can't know otherwise.
    var language: AppLanguage?

    /// Items still covered on a day (the snapshot may be a few days old).
    func covered(on now: Date) -> [Item] {
        items.filter { $0.coverage.daysLeft(on: now) >= 0 }
    }

    // MARK: Storage

    private static var defaults: UserDefaults? { UserDefaults(suiteName: appGroup) }

    static func load() -> WidgetSnapshot? {
        guard let data = defaults?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        Self.defaults?.set(data, forKey: Self.key)
    }
}
