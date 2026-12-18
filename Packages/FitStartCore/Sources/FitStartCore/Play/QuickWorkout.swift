/// A ready-made quick workout shown on the Play tab.
public struct QuickPreset: Sendable, Equatable, Identifiable {
    public let id: String
    public let focus: SessionFocus
    public let minutes: Int

    public init(id: String, focus: SessionFocus, minutes: Int) {
        self.id = id
        self.focus = focus
        self.minutes = minutes
    }
}

/// One-off workouts outside the 4-week plan. They count towards minutes, streaks and history,
/// but never mark a plan session as done.
public enum QuickWorkout {
    public static let idPrefix = "q-"
    public static let lengths = [5, 10, 15, 20]
    /// Quick workouts up to this length are free; longer ones need a subscription.
    public static let freeMinutes = 10

    public static let presets = [
        QuickPreset(id: "wake", focus: .fullBody, minutes: 5),
        QuickPreset(id: "core", focus: .upperCore, minutes: 10),
        QuickPreset(id: "legs", focus: .lower, minutes: 10),
        QuickPreset(id: "full", focus: .fullBody, minutes: 15),
        QuickPreset(id: "strong", focus: .lower, minutes: 15),
        QuickPreset(id: "max", focus: .fullBody, minutes: 20)
    ]

    public static func isQuick(_ sessionID: String) -> Bool {
        sessionID.hasPrefix(idPrefix)
    }

    public static func sessionID(focus: SessionFocus, minutes: Int) -> String {
        "\(idPrefix)\(focus.rawValue)-\(minutes)"
    }

    /// The length a quick workout was built for, read back from its id.
    public static func minutes(ofSessionID id: String) -> Int? {
        guard isQuick(id), let dash = id.lastIndex(of: "-") else { return nil }
        return Int(id[id.index(after: dash)...])
    }

    public static func isUnlocked(minutes: Int, isSubscribed: Bool) -> Bool {
        isSubscribed || minutes <= freeMinutes
    }

    /// Builds a session of about `minutes` minutes. Deterministic: same inputs, same workout.
    public static func generate(focus: SessionFocus, minutes: Int, level: Int, catalog: ExerciseCatalog) throws -> PlanSession {
        guard (1...3).contains(level) else { throw PlanGenerator.GeneratorError.levelOutOfRange }
        guard (3...60).contains(minutes) else { throw PlanGenerator.GeneratorError.lengthOutOfRange }

        let cfg = PlanGenerator.config(level: level)
        let usable = PlanGenerator.usable(catalog, level: level)
        // Short workouts keep one warm-up and one cool-down so most of the time is work.
        // Each length starts at a different exercise, so the four lengths are four different workouts.
        let edge = minutes <= 5 ? 1 : 2
        let turn = minutes / 5
        let warmups = PlanGenerator.rotating(usable, role: .warmup, count: edge, turn: turn)
        let cooldowns = PlanGenerator.rotating(usable, role: .cooldown, count: edge, turn: turn)
        let chosen = PlanGenerator.workExercises(focus: focus, count: cfg.exercisesPerRound, from: usable, level: level, turn: turn)
        guard !warmups.isEmpty else { throw PlanGenerator.GeneratorError.notEnoughContent(.warmup) }
        guard !cooldowns.isEmpty else { throw PlanGenerator.GeneratorError.notEnoughContent(.cooldown) }
        guard chosen.count >= 2 else { throw PlanGenerator.GeneratorError.notEnoughContent(.work) }

        var items: [SessionItem] = []
        func add(_ exercise: Exercise, _ role: ExerciseRole, work: Int, rest: Int, round: Int? = nil) {
            items.append(SessionItem(order: items.count, exerciseID: exercise.id, role: role, workSec: work, restSec: rest, round: round))
        }
        let warmSec = warmups.reduce(0) { $0 + ($1.defaultDurationSec ?? 30) + 10 }
        let coolSec = cooldowns.reduce(0) { $0 + ($1.defaultDurationSec ?? 40) } + (cooldowns.count - 1) * 5
        let perItem = cfg.workSec + cfg.restSec
        let count = max(2, (minutes * 60 - warmSec - coolSec + perItem / 2) / perItem)

        for exercise in warmups { add(exercise, .warmup, work: exercise.defaultDurationSec ?? 30, rest: 10) }
        for index in 0..<count {
            add(chosen[index % chosen.count], .work, work: cfg.workSec, rest: cfg.restSec, round: index / chosen.count + 1)
        }
        for (index, exercise) in cooldowns.enumerated() {
            add(exercise, .cooldown, work: exercise.defaultDurationSec ?? 40, rest: index == cooldowns.count - 1 ? 0 : 5)
        }
        return PlanSession(id: sessionID(focus: focus, minutes: minutes), order: 0, week: 0, indexInWeek: 0, focus: focus, goal: nil, items: items)
    }
}
