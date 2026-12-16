import Foundation
import Testing
@testable import FitStartCore

@Suite("Plans in a row, starting rules, reminders, subscriptions")
struct RulesTests {
    let start = LocalDay("2026-12-01")!
    let catalog = try! SharedFiles.bundledCatalog()
    var plan: Plan { try! PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 4, catalog: catalog) }

    func day(_ offset: Int) -> LocalDay { start.adding(days: offset) }
    func done(_ offsets: [Int], in plan: Plan? = nil) -> [CompletedWorkout] {
        let plan = plan ?? self.plan
        return offsets.enumerated().map { CompletedWorkout(sessionID: plan.sessions[$0.offset].id, day: day($0.element), activeSec: 600) }
    }

    // MARK: Streaks across plans

    @Test func segmentsPickTheLatestPlanForEachDay() {
        let segments = [ScheduleSegment(start: day(0), daysPerWeek: 3), ScheduleSegment(start: day(30), daysPerWeek: 7)]
        #expect(Schedule.isTrainingDay(day(28), segments: segments))
        #expect(!Schedule.isTrainingDay(day(29), segments: segments))
        #expect(Schedule.isTrainingDay(day(31), segments: segments))
        #expect(!Schedule.isTrainingDay(day(-1), segments: segments))
    }

    @Test func normalizedSortsAndKeepsTheLastForADay() {
        let a = ScheduleSegment(start: day(10), daysPerWeek: 3)
        let b = ScheduleSegment(start: day(0), daysPerWeek: 4)
        let c = ScheduleSegment(start: day(10), daysPerWeek: 5)
        #expect(ScheduleSegment.normalized([a, b, c]) == [b, c])
    }

    @Test func streakContinuesIntoTheNextPlan() {
        // First plan: 4 days a week from day 0. Second plan starts on day 28 with 3 days a week (offsets 0, 2, 4).
        let all = done([0, 1, 3, 5, 7, 8, 10, 12, 14, 15, 17, 19, 21, 22, 24, 26])
            + [CompletedWorkout(sessionID: "b2-w1-d1", day: day(28), activeSec: 600),
               CompletedWorkout(sessionID: "b2-w1-d2", day: day(30), activeSec: 600)]
        let history = [ScheduleSegment(start: day(0), daysPerWeek: 4)]
        let snapshot = ProgressCalculator.snapshot(planStart: day(28), daysPerWeek: 3, completed: all, today: day(31), history: history)
        #expect(snapshot.currentStreak == 18)
        #expect(snapshot.totalWorkouts == 18)
        let without = ProgressCalculator.snapshot(planStart: day(28), daysPerWeek: 3, completed: all, today: day(31))
        #expect(without.currentStreak == 2)
    }

    @Test func secondPlanIsAllPaid() throws {
        let next = try PlanGenerator.generate(goals: [.general], level: 2, daysPerWeek: 4, catalog: catalog, blockIndex: 2)
        #expect(next.sessions[0].id == "b2-w1-d1")
        #expect(!Entitlement.isUnlocked(next.sessions[0], blockIndex: 2, isSubscribed: false))
        #expect(Set(next.sessions.map(\.id)).isDisjoint(with: plan.sessions.map(\.id)))
    }

    // MARK: Starting

    @Test func onlyTheNextSessionOnceADay() {
        let p = plan
        #expect(ProgressCalculator.canStart(p.sessions[0], plan: p, completed: [], today: day(0), isSubscribed: false))
        #expect(!ProgressCalculator.canStart(p.sessions[1], plan: p, completed: [], today: day(0), isSubscribed: false))
        let first = done([0], in: p)
        #expect(!ProgressCalculator.canStart(p.sessions[1], plan: p, completed: first, today: day(0), isSubscribed: false), "one a day")
        #expect(ProgressCalculator.canStart(p.sessions[1], plan: p, completed: first, today: day(2), isSubscribed: false), "rest day bonus is fine")
        let weekOne = done([0, 1, 3, 5], in: p)
        #expect(!ProgressCalculator.canStart(p.sessions[4], plan: p, completed: weekOne, today: day(7), isSubscribed: false))
        #expect(ProgressCalculator.canStart(p.sessions[4], plan: p, completed: weekOne, today: day(7), isSubscribed: true))
    }

    // MARK: Reminders

    @Test func remindersFollowTrainingDaysAndSkipToday() {
        let p = plan
        let fresh = ReminderPlanner.reminderDays(plan: p, planStart: start, completed: [], today: day(0), isSubscribed: false)
        #expect(fresh == [day(0), day(1), day(3), day(5)], "free users get reminders for week 1 only")
        let afterOne = ReminderPlanner.reminderDays(plan: p, planStart: start, completed: done([0], in: p), today: day(0), isSubscribed: false)
        #expect(afterOne == [day(1), day(3), day(5)])
    }

    @Test func remindersStopWhenLockedOrFinished() {
        let p = plan
        #expect(ReminderPlanner.reminderDays(plan: p, planStart: start, completed: done([0, 1, 3, 5], in: p), today: day(7), isSubscribed: false).isEmpty)
        let subscribed = ReminderPlanner.reminderDays(plan: p, planStart: start, completed: done([0, 1, 3, 5], in: p), today: day(7), isSubscribed: true)
        #expect(subscribed.first == day(7))
        #expect(subscribed.count == 12, "horizon is 28 days; days 7 to 34 hold 16 training days but only 12 sessions remain")
        let everything = p.sessions.indices.map { CompletedWorkout(sessionID: p.sessions[$0].id, day: day($0), activeSec: 600) }
        #expect(ReminderPlanner.reminderDays(plan: p, planStart: start, completed: everything, today: day(40), isSubscribed: true).isEmpty)
    }

    @Test func remindersStayInsideTheHorizon() {
        let p = plan
        let days = ReminderPlanner.reminderDays(plan: p, planStart: start, completed: [], today: day(0), isSubscribed: true, horizonDays: 7)
        #expect(days == [day(0), day(1), day(3), day(5)])
    }

    // MARK: Subscriptions

    @Test func entitlementRules() {
        let ids: Set = ["pro.monthly", "pro.yearly"]
        #expect(!SubscriptionRules.isEntitled([], productIDs: ids))
        #expect(SubscriptionRules.isEntitled([.init(productID: "pro.yearly", revocationDate: nil, isUpgraded: false)], productIDs: ids))
        #expect(!SubscriptionRules.isEntitled([.init(productID: "pro.yearly", revocationDate: Date(), isUpgraded: false)], productIDs: ids), "refunded")
        #expect(!SubscriptionRules.isEntitled([.init(productID: "pro.monthly", revocationDate: nil, isUpgraded: true)], productIDs: ids), "upgraded away")
        #expect(!SubscriptionRules.isEntitled([.init(productID: "other", revocationDate: nil, isUpgraded: false)], productIDs: ids))
        #expect(SubscriptionRules.isEntitled([
            .init(productID: "pro.monthly", revocationDate: nil, isUpgraded: true),
            .init(productID: "pro.yearly", revocationDate: nil, isUpgraded: false),
        ], productIDs: ids), "upgrade from monthly to yearly keeps access")
    }

    // MARK: Resume

    @Test func playerStateSurvivesSaving() throws {
        var player = WorkoutPlayer(session: plan.sessions[0])
        _ = player.tick(5 + 12.5)
        player.pause()
        let restored = try JSONDecoder().decode(WorkoutPlayer.self, from: JSONEncoder().encode(player))
        #expect(restored == player)
        #expect(restored.isPaused && restored.phase == .work && restored.remaining == player.remaining)
    }

    @Test func pauseIsIdempotent() {
        var player = WorkoutPlayer(session: plan.sessions[0])
        player.pause(); player.pause()
        #expect(player.isPaused)
    }
}
