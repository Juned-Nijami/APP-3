import FitStartCore
import Foundation
import SwiftData
import Testing
@testable import FitStart

// These tests run inside the app, so Bundle.main is the app bundle.

@Test func appHasFiveTabs() {
    #expect(AppTab.allCases.count == 5)
}

@Suite("Bundled content")
struct BundledContentTests {
    @Test func catalogAndEveryDrawingLoadFromTheAppBundle() throws {
        let content = AppContent()
        let catalog = try #require(content.catalog, "load error: \(content.loadError ?? "")")
        #expect(catalog.exercises.count >= 12)
        for exercise in catalog.exercises {
            #expect(content.frames(for: exercise).count == exercise.illustration.frames, "\(exercise.id)")
        }
    }

    @Test func soundsAndPrivacyManifestAreBundled() {
        for cue in SoundCues.Cue.allCases {
            let name = "cue-\(cue.rawValue)"
            let url = Bundle.main.url(forResource: name, withExtension: "wav") ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
            #expect(url != nil, "\(name)")
        }
        #expect(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy") != nil)
    }

    @Test func arabicIsBundled() throws {
        let path = try #require(Bundle.main.path(forResource: "ar", ofType: "lproj"))
        let arabic = try #require(Bundle(path: path))
        #expect(arabic.localizedString(forKey: "tab.today", value: nil, table: nil) == "اليوم")
        #expect(arabic.localizedString(forKey: "disclaimer.title", value: nil, table: nil) == "قبل أن تبدأ")
    }

    @Test func planCacheReturnsTheSamePlanForTheSameData() throws {
        let content = AppContent()
        let plan = try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: try #require(content.catalog))
        let data = try JSONEncoder().encode(plan)
        #expect(content.plan(from: data) == plan)
        #expect(content.plan(from: data) == plan)
        #expect(content.plan(from: Data("not json".utf8)) == nil)
    }
}

@Suite("Helpers")
struct HelperTests {
    @Test func animationHoldsStartAndEndPoses() {
        #expect(ExerciseAnimationView.sequence(frameCount: 0).isEmpty)
        #expect(ExerciseAnimationView.sequence(frameCount: 1).isEmpty)
        #expect(ExerciseAnimationView.sequence(frameCount: 2).map(\.frame) == [0, 1])
        #expect(ExerciseAnimationView.sequence(frameCount: 3).map(\.frame) == [0, 1, 2, 1])
    }

    @Test func weightConvertsBothWays() {
        #expect(WeightFormat.kilograms(from: 80, units: .metric) == 80)
        #expect(abs(WeightFormat.kilograms(from: 176.37, units: .imperial) - 80) < 0.01)
    }

    @Test func reminderFiresOnThePlanDayAtTheChosenTime() {
        let parts = ReminderScheduler.dateComponents(for: LocalDay("2027-03-04")!, hour: 7, minute: 45)
        #expect(parts.year == 2027 && parts.month == 3 && parts.day == 4 && parts.hour == 7 && parts.minute == 45)
        #expect(parts.calendar?.identifier == .gregorian)
    }

    @Test func appearanceMapsToColorSchemes() {
        #expect(Appearance.system.colorScheme == nil)
        #expect(Appearance.light.colorScheme == .light)
        #expect(Appearance.dark.colorScheme == .dark)
    }
}

@Suite("Workout resume", .serialized)
struct ResumeStoreTests {
    @Test func savesLoadsAndClears() throws {
        let original = ResumeStore.directory
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        ResumeStore.directory = folder
        defer {
            ResumeStore.clear()
            ResumeStore.directory = original
        }
        let catalog = try #require(AppContent().catalog)
        let session = try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: catalog).sessions[0]
        var player = WorkoutPlayer(session: session)
        _ = player.tick(12)
        let today = LocalDay("2027-01-10")!

        ResumeStore.save(player, day: today)
        let loaded = try #require(ResumeStore.load(sessionID: session.id, day: today))
        #expect(loaded.isPaused)
        #expect(loaded.index == player.index && loaded.remaining == player.remaining)
        #expect(ResumeStore.load(sessionID: session.id, day: today.adding(days: 1)) == nil, "only the same day")
        #expect(ResumeStore.load(sessionID: "other", day: today) == nil)

        ResumeStore.clear()
        #expect(!ResumeStore.hasSaved(sessionID: session.id, day: today))
    }
}

@Suite("Stored data")
@MainActor
struct StoredDataTests {
    @Test func profileKeepsHistoryWhenANewPlanStarts() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = container.mainContext
        let catalog = try #require(AppContent().catalog)
        let first = try PlanGenerator.generate(goals: [.strength], level: 1, daysPerWeek: 3, catalog: catalog)
        let start = LocalDay("2027-01-01")!
        let profile = UserProfile(goals: [.strength], level: 1, daysPerWeek: 3, remindersEnabled: false, reminderHour: 18, reminderMinute: 0, units: .metric, planStart: start, plan: first, history: [])
        context.insert(profile)
        try context.save()

        let second = try PlanGenerator.generate(goals: [.strength], level: 2, daysPerWeek: 3, catalog: catalog, blockIndex: 2)
        profile.startPlan(second, on: start.adding(days: 28))
        try context.save()

        let stored = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(stored.blockIndex == 2 && stored.level == 2)
        #expect(stored.history == [ScheduleSegment(start: start, daysPerWeek: 3)])
        #expect(stored.allSegments.count == 2)
        #expect(stored.goals == [.strength])
    }

    @Test func workoutLogsKnowTheirPlanAndFocus() throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let log = WorkoutLog(sessionID: "b12-w3-d2", day: LocalDay("2027-01-01")!, activeSec: 600, completedItems: 10, skippedItems: 0, focus: .lower)
        container.mainContext.insert(log)
        #expect(log.blockIndex == 12)
        #expect(log.focus == .lower)
        #expect(log.completed?.day == LocalDay("2027-01-01"))
        #expect(WorkoutLog(sessionID: "odd", day: LocalDay("2027-01-01")!, activeSec: 1, completedItems: 1, skippedItems: 0, focus: .lower).blockIndex == nil)
    }
}
