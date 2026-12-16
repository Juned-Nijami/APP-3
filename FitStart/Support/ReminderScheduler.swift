import FitStartCore
import Foundation
import UserNotifications

/// One local reminder on each upcoming training day that still has a workout the user can open.
/// Rescheduled whenever the plan, history, subscription or reminder settings change.
enum ReminderScheduler {
    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    static func dateComponents(for day: LocalDay, hour: Int, minute: Int) -> DateComponents {
        var when = DateComponents()
        when.calendar = AppCalendar.gregorian
        when.timeZone = .current
        when.year = day.year
        when.month = day.month
        when.day = day.day
        when.hour = hour
        when.minute = minute
        return when
    }

    static func reschedule(enabled: Bool, hour: Int, minute: Int, days: [LocalDay]) async {
        let center = UNUserNotificationCenter.current()
        // The app schedules nothing else, so every pending request is one of ours.
        center.removeAllPendingNotificationRequests()
        guard enabled, !days.isEmpty else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "reminder.title")
        content.body = String(localized: "reminder.body")
        content.sound = .default

        let now = Date()
        for day in days {
            let when = dateComponents(for: day, hour: hour, minute: minute)
            // A reminder time already past today is skipped.
            guard let date = AppCalendar.gregorian.date(from: when), date > now else { continue }
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
            let request = UNNotificationRequest(identifier: "workout-\(day)", content: content, trigger: trigger)
            try? await center.add(request)
        }
    }

    static func cancelAll() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }
}
