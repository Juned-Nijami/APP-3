import Combine
import FitStartCore
import SwiftData
import SwiftUI

/// Runs one session: get ready, work, rest, and a summary at the end.
struct WorkoutPlayerScreen: View {
    let session: PlanSession
    let context: PlanContext

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @Environment(AppContent.self) private var content
    @AppStorage(SettingsKeys.soundCues) private var soundCues = true
    @AppStorage(SettingsKeys.voiceCues) private var voiceCues = false
    @AppStorage(SettingsKeys.healthSave) private var healthSave = false
    @AppStorage(DebugKeys.fastTimers) private var fastTimers = false

    @State private var player: WorkoutPlayer
    @State private var lastTick: Date?
    @State private var showQuit = false
    @State private var saved = false
    @State private var countdownBeats = 0
    @State private var phaseBeats = 0
    @ScaledMetric(relativeTo: .largeTitle) private var timerSize: CGFloat = 68

    private let clock = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    init(session: PlanSession, context: PlanContext) {
        self.session = session
        self.context = context
        // A workout interrupted earlier today continues where it stopped, paused.
        let resumed = ResumeStore.load(sessionID: session.id, day: context.today)
        _player = State(initialValue: resumed ?? WorkoutPlayer(session: session))
    }

    var body: some View {
        Group {
            if player.isFinished {
                WorkoutSummaryView(player: player, saved: saved, streak: context.snapshot.currentStreak) {
                    dismiss()
                }
            } else {
                playing
            }
        }
        .onReceive(clock) { now in
            advance(to: now)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active && !player.isFinished {
                player.pause()
                ResumeStore.save(player, day: context.today)
            }
            lastTick = nil
        }
        .onChange(of: player.isFinished) { _, finished in
            if finished {
                save()
                ResumeStore.clear()
            }
        }
        .onChange(of: liveKey, initial: true) { _, _ in
            updateLive()
        }
        .task { SoundCues.shared.prepare() }
        .sensoryFeedback(.impact(weight: .light), trigger: countdownBeats)
        .sensoryFeedback(.success, trigger: phaseBeats)
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            SoundCues.shared.stopSpeaking()
            LiveWorkout.end()
        }
        .interactiveDismissDisabled()
        .confirmationDialog("player.quit.title", isPresented: $showQuit, titleVisibility: .visible) {
            Button("player.quit.confirm", role: .destructive) {
                ResumeStore.clear()
                dismiss()
            }
            Button("player.quit.resume", role: .cancel) {}
        } message: {
            Text("player.quit.message")
        }
    }

    // MARK: Layout

    private var playing: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Button {
                    if !player.isPaused { player.togglePause() }
                    showQuit = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(Text("player.close"))
                ProgressView(value: player.progress)
                    .accessibilityLabel(Text("player.progress"))
                Text("player.position \(player.index + 1) \(session.items.count)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 4) {
                Text(phaseTitle)
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(shownName)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
            }

            if let exercise = shownExercise {
                ExerciseAnimationView(exercise: exercise, isPlaying: !player.isPaused)
                    .id(exercise.id)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spacer()
            }

            Text(ClockFormat.string(Int(player.remaining.rounded(.up))))
                .font(.system(size: timerSize, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel(Text("player.timeLeft"))
                .accessibilityValue(Text(ClockFormat.string(Int(player.remaining.rounded(.up)))))

            Button("player.plus15") {
                player.extendRest()
            }
            .buttonStyle(.bordered)
            .opacity(player.phase == .rest ? 1 : 0)
            .disabled(player.phase != .rest)
            .accessibilityHidden(player.phase != .rest)

            controls
        }
        .padding()
        .frame(maxWidth: Theme.focusedWidth)
    }

    private var controls: some View {
        HStack(spacing: 28) {
            Button {
                handle(player.previous())
            } label: {
                Image(systemName: "backward.end.fill")
                    .font(.title2)
                    .frame(width: 56, height: 56)
            }
            .accessibilityLabel(Text("player.previous"))

            Button {
                player.togglePause()
                lastTick = nil
            } label: {
                Image(systemName: player.isPaused ? "play.fill" : "pause.fill")
                    .font(.largeTitle)
                    .frame(width: 72, height: 72)
            }
            .accessibilityLabel(Text(pauseLabel))

            Button {
                handle(player.skip())
            } label: {
                Image(systemName: "forward.end.fill")
                    .font(.title2)
                    .frame(width: 56, height: 56)
            }
            .accessibilityLabel(Text("player.skip"))
            .accessibilityIdentifier("player.skip")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 6)
        .glassPanel(cornerRadius: Theme.Radius.controls)
    }

    // MARK: What is on screen

    private var pauseLabel: LocalizedStringKey {
        player.isPaused ? "player.resume" : "player.pause"
    }

    /// During rest the upcoming exercise is shown, so the user can get into position.
    private var shownItem: SessionItem? {
        player.phase == .rest ? player.nextItem : player.currentItem
    }

    private var shownExercise: Exercise? {
        shownItem.flatMap { content.exercise(id: $0.exerciseID) }
    }

    private var shownName: String {
        shownExercise?.displayName(locale) ?? ""
    }

    private var phaseTitle: LocalizedStringKey {
        switch player.phase {
        case .ready: "player.getReady"
        case .rest: "player.restNext"
        case .work, .finished: player.currentItem?.role.titleKey ?? "role.work"
        }
    }

    // MARK: Lock Screen activity

    /// Changes whenever the Lock Screen activity needs new content.
    private var liveKey: String {
        "\(player.phase.rawValue)-\(player.index)-\(player.isPaused)-\(Int(player.phaseDuration))"
    }

    private func updateLive() {
        guard !player.isFinished else {
            LiveWorkout.end()
            return
        }
        let phase: String
        switch player.phase {
        case .ready: phase = String(localized: "player.getReady")
        case .rest: phase = String(localized: "live.rest")
        case .work, .finished: phase = String(localized: "live.work")
        }
        LiveWorkout.show(name: session.focus.title, state: WorkoutActivityAttributes.ContentState(
            phase: phase,
            exercise: shownName,
            endsAt: player.isPaused ? nil : Date().addingTimeInterval(player.remaining / speed),
            remaining: Int(player.remaining.rounded(.up)),
            step: min(player.index + 1, session.items.count),
            steps: session.items.count,
            isRest: player.phase == .rest,
            pausedLabel: String(localized: "live.paused")
        ))
    }

    // MARK: Clock and cues

    private func advance(to now: Date) {
        defer { lastTick = now }
        guard let previous = lastTick, !player.isPaused, !player.isFinished else { return }
        // Long gaps mean the app was not on screen; do not jump ahead.
        let delta = min(now.timeIntervalSince(previous), 0.5)
        handle(player.tick(delta * speed))
    }

    private var speed: Double {
        #if DEBUG
        fastTimers ? 10 : 1
        #else
        1
        #endif
    }

    private func handle(_ events: [WorkoutPlayer.Event]) {
        for event in events {
            switch event {
            case .countdown:
                countdownBeats += 1
                play(.tick)
            case .started(let phase):
                if phase == .work {
                    phaseBeats += 1
                    play(.go)
                    announce(String(localized: "player.announce.work \(shownName)"))
                } else if phase == .rest {
                    phaseBeats += 1
                    play(.rest)
                    announce(String(localized: "player.announce.rest \(shownName)"))
                }
            case .finished:
                phaseBeats += 1
                play(.done)
                announce(String(localized: "summary.title"))
            }
        }
    }

    private func play(_ cue: SoundCues.Cue) {
        if soundCues { SoundCues.shared.play(cue) }
    }

    /// Tells VoiceOver users what is happening, since the screen changes on its own.
    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
        // The optional spoken coach. VoiceOver already reads the announcement itself.
        if voiceCues && !UIAccessibility.isVoiceOverRunning {
            SoundCues.shared.speak(text, language: locale.contentLanguage)
        }
    }

    /// A workout counts once at least one exercise was done rather than skipped.
    private func save() {
        guard !saved, player.completedItems > 0 else { return }
        saved = true
        modelContext.insert(WorkoutLog(
            sessionID: session.id,
            day: context.today,
            activeSec: Int(player.activeSeconds.rounded()),
            completedItems: player.completedItems,
            skippedItems: player.skippedItems,
            focus: session.focus
        ))
        if healthSave {
            let seconds = Int(player.activeSeconds.rounded())
            Task { await WorkoutSaver.save(activeSeconds: seconds) }
        }
    }
}

