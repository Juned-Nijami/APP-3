import FitStartCore
import SwiftUI

/// One or two short suggestions drawn from the user's own plan and history.
struct CoachSection: View {
    let tips: [CoachTip]

    var body: some View {
        Section("coach.title") {
            ForEach(tips.indices, id: \.self) { index in
                Label {
                    Text(text(for: tips[index]))
                } icon: {
                    Image(systemName: symbol(for: tips[index]))
                        .foregroundStyle(.tint)
                }
            }
        }
    }

    private func text(for tip: CoachTip) -> LocalizedStringKey {
        switch tip {
        case .firstWorkout: "coach.firstWorkout"
        case .keepStreak(let days): "coach.keepStreak \(days)"
        case .backOnTrack: "coach.backOnTrack"
        case .restDay: "coach.restDay"
        case .onTrack(let done, let planned): "coach.onTrack \(done) \(planned)"
        case .weekDone: "coach.weekDone"
        case .milestone(let workouts): "coach.milestone \(workouts)"
        }
    }

    private func symbol(for tip: CoachTip) -> String {
        switch tip {
        case .firstWorkout: "sparkles"
        case .keepStreak: "flame"
        case .backOnTrack: "arrow.uturn.forward"
        case .restDay: "bed.double"
        case .onTrack: "chart.line.uptrend.xyaxis"
        case .weekDone: "checkmark.seal"
        case .milestone: "rosette"
        }
    }
}
