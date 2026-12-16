import Foundation

/// The bundled exercise content (`exercises.json`).
public struct ExerciseCatalog: Codable, Sendable, Equatable {
    public let schemaVersion: Int
    public let credits: [String: Credit]
    public let exercises: [Exercise]

    public init(schemaVersion: Int, credits: [String: Credit], exercises: [Exercise]) {
        self.schemaVersion = schemaVersion
        self.credits = credits
        self.exercises = exercises
    }

    /// Decodes and validates a catalogue. Throws `CatalogError` when the content cannot be used.
    public static func load(from data: Data, requiredLanguages: Set<String> = ["en", "ar"]) throws -> ExerciseCatalog {
        struct Header: Decodable { let schemaVersion: Int }
        let decoder = JSONDecoder()
        let header: Header
        do { header = try decoder.decode(Header.self, from: data) } catch { throw CatalogError.unreadable(String(describing: error)) }
        guard header.schemaVersion == FitStartCore.supportedSchemaVersion else {
            throw CatalogError.unsupportedSchemaVersion(header.schemaVersion)
        }
        let catalog: ExerciseCatalog
        do { catalog = try decoder.decode(ExerciseCatalog.self, from: data) } catch { throw CatalogError.unreadable(String(describing: error)) }
        let issues = catalog.validate(requiredLanguages: requiredLanguages)
        guard issues.isEmpty else { throw CatalogError.invalid(issues) }
        return catalog
    }

    public func exercise(id: String) -> Exercise? {
        exercises.first { $0.id == id }
    }

    public func exercises(for role: ExerciseRole) -> [Exercise] {
        exercises.filter { $0.roles.contains(role) }
    }

    /// Content problems that would break the app at runtime. Empty means the catalogue is usable.
    public func validate(requiredLanguages: Set<String> = ["en", "ar"]) -> [CatalogIssue] {
        var issues: [CatalogIssue] = []
        var seen = Set<String>()
        if exercises.isEmpty { issues.append(.init(exerciseID: nil, problem: .noExercises)) }
        for exercise in exercises {
            func report(_ problem: CatalogIssue.Problem) { issues.append(.init(exerciseID: exercise.id, problem: problem)) }
            if !seen.insert(exercise.id).inserted { report(.duplicateID) }
            for language in requiredLanguages.sorted() {
                if (exercise.name.values[language] ?? "").isEmpty { report(.missingName(language: language)) }
                if (exercise.instructions.values[language] ?? []).isEmpty { report(.missingInstructions(language: language)) }
            }
            if exercise.primaryMuscles.isEmpty { report(.noPrimaryMuscle) }
            if !Set(exercise.primaryMuscles).isDisjoint(with: exercise.secondaryMuscles) { report(.muscleListedTwice) }
            if !(1...3).contains(exercise.level) { report(.levelOutOfRange) }
            if exercise.roles.isEmpty { report(.noRole) }
            switch exercise.mode {
            case .timed: if (exercise.defaultDurationSec ?? 0) < 5 { report(.missingDuration) }
            case .reps: if (exercise.defaultReps ?? 0) < 1 { report(.missingReps) }
            }
            if !(1...3).contains(exercise.illustration.frames) { report(.frameCountOutOfRange) }
            if credits[exercise.illustration.credit] == nil { report(.unknownCredit(exercise.illustration.credit)) }
        }
        return issues
    }
}

public struct CatalogIssue: Sendable, Equatable {
    public enum Problem: Sendable, Equatable {
        case noExercises, duplicateID
        case missingName(language: String), missingInstructions(language: String)
        case noPrimaryMuscle, muscleListedTwice, levelOutOfRange, noRole
        case missingDuration, missingReps, frameCountOutOfRange
        case unknownCredit(String)
    }
    public let exerciseID: String?
    public let problem: Problem
}

public enum CatalogError: Error, Equatable {
    case unreadable(String)
    case unsupportedSchemaVersion(Int)
    case invalid([CatalogIssue])
}
