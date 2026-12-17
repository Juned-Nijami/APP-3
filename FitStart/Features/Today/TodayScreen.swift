import FitStartCore
import SwiftUI

/// The home screen: a greeting, this week at a glance, today's workout, key numbers and a tip.
struct TodayScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                HomeHeader(today: context.today)
                WeekCard(context: context)

                switch context.todayState {
                case .due(let session):
                    workout(session, header: "today.header.due")
                case .done(let next):
                    status(symbol: "checkmark.seal.fill", color: Palette.green, title: "today.done.title", message: "today.done.message")
                    if let next {
                        upNext(next)
                    }
                case .rest(let next):
                    status(symbol: "moon.zzz.fill", color: Palette.violet, title: "today.rest.title", message: "today.rest.message")
                    if context.isUnlocked(next) {
                        workout(next, header: "today.header.bonus")
                    } else {
                        locked
                    }
                case .locked:
                    locked
                case .finished:
                    status(symbol: "trophy.fill", color: Palette.gold, title: "today.finished.title", message: "today.finished.message")
                    NextPlanSection(context: context)
                }

                summaryGrid

                CoachCard(tips: context.coachTips)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.xl)
            .frame(maxWidth: Theme.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(HomeBackground())
        .navigationTitle("tab.today")
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Summary cards

    /// Two columns of numbers; each card opens the tab that explains it.
    private var summaryGrid: some View {
        let snapshot = context.snapshot
        let done = context.plan.sessions.filter { context.doneSessionIDs.contains($0.id) }.count
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
            SummaryCard(title: "progress.totalMinutes", value: snapshot.totalMinutes, color: Palette.teal, action: { router.tab = .progress }) {
                MiniBars(values: context.minutesByWeek, highlight: context.weekIndex, color: Palette.teal)
            }
            SummaryCard(title: "progress.currentStreak", value: snapshot.currentStreak, color: Palette.orange, action: { router.tab = .progress }) {
                HStack(spacing: 4) {
                    Text("progress.bestStreak")
                    Text(snapshot.bestStreak, format: .number)
                        .monospacedDigit()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            SummaryCard(title: "progress.workouts", value: snapshot.totalWorkouts, color: Palette.blue, action: { router.tab = .progress }) {
                Text("history.title")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            SummaryCard(title: "tab.plan", value: done, color: Palette.violet, action: { router.tab = .plan }) {
                ProgressView(value: Double(done), total: Double(max(context.plan.sessions.count, 1)))
                    .tint(Palette.violet)
                    .accessibilityHidden(true)
            }
        }
    }

    // MARK: Today's workout

    private func workout(_ session: PlanSession, header: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    pill(Text(header))
                    Spacer(minLength: Theme.Spacing.s)
                    pill(Text("unit.minutes \(session.estimatedMinutes)"))
                }
                HStack(alignment: .bottom, spacing: Theme.Spacing.s) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.focus.titleKey)
                            .font(.largeTitle.bold())
                            .fixedSize(horizontal: false, vertical: true)
                        Text("count.exercises \(session.exerciseIDs.count)")
                            .font(.subheadline)
                            .opacity(0.85)
                        if let goal = session.goal {
                            Label(goal.titleKey, systemImage: goal.symbol)
                                .font(.subheadline.weight(.medium))
                                .opacity(0.9)
                        }
                    }
                    Spacer(minLength: 0)
                    if let exercise = heroExercise(of: session) {
                        ExerciseAnimationView(exercise: exercise, color: .white)
                            .frame(width: 150, height: 150)
                    }
                }
                .padding(.top, Theme.Spacing.m)
                Button {
                    router.playing = session
                } label: {
                    Label(startTitle(for: session), systemImage: "play.fill")
                }
                .accessibilityIdentifier("today.start")
                .buttonStyle(.onCard)
                .padding(.top, Theme.Spacing.l)
            }
            .foregroundStyle(.white)
            .padding(18)
            .background(HeroBackground())
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.panel, style: .continuous))
            .shadow(color: Color(hex: 0x1D4ED8).opacity(0.3), radius: 16, y: 8)

            NavigationLink {
                SessionDetailScreen(session: session, context: context)
            } label: {
                HStack {
                    RowLabel("today.seeExercises", symbol: "list.bullet", color: Palette.blue)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.footnote.bold())
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .card()
            }
            .buttonStyle(.plain)
        }
    }

    private func pill(_ text: Text) -> some View {
        text
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.18), in: Capsule())
    }

    private func upNext(_ session: PlanSession) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text("today.nextUp")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            NavigationLink {
                SessionDetailScreen(session: session, context: context)
            } label: {
                SessionRow(session: session, status: context.isUnlocked(session) ? .upcoming : .locked)
                    .card()
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: Other states

    private func status(symbol: String, color: Color, title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        VStack(spacing: 10) {
            IconBadge(symbol, color: color, size: 64)
            Text(title)
                .font(.title3.bold())
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .card(padding: Theme.Spacing.xl)
    }

    private var locked: some View {
        VStack(spacing: 10) {
            IconBadge("crown.fill", color: Palette.gold, size: 64)
            Text("today.locked.title")
                .font(.title3.bold())
            Text("today.locked.message")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                router.showPaywall = true
            } label: {
                Text("paywall.open")
            }
            .buttonStyle(.vivid)
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
        .card(padding: Theme.Spacing.xl)
    }

    private func startTitle(for session: PlanSession) -> LocalizedStringKey {
        ResumeStore.hasSaved(sessionID: session.id, day: context.today) ? "today.resume" : "today.start"
    }

    /// The first main exercise is the face of the session.
    private func heroExercise(of session: PlanSession) -> Exercise? {
        let item = session.items.first { $0.role == .work } ?? session.items.first
        return item.flatMap { content.exercise(id: $0.exerciseID) }
    }
}

// MARK: - Pieces

/// The date and a greeting for the time of day.
private struct HomeHeader: View {
    let today: LocalDay

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(today.date, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            Text(greeting)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.top, Theme.Spacing.s)
    }

    private var greeting: LocalizedStringKey {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: "home.greeting.morning"
        case 12..<17: "home.greeting.afternoon"
        default: "home.greeting.evening"
        }
    }
}

