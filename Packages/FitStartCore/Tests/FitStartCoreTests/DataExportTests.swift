import Foundation
import Testing
@testable import FitStartCore

@Suite("Data export")
struct DataExportTests {
    func sample() throws -> DataExport {
        let plan = try PlanGenerator.generate(goals: [.strength, .mobility], level: 2, daysPerWeek: 3, catalog: SharedFiles.bundledCatalog())
        let start = LocalDay("2026-12-01")!
        return DataExport(
            exportedOn: LocalDay("2026-12-16")!,
            profile: .init(goals: plan.goals, level: 2, daysPerWeek: 3, units: .metric, planStart: start),
            plan: plan,
            workouts: [.init(sessionID: plan.sessions[0].id, day: start, activeSec: 700, completedItems: 12, skippedItems: 1)],
            weights: [.init(day: start, kilograms: 81.5)]
        )
    }

    @Test func roundTrips() throws {
        let export = try sample()
        #expect(try JSONDecoder().decode(DataExport.self, from: export.encoded()) == export)
    }

    @Test func usesPlainReadableValues() throws {
        let text = String(decoding: try sample().encoded(), as: UTF8.self)
        #expect(text.contains("\"schemaVersion\" : 1"))
        #expect(text.contains("\"exportedOn\" : \"2026-12-16\""))
        #expect(text.contains("\"planStart\" : \"2026-12-01\""))
        #expect(text.contains("\"kilograms\" : 81.5"))
        #expect(text.contains("\"goals\" : [\n      \"strength\",\n      \"mobility\"\n    ]"))
    }

    @Test func outputIsStable() throws {
        #expect(try sample().encoded() == sample().encoded())
    }
}
