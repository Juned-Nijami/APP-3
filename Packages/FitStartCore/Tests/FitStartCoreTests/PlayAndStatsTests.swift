import Testing
@testable import FitStartCore

@Suite struct QuickWorkoutTests {
    @Test func everyComboBuildsAWorkoutNearItsLength() throws {
        let catalog = try SharedFiles.bundledCatalog()
        for level in 1...3 {
            for focus in SessionFocus.allCases {
                for minutes in QuickWorkout.lengths {
                    let session = try QuickWorkout.generate(focus: focus, minutes: minutes, level: level, catalog: catalog)
                    #expect(abs(session.estimatedSec - minutes * 60) <= 45, "level \(level) \(focus) \(minutes): \(session.estimatedSec)s")
                    #expect(session.items.first?.role == .warmup)
                    #expect(session.items.last?.role == .cooldown)
                    #expect(session.items.last?.restSec == 0)
                    #expect(session.items.map(\.order) == Array(0..<session.items.count))
                    #expect(session.items.allSatisfy { catalog.exercise(id: $0.exerciseID) != nil })
                    #expect(session.id == "q-\(focus.rawValue)-\(minutes)")
                }
            }
        }
    }

    @Test func levelOneAvoidsImpact() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let session = try QuickWorkout.generate(focus: .fullBody, minutes: 20, level: 1, catalog: catalog)
        #expect(session.exerciseIDs.compactMap(catalog.exercise(id:)).allSatisfy { $0.impact == .low && $0.level == 1 })
    }

    @Test func sameInputsGiveTheSameWorkout() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let a = try QuickWorkout.generate(focus: .lower, minutes: 10, level: 2, catalog: catalog)
        let b = try QuickWorkout.generate(focus: .lower, minutes: 10, level: 2, catalog: catalog)
        #expect(a == b)
    }

    @Test func rejectsBadInput() throws {
        let catalog = try SharedFiles.bundledCatalog()
        #expect(throws: PlanGenerator.GeneratorError.levelOutOfRange) {
            try QuickWorkout.generate(focus: .lower, minutes: 10, level: 4, catalog: catalog)
        }
        #expect(throws: PlanGenerator.GeneratorError.lengthOutOfRange) {
            try QuickWorkout.generate(focus: .lower, minutes: 2, level: 1, catalog: catalog)
        }
    }

    @Test func idsAndUnlocking() {
        #expect(QuickWorkout.isQuick("q-lower-10"))
        #expect(!QuickWorkout.isQuick("b1-w1-d1"))
        #expect(QuickWorkout.minutes(ofSessionID: "q-full_body-15") == 15)
        #expect(QuickWorkout.minutes(ofSessionID: "b1-w1-d1") == nil)
        #expect(QuickWorkout.isUnlocked(minutes: 10, isSubscribed: false))
        #expect(!QuickWorkout.isUnlocked(minutes: 15, isSubscribed: false))
        #expect(QuickWorkout.isUnlocked(minutes: 20, isSubscribed: true))
        #expect(Set(QuickWorkout.presets.map(\.id)).count == QuickWorkout.presets.count)
        #expect(QuickWorkout.presets.allSatisfy { QuickWorkout.lengths.contains($0.minutes) })
    }

    @Test func quickWorkoutLeavesThePlanWorkoutDue() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let plan = try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: catalog)
        let start = LocalDay(year: 2026, month: 1, day: 5)!
        let quick = [CompletedWorkout(sessionID: "q-lower-10", day: start, activeSec: 600)]
        let first = plan.sessions[0]
        #expect(ProgressCalculator.todayState(plan: plan, planStart: start, completed: quick, today: start, isSubscribed: false) == .due(first))
        #expect(ProgressCalculator.canStart(first, plan: plan, completed: quick, today: start, isSubscribed: false))
        #expect(ReminderPlanner.reminderDays(plan: plan, planStart: start, completed: quick, today: start, isSubscribed: false).first == start)
        #expect(Coach.tips(plan: plan, planStart: start, completed: quick, today: start) == [.keepStreak(days: 1)])
        // It still counts in the totals and the streak.
        let snapshot = ProgressCalculator.snapshot(planStart: start, daysPerWeek: 3, completed: quick, today: start)
        #expect(snapshot.totalWorkouts == 1)
        #expect(snapshot.currentStreak == 1)
        #expect(snapshot.totalMinutes == 10)
    }
}

@Suite struct AchievementTests {
    let start = LocalDay(year: 2026, month: 1, day: 5)!

