import FitStartCore
import SwiftData
import SwiftUI

struct ProgressScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
    @Query(sort: \WorkoutLog.finishedAt) private var logs: [WorkoutLog]
    @State private var addingWeight = false

    var body: some View {
        let snapshot = context.snapshot
        let badges = context.achievements
        List {
            Section {
                StatGrid {
                    StatTile(title: "progress.currentStreak", value: snapshot.currentStreak, symbol: "flame.fill", color: Palette.orange)
                    StatTile(title: "progress.bestStreak", value: snapshot.bestStreak, symbol: "trophy.fill", color: Palette.gold)
                    StatTile(title: "progress.totalMinutes", value: snapshot.totalMinutes, symbol: "timer", color: Palette.blue)
                    StatTile(title: "progress.workouts", value: snapshot.totalWorkouts, symbol: "figure.strengthtraining.functional", color: Palette.pink)
                }
            }

            Section {
                NavigationLink {
                    ReportScreen(context: context)
                } label: {
                    RowLabel("report.open", symbol: "square.and.arrow.up.fill", color: Palette.blue)
                }
                .accessibilityIdentifier("progress.report")
                NavigationLink {
                    AchievementsScreen(items: badges)
                } label: {
                    LabeledContent {
                        Text(verbatim: "\(badges.filter(\.isEarned).count.formatted())/\(badges.count.formatted())")
                            .monospacedDigit()
                    } label: {
                        RowLabel("badge.title", symbol: "trophy.fill", color: Palette.gold)
                    }
                }
                .accessibilityIdentifier("progress.badges")
                NavigationLink {
                    HistoryScreen(context: context, logs: logs)
                } label: {
                    RowLabel("history.title", symbol: "clock.arrow.circlepath", color: Palette.violet)
                }
            }

            Section("graph.activity") {
                ActivitySection(completed: context.completed, today: context.today)
            }

            Section {
                ActivityHeatMap(completed: context.completed, today: context.today)
            } header: {
                Text("graph.heat.title")
            } footer: {
                Text("graph.heat.footer")
            }

            let slices = FocusSlice.slices(logs.compactMap(\.focus))
            if !slices.isEmpty {
                Section("graph.focus") {
                    FocusDonut(slices: slices)
                }
            }

            if HeartRate.isAvailable {
                Section {
                    HeartSection()
                } header: {
                    Text("heart.title")
                } footer: {
                    Text("heart.footer")
                }
            }

            Section {
                PlanCalendar(context: context)
                    .padding(.vertical, 4)
            } header: {
                Text("progress.calendar")
            } footer: {
                Text("progress.calendar.footer")
            }

            Section("progress.muscles") {
                let summary = musclesThisWeek
                if summary.isEmpty {
                    Text("progress.muscles.empty")
                        .foregroundStyle(.secondary)
                } else {
                    BodyMapView(primary: summary.primary, secondary: summary.secondary)
                    if !summary.primary.isEmpty {
                        LabeledContent("exercise.muscles.primary", value: summary.primary.localizedList)
                    }
                    if !summary.secondary.isEmpty {
                        LabeledContent("exercise.muscles.secondary", value: summary.secondary.localizedList)
                    }
                }
            }

            Section {
                if weights.count >= 2 {
                    WeightChart(entries: weights, units: context.profile.units)
                }
                if weights.isEmpty {
                    Text("progress.weight.empty")
                        .foregroundStyle(.secondary)
                }
                ForEach(weights) { entry in
                    LabeledContent {
                        Text(WeightFormat.string(kilograms: entry.kilograms, units: context.profile.units))
                    } label: {
                        Text(entry.date, format: .dateTime.day().month().year())
                    }
                }
                .onDelete { offsets in
                    for index in offsets { modelContext.delete(weights[index]) }
                }
                Button {
                    addingWeight = true
                } label: {
                    RowLabel("progress.weight.add", symbol: "scalemass.fill", color: Palette.teal)
                }
            } header: {
                Text("progress.weight")
            }
        }
        .readableWidth()
        .navigationTitle("tab.progress")
        .sheet(isPresented: $addingWeight) {
            AddWeightSheet(units: context.profile.units)
                .presentationDetents([.medium])
        }
    }

    /// Muscles of the workouts finished in the current week of the plan.
    private var musclesThisWeek: MuscleSummary {
        let weekStart = context.planStart.adding(days: max(0, context.today.days(since: context.planStart)) / 7 * 7)
        let weekEnd = weekStart.adding(days: 6)
        let sessionIDs = context.completed.filter { $0.day >= weekStart && $0.day <= weekEnd }.map(\.sessionID)
        let unique = context.exerciseIDs(forSessionIDs: sessionIDs, catalog: content.catalog)
        return MuscleSummary(exercises: unique.compactMap(content.exercise(id:)))
    }
}

