import Foundation
@testable import FitStartCore

/// Paths to the platform-neutral content in the repository's `Shared/` folder.
enum SharedFiles {
    static let root: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // FitStartCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // FitStartCore
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent() // repository root
        .appendingPathComponent("Shared")

    static var exercisesJSON: URL { root.appendingPathComponent("content/exercises.json") }
    static func art(_ asset: String) -> URL { root.appendingPathComponent("content/art/\(asset).txt") }

    static func bundledCatalog() throws -> ExerciseCatalog {
        try ExerciseCatalog.load(from: Data(contentsOf: exercisesJSON))
    }
}

extension Exercise {
    /// A valid exercise for tests; override fields to build invalid ones.
    static func sample(
        id: String = "sample", name: [String: String] = ["en": "Sample", "ar": "عينة"],
        instructions: [String: [String]] = ["en": ["Do it."], "ar": ["افعلها."]],
        primary: [Muscle] = [.abs], secondary: [Muscle] = [], level: Int = 1,
        mode: ExerciseMode = .timed, duration: Int? = 30, reps: Int? = nil,
        roles: [ExerciseRole] = [.work], frames: Int = 3, credit: String = "c"
    ) -> Exercise {
        Exercise(id: id, name: LocalizedText(name), instructions: LocalizedText(instructions), category: .core,
                 primaryMuscles: primary, secondaryMuscles: secondary, level: level, impact: .low, mode: mode,
                 defaultDurationSec: duration, defaultReps: reps, perSide: false, roles: roles,
                 illustration: Illustration(asset: id, frames: frames, credit: credit))
    }
}

extension ExerciseCatalog {
    static func sample(_ exercises: [Exercise]) -> ExerciseCatalog {
        ExerciseCatalog(schemaVersion: 1,
                        credits: ["c": Credit(title: "T", author: "A", license: "L", licenseUrl: nil, sourceUrl: nil, changes: nil)],
                        exercises: exercises)
    }
}