    @Test func progressIsCappedAndEarnedAtTarget() {
        let input = AchievementInput(workouts: 12, bestStreak: 3, minutes: 59, perfectWeeks: 0, plansFinished: 0, quickWorkouts: 7)
        let all = Achievements.progress(input)
        #expect(all.count == Achievement.allCases.count)
        func item(_ a: Achievement) -> AchievementProgress { all.first { $0.achievement == a }! }
        #expect(item(.firstWorkout).isEarned)
        #expect(item(.workouts10).isEarned)
        #expect(item(.workouts10).current == 10)
        #expect(!item(.workouts25).isEarned)
        #expect(item(.workouts25).current == 12)
        #expect(item(.streak3).isEarned)
        #expect(!item(.streak7).isEarned)
        #expect(!item(.minutes60).isEarned)
        #expect(item(.quick5).isEarned)
        #expect(!item(.planDone).isEarned)
        #expect(item(.workouts25).fraction == 12.0 / 25.0)
    }

    @Test func perfectWeeksNeedEveryPlannedDay() {
        let segments = [ScheduleSegment(start: start, daysPerWeek: 3)]
        func done(_ offsets: [Int]) -> [CompletedWorkout] {
            offsets.map { CompletedWorkout(sessionID: "s\($0)", day: start.adding(days: $0), activeSec: 600) }
        }
        #expect(Achievements.perfectWeeks(completed: done([0, 2]), segments: segments) == 0)
        #expect(Achievements.perfectWeeks(completed: done([0, 2, 4]), segments: segments) == 1)
        // Two workouts on one day count as one day.
        #expect(Achievements.perfectWeeks(completed: done([0, 2]) + done([2]), segments: segments) == 0)
        #expect(Achievements.perfectWeeks(completed: done([0, 2, 4, 7, 9, 11, 14]), segments: segments) == 2)
        // Before any plan started: ignored.
        #expect(Achievements.perfectWeeks(completed: done([-3, -2, -1]), segments: segments) == 0)
    }

    @Test func planCountsWhenEverySessionIsDone() throws {
        let catalog = try SharedFiles.bundledCatalog()
        let plan = try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: catalog)
        let all = plan.sessions.enumerated().map { CompletedWorkout(sessionID: $0.element.id, day: start.adding(days: $0.offset * 2), activeSec: 600) }
        #expect(Achievements.plansFinished(plan: plan, completed: Array(all.dropLast())) == 0)
        #expect(Achievements.plansFinished(plan: plan, completed: all) == 1)
        let second = try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: catalog, blockIndex: 2)
        #expect(Achievements.plansFinished(plan: second, completed: all) == 1)
        #expect(Achievements.plansFinished(plan: second, completed: Array(all.prefix(5))) == 0)
        let input = Achievements.input(plan: plan, planStart: start, completed: all + [CompletedWorkout(sessionID: "q-lower-5", day: start, activeSec: 300)], today: start.adding(days: 30))
        #expect(input.workouts == 13)
        #expect(input.quickWorkouts == 1)
        #expect(input.plansFinished == 1)
        #expect(input.minutes == 125)
    }
}

@Suite struct ActivityStatsTests {
    let start = LocalDay(year: 2026, month: 1, day: 5)! // a Monday

    func workout(_ offset: Int, _ seconds: Int = 600) -> CompletedWorkout {
        CompletedWorkout(sessionID: "s\(offset)", day: start.adding(days: offset), activeSec: seconds)
    }

    @Test func weekdayIndexStartsOnMonday() {
        #expect(start.weekdayIndex == 0)
        #expect(start.adding(days: 6).weekdayIndex == 6)
        #expect(LocalDay(year: 1970, month: 1, day: 1)!.weekdayIndex == 3)
        #expect(LocalDay(year: 1969, month: 12, day: 28)!.weekdayIndex == 6)
    }

    @Test func dailyFillsEmptyDays() {
        let days = ActivityStats.daily(completed: [workout(0), workout(0, 330), workout(2, 90)], from: start, to: start.adding(days: 3))
        #expect(days.map(\.workouts) == [2, 0, 1, 0])
        #expect(days.map(\.minutes) == [16, 0, 2, 0])
        #expect(ActivityStats.daily(completed: [], from: start.adding(days: 1), to: start).isEmpty)
    }