/// This week of the plan: a ring of workouts done, the week's numbers and the seven days.
private struct WeekCard: View {
    let context: PlanContext

    var body: some View {
        let done = context.doneThisWeek
        let planned = context.plan.daysPerWeek
        let minutes = context.minutesByWeek.indices.contains(context.weekIndex) ? context.minutesByWeek[context.weekIndex] : 0
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(alignment: .firstTextBaseline) {
                Text("home.week.title")
                    .font(.headline)
                Spacer(minLength: Theme.Spacing.s)
                Text("home.week.position \(context.weekIndex + 1) \(PlanGenerator.weeks)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: Theme.Spacing.xl) {
                WeekRing(done: done, planned: planned)
                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    metric("progress.workouts", value: "\(done.formatted())/\(planned.formatted())", color: Palette.blue)
                    metric("summary.minutes", value: minutes.formatted(), color: Palette.teal)
                    metric("progress.currentStreak", value: context.snapshot.currentStreak.formatted(), color: Palette.orange)
                }
            }
            WeekStrip(context: context)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("home.week.title"))
        .accessibilityValue(Text("coach.onTrack \(done) \(planned)"))
    }

    /// A small caption over a big coloured number.
    private func metric(_ title: LocalizedStringKey, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(verbatim: value)
                .font(.system(.title2, design: .rounded).weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
        }
    }
}

/// A tappable card: title, a chevron, one big coloured number and a small footer.
private struct SummaryCard<Footer: View>: View {
    let title: LocalizedStringKey
    let value: Int
    let color: Color
    let action: () -> Void
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.forward.circle.fill")
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                Text(value, format: .number)
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                Spacer(minLength: 0)
                footer()
            }
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .card()
        }
        .buttonStyle(.plain)
    }
}

/// Minutes in each week of the plan, as small bars; the current week is brightest.
private struct MiniBars: View {
    let values: [Int]
    let highlight: Int
    let color: Color

    var body: some View {
        let top = CGFloat(max(values.max() ?? 0, 1))
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(values.indices, id: \.self) { index in
                Capsule()
                    .fill(color.opacity(index == highlight ? 1 : 0.35))
                    .frame(width: 10, height: max(5, 34 * CGFloat(values[index]) / top))
            }
        }
        .frame(height: 34, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

private struct WeekRing: View {
    let done: Int
    let planned: Int
    @ScaledMetric(relativeTo: .title) private var size: CGFloat = 104

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.systemFill), lineWidth: 14)
            Circle()
                .trim(from: 0, to: planned > 0 ? min(1, CGFloat(done) / CGFloat(planned)) : 0)
                .stroke(Palette.ring, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text(done, format: .number)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .monospacedDigit()
                Text("home.week.of \(planned)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .padding(7)
    }
}

private struct WeekStrip: View {
    let context: PlanContext

    var body: some View {
        let doneDays = Set(context.completed.map(\.day))
        let symbols = AppCalendar.gregorian.veryShortStandaloneWeekdaySymbols
        HStack(spacing: 0) {
            ForEach(context.weekDays, id: \.self) { day in
                VStack(spacing: 4) {
                    Text(symbols[(day.weekday - 1) % 7])
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                    DayDot(
                        isDone: doneDays.contains(day),
                        isTraining: Schedule.isTrainingDay(day, planStart: context.planStart, daysPerWeek: context.plan.daysPerWeek),
                        isToday: day == context.today
                    )
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Done: filled with a check. Today: coral outline. Planned: blue outline. Rest: a small dot.
private struct DayDot: View {
    let isDone: Bool
    let isTraining: Bool
    let isToday: Bool
    @ScaledMetric(relativeTo: .caption) private var size: CGFloat = 26

    var body: some View {
        ZStack {
            if isDone {
                Circle().fill(Palette.ring)
                Image(systemName: "checkmark")
                    .font(.caption2.bold())
                    .foregroundStyle(.white)
            } else if isToday {
                Circle().strokeBorder(Palette.coral, lineWidth: 2.5)
            } else if isTraining {
                Circle().strokeBorder(Palette.blue.opacity(0.45), lineWidth: 2)
            } else {
                Circle()
                    .fill(Color(.systemFill))
                    .frame(width: size * 0.36, height: size * 0.36)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Deep ocean blue with a lighter glow, behind today's workout.
private struct HeroBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x1D4ED8), Color(hex: 0x0B2A6B), Color(hex: 0x0E7490)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(colors: [Color(hex: 0x3B82F6).opacity(0.6), .clear], center: .topTrailing, startRadius: 0, endRadius: 260)
            RadialGradient(colors: [Color(hex: 0x22D3EE).opacity(0.4), .clear], center: .bottomLeading, startRadius: 0, endRadius: 220)
        }
    }
}

/// The grouped background with a soft blue glow at the top.
private struct HomeBackground: View {
    var body: some View {
        ZStack(alignment: .top) {
            Color(.systemGroupedBackground)
            LinearGradient(
                colors: [Palette.blue.opacity(0.22), Palette.teal.opacity(0.08), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 320)
        }
        .ignoresSafeArea()
    }
}
