import Testing
@testable import FitStartCore

@Suite("Local day")
struct LocalDayTests {
    @Test func parsesAndPrints() {
        #expect(LocalDay("2026-12-16")?.description == "2026-12-16")
        #expect(LocalDay("2026-02-29") == nil)
        #expect(LocalDay("2024-02-29") != nil)
        #expect(LocalDay("2026-13-01") == nil)
        #expect(LocalDay("26-1-1") == nil)
        #expect(LocalDay("nonsense") == nil)
    }

    @Test func ordinalMatchesKnownDates() {
        #expect(LocalDay("1970-01-01")!.ordinal == 0)
        #expect(LocalDay("2000-03-01")!.ordinal == 11_017)
        #expect(LocalDay("2026-12-16")!.ordinal == 20_803)
    }

    @Test func arithmeticCrossesMonthsYearsAndLeapDays() {
        #expect(LocalDay("2026-12-31")!.adding(days: 1) == LocalDay("2027-01-01"))
        #expect(LocalDay("2024-02-28")!.adding(days: 1) == LocalDay("2024-02-29"))
        #expect(LocalDay("2025-03-01")!.adding(days: -1) == LocalDay("2025-02-28"))
        #expect(LocalDay("2027-01-05")!.days(since: LocalDay("2026-12-29")!) == 7)
        for ordinal in stride(from: -800_000, through: 800_000, by: 997) {
            #expect(LocalDay(ordinal: ordinal).ordinal == ordinal)
        }
    }

    @Test func comparesChronologically() {
        #expect(LocalDay("2026-01-31")! < LocalDay("2026-02-01")!)
    }
}

@Suite("Schedule, streaks and today")
struct ProgressTests {
    let start = LocalDay("2026-12-01")!
    let plan = try! PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 4, catalog: SharedFiles.bundledCatalog())

    func day(_ offset: Int) -> LocalDay { start.adding(days: offset) }
    func done(_ offsets: [Int]) -> [CompletedWorkout] {
        offsets.enumerated().map { CompletedWorkout(sessionID: plan.sessions[$0.offset].id, day: day($0.element), activeSec: 660) }
    }
    func snapshot(_ offsets: [Int], today: Int) -> ProgressSnapshot {
        ProgressCalculator.snapshot(planStart: start, daysPerWeek: 4, completed: done(offsets), today: day(today))
    }
    func state(_ offsets: [Int], today: Int, subscribed: Bool = false) -> TodayState {
        ProgressCalculator.todayState(plan: plan, planStart: start, completed: done(offsets), today: day(today), isSubscribed: subscribed)
    }

    @Test(arguments: 3...7)
    func trainingDaysPerWeekMatchTheChoice(days: Int) {
        #expect(Schedule.trainingOffsets(daysPerWeek: days).count == days)
        let count = (0..<28).filter { Schedule.isTrainingDay(day($0), planStart: start, daysPerWeek: days) }.count
        #expect(count == days * 4)
    }

    @Test func daysBeforeThePlanAreNotTrainingDays() {
        #expect(!Schedule.isTrainingDay(day(-1), planStart: start, daysPerWeek: 7))
    }

    @Test func streakCountsConsecutiveTrainingDays() {
        // 4 days a week trains on offsets 0, 1, 3, 5.
        #expect(snapshot([], today: 0).currentStreak == 0)
        #expect(snapshot([0], today: 0).currentStreak == 1)
        #expect(snapshot([0, 1], today: 2).currentStreak == 2, "rest day keeps the streak")
        #expect(snapshot([0, 1], today: 3).currentStreak == 2, "today is still open")
        #expect(snapshot([0, 1], today: 4).currentStreak == 0, "missed day 3")
        #expect(snapshot([0, 1, 5], today: 5) == ProgressSnapshot(currentStreak: 1, bestStreak: 2, totalMinutes: 33, totalWorkouts: 3))
    }

    @Test func streakSpansWeeks() {
        #expect(snapshot([0, 1, 3, 5, 7, 8], today: 9).currentStreak == 6)
    }

    @Test func bonusWorkoutOnARestDayCounts() {
        #expect(snapshot([0, 1, 2], today: 2).currentStreak == 3)
    }

    @Test func todayStateFollowsTheDay() {
        #expect(state([], today: 0) == .due(plan.sessions[0]))
        #expect(state([0], today: 0) == .done(next: plan.sessions[1]))
        #expect(state([0, 1], today: 2) == .rest(next: plan.sessions[2]))
        #expect(state([], today: 3) == .due(plan.sessions[0]), "missed days do not skip content")
    }

    @Test func weekTwoNeedsASubscription() {
        let weekOne = [0, 1, 3, 5]
        #expect(state(weekOne, today: 7) == .locked(plan.sessions[4]))
        #expect(state(weekOne, today: 7, subscribed: true) == .due(plan.sessions[4]))
        #expect(Entitlement.isUnlocked(plan.sessions[0], blockIndex: 1, isSubscribed: false))
        #expect(!Entitlement.isUnlocked(plan.sessions[0], blockIndex: 2, isSubscribed: false))
    }

    @Test func finishedWhenEverySessionIsDone() {
        let all = Array(0..<plan.sessions.count)
        let completed = all.map { CompletedWorkout(sessionID: plan.sessions[$0].id, day: day($0), activeSec: 600) }
        let state = ProgressCalculator.todayState(plan: plan, planStart: start, completed: completed, today: day(40), isSubscribed: true)
        #expect(state == .finished)
        #expect(ProgressCalculator.nextSession(in: plan, completed: completed) == nil)
    }
}

@Suite("Muscle summary")
struct MuscleSummaryTests {
    @Test func workExercisesLeadAndNothingIsListedTwice() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let ids = ["arm_circles", "bodyweight_squat", "glute_bridge", "hamstring_stretch"]
        let summary = MuscleSummary(exercises: ids.compactMap(catalog.exercise(id:)))
        #expect(summary.primary == [.quadriceps, .hamstrings, .glutes])
        #expect(summary.secondary == [.calves, .abs, .lowerBack, .upperBack, .shoulders])
        #expect(Set(summary.primary).isDisjoint(with: summary.secondary))
    }

    @Test func emptyInputIsEmpty() {
        #expect(MuscleSummary(exercises: []).isEmpty)
    }
}
