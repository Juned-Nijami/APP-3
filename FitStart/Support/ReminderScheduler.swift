import FitStartCore
import Foundation
import UserNotifications

/// One local reminder on each training day of the week, at the time the user chose.
enum ReminderScheduler {
    private static let identifiers = (1...7).map { "workout-reminder-\($0)" }

    static func requestAuthorization() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    /// Weekdays (1 = Sunday) that are training days for a plan that started on `planStart`.
    static func trainingWeekdays(planStart: LocalDay, daysPerWeek: Int) -> [Int] {
        let startWeekday = planStart.weekday
        return Schedule.trainingOffsets(daysPerWeek: daysPerWeek).map { (startWeekday - 1 + $0) % 7 + 1 }
    }

    static func reschedule(enabled: Bool, hour: Int, minute: Int, planStart: LocalDay, daysPerWeek: Int) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        guard enabled else { return }
        let status = await center.notificationSettings().authorizationStatus
        guard status == .authorized || status == .provisional else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "reminder.title")
        content.body = String(localized: "reminder.body")
        content.sound = .default

        for weekday in trainingWeekdays(planStart: planStart, daysPerWeek: daysPerWeek) {
            var when = DateComponents()
            when.calendar = AppCalendar.gregorian
            when.weekday = weekday
            when.hour = hour
            when.minute = minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            let request = UNNotificationRequest(identifier: identifiers[weekday - 1], content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}
