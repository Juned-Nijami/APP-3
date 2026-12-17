/// One calendar day of activity.
public struct DayTotal: Sendable, Equatable, Identifiable {
    public let day: LocalDay
    public let activeSec: Int
    public let workouts: Int

    public var id: Int { day.ordinal }
    public var minutes: Int { Int((Double(activeSec) / 60).rounded()) }
}

/// Seven days of activity, from `start` to `start + 6`.
public struct WeekTotal: Sendable, Equatable, Identifiable {
    public let start: LocalDay
    public let activeSec: Int
    public let workouts: Int
    public let activeDays: Int

    public var id: Int { start.ordinal }
    public var end: LocalDay { start.adding(days: 6) }
    public var minutes: Int { Int((Double(activeSec) / 60).rounded()) }
}

/// The numbers of a report for a range of days.
public struct PeriodSummary: Sendable, Equatable {
    public let from: LocalDay
    public let to: LocalDay
    public let workouts: Int
    public let minutes: Int
    /// Days with at least one workout.
    public let activeDays: Int
    /// Training days the plans asked for in the range.
    public let plannedDays: Int
    public let longestMinutes: Int

    public var days: Int { to.days(since: from) + 1 }
    public var averageMinutes: Int { workouts > 0 ? Int((Double(minutes) / Double(workouts)).rounded()) : 0 }
    /// Active days against planned days, from 0 to 1.
    public var consistency: Double { plannedDays > 0 ? min(1, Double(activeDays) / Double(plannedDays)) : 0 }
}

extension LocalDay {
    /// 0 for Monday to 6 for Sunday.
    public var weekdayIndex: Int {
        // 1970-01-01 was a Thursday.
        ((ordinal + 3) % 7 + 7) % 7
    }
}

public enum ActivityStats {
    /// Every day from `from` to `to`, including days with no activity.
    public static func daily(completed: [CompletedWorkout], from: LocalDay, to: LocalDay) -> [DayTotal] {
        guard from <= to else { return [] }
        var seconds: [LocalDay: Int] = [:], counts: [LocalDay: Int] = [:]
        for workout in completed where workout.day >= from && workout.day <= to {
            seconds[workout.day, default: 0] += workout.activeSec
            counts[workout.day, default: 0] += 1
        }
        return (0...to.days(since: from)).map { offset in
            let day = from.adding(days: offset)
            return DayTotal(day: day, activeSec: seconds[day] ?? 0, workouts: counts[day] ?? 0)
        }
    }

    /// The last `weeks` seven-day windows, oldest first; the newest ends today.
    public static func weekly(completed: [CompletedWorkout], today: LocalDay, weeks: Int = 12) -> [WeekTotal] {
        guard weeks > 0 else { return [] }
        let first = today.adding(days: -(weeks * 7 - 1))
        let days = daily(completed: completed, from: first, to: today)
        return (0..<weeks).map { index in
            let slice = days[(index * 7)..<(index * 7 + 7)]
            return WeekTotal(
                start: first.adding(days: index * 7),
                activeSec: slice.reduce(0) { $0 + $1.activeSec },
                workouts: slice.reduce(0) { $0 + $1.workouts },
                activeDays: slice.filter { $0.workouts > 0 }.count
            )
        }
    }

    public static func summary(completed: [CompletedWorkout], from: LocalDay, to: LocalDay, segments: [ScheduleSegment]) -> PeriodSummary {
        let inRange = completed.filter { $0.day >= from && $0.day <= to }
        let ordered = ScheduleSegment.normalized(segments)
        var planned = 0
        if from <= to {
            for offset in 0...to.days(since: from) where Schedule.isTrainingDay(from.adding(days: offset), segments: ordered) {
                planned += 1
            }
        }
        let seconds = inRange.reduce(0) { $0 + $1.activeSec }
        let longest = inRange.map(\.activeSec).max() ?? 0
        return PeriodSummary(
            from: from,
            to: to,
            workouts: inRange.count,
            minutes: Int((Double(seconds) / 60).rounded()),
            activeDays: Set(inRange.map(\.day)).count,
            plannedDays: planned,
            longestMinutes: Int((Double(longest) / 60).rounded())
        )
    }

    /// Workouts on each weekday, Monday first.
    public static func weekdayCounts(completed: [CompletedWorkout], from: LocalDay, to: LocalDay) -> [Int] {
        var counts = Array(repeating: 0, count: 7)
        for workout in completed where workout.day >= from && workout.day <= to {
            counts[workout.day.weekdayIndex] += 1
        }
        return counts
    }
}
