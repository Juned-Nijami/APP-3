import FitStartCore
import SwiftUI

extension ChallengeKind {
    var symbol: String {
        switch self {
        case .workouts: "figure.strengthtraining.functional"
        case .minutes: "stopwatch.fill"
        case .quickWorkouts: "bolt.fill"
        }
    }

    var color: Color {
        switch self {
        case .workouts: Palette.pink
        case .minutes: Palette.blue
        case .quickWorkouts: Palette.violet
        }
    }
}

/// This week's challenge: one goal from Monday to Sunday, with a progress bar.
struct ChallengeCard: View {
    let challenge: Challenge
    /// Earlier weeks whose challenge was met.
    let won: Int

    var body: some View {
        let color = challenge.kind.color
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.m) {
                IconBadge(challenge.isDone ? "checkmark.seal.fill" : challenge.kind.symbol, color: challenge.isDone ? Palette.green : color, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text("challenge.title")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    goal
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            ProgressView(value: challenge.fraction)
                .tint(challenge.isDone ? Palette.green : color)
            HStack {
                Text(verbatim: "\(challenge.current.formatted())/\(challenge.target.formatted())")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(challenge.isDone ? Palette.green : color)
                Spacer(minLength: Theme.Spacing.s)
                if challenge.isDone {
                    Text("challenge.done")
                } else {
                    Text("challenge.daysLeft \(challenge.daysLeft)")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            if won > 0 {
                Text("challenge.won \(won)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    private var goal: Text {
        switch challenge.kind {
        case .workouts: Text("challenge.goal.workouts \(challenge.target)")
        case .minutes: Text("challenge.goal.minutes \(challenge.target)")
        case .quickWorkouts: Text("challenge.goal.quick \(challenge.target)")
        }
    }
}
