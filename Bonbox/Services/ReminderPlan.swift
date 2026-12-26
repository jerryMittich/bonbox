import Foundation

/// Decides which reminders to schedule. Pure, so it can be tested.
struct Reminder: Equatable {
    var id: String
    var purchaseID: UUID
    var title: String
    var body: String
    var fireDate: Date
}

enum ReminderPlan {
    /// iOS keeps at most 64 pending notifications per app; the earliest ones are scheduled and
    /// the rest follows the next time the app is opened.
    static let limit = 60
    static let lastCallDays = 3
    private static let hour = 10

    static func reminders(for purchases: [PurchaseInfo], leadDays: Int, now: Date = .now,
                          calendar: Calendar = .current) -> [Reminder] {
        var result: [Reminder] = []
        for purchase in purchases {
            for coverage in purchase.coverages(calendar: calendar) {
                for days in Set([leadDays, lastCallDays]) {
                    guard let day = calendar.date(byAdding: .day, value: -days, to: coverage.end),
                          let fire = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day),
                          fire > now else { continue }
                    result.append(Reminder(
                        id: "\(purchase.id.uuidString)-\(coverage.kind.rawValue)-\(days)",
                        purchaseID: purchase.id,
                        title: String(localized: "\(purchase.name): \(coverage.kind.title) ends in \(days) days"),
                        body: String(localized: "Check now whether everything still works. After \(Formatters.date(coverage.end)) this cover is gone."),
                        fireDate: fire))
                }
            }
        }
        return Array(result.sorted { $0.fireDate < $1.fireDate }.prefix(limit))
    }
}
