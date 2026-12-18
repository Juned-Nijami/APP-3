import Foundation

/// What the Home Screen widget shows. The app writes it; the widget only reads it.
/// The texts are already in the user's language, so the widget needs no plan logic or translations.
struct WidgetSnapshot: Codable, Equatable {
    /// The day the snapshot was made, as days since 1 January 1970 in the user's calendar.
    var day: Int
    /// First day of the current plan week, in the same unit.
    var weekStart: Int
    var doneThisWeek: Int
    var plannedThisWeek: Int
    var minutesThisWeek: Int
    /// A plan workout was finished on `day`.
    var doneToday: Bool
    /// Training days from `day` on, for the next two weeks.
    var trainingDays: [Int]
    /// False when there is no workout to start: the plan is finished or the next one is locked.
    var hasNext: Bool
    var streak: Int
    var totalMinutes: Int

    var titleDue: String
    var titleDone: String
    var titleRest: String
    var titleIdle: String
    /// The next workout, for example "Full Body · 12 min".
    var nextDetail: String
    var labelStreak: String
    var labelWeek: String
    var labelMinutes: String

    enum Status { case due, done, rest, idle }

    /// What to show on a given day. On later days the snapshot is older, so only what can still be
    /// known is used: whether that day is a training day.
    func status(on today: Int) -> Status {
        if today == day && doneToday { return .done }
        guard hasNext else { return .idle }
        return trainingDays.contains(today) ? .due : .rest
    }

    func title(on today: Int) -> String {
        switch status(on: today) {
        case .due: titleDue
        case .done: titleDone
        case .rest: titleRest
        case .idle: titleIdle
        }
    }

    /// Workouts done in the week `today` falls in; zero once that plan week is over.
    func weekDone(on today: Int) -> Int {
        today >= weekStart && today < weekStart + 7 ? doneThisWeek : 0
    }

    func weekFraction(on today: Int) -> Double {
        plannedThisWeek > 0 ? min(1, Double(weekDone(on: today)) / Double(plannedThisWeek)) : 0
    }
}

/// The small store the app and its widget share through their App Group.
enum SharedStore {
    private static let snapshotKey = "widget.snapshot"

    /// The App Group id, from the `AppGroupID` entry both targets carry in their Info.plist.
    static var groupID: String? {
        let value = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String
        return value?.isEmpty == false ? value : nil
    }

    private static var defaults: UserDefaults? {
        groupID.flatMap { UserDefaults(suiteName: $0) }
    }

    /// Returns true when the stored snapshot changed.
    @discardableResult
    static func save(_ snapshot: WidgetSnapshot) -> Bool {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return false }
        if defaults.data(forKey: snapshotKey) == data { return false }
        defaults.set(data, forKey: snapshotKey)
        return true
    }

    static func load() -> WidgetSnapshot? {
        guard let data = defaults?.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    static func clear() {
        defaults?.removeObject(forKey: snapshotKey)
    }

    /// Days since 1 January 1970 for the civil (Gregorian) day of `date` in the user's time zone.
    static func dayNumber(for date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 1970, month = parts.month ?? 1, day = parts.day ?? 1
        let y = month <= 2 ? year - 1 : year
        let era = (y >= 0 ? y : y - 399) / 400
        let yoe = y - era * 400
        let doy = (153 * (month > 2 ? month - 3 : month + 9) + 2) / 5 + day - 1
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146_097 + doe - 719_468
    }
}
