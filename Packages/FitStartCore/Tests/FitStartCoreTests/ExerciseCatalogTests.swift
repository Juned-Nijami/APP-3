import Foundation
import Testing
@testable import FitStartCore

@Suite("Bundled exercise catalogue")
struct BundledCatalogTests {
    @Test func loadsAndValidates() throws {
        let catalog = try SharedFiles.bundledCatalog()
        #expect(catalog.schemaVersion == 1)
        #expect(catalog.exercises.count == 12)
        #expect(Set(catalog.exercises.map(\.id)).count == 12)
    }

    @Test func everyExerciseHasEnglishAndArabicText() throws {
        for exercise in try SharedFiles.bundledCatalog().exercises {
            #expect(exercise.name.resolve("en")?.isEmpty == false, "\(exercise.id) en name")
            #expect(exercise.name.values["ar"]?.isEmpty == false, "\(exercise.id) ar name")
            #expect(exercise.instructions.values["en"]?.count == exercise.instructions.values["ar"]?.count, "\(exercise.id) step count")
        }
    }

    @Test func coversEveryRoleNeededForASession() throws {
        let catalog = try SharedFiles.bundledCatalog()
        #expect(catalog.exercises(for: .warmup).count >= 2)
        #expect(catalog.exercises(for: .cooldown).count >= 2)
        #expect(catalog.exercises(for: .work).filter { $0.level == 1 }.count >= 5)
    }

    @Test func beginnerContentIsLowImpact() throws {
        for exercise in try SharedFiles.bundledCatalog().exercises where exercise.level == 1 {
            #expect(exercise.impact == .low, "\(exercise.id)")
        }
    }

    @Test func everyIllustrationFileExistsWithTheDeclaredFrames() throws {
        for exercise in try SharedFiles.bundledCatalog().exercises {
            let text = try String(contentsOf: SharedFiles.art(exercise.illustration.asset), encoding: .utf8)
            let lines = text.split(separator: "\n").filter { !$0.isEmpty }
            #expect(lines.count == exercise.illustration.frames, "\(exercise.id)")
            #expect(lines.allSatisfy { $0.hasPrefix("M") || $0.hasPrefix("m") }, "\(exercise.id) paths start with a move")
        }
    }

    @Test func roundTripsThroughJSON() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let again = try JSONDecoder().decode(ExerciseCatalog.self, from: JSONEncoder().encode(catalog))
        #expect(again == catalog)
    }
}

@Suite("Catalogue validation")
struct CatalogValidationTests {
    @Test func validSampleHasNoIssues() {
        #expect(ExerciseCatalog.sample([.sample()]).validate().isEmpty)
    }

    @Test func reportsContentProblems() {
        let catalog = ExerciseCatalog.sample([
            .sample(id: "a"),
            .sample(id: "a"),
            .sample(id: "b", name: ["en": "B"]),
            .sample(id: "c", primary: []),
            .sample(id: "d", primary: [.abs], secondary: [.abs]),
            .sample(id: "e", level: 4),
            .sample(id: "f", duration: nil),
            .sample(id: "g", mode: .reps, duration: nil, reps: nil),
            .sample(id: "h", roles: []),
            .sample(id: "i", frames: 0),
            .sample(id: "j", credit: "missing"),
        ])
        let problems = Dictionary(grouping: catalog.validate(), by: \.exerciseID).mapValues { $0.map(\.problem) }
        #expect(problems["a"] == [.duplicateID])
        #expect(problems["b"] == [.missingName(language: "ar")])
        #expect(problems["c"] == [.noPrimaryMuscle])
        #expect(problems["d"] == [.muscleListedTwice])
        #expect(problems["e"] == [.levelOutOfRange])
        #expect(problems["f"] == [.missingDuration])
        #expect(problems["g"] == [.missingReps])
        #expect(problems["h"] == [.noRole])
        #expect(problems["i"] == [.frameCountOutOfRange])
        #expect(problems["j"] == [.unknownCredit("missing")])
    }

    @Test func emptyCatalogueIsInvalid() {
        #expect(ExerciseCatalog.sample([]).validate() == [CatalogIssue(exerciseID: nil, problem: .noExercises)])
    }

    @Test func rejectsUnknownSchemaVersion() {
        let data = Data(#"{"schemaVersion": 2, "credits": {}, "exercises": []}"#.utf8)
        #expect(throws: CatalogError.unsupportedSchemaVersion(2)) { try ExerciseCatalog.load(from: data) }
    }

    @Test func rejectsMalformedJSON() {
        #expect(throws: CatalogError.self) { try ExerciseCatalog.load(from: Data("nope".utf8)) }
    }

    @Test func loadThrowsValidationIssues() {
        let data = Data(#"{"schemaVersion": 1, "credits": {}, "exercises": []}"#.utf8)
        #expect(throws: CatalogError.invalid([CatalogIssue(exerciseID: nil, problem: .noExercises)])) { try ExerciseCatalog.load(from: data) }
    }
}

@Suite("Localized text")
struct LocalizedTextTests {
    let text = LocalizedText(["en": "Hello", "ar": "مرحبا"])

    @Test func resolvesExactBaseAndFallback() {
        #expect(text.resolve("ar") == "مرحبا")
        #expect(text.resolve("ar-SA") == "مرحبا")
        #expect(text.resolve("en_GB") == "Hello")
        #expect(text.resolve("fr") == "Hello")
    }

    @Test func missingFallbackGivesNil() {
        #expect(LocalizedText(["ar": "مرحبا"]).resolve("fr") == nil)
    }
}
