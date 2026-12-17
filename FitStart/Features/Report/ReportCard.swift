import Charts
import FitStartCore
import SwiftUI

enum ReportPeriod: String, CaseIterable, Identifiable {
    case week, month, all

    var id: String { rawValue }

    var titleKey: LocalizedStringKey {
        switch self {
        case .week: "report.period.week"
        case .month: "report.period.month"
        case .all: "report.period.all"
        }
    }
}

/// Everything a report shows, worked out before drawing so the same numbers go into the picture,
/// the PDF and the text.
struct ReportData {
    let period: ReportPeriod
    let summary: PeriodSummary
    let currentStreak: Int
    let bestStreak: Int
    let points: [ChartPoint]
    let focus: [FocusSlice]
    let weekdays: [Int]
    let muscles: [Muscle]
    /// First and last weight of the period, already formatted in the user's units.
    let weightFirst: String?
    let weightLast: String?
    let heart: HeartSummary?
    let badgesEarned: Int
    let badgesTotal: Int
    let createdOn: Date

    var rangeText: String {
        let from = summary.from.date.formatted(date: .abbreviated, time: .omitted)
        let to = summary.to.date.formatted(date: .abbreviated, time: .omitted)
        return "\(from) – \(to)"
    }
}

/// The report as one tall card. It draws with fixed light colours so the shared picture and PDF
/// look the same whatever the phone's appearance is.
struct ReportCard: View {
    let data: ReportData

    private static let ink = Color(hex: 0x14224D)
    private static let soft = Color(hex: 0x5B6785)
    private static let panel = Color(hex: 0xF3F6FC)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            VStack(alignment: .leading, spacing: 18) {
                overview
                section("report.section.activity") {
                    SeriesChart(points: data.points, style: .bar, color: Color(hex: 0x2563EB), valueLabel: Text("summary.minutes"))
                        .frame(height: 150)
                }
                if !data.focus.isEmpty {
                    section("report.section.focus") {
                        FocusDonut(slices: data.focus, size: 104)
                    }
                }
                section("report.section.weekdays") {
                    WeekdayBars(counts: data.weekdays, color: Color(hex: 0x6A4DFF))
                }
                details
                Text("report.footer \(data.createdOn.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption2)
                    .foregroundStyle(Self.soft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
        .foregroundStyle(Self.ink)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: "Workout Daily")
                .font(.footnote.weight(.semibold))
                .opacity(0.9)
            Text("report.title")
                .font(.title.bold())
            HStack(spacing: 6) {
                Text(data.period.titleKey)
                Text(verbatim: "·")
                Text(verbatim: data.rangeText)
            }
            .font(.subheadline)
            .opacity(0.95)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.brand)
    }

    /// The consistency ring next to the four main numbers.
    private var overview: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle()
                    .stroke(Color(hex: 0x2F7BF6).opacity(0.22), lineWidth: 12)
                Circle()
                    .trim(from: 0, to: max(0.001, data.summary.consistency))
                    .stroke(Color(hex: 0x2F7BF6), style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text(data.summary.consistency, format: .percent.precision(.fractionLength(0)))
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .monospacedDigit()
                    Text("report.consistency")
                        .font(.caption2)
                        .foregroundStyle(Self.soft)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .padding(.horizontal, 14)
            }
            .frame(width: 112, height: 112)
            .accessibilityElement(children: .combine)

            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 12) {
                GridRow {
                    number(data.summary.workouts, "progress.workouts", Color(hex: 0xE11D5C))
                    number(data.summary.minutes, "summary.minutes", Color(hex: 0x2563EB))
                }
                GridRow {
                    number(data.summary.activeDays, "report.activeDays", Color(hex: 0x15803D))
                    number(data.bestStreak, "progress.bestStreak", Color(hex: 0xC4603F))
                }
            }
        }
    }

    private func number(_ value: Int, _ title: LocalizedStringKey, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value, format: .number)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
            Text(title)
                .font(.caption)
                .foregroundStyle(Self.soft)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            content()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Self.panel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// Plain rows of facts: averages, streak, muscles, weight, heart rate and badges.
    private var details: some View {
        section("report.section.details") {
            VStack(alignment: .leading, spacing: 8) {
                row("report.plannedDays", Text(verbatim: "\(data.summary.activeDays.formatted())/\(data.summary.plannedDays.formatted())"))
                row("report.average", Text("unit.minutes \(data.summary.averageMinutes)"))
                row("report.longest", Text("unit.minutes \(data.summary.longestMinutes)"))
                row("progress.currentStreak", Text(data.currentStreak, format: .number))
                row("badge.title", Text(verbatim: "\(data.badgesEarned.formatted())/\(data.badgesTotal.formatted())"))
                if !data.muscles.isEmpty {
                    row("report.muscles", Text(verbatim: data.muscles.localizedList))
                }
                if let last = data.weightLast {
                    if let first = data.weightFirst, first != last {
                        row("progress.weight", Text(verbatim: "\(first) → \(last)"))
                    } else {
                        row("progress.weight", Text(verbatim: last))
                    }
                }
                if let heart = data.heart, heart.hasData {
                    if let resting = heart.resting {
                        row("heart.resting", Text("unit.bpm \(resting)"))
                    }
                    if let average = heart.average {
                        row("heart.average", Text("unit.bpm \(average)"))
                    }
                }
            }
        }
    }

    private func row(_ title: LocalizedStringKey, _ value: Text) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .foregroundStyle(Self.soft)
            Spacer(minLength: 0)
            value
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
        .font(.footnote)
        .accessibilityElement(children: .combine)
    }
}