/// The four weeks of the plan, one row per week, starting on the weekday the plan began.
struct PlanCalendar: View {
    let context: PlanContext

    var body: some View {
        let doneDays = Set(context.completed.map(\.day))
        let symbols = AppCalendar.gregorian.veryShortStandaloneWeekdaySymbols
        let firstWeekday = context.planStart.weekday
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                ForEach(0..<7, id: \.self) { column in
                    Text(symbols[(firstWeekday - 1 + column) % 7])
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
            }
            ForEach(0..<PlanGenerator.weeks, id: \.self) { week in
                GridRow {
                    ForEach(0..<7, id: \.self) { column in
                        let day = context.planStart.adding(days: week * 7 + column)
                        DayCell(
                            day: day,
                            isDone: doneDays.contains(day),
                            isTraining: Schedule.isTrainingDay(day, planStart: context.planStart, daysPerWeek: context.plan.daysPerWeek),
                            isToday: day == context.today,
                            isPast: day < context.today
                        )
                    }
                }
            }
        }
    }
}

private struct DayCell: View {
    let day: LocalDay
    let isDone: Bool
    let isTraining: Bool
    let isToday: Bool
    let isPast: Bool

    var body: some View {
        ZStack {
            if isDone {
                Circle().fill(Palette.green.gradient)
                Image(systemName: "checkmark")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            } else {
                if isTraining {
                    Circle().strokeBorder(isPast ? AnyShapeStyle(.tertiary) : AnyShapeStyle(Palette.pink), lineWidth: isToday ? 2.5 : 1.5)
                } else if isToday {
                    Circle().strokeBorder(.secondary, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                }
                Text(day.date, format: .dateTime.day())
                    .font(.caption)
                    .foregroundStyle(isTraining && !isPast ? .primary : .secondary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(Text(statusKey))
    }

    private var statusKey: LocalizedStringKey {
        if isDone { return "calendar.done" }
        if !isTraining { return "calendar.rest" }
        if isToday { return "calendar.today" }
        return isPast ? "calendar.missed" : "calendar.planned"
    }
}

enum WeightFormat {
    static let poundsPerKilogram = 2.204_622_621_8

    static func string(kilograms: Double, units: Units) -> String {
        let value = units == .metric ? kilograms : kilograms * poundsPerKilogram
        let number = value.formatted(.number.precision(.fractionLength(1)))
        return units == .metric ? String(localized: "unit.kg \(number)") : String(localized: "unit.lb \(number)")
    }

    static func kilograms(from value: Double, units: Units) -> Double {
        units == .metric ? value : value / poundsPerKilogram
    }
}

private struct AddWeightSheet: View {
    let units: Units

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var value: Double?
    @State private var date = Date()

    var body: some View {
        NavigationStack {
            Form {
                TextField(fieldTitle, value: $value, format: .number)
                    .keyboardType(.decimalPad)
                DatePicker("progress.weight.date", selection: $date, in: ...Date(), displayedComponents: .date)
            }
            .navigationTitle("progress.weight.add")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save") {
                        if let value {
                            modelContext.insert(WeightEntry(date: date, kilograms: WeightFormat.kilograms(from: value, units: units)))
                        }
                        dismiss()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private var fieldTitle: LocalizedStringKey {
        units == .metric ? "progress.weight.field.kg" : "progress.weight.field.lb"
    }

    private var isValid: Bool {
        guard let value else { return false }
        return value > 0 && value < 1000
    }
}
