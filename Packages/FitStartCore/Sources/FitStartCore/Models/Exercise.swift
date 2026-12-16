public enum ExerciseCategory: String, Codable, Sendable, CaseIterable {
    case lower, upper, core, cardio, mobility
}

public enum Muscle: String, Codable, Sendable, CaseIterable {
    case quadriceps, hamstrings, glutes, calves
    case hipFlexors = "hip_flexors"
    case adductors, abductors, abs, obliques
    case lowerBack = "lower_back"
    case upperBack = "upper_back"
    case chest, shoulders, biceps, triceps, forearms, neck
}

public enum Impact: String, Codable, Sendable, CaseIterable {
    case low, medium
}

public enum ExerciseMode: String, Codable, Sendable, CaseIterable {
    case timed, reps
}

public enum ExerciseRole: String, Codable, Sendable, CaseIterable {
    case warmup, work, cooldown
}

/// A line drawing stored as `art/<asset>.txt`: one SVG path per line, one line per frame.
public struct Illustration: Codable, Sendable, Equatable {
    public let asset: String
    public let frames: Int
    public let credit: String

    public init(asset: String, frames: Int, credit: String) {
        self.asset = asset
        self.frames = frames
        self.credit = credit
    }
}

public struct Exercise: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: LocalizedText<String>
    public let instructions: LocalizedText<[String]>
    public let category: ExerciseCategory
    public let primaryMuscles: [Muscle]
    public let secondaryMuscles: [Muscle]
    /// Lowest fitness level (1–3) the exercise suits.
    public let level: Int
    public let impact: Impact
    public let mode: ExerciseMode
    public let defaultDurationSec: Int?
    public let defaultReps: Int?
    public let perSide: Bool
    public let roles: [ExerciseRole]
    public let illustration: Illustration

    public init(
        id: String, name: LocalizedText<String>, instructions: LocalizedText<[String]>,
        category: ExerciseCategory, primaryMuscles: [Muscle], secondaryMuscles: [Muscle],
        level: Int, impact: Impact, mode: ExerciseMode, defaultDurationSec: Int?, defaultReps: Int?,
        perSide: Bool, roles: [ExerciseRole], illustration: Illustration
    ) {
        self.id = id
        self.name = name
        self.instructions = instructions
        self.category = category
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.level = level
        self.impact = impact
        self.mode = mode
        self.defaultDurationSec = defaultDurationSec
        self.defaultReps = defaultReps
        self.perSide = perSide
        self.roles = roles
        self.illustration = illustration
    }
}

/// Attribution for third-party content; shown on the Credits screen.
public struct Credit: Codable, Sendable, Equatable {
    public let title: String
    public let author: String
    public let license: String
    public let licenseUrl: String?
    public let sourceUrl: String?
    public let changes: String?
}
