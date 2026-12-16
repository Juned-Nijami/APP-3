/// The workout timer as a pure state machine. The app feeds it elapsed time; it reports what happened.
/// Codable so a workout in progress can be saved when the app leaves the screen and resumed later.
public struct WorkoutPlayer: Codable, Sendable, Equatable {
    public enum Phase: String, Codable, Sendable, Equatable { case ready, work, rest, finished }

    public enum Event: Sendable, Equatable {
        /// A whole second boundary was crossed inside the last three seconds of a phase.
        case countdown(Int)
        case started(Phase)
        case finished
    }

    public static let readySeconds: Double = 5

    public let session: PlanSession
    public private(set) var index = 0
    public private(set) var phase: Phase = .ready
    public private(set) var remaining: Double = WorkoutPlayer.readySeconds
    public private(set) var phaseDuration: Double = WorkoutPlayer.readySeconds
    public private(set) var isPaused = false
    /// Items whose work interval ran to the end (skipped ones are not counted).
    public private(set) var completedItems = 0
    public private(set) var skippedItems = 0
    /// Seconds spent in work and rest phases, excluding pauses.
    public private(set) var activeSeconds: Double = 0

    public init(session: PlanSession) {
        self.session = session
        if session.items.isEmpty { phase = .finished; remaining = 0 }
    }

    public var currentItem: SessionItem? { session.items.indices.contains(index) ? session.items[index] : nil }
    public var nextItem: SessionItem? { session.items.indices.contains(index + 1) ? session.items[index + 1] : nil }
    public var isFinished: Bool { phase == .finished }
    /// 0…1 across the whole session, by item.
    public var progress: Double {
        guard !session.items.isEmpty else { return 1 }
        return isFinished ? 1 : Double(index) / Double(session.items.count)
    }
    /// 0…1 inside the current phase.
    public var phaseProgress: Double { phaseDuration > 0 ? min(1, max(0, 1 - remaining / phaseDuration)) : 1 }

    /// Pauses without toggling, for when the app leaves the screen.
    public mutating func pause() {
        guard !isFinished else { return }
        isPaused = true
    }

    public mutating func togglePause() {
        guard !isFinished else { return }
        isPaused.toggle()
    }

    /// Advances the clock. Large steps are handled, so a backgrounded app can catch up in one call.
    public mutating func tick(_ delta: Double) -> [Event] {
        guard !isPaused, !isFinished, delta > 0 else { return [] }
        var events: [Event] = []
        var left = delta
        while left > 0, !isFinished {
            let step = min(left, remaining)
            let before = remaining
            remaining -= step
            left -= step
            if phase != .ready { activeSeconds += step }
            let secondBefore = Int(before.rounded(.up)), secondAfter = Int(remaining.rounded(.up))
            if secondAfter < secondBefore, (1...3).contains(secondAfter) { events.append(.countdown(secondAfter)) }
            if remaining <= 0.000_001 { events.append(contentsOf: advance(completed: true)) }
        }
        return events
    }

    /// Ends the current exercise (or rest) early.
    public mutating func skip() -> [Event] {
        guard !isFinished else { return [] }
        return advance(completed: false)
    }

    /// Restarts the previous exercise, or the current one when already at the first.
    public mutating func previous() -> [Event] {
        guard !isFinished else { return [] }
        if phase != .rest, index > 0 { index -= 1 }
        return begin(.work)
    }

    public mutating func extendRest(by seconds: Double = 15) {
        guard phase == .rest else { return }
        remaining += seconds
        phaseDuration += seconds
    }

    private mutating func begin(_ newPhase: Phase) -> [Event] {
        guard let item = currentItem else { return finish() }
        phase = newPhase
        phaseDuration = Double(newPhase == .rest ? item.restSec : item.workSec)
        remaining = phaseDuration
        return [.started(newPhase)]
    }

    private mutating func finish() -> [Event] {
        phase = .finished
        remaining = 0
        return [.finished]
    }

    private mutating func advance(completed: Bool) -> [Event] {
        guard let item = currentItem else { return finish() }
        switch phase {
        case .ready:
            return begin(.work)
        case .work:
            if completed { completedItems += 1 } else { skippedItems += 1 }
            if nextItem == nil { return finish() }
            if item.restSec > 0 { return begin(.rest) }
            index += 1
            return begin(.work)
        case .rest:
            index += 1
            return begin(.work)
        case .finished:
            return []
        }
    }
}
