import Foundation
import Testing
@testable import FitStartCore

@Suite("Plan generator")
struct PlanGeneratorTests {
    let catalog = try! SharedFiles.bundledCatalog()

    func plan(_ goals: [Goal] = [.general], level: Int = 1, days: Int = 4) throws -> Plan {
        try PlanGenerator.generate(goals: goals, level: level, daysPerWeek: days, catalog: catalog)
    }

    @Test(arguments: 1...3, 3...7)
    func everySessionFitsThePromise(level: Int, days: Int) throws {
        for goal in Goal.allCases {
            let plan = try plan([goal], level: level, days: days)
            #expect(plan.sessions.count == 4 * days)
            #expect(Set(plan.sessions.map(\.id)).count == plan.sessions.count)
            #expect(plan.sessions.map(\.order) == Array(0..<plan.sessions.count))
            for session in plan.sessions {
                #expect((10...20).contains(session.estimatedMinutes), "\(session.id) is \(session.estimatedMinutes) min")
                #expect(session.estimatedSec >= 600 && session.estimatedSec <= 1200, "\(session.id) is \(session.estimatedSec) s")
            }
        }
    }

    @Test func sessionsAreWarmupThenRoundsThenCooldown() throws {
        let session = try plan(level: 2).sessions[0]
        let roles = session.items.map(\.role)
        #expect(roles.prefix(2) == [.warmup, .warmup])
        #expect(roles.suffix(2) == [.cooldown, .cooldown])
        #expect(roles.dropFirst(2).dropLast(2).allSatisfy { $0 == .work })
        #expect(session.rounds == 3)
        #expect(session.items.last?.restSec == 0)
        #expect(session.items.map(\.order) == Array(0..<session.items.count))
        let roundOne = session.items.filter { $0.round == 1 }.map(\.exerciseID)
        #expect(Set(roundOne).count == roundOne.count, "no exercise repeats inside a round")
    }

    @Test func onlyUsesExercisesTheLevelAllows() throws {
        for level in 1...3 {
            for session in try plan(level: level).sessions {
                for item in session.items {
                    let exercise = try #require(catalog.exercise(id: item.exerciseID))
                    #expect(exercise.level <= level)
                    if level == 1 { #expect(exercise.impact == .low) }
                }
            }
        }
    }

    @Test func higherLevelsGetTheHarderVariant() throws {
        let beginner = Set(try plan(level: 1).sessions.flatMap(\.exerciseIDs))
        let active = Set(try plan(level: 2).sessions.flatMap(\.exerciseIDs))
        #expect(beginner.contains("wall_push_up") && !beginner.contains("knee_push_up"))
        #expect(active.contains("knee_push_up"))
        #expect(active.compactMap(catalog.exercise(id:)).filter { $0.level == 2 }.count >= 5)
    }

    @Test func plansUseManyDifferentExercises() throws {
        for level in 1...3 {
            let sessions = try plan(level: level, days: 4).sessions
            #expect(Set(sessions.flatMap(\.exerciseIDs)).count >= 16, "level \(level)")
            // Two sessions in a row never do the same work exercises.
            for (a, b) in zip(sessions, sessions.dropFirst()) {
                let workA = a.items.filter { $0.role == .work }.map(\.exerciseID)
                let workB = b.items.filter { $0.role == .work }.map(\.exerciseID)
                #expect(Set(workA) != Set(workB))
            }
        }
    }

    @Test func eachWeekIsAtLeastAsDemandingAsTheLast() throws {
        for level in 1...3 {
            let plan = try plan(level: level)
            let workByWeek = (1...4).map { week in plan.sessions(inWeek: week)[0].items.first { $0.role == .work }!.workSec }
            #expect(workByWeek == workByWeek.sorted())
            #expect(workByWeek.last! > workByWeek.first!)
        }
    }

    @Test func goalsRotateFocusInTheirOwnOrder() throws {
        #expect(try plan([.strength], days: 3).sessions.prefix(3).map(\.focus) == [.lower, .upperCore, .fullBody])
        #expect(try plan([.mobility], days: 3).sessions.prefix(3).map(\.focus) == [.fullBody, .upperCore, .lower])
        #expect(try plan([.strength]).sessions.allSatisfy { $0.goal == nil })
    }

    @Test func combinedPlanAlternatesGoalsInOneCalendar() throws {
        let plan = try plan([.strength, .mobility], days: 4)
        #expect(plan.isCombined)
        #expect(plan.sessions.prefix(4).map(\.goal) == [.strength, .mobility, .strength, .mobility])
        #expect(plan.sessions.prefix(4).map(\.focus) == [.lower, .fullBody, .upperCore, .upperCore])
        #expect(plan.sessions.count == 16)
    }

    @Test func isDeterministic() throws {
        #expect(try plan([.strength, .general], level: 3, days: 5) == plan([.strength, .general], level: 3, days: 5))
    }

    @Test func rejectsBadInput() {
        #expect(throws: PlanGenerator.GeneratorError.noGoals) { try plan([]) }
        #expect(throws: PlanGenerator.GeneratorError.tooManyGoals) { try plan([.strength, .mobility, .general]) }
        #expect(throws: PlanGenerator.GeneratorError.tooManyGoals) { try plan([.strength, .strength]) }
        #expect(throws: PlanGenerator.GeneratorError.levelOutOfRange) { try plan(level: 0) }
        #expect(throws: PlanGenerator.GeneratorError.daysOutOfRange) { try plan(days: 2) }
        #expect(throws: PlanGenerator.GeneratorError.notEnoughContent(.warmup)) {
            try PlanGenerator.generate(goals: [.general], level: 1, daysPerWeek: 3, catalog: .sample([.sample()]))
        }
    }

    @Test func planRoundTripsThroughJSON() throws {
        let plan = try plan([.strength, .mobility], level: 2, days: 5)
        #expect(try JSONDecoder().decode(Plan.self, from: JSONEncoder().encode(plan)) == plan)
    }
}
