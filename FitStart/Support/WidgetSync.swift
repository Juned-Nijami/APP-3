import FitStartCore
import Foundation
import WidgetKit

/// Writes what the Home Screen widget shows and asks iOS to redraw it when that changed.
enum WidgetSync {
    static func update(_ context: PlanContext) {
        let now = Date()
        let realToday = LocalDay.from(now)
        let base = SharedStore.dayNumber(for: now)
        func number(_ day: LocalDay) -> Int { base + day.days(since: realToday) }

        var next: PlanSession?
        var hasNext = true
        var idleTitle = String(localized: "today.rest.title")
        switch context.todayState {
        case .due(let session), .rest(let session):
            next = session
        case .done(let session):
            next = session
            hasNext = session != nil
            idleTitle = String(localized: "today.finished.title")
        case .locked(let session):
            next = session
            hasNext = false
            idleTitle = String(localized: "today.locked.title")
        case .finished:
            hasNext = false
            idleTitle = String(localized: "today.finished.title")
        }

        var detail = ""
        if let next {
            let minutes = String(localized: "unit.minutes \(next.estimatedMinutes)")
            detail = "\(next.focus.title) · \(minutes)"
        }
        let weekDays = Set(context.weekDays)
        let weekSeconds = context.completed.filter { weekDays.contains($0.day) }.reduce(0) { $0 + $1.activeSec }
        let progress = context.snapshot

        let snapshot = WidgetSnapshot(
            day: number(context.today),
            weekStart: number(context.weekDays[0]),
            doneThisWeek: min(context.doneThisWeek, context.plan.daysPerWeek),
            plannedThisWeek: context.plan.daysPerWeek,
            minutesThisWeek: Int((Double(weekSeconds) / 60).rounded()),
            doneToday: context.completed.contains { $0.day == context.today && !$0.isQuick },
            trainingDays: context.reminderDays.map(number),
            hasNext: hasNext,
            streak: progress.currentStreak,
            totalMinutes: progress.totalMinutes,
            titleDue: String(localized: "widget.due"),
            titleDone: String(localized: "today.done.title"),
            titleRest: String(localized: "today.rest.title"),
            titleIdle: idleTitle,
            nextDetail: detail,
            labelStreak: String(localized: "widget.streak"),
            labelWeek: String(localized: "widget.week"),
            labelMinutes: String(localized: "widget.minutes")
        )
        if SharedStore.save(snapshot) {
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    /// Used when the user erases their data.
    static func clear() {
        SharedStore.clear()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

extension SessionFocus {
    /// The focus name as plain text, for places outside SwiftUI such as the widget.
    var title: String {
        switch self {
        case .fullBody: String(localized: "focus.fullBody")
        case .lower: String(localized: "focus.lower")
        case .upperCore: String(localized: "focus.upperCore")
        }
    }
}