struct WorkoutSummaryView: View {
    let player: WorkoutPlayer
    let saved: Bool
    let streak: Int
    let onDone: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            IconBadge(saved ? "trophy.fill" : "forward.end.fill", color: saved ? Palette.gold : Palette.blue, size: 110)
            Text(title)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
            if saved {
                HStack(spacing: 12) {
                    stat("summary.minutes", value: max(1, Int((player.activeSeconds / 60).rounded())), symbol: "timer", color: Palette.blue)
                    stat("summary.exercises", value: player.completedItems, symbol: "figure.strengthtraining.functional", color: Palette.pink)
                    stat("progress.currentStreak", value: streak, symbol: "flame.fill", color: Palette.orange)
                }
            } else {
                Text("summary.skipped.message")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
            Button(action: onDone) {
                Text("common.done")
            }
            .accessibilityIdentifier("summary.done")
            .buttonStyle(.vivid)
        }
        .padding(24)
        .frame(maxWidth: 560)
    }

    private var title: LocalizedStringKey {
        saved ? "summary.title" : "summary.skipped.title"
    }

    private func stat(_ title: LocalizedStringKey, value: Int, symbol: String, color: Color) -> some View {
        VStack(spacing: 6) {
            IconBadge(symbol, color: color, size: 30)
            Text("\(value)")
                .font(.title.bold())
                .monospacedDigit()
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
