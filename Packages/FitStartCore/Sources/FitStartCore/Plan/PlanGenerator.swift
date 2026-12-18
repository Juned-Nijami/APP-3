/// Builds a 4-week plan from the onboarding answers. Deterministic: same inputs, same plan.
public enum PlanGenerator {
    public static let version = 2
    public static let weeks = 4
    public static let maxGoals = 2

    public enum GeneratorError: Error, Equatable {
        case noGoals, tooManyGoals, levelOutOfRange, daysOutOfRange, lengthOutOfRange
        case notEnoughContent(ExerciseRole)
    }

    struct LevelConfig {
        let workSec: Int, restSec: Int, rounds: Int, exercisesPerRound: Int
        /// Seconds added to each work interval per week.
        let weeklyWorkStep: Int
        /// Seconds taken from each rest per week (keeps the hardest level inside 20 minutes).
        let weeklyRestStep: Int
    }

    static func config(level: Int) -> LevelConfig {
        switch level {
        case 1: LevelConfig(workSec: 30, restSec: 30, rounds: 2, exercisesPerRound: 4, weeklyWorkStep: 5, weeklyRestStep: 0)
        case 2: LevelConfig(workSec: 35, restSec: 25, rounds: 3, exercisesPerRound: 4, weeklyWorkStep: 5, weeklyRestStep: 0)
        default: LevelConfig(workSec: 40, restSec: 20, rounds: 3, exercisesPerRound: 5, weeklyWorkStep: 2, weeklyRestStep: 2)
        }
    }

    /// The order in which a goal rotates through session types.
    static func rotation(for goal: Goal) -> [SessionFocus] {
        switch goal {
        case .strength: [.lower, .upperCore, .fullBody]
        case .moveMore: [.fullBody, .lower, .upperCore]
        case .mobility: [.fullBody, .upperCore, .lower]
        case .general: [.upperCore, .fullBody, .lower]
        }
    }

    /// Which kind of exercise fills each slot of a round.
    static func slots(for focus: SessionFocus) -> [ExerciseCategory] {
        switch focus {
        case .fullBody: [.lower, .upper, .cardio, .core, .lower]
        case .lower: [.lower, .lower, .lower, .core, .core]
        case .upperCore: [.upper, .core, .core, .lower, .core]
        }
    }

    /// Exercises a level may use: nothing above the level, and no impact for beginners.
    static func usable(_ catalog: ExerciseCatalog, level: Int) -> [Exercise] {
        catalog.exercises.filter { $0.level <= level && (level > 1 || $0.impact == .low) }
    }

    /// `count` exercises of one role, starting at a different one each time so sessions vary.
    static func rotating(_ exercises: [Exercise], role: ExerciseRole, count: Int, turn: Int) -> [Exercise] {
        let pool = exercises.filter { $0.roles.contains(role) }
        guard !pool.isEmpty else { return [] }
        return (0..<min(count, pool.count)).map { pool[(turn + $0) % pool.count] }
    }

    /// The work exercises of one session, one per slot. Exercises at the user's level or one below
    /// are preferred, and `turn` moves the choice along so each session differs from the last.
    static func workExercises(focus: SessionFocus, count: Int, from usable: [Exercise], level: Int, turn: Int) -> [Exercise] {
        let work = usable.filter { $0.roles.contains(.work) }
        var chosen: [Exercise] = []
        for (slot, category) in slots(for: focus).prefix(count).enumerated() {
            let unused = work.filter { candidate in !chosen.contains { $0.id == candidate.id } }
            var pool = unused.filter { $0.category == category }
            if pool.isEmpty { pool = unused }
            let preferred = pool.filter { $0.level >= level - 1 }
            if !preferred.isEmpty { pool = preferred }
            guard !pool.isEmpty else { break }
            chosen.append(pool[(turn + slot) % pool.count])
        }
        return chosen
    }

    public static func generate(goals: [Goal], level: Int, daysPerWeek: Int, catalog: ExerciseCatalog, blockIndex: Int = 1) throws -> Plan {
        guard !goals.isEmpty else { throw GeneratorError.noGoals }
        guard goals.count <= maxGoals, Set(goals).count == goals.count else { throw GeneratorError.tooManyGoals }
        guard (1...3).contains(level) else { throw GeneratorError.levelOutOfRange }
        guard (3...7).contains(daysPerWeek) else { throw GeneratorError.daysOutOfRange }

        let cfg = config(level: level)
        let usable = usable(catalog, level: level)
        guard usable.filter({ $0.roles.contains(.warmup) }).count >= 2 else { throw GeneratorError.notEnoughContent(.warmup) }
        guard usable.filter({ $0.roles.contains(.cooldown) }).count >= 2 else { throw GeneratorError.notEnoughContent(.cooldown) }
        guard usable.filter({ $0.roles.contains(.work) }).count >= cfg.exercisesPerRound else { throw GeneratorError.notEnoughContent(.work) }

        var sessions: [PlanSession] = []
        var order = 0
        // How many sessions of each focus came before, so each one picks different exercises.
        var turns: [SessionFocus: Int] = [:]
        for week in 1...weeks {
            let workSec = cfg.workSec + (week - 1) * cfg.weeklyWorkStep
            let restSec = cfg.restSec - (week - 1) * cfg.weeklyRestStep
            for day in 0..<daysPerWeek {
                let goal = goals[order % goals.count]
                let rotation = rotation(for: goal)
                let focus = rotation[(order / goals.count) % rotation.count]

                let warmups = rotating(usable, role: .warmup, count: 2, turn: order)
                let cooldowns = rotating(usable, role: .cooldown, count: 2, turn: order)
                let chosen = workExercises(focus: focus, count: cfg.exercisesPerRound, from: usable, level: level, turn: turns[focus, default: 0])
                turns[focus, default: 0] += 1

                var items: [SessionItem] = []
                func add(_ exercise: Exercise, _ role: ExerciseRole, work: Int, rest: Int, round: Int? = nil) {
                    items.append(SessionItem(order: items.count, exerciseID: exercise.id, role: role, workSec: work, restSec: rest, round: round))
                }
                for exercise in warmups { add(exercise, .warmup, work: exercise.defaultDurationSec ?? 30, rest: 10) }
                for round in 1...cfg.rounds {
                    for exercise in chosen { add(exercise, .work, work: workSec, rest: restSec, round: round) }
                }
                for (index, exercise) in cooldowns.enumerated() {
                    add(exercise, .cooldown, work: exercise.defaultDurationSec ?? 40, rest: index == cooldowns.count - 1 ? 0 : 5)
                }

                sessions.append(PlanSession(id: "b\(blockIndex)-w\(week)-d\(day + 1)", order: order, week: week, indexInWeek: day,
                                            focus: focus, goal: goals.count > 1 ? goal : nil, items: items))
                order += 1
            }
        }
        return Plan(generatorVersion: version, blockIndex: blockIndex, goals: goals, level: level, daysPerWeek: daysPerWeek, sessions: sessions)
    }
}
