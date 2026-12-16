import Testing
@testable import FitStartCore

@Suite("Coach")
struct CoachTests {
    let start = LocalDay("2026-12-01")!
    // 4 days a week trains on offsets 0, 1, 3, 5.
    let plan = try! PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 4, catalog: SharedFiles.bundledCatalog())

    func done(_ offsets: [Int]) -> [CompletedWorkout] {
        offsets.enumerated().map { CompletedWorkout(sessionID: plan.sessions[$0.offset % plan.sessions.count].id, day: start.adding(days: $0.element), activeSec: 630) }
    }
    func tips(_ offsets: [Int], today: Int) -> [CoachTip] {
        Coach.tips(plan: plan, planStart: start, completed: done(offsets), today: start.adding(days: today))
    }

    @Test func beforeAnything() {
        #expect(tips([], today: 0) == [.firstWorkout])
        #expect(tips([], today: 9) == [.firstWorkout])
    }

    @Test func trainingDayNotDoneYet() {
        #expect(tips([0], today: 1) == [.keepStreak(days: 1)])
        #expect(tips([0], today: 5) == [.backOnTrack])
    }

    @Test func restDay() {
        #expect(tips([0, 1], today: 2) == [.restDay])
    }

    @Test func afterTodaysWorkout() {
        #expect(tips([0, 1], today: 1) == [.onTrack(done: 2, planned: 4)])
        #expect(tips([0, 1, 3, 5], today: 5) == [.weekDone])
        #expect(tips([0, 1, 3, 5], today: 6) == [.weekDone])
    }

    @Test func newWeekStartsFresh() {
        #expect(tips([0, 1, 3, 5], today: 7) == [.keepStreak(days: 4)])
    }

    @Test func milestoneComesFirstOnTheDayItIsReached() {
        #expect(tips([0, 1, 3, 5, 7], today: 7) == [.milestone(workouts: 5), .onTrack(done: 1, planned: 4)])
        #expect(tips([0, 1, 3, 5, 7], today: 8) == [.keepStreak(days: 5)])
    }

    @Test func minutesAreGroupedByPlanWeek() {
        #expect(ProgressCalculator.minutesByWeek(planStart: start, completed: done([0, 1, 7, 27, 28])) == [21, 11, 0, 11])
        #expect(ProgressCalculator.minutesByWeek(planStart: start, completed: []) == [0, 0, 0, 0])
        let early = [CompletedWorkout(sessionID: "x", day: start.adding(days: -1), activeSec: 600)]
        #expect(ProgressCalculator.minutesByWeek(planStart: start, completed: early) == [0, 0, 0, 0])
    }
}
