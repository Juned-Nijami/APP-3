import FitStartCore
import SwiftData
import SwiftUI

/// Builds a progress report and shares it as a picture, a PDF or plain text.
/// Nothing is sent anywhere unless the user shares it.
struct ReportScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(\.locale) private var locale
    @Environment(\.layoutDirection) private var layoutDirection
    @Query(sort: \WorkoutLog.finishedAt) private var logs: [WorkoutLog]
    @Query(sort: \WeightEntry.date) private var weights: [WeightEntry]
    @AppStorage(SettingsKeys.heartEnabled) private var heartEnabled = false
    @State private var period = ReportPeriod.month
    @State private var includeHeart = true
    @State private var heart: HeartSummary?
    @State private var picture: UIImage?
    @State private var pdfURL: URL?
    @State private var cardPicture: UIImage?

    /// The width the shared picture and PDF are drawn at, in points.
    private static let pageWidth: CGFloat = 420

    var body: some View {
        let data = makeData(heart: heart)
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Picker("report.period", selection: $period) {
                    ForEach(ReportPeriod.allCases) { item in
                        Text(item.titleKey).tag(item)
                    }
                }
                .pickerStyle(.segmented)

                if heartEnabled {
                    Toggle(isOn: $includeHeart) {
                        RowLabel("report.includeHeart", symbol: "heart.fill", color: Palette.pink)
                    }
                    .card(padding: Theme.Spacing.m)
                }

                ReportCard(data: data)
                    .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
                    .shadow(color: .black.opacity(0.12), radius: 12, y: 6)

                shareButtons(data)

                Text("report.note")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.xl)
            .frame(maxWidth: Theme.focusedWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("report.title")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: renderKey) { await refresh() }
    }

    /// Loads heart rate if it is wanted, then draws the picture and the PDF.
    @MainActor
    private func refresh() async {
        // Hide the share buttons until they match what is on screen.
        picture = nil
        pdfURL = nil
        cardPicture = nil
        var loaded: HeartSummary?
        if heartEnabled && includeHeart {
            loaded = await HeartRate.summary(days: heartDays)
        }
        heart = loaded
        render(makeData(heart: loaded))
    }

    @ViewBuilder
    private func shareButtons(_ data: ReportData) -> some View {
        VStack(spacing: Theme.Spacing.m) {
            if let picture {
                let image = Image(uiImage: picture)
                ShareLink(item: image, preview: SharePreview("report.title", image: image)) {
                    Label("report.share.image", systemImage: "photo.fill")
                }
                .buttonStyle(.vivid)
                .accessibilityIdentifier("report.share.image")
            }
            if let cardPicture {
                let card = Image(uiImage: cardPicture)
                ShareLink(item: card, preview: SharePreview("report.share.card", image: card)) {
                    Label("report.share.card", systemImage: "square.fill")
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("report.share.card")
            }
            if let pdfURL {
                ShareLink(item: pdfURL) {
                    Label("report.share.pdf", systemImage: "doc.fill")
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .accessibilityIdentifier("report.share.pdf")
            }
            ShareLink(item: text(for: data)) {
                Label("report.share.text", systemImage: "text.quote")
                    .frame(maxWidth: .infinity, minHeight: 34)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .accessibilityIdentifier("report.share.text")
        }
    }

    // MARK: Numbers

    /// Redraw when the period, the heart rate choice or the stored data changes.
    private var renderKey: String {
        "\(period.rawValue)-\(heartEnabled && includeHeart)-\(logs.count)-\(weights.count)-\(context.today)"
    }

    private var heartDays: Int {
        switch period {
        case .week: 7
        case .month: 30
        case .all: 90
        }
    }

    /// The first day of the report. "All time" starts at the first plan or the first workout.
    private var firstDay: LocalDay {
        switch period {
        case .week:
            return context.today.adding(days: -6)
        case .month:
            return context.today.adding(days: -29)
        case .all:
            let starts = context.segments.map(\.start) + context.completed.map(\.day)
            return min(starts.min() ?? context.today, context.today)
        }
    }

    private func makeData(heart: HeartSummary?) -> ReportData {
        let from = firstDay
        let to = context.today
        let summary = ActivityStats.summary(completed: context.completed, from: from, to: to, segments: context.segments)
        let snapshot = context.snapshot

        let points: [ChartPoint]
        if summary.days <= 31 {
            points = ChartPoint.daily(ActivityStats.daily(completed: context.completed, from: from, to: to), metric: .minutes)
        } else {
            let weeks = (summary.days + 6) / 7
            points = ChartPoint.weekly(ActivityStats.weekly(completed: context.completed, today: to, weeks: weeks), metric: .minutes)
        }

        let inRange = logs.filter { log in
            guard let day = LocalDay(log.day) else { return false }
            return day >= from && day <= to
        }
        let exerciseIDs = context.exerciseIDs(forSessionIDs: inRange.map(\.sessionID), catalog: content.catalog)
        let muscles = MuscleSummary(exercises: exerciseIDs.compactMap(content.exercise(id:))).primary

        let weighed = weights.filter { entry in
            let day = LocalDay.from(entry.date)
            return day >= from && day <= to
        }
        let units = context.profile.units
        let badges = context.achievements

        return ReportData(
            period: period,
            summary: summary,
            currentStreak: snapshot.currentStreak,
            bestStreak: snapshot.bestStreak,
            points: points,
            focus: FocusSlice.slices(inRange.compactMap(\.focus)),
            weekdays: ActivityStats.weekdayCounts(completed: context.completed, from: from, to: to),
            muscles: muscles,
            weightFirst: weighed.first.map { WeightFormat.string(kilograms: $0.kilograms, units: units) },
            weightLast: weighed.last.map { WeightFormat.string(kilograms: $0.kilograms, units: units) },
            heart: heart,
            badgesEarned: badges.filter(\.isEarned).count,
            badgesTotal: badges.count,
            createdOn: Date()
        )
    }

    // MARK: Picture and PDF

    @MainActor
    private func render(_ data: ReportData) {
        let page = ReportCard(data: data)
            .frame(width: Self.pageWidth)
            .environment(\.locale, locale)
            .environment(\.layoutDirection, layoutDirection)
            .environment(\.colorScheme, .light)
        let renderer = ImageRenderer(content: page)
        renderer.scale = 3
        picture = renderer.uiImage

        let card = ShareCard(data: data)
            .environment(\.locale, locale)
            .environment(\.layoutDirection, layoutDirection)
        let cardRenderer = ImageRenderer(content: card)
        cardRenderer.scale = 3
        cardPicture = cardRenderer.uiImage

        // One page, as tall as the report. Kept in the temporary folder, which iOS clears itself.
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Workout-Daily-Report.pdf")
        var written = false
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let pdf = CGContext(url as CFURL, mediaBox: &box, nil) else { return }
            pdf.beginPDFPage(nil)
            draw(pdf)
            pdf.endPDFPage()
            pdf.closePDF()
            written = true
        }
        pdfURL = written ? url : nil
    }

    // MARK: Text

    /// The same numbers as plain text, for a message or an email.
    private func text(for data: ReportData) -> String {
        func line(_ title: String.LocalizationValue, _ value: String) -> String {
            "\(String(localized: title)): \(value)"
        }
        let summary = data.summary
        var lines = [
            "Workout Daily – \(String(localized: "report.title"))",
            data.rangeText,
            "",
            line("progress.workouts", summary.workouts.formatted()),
            line("summary.minutes", summary.minutes.formatted()),
            line("report.activeDays", summary.activeDays.formatted()),
            line("report.plannedDays", "\(summary.activeDays.formatted())/\(summary.plannedDays.formatted())"),
            line("report.consistency", summary.consistency.formatted(.percent.precision(.fractionLength(0)))),
            line("report.average", String(localized: "unit.minutes \(summary.averageMinutes)")),
            line("report.longest", String(localized: "unit.minutes \(summary.longestMinutes)")),
            line("progress.currentStreak", data.currentStreak.formatted()),
            line("progress.bestStreak", data.bestStreak.formatted()),
            line("badge.title", "\(data.badgesEarned.formatted())/\(data.badgesTotal.formatted())")
        ]
        for slice in data.focus {
            let name = String(localized: String.LocalizationValue(Self.focusKey(slice.focus)))
            lines.append("\(name): \(slice.count.formatted())")
        }
        if !data.muscles.isEmpty {
            lines.append(line("report.muscles", data.muscles.localizedList))
        }
        if let last = data.weightLast {
            let first = data.weightFirst ?? last
            lines.append(line("progress.weight", first == last ? last : "\(first) → \(last)"))
        }
        if let heart = data.heart, heart.hasData {
            if let resting = heart.resting {
                lines.append(line("heart.resting", String(localized: "unit.bpm \(resting)")))
            }
            if let average = heart.average {
                lines.append(line("heart.average", String(localized: "unit.bpm \(average)")))
            }
        }
        lines.append("")
        lines.append(String(localized: "report.footer \(data.createdOn.formatted(date: .abbreviated, time: .omitted))"))
        return lines.joined(separator: "\n")
    }

    private static func focusKey(_ focus: SessionFocus) -> String {
        switch focus {
        case .fullBody: "focus.fullBody"
        case .lower: "focus.lower"
        case .upperCore: "focus.upperCore"
        }
    }
}
