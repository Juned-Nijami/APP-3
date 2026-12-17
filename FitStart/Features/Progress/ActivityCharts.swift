import Charts
import FitStartCore
import SwiftUI

/// How a graph is drawn. The user's choice is remembered and used by every graph.
enum ChartStyle: String, CaseIterable, Identifiable {
    case bar, line, area

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .bar: "graph.style.bar"
        case .line: "graph.style.line"
        case .area: "graph.style.area"
        }
    }
}

enum ChartRange: String, CaseIterable, Identifiable {
    case week, month, quarter

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .week: "graph.range.week"
        case .month: "graph.range.month"
        case .quarter: "graph.range.quarter"
        }
    }
}

enum ChartMetric: String, CaseIterable, Identifiable {
    case minutes, workouts

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .minutes: "summary.minutes"
        case .workouts: "progress.workouts"
        }
    }

    var color: Color {
        switch self {
        case .minutes: Palette.blue
        case .workouts: Palette.pink
        }
    }
}

/// One bar or point: a span of time (a day or a week) and its value.
struct ChartPoint: Identifiable {
    let id: Int
    let start: Date
    let end: Date
    let value: Int

    var middle: Date {
        start.addingTimeInterval(end.timeIntervalSince(start) / 2)
    }

    /// Days and weeks become spans around noon, with a small gap between neighbours.
    init(id: Int, from: LocalDay, to: LocalDay, value: Int) {
        self.id = id
        self.start = from.date.addingTimeInterval(-10 * 3600)
        self.end = to.date.addingTimeInterval(10 * 3600)
        self.value = value
    }

    static func daily(_ days: [DayTotal], metric: ChartMetric) -> [ChartPoint] {
        days.enumerated().map { index, day in
            ChartPoint(id: index, from: day.day, to: day.day, value: metric == .minutes ? day.minutes : day.workouts)
        }
    }

    static func weekly(_ weeks: [WeekTotal], metric: ChartMetric) -> [ChartPoint] {
        weeks.enumerated().map { index, week in
            ChartPoint(id: index, from: week.start, to: week.end, value: metric == .minutes ? week.minutes : week.workouts)
        }
    }
}

/// A series over time, drawn as bars, a line or a filled area.
struct SeriesChart: View {
    let points: [ChartPoint]
    let style: ChartStyle
    let color: Color
    let valueLabel: Text

