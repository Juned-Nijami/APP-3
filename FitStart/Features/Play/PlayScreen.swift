import FitStartCore
import SwiftData
import SwiftUI

/// Workouts outside the plan: ready-made quick workouts, a builder, and the exercise library.
struct PlayScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router
    @Query(sort: \WorkoutLog.finishedAt, order: .reverse) private var logs: [WorkoutLog]
    @State private var focus = SessionFocus.fullBody
    @State private var minutes = 10

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ChallengeCard(
                    challenge: Challenges.current(completed: context.completed, today: context.today, daysPerWeek: context.plan.daysPerWeek),
                    won: Challenges.won(completed: context.completed, today: context.today, daysPerWeek: context.plan.daysPerWeek)
                )

                if let last = lastQuick {
                    repeatCard(focus: last.focus, minutes: last.minutes)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("play.quick.title")
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                    Text("play.quick.subtitle")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(QuickWorkout.presets) { preset in
                        PresetCard(preset: preset, isUnlocked: isUnlocked(preset.minutes)) {
                            start(focus: preset.focus, minutes: preset.minutes)
                        }
                    }
                }

                builder

                NavigationLink {
                    ExerciseLibraryScreen()
                } label: {
                    HStack(spacing: Theme.Spacing.m) {
                        IconBadge("books.vertical.fill", color: Palette.teal, size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("library.title")
                                .font(.headline)
                                .foregroundStyle(.primary)
                            Text("library.subtitle")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("play.library")

                Text("play.footer")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.xl)
            .frame(maxWidth: Theme.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("tab.play")
    }

    // MARK: Build your own

    private var builder: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.m) {
                IconBadge("slider.horizontal.3", color: Palette.violet, size: 32)
                Text("play.build.title")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }

            HStack {
                Text("play.build.focus")
                Spacer(minLength: Theme.Spacing.s)
                Picker("play.build.focus", selection: $focus) {
                    ForEach(SessionFocus.allCases, id: \.self) { item in
                        Text(item.titleKey).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }

            Picker("session.duration", selection: $minutes) {
                ForEach(QuickWorkout.lengths, id: \.self) { length in
                    Text("unit.minutes \(length)").tag(length)
                }
            }
            .pickerStyle(.segmented)

            Button {
                start(focus: focus, minutes: minutes)
            } label: {
                if isUnlocked(minutes) {
                    Label("today.start", systemImage: "play.fill")
                } else {
                    Label("paywall.open", systemImage: "lock.fill")
                }
            }
            .buttonStyle(.vivid)
            .accessibilityIdentifier("play.build.start")

            if let session = context.quickSession(focus: focus, minutes: minutes, catalog: content.catalog) {
                NavigationLink {
                    SessionDetailScreen(session: session, context: context)
                } label: {
                    Label("today.seeExercises", systemImage: "list.bullet")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Repeat

    private func repeatCard(focus: SessionFocus, minutes: Int) -> some View {
        Button {
            start(focus: focus, minutes: minutes)
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("play.repeat")
                        .font(.headline)
                        .foregroundStyle(.white)
                    HStack(spacing: 4) {
                        Text(focus.titleKey)
                        Text(verbatim: "·")
                        Text("unit.minutes \(minutes)")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                }
                Spacer(minLength: 0)
                Image(systemName: isUnlocked(minutes) ? "play.fill" : "lock.fill")
                    .font(.title3)
                    .foregroundStyle(.white)
                    .accessibilityHidden(true)
            }
            .padding(Theme.Spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.brand, in: RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    // MARK: Rules

    /// The newest quick workout in the history.
    private var lastQuick: (focus: SessionFocus, minutes: Int)? {
        for log in logs {
            if let length = QuickWorkout.minutes(ofSessionID: log.sessionID), let focus = log.focus {
                return (focus, length)
            }
        }
        return nil
    }

    private func isUnlocked(_ minutes: Int) -> Bool {
        QuickWorkout.isUnlocked(minutes: minutes, isSubscribed: context.isSubscribed)
    }

    private func start(focus: SessionFocus, minutes: Int) {
        guard isUnlocked(minutes) else {
            router.showPaywall = true
            return
        }
        if let session = context.quickSession(focus: focus, minutes: minutes, catalog: content.catalog) {
            router.playing = session
        }
    }
}

/// One ready-made quick workout. Tapping it starts the workout, or opens the plans if it is locked.
private struct PresetCard: View {
    let preset: QuickPreset
    let isUnlocked: Bool
    let action: () -> Void

    private var hint: Text {
        isUnlocked ? Text("today.start") : Text("paywall.open")
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    IconBadge(preset.focus.symbol, color: preset.focus.color, size: 34)
                    Spacer(minLength: 0)
                    Image(systemName: isUnlocked ? "play.circle.fill" : "lock.fill")
                        .font(.title2)
                        .foregroundStyle(isUnlocked ? Palette.blue : Palette.gold)
                        .accessibilityHidden(true)
                }
                Text(preset.titleKey)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text("unit.minutes \(preset.minutes)")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(preset.focus.color)
                Text(preset.focus.titleKey)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 132, alignment: .topLeading)
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(hint)
        .accessibilityIdentifier("play.preset.\(preset.id)")
    }
}
