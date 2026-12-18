import ActivityKit
import SwiftUI
import WidgetKit

/// The workout in progress on the Lock Screen and in the Dynamic Island.
struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: context.state.phase)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(context.state.isRest ? WidgetColors.green : WidgetColors.yellow)
                    Text(verbatim: context.state.exercise)
                        .font(.headline)
                        .lineLimit(1)
                    Text(verbatim: "\(context.attributes.workoutName) · \(context.state.step)/\(context.state.steps)")
                        .font(.caption)
                        .opacity(0.75)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                WorkoutClock(state: context.state)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .padding(16)
            .activityBackgroundTint(WidgetColors.bottom)
            .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(verbatim: context.state.phase)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(context.state.isRest ? WidgetColors.green : WidgetColors.yellow)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    WorkoutClock(state: context.state)
                        .font(.system(.title2, design: .rounded).weight(.bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text(verbatim: context.state.exercise)
                            .font(.headline)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text(verbatim: "\(context.state.step)/\(context.state.steps)")
                            .font(.subheadline)
                            .monospacedDigit()
                            .opacity(0.75)
                    }
                }
            } compactLeading: {
                Image(systemName: context.state.isRest ? "pause.circle.fill" : "figure.strengthtraining.functional")
                    .foregroundStyle(context.state.isRest ? WidgetColors.green : WidgetColors.yellow)
            } compactTrailing: {
                WorkoutClock(state: context.state, compact: true)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                    .frame(maxWidth: 48)
            } minimal: {
                Image(systemName: "figure.strengthtraining.functional")
                    .foregroundStyle(WidgetColors.yellow)
            }
        }
    }
}

/// A running countdown, or the time left with "Paused" while the workout is paused.
struct WorkoutClock: View {
    let state: WorkoutActivityAttributes.ContentState
    /// The Dynamic Island's small form has room for the time only.
    var compact = false

    var body: some View {
        if let end = state.endsAt, end > Date() {
            Text(timerInterval: Date()...end, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        } else {
            VStack(alignment: .trailing, spacing: 0) {
                Text(Duration.seconds(max(0, state.remaining)), format: .time(pattern: .minuteSecond))
                    .monospacedDigit()
                if !compact {
                    Text(verbatim: state.pausedLabel)
                        .font(.caption2)
                        .opacity(0.75)
                }
            }
        }
    }
}