    var body: some View {
        let top = max(points.map(\.value).max() ?? 0, 1)
        Chart(points) { point in
            switch style {
            case .bar:
                BarMark(
                    xStart: .value(Text("progress.weight.date"), point.start),
                    xEnd: .value(Text("progress.weight.date"), point.end),
                    y: .value(valueLabel, point.value)
                )
                .foregroundStyle(LinearGradient(colors: [color, color.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                .cornerRadius(5)
            case .line:
                LineMark(
                    x: .value(Text("progress.weight.date"), point.middle),
                    y: .value(valueLabel, point.value)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                if points.count <= 14 {
                    PointMark(
                        x: .value(Text("progress.weight.date"), point.middle),
                        y: .value(valueLabel, point.value)
                    )
                    .foregroundStyle(color)
                }
            case .area:
                AreaMark(
                    x: .value(Text("progress.weight.date"), point.middle),
                    y: .value(valueLabel, point.value)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(LinearGradient(colors: [color.opacity(0.5), color.opacity(0.04)], startPoint: .top, endPoint: .bottom))
                LineMark(
                    x: .value(Text("progress.weight.date"), point.middle),
                    y: .value(valueLabel, point.value)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
        }
        .chartYScale(domain: 0...top)
    }
}

/// Bar, line or area. Shown under each graph that can change its style.
struct ChartStylePicker: View {
    @Binding var styleRaw: String

    var body: some View {
        Picker("graph.style", selection: $styleRaw) {
            ForEach(ChartStyle.allCases) { style in
                Text(style.titleKey).tag(style.rawValue)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("graph.style")
    }
}

/// The main activity graph: choose the time range, what to count and how to draw it.
struct ActivitySection: View {
    let completed: [CompletedWorkout]
    let today: LocalDay

    @AppStorage(SettingsKeys.chartStyle) private var styleRaw = ChartStyle.bar.rawValue
    @State private var range = ChartRange.week
    @State private var metric = ChartMetric.minutes

    var body: some View {
        let points = makePoints()
        let total = points.reduce(0) { $0 + $1.value }
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Picker("graph.range", selection: $range) {
                ForEach(ChartRange.allCases) { item in
                    Text(item.titleKey).tag(item)
                }
            }
            .pickerStyle(.segmented)

            HStack(alignment: .firstTextBaseline) {
                Text(total, format: .number)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(metric.color)
                    .contentTransition(.numericText())
                Spacer(minLength: Theme.Spacing.s)
                Picker("graph.metric", selection: $metric) {
                    ForEach(ChartMetric.allCases) { item in
                        Text(item.titleKey).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            SeriesChart(
                points: points,
                style: ChartStyle(rawValue: styleRaw) ?? .bar,
                color: metric.color,
                valueLabel: Text(metric.titleKey)
            )
            .frame(height: 200)
            .animation(.easeInOut(duration: 0.25), value: styleRaw)

            ChartStylePicker(styleRaw: $styleRaw)
        }
        .padding(.vertical, 6)
    }

    private func makePoints() -> [ChartPoint] {
        switch range {
        case .week:
            ChartPoint.daily(ActivityStats.daily(completed: completed, from: today.adding(days: -6), to: today), metric: metric)
        case .month:
            ChartPoint.daily(ActivityStats.daily(completed: completed, from: today.adding(days: -29), to: today), metric: metric)
        case .quarter:
            ChartPoint.weekly(ActivityStats.weekly(completed: completed, today: today, weeks: 12), metric: metric)
        }
    }
}

/// The last 16 weeks as a grid of days, Monday at the top. Darker squares mean more minutes.
struct ActivityHeatMap: View {
    let completed: [CompletedWorkout]
    let today: LocalDay

    private static let weeks = 16

    var body: some View {
        let first = today.adding(days: -today.weekdayIndex - (Self.weeks - 1) * 7)
        let days = ActivityStats.daily(completed: completed, from: first, to: today)
        let top = max(days.map(\.minutes).max() ?? 0, 1)
        let active = days.filter { $0.workouts > 0 }.count
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(spacing: 3) {
                ForEach(0..<Self.weeks, id: \.self) { week in
                    VStack(spacing: 3) {
                        ForEach(0..<7, id: \.self) { weekday in
                            let index = week * 7 + weekday
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(index < days.count ? Self.color(minutes: days[index].minutes, top: top) : Color.clear)
                                .aspectRatio(1, contentMode: .fit)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            HStack(spacing: 4) {
                Text("graph.heat.less")
                ForEach([0.0, 0.3, 0.6, 1.0], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(level == 0 ? Color(.tertiarySystemFill) : Palette.green.opacity(0.3 + 0.7 * level))
                        .frame(width: 12, height: 12)
                }
                Text("graph.heat.more")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("graph.heat.summary \(active) \(Self.weeks)"))
    }

    private static func color(minutes: Int, top: Int) -> Color {
        guard minutes > 0 else { return Color(.tertiarySystemFill) }
        return Palette.green.opacity(0.3 + 0.7 * Double(minutes) / Double(top))
    }
}

/// How many workouts had each focus.
struct FocusSlice: Identifiable {
    let focus: SessionFocus
    let count: Int

    var id: String { focus.rawValue }

    /// Counts per focus, in the usual focus order, leaving out focuses never trained.
    static func slices(_ focuses: [SessionFocus]) -> [FocusSlice] {
        SessionFocus.allCases.compactMap { focus in
            let count = focuses.filter { $0 == focus }.count
            return count > 0 ? FocusSlice(focus: focus, count: count) : nil
        }
    }
}

/// A ring chart of the workout types, with a legend.
struct FocusDonut: View {
    let slices: [FocusSlice]
    var size: CGFloat = 120

    var body: some View {
        let total = max(slices.reduce(0) { $0 + $1.count }, 1)
        HStack(spacing: Theme.Spacing.l) {
            Chart(slices) { slice in
                SectorMark(
                    angle: .value(Text("progress.workouts"), slice.count),
                    innerRadius: .ratio(0.62),
                    angularInset: 2
                )
                .cornerRadius(4)
                .foregroundStyle(slice.focus.color)
            }
            .chartLegend(.hidden)
            .frame(width: size, height: size)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(slices) { slice in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(slice.focus.color)
                            .frame(width: 9, height: 9)
                            .accessibilityHidden(true)
                        Text(slice.focus.titleKey)
                            .font(.subheadline)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 4)
                        Text(Double(slice.count) / Double(total), format: .percent.precision(.fractionLength(0)))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

/// Workouts on each weekday as small bars, Monday first.
struct WeekdayBars: View {
    let counts: [Int]
    var color: Color = Palette.violet
    var height: CGFloat = 56

    var body: some View {
        let top = CGFloat(max(counts.max() ?? 0, 1))
        // Calendar symbols start on Sunday; the counts start on Monday.
        let symbols = AppCalendar.gregorian.veryShortStandaloneWeekdaySymbols
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(counts.indices, id: \.self) { index in
                VStack(spacing: 4) {
                    Capsule()
                        .fill(color.opacity(counts[index] > 0 ? 1 : 0.2))
                        .frame(height: max(4, height * CGFloat(counts[index]) / top))
                    Text(verbatim: symbols[(index + 1) % 7])
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: height + 18, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

/// Heart rate per day: the day's range as a bar or band, and the average as a line.
struct HeartChart: View {
    let days: [HeartDay]
    let style: ChartStyle

    var body: some View {
        let low = (days.map(\.low).min() ?? 50) - 5
        let high = (days.map(\.high).max() ?? 120) + 5
        Chart(days) { day in
            switch style {
            case .bar:
                BarMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    yStart: .value(Text("heart.title"), day.low),
                    yEnd: .value(Text("heart.title"), day.high),
                    width: .fixed(8)
                )
                .clipShape(Capsule())
                .foregroundStyle(Palette.pink.opacity(0.55))
                PointMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    y: .value(Text("heart.title"), day.average)
                )
                .symbolSize(28)
                .foregroundStyle(Palette.pink)
            case .line:
                LineMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    y: .value(Text("heart.title"), day.average)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(Palette.pink)
                .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                PointMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    y: .value(Text("heart.title"), day.average)
                )
                .foregroundStyle(Palette.pink)
            case .area:
                AreaMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    yStart: .value(Text("heart.title"), day.low),
                    yEnd: .value(Text("heart.title"), day.high)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(Palette.pink.opacity(0.22))
                LineMark(
                    x: .value(Text("progress.weight.date"), day.date, unit: .day),
                    y: .value(Text("heart.title"), day.average)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(Palette.pink)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
        }
        .chartYScale(domain: low...high)
    }
}

/// Heart rate from Apple Health: the newest reading, the resting rate and the last two weeks.
struct HeartSection: View {
    @AppStorage(SettingsKeys.heartEnabled) private var enabled = false
    @AppStorage(SettingsKeys.chartStyle) private var styleRaw = ChartStyle.bar.rawValue
    @Environment(\.scenePhase) private var scenePhase
    @State private var summary: HeartSummary?

    var body: some View {
        Group {
            if !enabled {
                Button {
                    Task {
                        if await HeartRate.requestAccess() { enabled = true }
                    }
                } label: {
                    RowLabel("heart.connect", symbol: "heart.fill", color: Palette.pink)
                }
            } else if let summary, summary.hasData {
                StatGrid {
                    HeartTile(title: "heart.latest", value: summary.latest, symbol: "heart.fill")
                    HeartTile(title: "heart.resting", value: summary.resting, symbol: "bed.double.fill")
                }
                if summary.days.count >= 2 {
                    VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                        HeartChart(days: summary.days, style: ChartStyle(rawValue: styleRaw) ?? .bar)
                            .frame(height: 180)
                            .animation(.easeInOut(duration: 0.25), value: styleRaw)
                        ChartStylePicker(styleRaw: $styleRaw)
                    }
                    .padding(.vertical, 6)
                }
            } else {
                Text("heart.empty")
                    .foregroundStyle(.secondary)
            }
        }
        .task(id: enabled) { await load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await load() } }
        }
    }

    private func load() async {
        if enabled {
            summary = await HeartRate.summary()
        } else {
            summary = nil
        }
    }
}

private struct HeartTile: View {
    let title: LocalizedStringKey
    let value: Int?
    let symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            IconBadge(symbol, color: Palette.pink, size: 34)
            Group {
                if let value {
                    Text("unit.bpm \(value)")
                } else {
                    Text(verbatim: "–")
                }
            }
            .font(.title2.bold())
            .monospacedDigit()
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
