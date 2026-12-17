import FitStartCore
import SwiftData
import SwiftUI

/// First launch: goals, level, days per week, reminder, disclaimer, then the generated plan.
/// Also used to build a new plan later; earlier history is kept.
struct OnboardingFlow: View {
    /// Set when the flow is presented over the app, to close it on cancel or when done.
    var onDismiss: (() -> Void)? = nil

    enum Step: Hashable {
        case goals, level, days, reminder, disclaimer, ready
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(AppContent.self) private var content

    @State private var path: [Step] = []
    @State private var goals: [Goal] = []
    @State private var level = 1
    @State private var days = 4
    @State private var reminderOn = true
    @State private var reminderTime = OnboardingFlow.defaultReminderTime
    @State private var showError = false

    private static var defaultReminderTime: Date {
        Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    }

    var body: some View {
        NavigationStack(path: $path) {
            welcome
                .toolbar {
                    if let onDismiss {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("common.cancel", action: onDismiss)
                        }
                    }
                }
                .navigationDestination(for: Step.self) { step in
                    switch step {
                    case .goals: goalsStep
                    case .level: levelStep
                    case .days: daysStep
                    case .reminder: reminderStep
                    case .disclaimer: disclaimerStep
                    case .ready: readyStep
                    }
                }
        }
        .alert("onboarding.error.title", isPresented: $showError) {
            Button("common.ok", role: .cancel) {}
        } message: {
            Text("onboarding.error.message")
        }
    }

    // MARK: Steps

    private var welcome: some View {
        VStack(spacing: 16) {
            Spacer()
            WelcomeArt()
                .padding(.bottom, 8)
            Text("onboarding.welcome.title")
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            Text("onboarding.welcome.message")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button {
                path.append(.goals)
            } label: {
                Text("onboarding.welcome.start")
            }
            .accessibilityIdentifier("onboarding.start")
            .buttonStyle(.vivid)
        }
        .padding(24)
        .frame(maxWidth: 560)
    }

    private var goalsStep: some View {
        StepScaffold(title: "onboarding.goals.title", subtitle: "onboarding.goals.subtitle", buttonTitle: "common.continue", canContinue: !goals.isEmpty, action: { path.append(.level) }) {
            Section {
                ForEach(Goal.allCases, id: \.self) { goal in
                    ChoiceRow(title: goal.titleKey, detail: goal.detailKey, symbol: goal.symbol, color: goal.color, isSelected: goals.contains(goal)) {
                        toggle(goal)
                    }
                    .accessibilityIdentifier("goal.\(goal.rawValue)")
                }
            } footer: {
                if goals.count == 2 {
                    Text("onboarding.goals.combined")
                }
            }
        }
    }

    private var levelStep: some View {
        StepScaffold(title: "onboarding.level.title", subtitle: nil, buttonTitle: "common.continue", canContinue: true, action: { path.append(.days) }) {
            Section {
                ChoiceRow(title: "onboarding.level.1.title", detail: "onboarding.level.1.detail", symbol: "1.circle.fill", color: Palette.green, isSelected: level == 1) { level = 1 }
                ChoiceRow(title: "onboarding.level.2.title", detail: "onboarding.level.2.detail", symbol: "2.circle.fill", color: Palette.orange, isSelected: level == 2) { level = 2 }
                ChoiceRow(title: "onboarding.level.3.title", detail: "onboarding.level.3.detail", symbol: "3.circle.fill", color: Palette.pink, isSelected: level == 3) { level = 3 }
            }
        }
    }

