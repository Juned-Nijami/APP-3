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
                    let look = style(for: tips[index])
                    IconBadge(look.symbol, color: look.color, size: 30)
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

    private func style(for tip: CoachTip) -> (symbol: String, color: Color) {
        switch tip {
        case .firstWorkout: ("sparkles", Palette.violet)
        case .keepStreak: ("flame.fill", Palette.orange)
        case .backOnTrack: ("arrow.uturn.forward", Palette.blue)
        case .restDay: ("bed.double.fill", Palette.teal)
        case .onTrack: ("chart.line.uptrend.xyaxis", Palette.green)
        case .weekDone: ("checkmark.seal.fill", Palette.green)
        case .milestone: ("rosette", Palette.gold)
        }
    }
}
