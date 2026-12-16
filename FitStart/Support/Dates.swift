import FitStartCore
import Foundation

enum AppCalendar {
    /// Plan days are civil (Gregorian) days in the user's time zone, whatever calendar the device displays.
    static var gregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        calendar.locale = .current
        return calendar
    }
}

extension LocalDay {
    static func from(_ date: Date) -> LocalDay {
        let parts = AppCalendar.gregorian.dateComponents([.year, .month, .day], from: date)
        return LocalDay(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1) ?? LocalDay(ordinal: 0)
    }

    /// Noon of this day, which is safe to format in any time zone rule.
    var date: Date {
        AppCalendar.gregorian.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? Date()
    }

    /// 1 (Sunday) to 7 (Saturday).
    var weekday: Int {
        AppCalendar.gregorian.component(.weekday, from: date)
    }
}

enum ClockFormat {
    /// 95 becomes 1:35, in the user's numerals.
    static func string(_ seconds: Int) -> String {
        Duration.seconds(max(0, seconds)).formatted(.time(pattern: .minuteSecond))
    }
}

/// Today's plan day. In debug builds the "pretend it is later" switch shifts it.
enum AppClock {
    static func today(_ now: Date = Date()) -> LocalDay {
        #if DEBUG
        LocalDay.from(now).adding(days: UserDefaults.standard.integer(forKey: DebugKeys.dayOffset))
        #else
        LocalDay.from(now)
        #endif
    }
}
