import FitStartCore
import SwiftUI

/// A square picture for social media: the four rings and the main numbers of the period.
/// Fixed dark colours, so it looks the same on every phone.
struct ShareCard: View {
    let data: ReportData

    private static let ringColors: [Color] = [Color(hex: 0x2F7BF6), Color(hex: 0x22C55E), Color(hex: 0xFBBF24), Color(hex: 0xF43F6E)]

    var body: some View {
        let summary = data.summary
        // Each ring is a share of its own goal: workouts and active days against planned days,
        // badges against all badges, and the current streak against the best one.
        let fractions = [
            Self.fraction(summary.workouts, summary.plannedDays),
            Self.fraction(summary.activeDays, summary.plannedDays),
            Self.fraction(data.badgesEarned, data.badgesTotal),
            Self.fraction(data.currentStreak, data.bestStreak)
        ]
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Workout Daily")
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(data.period.titleKey)
                    Text(verbatim: "·")
                    Text(verbatim: data.rangeText)
                }
                .font(.footnote)
                .opacity(0.75)
            }
            HStack(spacing: 22) {
                ZStack {
                    ForEach(fractions.indices, id: \.self) { index in
                        let color = Self.ringColors[index]
                        ZStack {
                            Circle().stroke(color.opacity(0.25), lineWidth: 13)
                            Circle()
                                .trim(from: 0, to: max(0.001, fractions[index]))
                                .stroke(color, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        .padding(CGFloat(index) * 17)
                    }
                }
                .frame(width: 168, height: 168)
                .padding(7)

                VStack(alignment: .leading, spacing: 10) {
                    number(summary.workouts, "progress.workouts", Self.ringColors[0])
                    number(summary.activeDays, "report.activeDays", Self.ringColors[1])
                    number(data.badgesEarned, "badge.title", Self.ringColors[2])
                    number(data.currentStreak, "progress.currentStreak", Self.ringColors[3])
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(summary.minutes, format: .number)
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text("report.section.activity")
                    .font(.subheadline)
                    .opacity(0.75)
            }
        }
        .foregroundStyle(.white)
        .padding(26)
        .frame(width: 400, height: 400, alignment: .leading)
        .background(LinearGradient(colors: [Color(hex: 0x3A3F4E), Color(hex: 0x1C1F29)], startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .dark)
    }

    private func number(_ value: Int, _ title: LocalizedStringKey, _ color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value, format: .number)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .opacity(0.8)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    private static func fraction(_ value: Int, _ goal: Int) -> CGFloat {
        goal > 0 ? min(1, CGFloat(value) / CGFloat(goal)) : 0
    }
}
