/// Badges earned from the user's own history. Every rule is a plain count, so a badge can always
/// show how far along it is.
public enum Achievement: String, CaseIterable, Sendable, Identifiable {
    case firstWorkout, workouts10, workouts25, workouts50, workouts100
    case streak3, streak7, streak14, streak30
    case minutes60, minutes300, minutes1000
    case perfectWeek, perfectWeeks4
    case planDone
    case quick5

    public enum Kind: Sendable, Equatable {
        case workouts, streak, minutes, perfectWeeks, plans, quickWorkouts
    }

    public var id: String { rawValue }

    public var kind: Kind {
        switch self {
        case .firstWorkout, .workouts10, .workouts25, .workouts50, .workouts100: .workouts
        case .streak3, .streak7, .streak14, .streak30: .streak
        case .minutes60, .minutes300, .minutes1000: .minutes
        case .perfectWeek, .perfectWeeks4: .perfectWeeks
        case .planDone: .plans
        case .quick5: .quickWorkouts
        }
    }

    public var target: Int {
        switch self {
        case .firstWorkout, .perfectWeek, .planDone: 1
        case .workouts10: 10
        case .workouts25: 25
        case .workouts50: 50
        case .workouts100: 100
        case .streak3: 3
        case .streak7: 7
        case .streak14: 14
        case .streak30: 30
        case .minutes60: 60
        case .minutes300: 300
        case .minutes1000: 1000
        case .perfectWeeks4: 4
        case .quick5: 5
        }
    }
}

public struct AchievementInput: Sendable, Equatable {
    public let workouts: Int
    public let bestStreak: Int
    public let minutes: Int
    public let perfectWeeks: Int
    public let plansFinished: Int
    public let quickWorkouts: Int

    public init(workouts: Int, bestStreak: Int, minutes: Int, perfectWeeks: Int, plansFinished: Int, quickWorkouts: Int) {
        self.workouts = workouts
        self.bestStreak = bestStreak
        self.minutes = minutes
        self.perfectWeeks = perfectWeeks
        self.plansFinished = plansFinished
        self.quickWorkouts = quickWorkouts
    }
}

public struct AchievementProgress: Sendable, Equatable, Identifiable {
    public let achievement: Achievement
    /// Never more than `target`.
    public let current: Int
    public let target: Int

    public var id: String { achievement.rawValue }
    public var isEarned: Bool { current >= target }
    public var fraction: Double { target > 0 ? Double(current) / Double(target) : 0 }
}

public enum Achievements {
    public static func progress(_ input: AchievementInput) -> [AchievementProgress] {
        Achievement.allCases.map { achievement in
            let value: Int = switch achievement.kind {
            case .workouts: input.workouts
            case .streak: input.bestStreak
            case .minutes: input.minutes
            case .perfectWeeks: input.perfectWeeks
            case .plans: input.plansFinished
            case .quickWorkouts: input.quickWorkouts
            }
            return AchievementProgress(achievement: achievement, current: min(max(0, value), achievement.target), target: achievement.target)
        }
    }

    /// Weeks (counted from the start of the plan they belong to) in which the user trained on at
    /// least as many days as that plan asked for.
    public static func perfectWeeks(completed: [CompletedWorkout], segments: [ScheduleSegment]) -> Int {
        struct Key: Hashable { let start: LocalDay; let week: Int }
        let ordered = ScheduleSegment.normalized(segments)
        var days: [Key: Set<LocalDay>] = [:]
        var needed: [Key: Int] = [:]
        for workout in completed {
            guard let segment = ordered.last(where: { $0.start <= workout.day }) else { continue }
            let key = Key(start: segment.start, week: workout.day.days(since: segment.start) / 7)
            days[key, default: []].insert(workout.day)
            needed[key] = segment.daysPerWeek
        }
        return days.filter { $0.value.count >= (needed[$0.key] ?? .max) }.count
    }

    /// The current plan counts once every session is done. An earlier plan counts when its last
    /// week was reached and at least twelve of its sessions (the shortest possible plan) were done.
    public static func plansFinished(plan: Plan, completed: [CompletedWorkout]) -> Int {
        let done = Set(completed.map(\.sessionID))
        var finished = plan.sessions.allSatisfy { done.contains($0.id) } && !plan.sessions.isEmpty ? 1 : 0
        for block in 1..<max(1, plan.blockIndex) {
            let prefix = "b\(block)-"
            let ids = done.filter { $0.hasPrefix(prefix) }
            if ids.count >= 12, ids.contains(where: { $0.hasPrefix("\(prefix)w\(PlanGenerator.weeks)-") }) { finished += 1 }
        }
        return finished
    }

    public static func input(plan: Plan, planStart: LocalDay, completed: [CompletedWorkout], today: LocalDay, history: [ScheduleSegment] = []) -> AchievementInput {
        let snapshot = ProgressCalculator.snapshot(planStart: planStart, daysPerWeek: plan.daysPerWeek, completed: completed, today: today, history: history)
        return AchievementInput(
            workouts: snapshot.totalWorkouts,
            bestStreak: snapshot.bestStreak,
            minutes: snapshot.totalMinutes,
            perfectWeeks: perfectWeeks(completed: completed, segments: history + [ScheduleSegment(start: planStart, daysPerWeek: plan.daysPerWeek)]),
            plansFinished: plansFinished(plan: plan, completed: completed),
            quickWorkouts: completed.filter(\.isQuick).count
        )
    }
}