    @Test func weeklyEndsToday() {
        let today = start.adding(days: 13)
        let weeks = ActivityStats.weekly(completed: [workout(0), workout(1), workout(7), workout(13), workout(-1)], today: today, weeks: 2)
        #expect(weeks.count == 2)
        #expect(weeks[0].start == start)
        #expect(weeks[1].end == today)
        #expect(weeks.map(\.workouts) == [2, 2])
        #expect(weeks.map(\.activeDays) == [2, 2])
        #expect(weeks.map(\.minutes) == [20, 20])
        #expect(ActivityStats.weekly(completed: [], today: today, weeks: 0).isEmpty)
    }

    @Test func summaryCountsPlannedAndActiveDays() {
        let segments = [ScheduleSegment(start: start, daysPerWeek: 3)]
        let summary = ActivityStats.summary(completed: [workout(0), workout(2, 900), workout(2, 300), workout(20)], from: start, to: start.adding(days: 6), segments: segments)
        #expect(summary.workouts == 3)
        #expect(summary.minutes == 30)
        #expect(summary.activeDays == 2)
        #expect(summary.plannedDays == 3)
        #expect(summary.days == 7)
        #expect(summary.averageMinutes == 10)
        #expect(summary.longestMinutes == 15)
        #expect(abs(summary.consistency - 2.0 / 3.0) < 0.0001)
        let empty = ActivityStats.summary(completed: [], from: start, to: start.adding(days: 6), segments: [])
        #expect(empty.consistency == 0)
        #expect(empty.averageMinutes == 0)
    }

    @Test func weekdayCounts() {
        let counts = ActivityStats.weekdayCounts(completed: [workout(0), workout(7), workout(2), workout(40)], from: start, to: start.adding(days: 13))
        #expect(counts == [2, 0, 1, 0, 0, 0, 0])
    }
}

@Suite struct ChallengeTests {
    let monday = LocalDay(year: 2026, month: 1, day: 5)!

    func workout(_ offset: Int, quick: Bool = false, seconds: Int = 600) -> CompletedWorkout {
        CompletedWorkout(sessionID: quick ? "q-lower-10" : "s\(offset)", day: monday.adding(days: offset), activeSec: seconds)
    }

    @Test func weeksStartOnMondayAndKindsRotate() {
        #expect(Challenges.weekStart(for: monday.adding(days: 6)) == monday)
        #expect(Challenges.weekStart(for: monday.adding(days: 7)) == monday.adding(days: 7))
        let kinds = (0..<6).map { Challenges.kind(forWeekStarting: monday.adding(days: $0 * 7)) }
        #expect(Array(kinds.prefix(3)) == Array(kinds.suffix(3)))
        #expect(Set(kinds).count == 3)
    }

    @Test func targetsFollowThePlan() {
        #expect(Challenges.target(for: .workouts, daysPerWeek: 3) == 4)
        #expect(Challenges.target(for: .workouts, daysPerWeek: 7) == 7)
        #expect(Challenges.target(for: .minutes, daysPerWeek: 4) == 60)
        #expect(Challenges.target(for: .quickWorkouts, daysPerWeek: 5) == 3)
    }

    @Test func currentCountsOnlyThisWeekAndIsCapped() {
        // Find a week of each kind.
        for week in 0..<3 {
            let start = monday.adding(days: week * 7)
            let today = start.adding(days: 2)
            let done = (0..<7).map { CompletedWorkout(sessionID: "q-lower-10", day: start.adding(days: $0), activeSec: 900) }
                + [CompletedWorkout(sessionID: "old", day: start.adding(days: -1), activeSec: 900)]
            let challenge = Challenges.current(completed: done, today: today, daysPerWeek: 3)
            #expect(challenge.weekStart == start)
            #expect(challenge.daysLeft == 5)
            #expect(challenge.isDone)
            #expect(challenge.current == challenge.target)
            let none = Challenges.current(completed: [], today: today, daysPerWeek: 3)
            #expect(none.current == 0 && !none.isDone && none.fraction == 0)
        }
    }

    @Test func wonCountsEarlierWeeksOnly() {
        // Seven 15-minute quick workouts meet every kind of challenge for a 3-day plan.
        let fullWeek = (0..<7).map { CompletedWorkout(sessionID: "q-lower-10", day: monday.adding(days: $0), activeSec: 900) }
        #expect(Challenges.won(completed: fullWeek, today: monday.adding(days: 3), daysPerWeek: 3) == 0)
        #expect(Challenges.won(completed: fullWeek, today: monday.adding(days: 8), daysPerWeek: 3) == 1)
        #expect(Challenges.won(completed: fullWeek + [workout(7)], today: monday.adding(days: 15), daysPerWeek: 3) == 1)
        #expect(Challenges.won(completed: [], today: monday, daysPerWeek: 3) == 0)
    }
}
