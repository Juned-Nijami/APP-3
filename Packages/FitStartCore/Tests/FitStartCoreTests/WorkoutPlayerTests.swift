import Testing
@testable import FitStartCore

@Suite("Workout player")
struct WorkoutPlayerTests {
    func session(_ items: [(work: Int, rest: Int)]) -> PlanSession {
        PlanSession(id: "s", order: 0, week: 1, indexInWeek: 0, focus: .fullBody, goal: nil,
                    items: items.enumerated().map { SessionItem(order: $0.offset, exerciseID: "e\($0.offset)", role: .work, workSec: $0.element.work, restSec: $0.element.rest, round: 1) })
    }

    @Test func runsReadyWorkRestToTheEnd() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 0)]))
        #expect(player.phase == .ready)
        #expect(player.tick(5).last == .started(.work))
        #expect(player.phase == .work && player.remaining == 10)
        _ = player.tick(10)
        #expect(player.phase == .rest && player.remaining == 5 && player.index == 0)
        _ = player.tick(5)
        #expect(player.phase == .work && player.index == 1)
        let events = player.tick(10)
        #expect(events.last == .finished)
        #expect(player.isFinished && player.completedItems == 2 && player.skippedItems == 0)
        #expect(player.activeSeconds == 25)
        #expect(player.progress == 1)
    }

    @Test func countdownFiresOncePerSecondInTheLastThree() {
        var player = WorkoutPlayer(session: session([(10, 0)]))
        var events: [WorkoutPlayer.Event] = []
        for _ in 0..<50 { events += player.tick(0.1) }
        #expect(events == [.countdown(3), .countdown(2), .countdown(1), .started(.work)])
    }

    @Test func oneLargeTickCatchesUp() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 5), (10, 0)]))
        let events = player.tick(1000)
        #expect(events.last == .finished)
        #expect(player.completedItems == 3)
        #expect(player.activeSeconds == 40)
    }

    @Test func pauseStopsTheClock() {
        var player = WorkoutPlayer(session: session([(10, 0)]))
        _ = player.tick(5)
        player.togglePause()
        #expect(player.tick(3).isEmpty)
        #expect(player.remaining == 10)
        player.togglePause()
        _ = player.tick(4)
        #expect(player.remaining == 6)
    }

    @Test func skipMovesOnWithoutCountingTheExercise() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 0)]))
        #expect(player.skip() == [.started(.work)])
        #expect(player.skip() == [.started(.rest)])
        #expect(player.skip() == [.started(.work)])
        #expect(player.index == 1)
        #expect(player.skip() == [.finished])
        #expect(player.completedItems == 0 && player.skippedItems == 2)
        #expect(player.skip().isEmpty)
    }

    @Test func previousRestartsTheEarlierExercise() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 5), (10, 0)]))
        _ = player.tick(5 + 10 + 5 + 4)
        #expect(player.index == 1 && player.phase == .work)
        _ = player.previous()
        #expect(player.index == 0 && player.phase == .work && player.remaining == 10)
        _ = player.previous()
        #expect(player.index == 0, "stays on the first exercise")
    }

    @Test func previousDuringRestRepeatsTheExerciseJustDone() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 0)]))
        _ = player.tick(5 + 10 + 2)
        #expect(player.phase == .rest)
        _ = player.previous()
        #expect(player.index == 0 && player.phase == .work)
    }

    @Test func restCanBeExtended() {
        var player = WorkoutPlayer(session: session([(10, 5), (10, 0)]))
        _ = player.tick(15)
        player.extendRest()
        #expect(player.remaining == 20 && player.phaseDuration == 20)
        _ = player.tick(1)
        player.togglePause(); player.togglePause()
        #expect(player.phase == .rest)
    }

    @Test func extendingOutsideRestDoesNothing() {
        var player = WorkoutPlayer(session: session([(10, 5)]))
        player.extendRest()
        #expect(player.remaining == WorkoutPlayer.readySeconds)
    }

    @Test func emptySessionIsAlreadyFinished() {
        var player = WorkoutPlayer(session: session([]))
        #expect(player.isFinished)
        #expect(player.tick(1).isEmpty)
    }

    @Test func progressAdvancesByItem() {
        var player = WorkoutPlayer(session: session([(10, 0), (10, 0), (10, 0), (10, 0)]))
        _ = player.tick(5 + 10)
        #expect(player.progress == 0.25)
        _ = player.tick(5)
        #expect(player.phaseProgress == 0.5)
    }
}