    private var daysStep: some View {
        StepScaffold(title: "onboarding.days.title", subtitle: "onboarding.days.subtitle", buttonTitle: "common.continue", canContinue: true, action: { path.append(.reminder) }) {
            Section {
                Picker("onboarding.days.title", selection: $days) {
                    ForEach(3...7, id: \.self) { count in
                        Text("\(count)").tag(count)
                    }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var reminderStep: some View {
        StepScaffold(title: "onboarding.reminder.title", subtitle: "onboarding.reminder.subtitle", buttonTitle: "common.continue", canContinue: true, action: continueFromReminder) {
            Section {
                Toggle(isOn: $reminderOn) {
                    RowLabel("settings.reminder", symbol: "bell.badge.fill", color: Palette.orange)
                }
                .accessibilityIdentifier("onboarding.reminder")
                if reminderOn {
                    DatePicker(selection: $reminderTime, displayedComponents: .hourAndMinute) {
                        RowLabel("settings.reminder.time", symbol: "clock.fill", color: Palette.blue)
                    }
                }
            }
        }
    }

    private var disclaimerStep: some View {
        StepScaffold(title: "disclaimer.title", subtitle: nil, buttonTitle: "disclaimer.accept", canContinue: true, action: { path.append(.ready) }) {
            Section {
                Label {
                    Text("disclaimer.body")
                } icon: {
                    IconBadge("stethoscope", color: Palette.green, size: 30)
                }
            }
        }
    }

    private var readyStep: some View {
        let plan = draftPlan
        let minutes = plan?.sessions.first?.estimatedMinutes ?? 0
        return StepScaffold(title: "onboarding.ready.title", subtitle: nil, buttonTitle: "onboarding.ready.start", canContinue: plan != nil, action: finish) {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text("onboarding.ready.perWeek \(days)")
                    Text("onboarding.ready.length \(minutes)")
                        .foregroundStyle(.secondary)
                }
            }
            if let plan {
                Section("onboarding.ready.week1") {
                    ForEach(plan.sessions(inWeek: 1)) { session in
                        SessionRow(session: session, status: .upcoming)
                    }
                }
            }
        }
    }

    // MARK: Actions

    private var draftPlan: Plan? {
        guard let catalog = content.catalog else { return nil }
        return try? PlanGenerator.generate(goals: goals, level: level, daysPerWeek: days, catalog: catalog)
    }

    /// One goal, or two combined. Picking a third replaces the oldest choice.
    private func toggle(_ goal: Goal) {
        if let index = goals.firstIndex(of: goal) {
            goals.remove(at: index)
        } else {
            if goals.count == PlanGenerator.maxGoals { goals.removeFirst() }
            goals.append(goal)
        }
    }

    private func continueFromReminder() {
        guard reminderOn else {
            path.append(.disclaimer)
            return
        }
        Task {
            reminderOn = await ReminderScheduler.requestAuthorization()
            path.append(.disclaimer)
        }
    }

    /// Saves the new plan. A previous profile is replaced, but its schedule is kept for streaks,
    /// and the new plan gets the next plan number so finished workouts never match new sessions.
    private func finish() {
        let existing = (try? modelContext.fetch(FetchDescriptor<UserProfile>())) ?? []
        let logs = (try? modelContext.fetch(FetchDescriptor<WorkoutLog>())) ?? []
        let usedBlocks = existing.map(\.blockIndex) + logs.compactMap(\.blockIndex)
        let blockIndex = (usedBlocks.max() ?? 0) + 1
        guard let catalog = content.catalog,
              let plan = try? PlanGenerator.generate(goals: goals, level: level, daysPerWeek: days, catalog: catalog, blockIndex: blockIndex) else {
            showError = true
            return
        }
        let history = ScheduleSegment.normalized(existing.flatMap(\.allSegments))
        let units = existing.first?.units ?? (Locale.current.measurementSystem == .metric ? .metric : .imperial)
        let time = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        for item in existing { modelContext.delete(item) }
        modelContext.insert(UserProfile(
            goals: goals,
            level: level,
            daysPerWeek: days,
            remindersEnabled: reminderOn,
            reminderHour: time.hour ?? 18,
            reminderMinute: time.minute ?? 0,
            units: units,
            planStart: AppClock.today(),
            plan: plan,
            history: history
        ))
        onDismiss?()
    }
}

/// A question, its choices, and one button pinned to the bottom.
private struct StepScaffold<Content: View>: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey?
    let buttonTitle: LocalizedStringKey
    let canContinue: Bool
    let action: () -> Void
    @ViewBuilder let content: () -> Content

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.title.bold())
                    if let subtitle {
                        Text(subtitle)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 4, bottom: 0, trailing: 4))
            }
            content()
        }
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            Button(action: action) {
                Text(buttonTitle)
            }
            .buttonStyle(.vivid)
            .disabled(!canContinue)
            .accessibilityIdentifier("onboarding.continue")
            .padding()
            .background(.bar)
        }
    }
}

private struct ChoiceRow: View {
    let title: LocalizedStringKey
    let detail: LocalizedStringKey
    let symbol: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                IconBadge(symbol, color: color, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AnyShapeStyle(color) : AnyShapeStyle(.tertiary))
                    .accessibilityHidden(true)
            }
        }
        .listRowBackground(
            ZStack {
                Color(.secondarySystemGroupedBackground)
                if isSelected { color.opacity(0.12) }
            }
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Three colourful badges for the first screen: the workout, the timer and the streak.
private struct WelcomeArt: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Palette.brand)
                .frame(width: 150, height: 150)
                .shadow(color: Palette.violet.opacity(0.35), radius: 18, y: 8)
            Image(systemName: "figure.highintensity.intervaltraining")
                .font(.system(size: 76, weight: .semibold))
                .foregroundStyle(.white)
            IconBadge("flame.fill", color: Palette.orange, size: 52)
                .background(Color(.systemBackground), in: Circle())
                .offset(x: 72, y: -52)
            IconBadge("timer", color: Palette.blue, size: 52)
                .background(Color(.systemBackground), in: Circle())
                .offset(x: -74, y: 50)
        }
        .frame(height: 210)
        .accessibilityHidden(true)
    }
}
