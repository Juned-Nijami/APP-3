import FitStartCore
import SwiftUI

/// One or two short suggestions drawn from the user's own plan and history.
struct CoachCard: View {
    let tips: [CoachTip]

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("coach.title")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(tips.indices, id: \.self) { index in
                let look = style(for: tips[index])
                Label {
                    Text(text(for: tips[index]))
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    IconBadge(look.symbol, color: look.color, size: 30)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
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
        case .firstWorkout: ("sparkles", Palette.gold)
        case .keepStreak: ("flame.fill", Palette.orange)
        case .backOnTrack: ("arrow.uturn.forward", Palette.blue)
        case .restDay: ("bed.double.fill", Palette.violet)
        case .onTrack: ("chart.line.uptrend.xyaxis", Palette.green)
        case .weekDone: ("checkmark.seal.fill", Palette.green)
        case .milestone: ("rosette", Palette.gold)
        }
    }
}
