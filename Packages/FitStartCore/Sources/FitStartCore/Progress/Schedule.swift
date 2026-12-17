/// Which days of the plan are training days. Weeks are counted from the day the plan started.
public enum Schedule {
    /// Offsets within a 7-day week (0 = the weekday the plan started on), spread as evenly as possible.
    public static func trainingOffsets(daysPerWeek: Int) -> [Int] {
        switch daysPerWeek {
        case ...3: [0, 2, 4]
        case 4: [0, 1, 3, 5]
        case 5: [0, 1, 2, 4, 5]
        case 6: [0, 1, 2, 3, 4, 5]
        default: [0, 1, 2, 3, 4, 5, 6]
        }
    }

    public static func isTrainingDay(_ day: LocalDay, planStart: LocalDay, daysPerWeek: Int) -> Bool {
        let index = day.days(since: planStart)
        guard index >= 0 else { return false }
        return trainingOffsets(daysPerWeek: daysPerWeek).contains(index % 7)
    }

    /// Across several plans: each day follows the latest plan that had started by then.
    public static func isTrainingDay(_ day: LocalDay, segments: [ScheduleSegment]) -> Bool {
        guard let segment = segments.last(where: { $0.start <= day }) else { return false }
        return isTrainingDay(day, planStart: segment.start, daysPerWeek: segment.daysPerWeek)
    }
}

/// When a 4-week plan started and how many days a week it trained. Kept for finished plans so
/// streaks carry on from one plan to the next.
public struct ScheduleSegment: Codable, Sendable, Equatable {
    public let start: LocalDay
    public let daysPerWeek: Int

    public init(start: LocalDay, daysPerWeek: Int) {
        self.start = start
        self.daysPerWeek = daysPerWeek
    }

    /// Segments sorted by start day, keeping only the last one for any day.
    public static func normalized(_ segments: [ScheduleSegment]) -> [ScheduleSegment] {
        var byStart: [LocalDay: ScheduleSegment] = [:]
        for segment in segments { byStart[segment.start] = segment }
        return byStart.values.sorted { $0.start < $1.start }
    }
}

/// A finished workout, reduced to what the rules need.
public struct CompletedWorkout: Codable, Sendable, Equatable {
    public let sessionID: String
    public let day: LocalDay
    public let activeSec: Int

    public init(sessionID: String, day: LocalDay, activeSec: Int) {
        self.sessionID = sessionID
        self.day = day
        self.activeSec = activeSec
    }

    /// A quick workout from the Play tab, not a session of the plan.
    public var isQuick: Bool { QuickWorkout.isQuick(sessionID) }
}

public enum TodayState: Sendable, Equatable {
    /// A workout is waiting today.
    case due(PlanSession)
    /// Today's workout is finished; `next` is what comes after, if anything.
    case done(next: PlanSession?)
    case rest(next: PlanSession)
    /// The next workout needs a subscription.
    case locked(PlanSession)
    /// Every session in the plan is complete.
    case finished
}

public enum Entitlement {
    /// Week 1 of the first block is free forever; everything else needs an active subscription or trial.
    public static func isUnlocked(_ session: PlanSession, blockIndex: Int, isSubscribed: Bool) -> Bool {
        isSubscribed || (blockIndex == 1 && session.week == 1)
    }
}

public struct ProgressSnapshot: Sendable, Equatable {
    public let currentStreak: Int
    public let bestStreak: Int
    public let totalMinutes: Int
    public let totalWorkouts: Int
}

public enum ProgressCalculator {
    /// The plan is an ordered list: the next workout is always the first unfinished session.
    public static func nextSession(in plan: Plan, completed: [CompletedWorkout]) -> PlanSession? {
        let done = Set(completed.map(\.sessionID))
        return plan.sessions.first { !done.contains($0.id) }
    }

    /// Only the next unfinished, unlocked session can be started, and at most one plan workout a day.
    /// Quick workouts from the Play tab do not use up the day.
    public static func canStart(_ session: PlanSession, plan: Plan, completed: [CompletedWorkout], today: LocalDay, isSubscribed: Bool) -> Bool {
        nextSession(in: plan, completed: completed)?.id == session.id
            && Entitlement.isUnlocked(session, blockIndex: plan.blockIndex, isSubscribed: isSubscribed)
            && !completed.contains { $0.day == today && !$0.isQuick }
    }

    public static func todayState(plan: Plan, planStart: LocalDay, completed: [CompletedWorkout], today: LocalDay, isSubscribed: Bool) -> TodayState {
        let next = nextSession(in: plan, completed: completed)
        if completed.contains(where: { $0.day == today && !$0.isQuick }) { return .done(next: next) }
        guard let next else { return .finished }
        guard Schedule.isTrainingDay(today, planStart: planStart, daysPerWeek: plan.daysPerWeek) else { return .rest(next: next) }
        guard Entitlement.isUnlocked(next, blockIndex: plan.blockIndex, isSubscribed: isSubscribed) else { return .locked(next) }
        return .due(next)
    }

    /// Streaks count consecutive scheduled training days with a workout. Rest days never break a streak,
    /// and today does not break it while the day is still in progress.
    /// `history` holds the schedules of earlier plans, so a streak can continue into a new plan.
    public static func snapshot(planStart: LocalDay, daysPerWeek: Int, completed: [CompletedWorkout], today: LocalDay, history: [ScheduleSegment] = []) -> ProgressSnapshot {
        let segments = ScheduleSegment.normalized(history + [ScheduleSegment(start: planStart, daysPerWeek: daysPerWeek)])
        let first = segments.first?.start ?? planStart
        let doneDays = Set(completed.map(\.day))
        var best = 0, run = 0
        let span = max(0, today.days(since: first))
        for index in 0...span {
            let day = first.adding(days: index)
            guard Schedule.isTrainingDay(day, segments: segments) else {
                // A bonus workout on a rest day counts towards the streak.
                if doneDays.contains(day) { run += 1; best = max(best, run) }
                continue
            }
            if doneDays.contains(day) {
                run += 1
                best = max(best, run)
            } else if day != today {
                run = 0
            }
        }
        // The loop starts at the first plan; a workout logged before it still counts in the totals.
        let seconds = completed.reduce(0) { $0 + $1.activeSec }
        return ProgressSnapshot(currentStreak: run, bestStreak: best, totalMinutes: Int((Double(seconds) / 60).rounded()), totalWorkouts: completed.count)
    }
}

public struct MuscleSummary: Sendable, Equatable {
    public let primary: [Muscle]
    public let secondary: [Muscle]

    /// Primary muscles of the work exercises lead; everything else those exercises touch, plus the
    /// warm-up and cool-down muscles, is secondary. Order follows `Muscle.allCases`.
    public init(exercises: [Exercise]) {
        var primarySet = Set<Muscle>(), secondarySet = Set<Muscle>()
        for exercise in exercises {
            if exercise.roles.contains(.work) {
                primarySet.formUnion(exercise.primaryMuscles)
                secondarySet.formUnion(exercise.secondaryMuscles)
            } else {
                secondarySet.formUnion(exercise.primaryMuscles)
                secondarySet.formUnion(exercise.secondaryMuscles)
            }
        }
        secondarySet.subtract(primarySet)
        primary = Muscle.allCases.filter(primarySet.contains)
        secondary = Muscle.allCases.filter(secondarySet.contains)
    }

    public var isEmpty: Bool { primary.isEmpty && secondary.isEmpty }
}
