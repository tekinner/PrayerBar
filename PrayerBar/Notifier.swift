import PrayerCore
import UserNotifications

/// Schedules reminders with macOS, which shows them even if the app has quit.
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    /// Asks the first time. After that it returns what is set in System Settings.
    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Replaces everything scheduled before.
    func schedule(_ reminders: [Reminder], language: Language, timeZone: TimeZone) {
        center.removeAllPendingNotificationRequests()
        // Fixed to GMT, so a reminder keeps its moment if the Mac changes time zone.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = language.reminderTitle(reminder)
            content.body = language.reminderBody(reminder, in: timeZone)
            content.sound = .default
            var date = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: reminder.date)
            date.calendar = calendar
            date.timeZone = .gmt
            center.add(UNNotificationRequest(
                identifier: "\(Int(reminder.end.timeIntervalSince1970))", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: date, repeats: false)))
        }
    }

    /// Without this, macOS hides the banner while the Settings window is in front.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
