import Foundation
import UserNotifications

enum NotificationService {
    static let purchaseKey = "purchaseID"

    static func requestAuthorization() {
        guard !DemoMode.isActive else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Replaces all pending reminders with the ones for the current purchases.
    static func schedule(_ purchases: [PurchaseInfo]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        guard AppSettings.remindersOn, !DemoMode.isActive else { return }
        for reminder in ReminderPlan.reminders(for: purchases, leadDays: AppSettings.reminderDays) {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            content.userInfo = [purchaseKey: reminder.purchaseID.uuidString]
            let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminder.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }
}
