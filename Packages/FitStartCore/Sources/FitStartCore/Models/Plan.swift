public enum Goal: String, Codable, Sendable, CaseIterable {
    case strength
    case moveMore = "move_more"
    case mobility
    case general
}

public enum Units: String, Codable, Sendable, CaseIterable {
    case metric, imperial
}

public enum SessionFocus: String, Codable, Sendable, CaseIterable {
    case fullBody = "full_body"
    case lower
    case upperCore = "upper_core"
}

/// One timed step of a session: an exercise followed by a rest.
public struct SessionItem: Codable, Sendable, Equatable {
    public let order: Int
    public let exerciseID: String
    public let role: ExerciseRole
    public let workSec: Int
    public let restSec: Int
    /// Round number for work items (1-based); nil for warm-up and cool-down.
    public let round: Int?

    public init(order: Int, exerciseID: String, role: ExerciseRole, workSec: Int, restSec: Int, round: Int?) {
        self.order = order
        self.exerciseID = exerciseID
        self.role = role
        self.workSec = workSec
        self.restSec = restSec
        self.round = round
    }
}

public struct PlanSession: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    /// Position in the whole plan, starting at 0.
    public let order: Int
    public let week: Int
    public let indexInWeek: Int
    public let focus: SessionFocus
    /// The goal this session serves; set only in combined (two-goal) plans.
    public let goal: Goal?
    public let items: [SessionItem]

    public init(id: String, order: Int, week: Int, indexInWeek: Int, focus: SessionFocus, goal: Goal?, items: [SessionItem]) {
        self.id = id
        self.order = order
        self.week = week
        self.indexInWeek = indexInWeek
        self.focus = focus
        self.goal = goal
        self.items = items
    }

    public var estimatedSec: Int { items.reduce(0) { $0 + $1.workSec + $1.restSec } }
    public var estimatedMinutes: Int { Int((Double(estimatedSec) / 60).rounded()) }

    /// Distinct exercises in first-appearance order.
    public var exerciseIDs: [String] {
        var seen = Set<String>()
        return items.map(\.exerciseID).filter { seen.insert($0).inserted }
    }

    public var rounds: Int { items.compactMap(\.round).max() ?? 1 }
}

public struct Plan: Codable, Sendable, Equatable {
    public let generatorVersion: Int
    /// 1 for the first four weeks, 2 for the next block, and so on.
    public let blockIndex: Int
    public let goals: [Goal]
    public let level: Int
    public let daysPerWeek: Int
    public let sessions: [PlanSession]

    public init(generatorVersion: Int, blockIndex: Int, goals: [Goal], level: Int, daysPerWeek: Int, sessions: [PlanSession]) {
        self.generatorVersion = generatorVersion
        self.blockIndex = blockIndex
        self.goals = goals
        self.level = level
        self.daysPerWeek = daysPerWeek
        self.sessions = sessions
    }

    public func session(id: String) -> PlanSession? { sessions.first { $0.id == id } }
    public func sessions(inWeek week: Int) -> [PlanSession] { sessions.filter { $0.week == week } }
    public var isCombined: Bool { goals.count > 1 }
}
