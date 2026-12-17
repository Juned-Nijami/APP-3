import Charts
import FitStartCore
import SwiftUI

/// Active minutes in each of the plan's four weeks.
struct WeeklyMinutesChart: View {
    let minutes: [Int]

    private struct Bar: Identifiable {
        let id: Int
        let label: String
        let minutes: Int
    }

    var body: some View {
        let bars = minutes.indices.map { index in
            Bar(id: index, label: String(localized: "plan.week \(index + 1)"), minutes: minutes[index])
        }
        Chart(bars) { bar in
            BarMark(
                x: .value(Text("chart.week"), bar.label),
                y: .value(Text("summary.minutes"), bar.minutes)
            )
            .foregroundStyle(Palette.brand)
            .cornerRadius(8)
        }
        .frame(height: 170)
        .padding(.vertical, 4)
    }
}

/// Weight over time, in the user's units. Shown once there are at least two entries.
struct WeightChart: View {
    let entries: [WeightEntry]
    let units: Units

    private struct Point: Identifiable {
        let id: Int
        let date: Date
        let value: Double
    }

    var body: some View {
        let sorted = entries.sorted { $0.date < $1.date }
        let points = sorted.indices.map { index in
            Point(
                id: index,
                date: sorted[index].date,
                value: units == .metric ? sorted[index].kilograms : sorted[index].kilograms * WeightFormat.poundsPerKilogram
            )
        }
        let values = points.map(\.value)
        let low = (values.min() ?? 0) - 2
        let high = (values.max() ?? 0) + 2
        Chart(points) { point in
            LineMark(
                x: .value(Text("progress.weight.date"), point.date),
                y: .value(Text("progress.weight"), point.value)
            )
            .interpolationMethod(.monotone)
            .foregroundStyle(Palette.teal)
            .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
            PointMark(
                x: .value(Text("progress.weight.date"), point.date),
                y: .value(Text("progress.weight"), point.value)
            )
            .foregroundStyle(Palette.teal)
        }
        .chartYScale(domain: low...high)
        .frame(height: 170)
        .padding(.vertical, 4)
    }
}

/// Every finished workout, newest first.
struct HistoryScreen: View {
    static func minutes(_ log: WorkoutLog) -> Int {
        max(1, Int((Double(log.activeSec) / 60).rounded()))
    }

    let context: PlanContext
    let logs: [WorkoutLog]

    var body: some View {
        List {
            if logs.isEmpty {
                ContentUnavailableView("history.empty.title", systemImage: "clock", description: Text("history.empty.message"))
            }
            ForEach(logs.reversed()) { log in
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        if let focus = log.focus ?? context.plan.session(id: log.sessionID)?.focus {
                            Text(focus.titleKey)
                        } else {
                            Text("role.work")
                        }
                        Text(log.finishedAt, format: .dateTime.weekday(.wide).day().month())
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("unit.minutes \(Self.minutes(log))")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
        .navigationTitle("history.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}
