import FitStartCore
import SwiftData
import SwiftUI

/// The five top-level destinations of the app.
enum AppTab: Hashable, CaseIterable {
    case today, plan, play, progress, settings

    var title: LocalizedStringKey {
        switch self {
        case .today: "tab.today"
        case .plan: "tab.plan"
        case .play: "tab.play"
        case .progress: "tab.progress"
        case .settings: "tab.settings"
        }
    }

    var symbol: String {
        switch self {
        case .today: "house"
        case .plan: "calendar"
        case .play: "play.circle"
        case .progress: "chart.bar"
        case .settings: "gearshape"
        }
    }
}

struct RootView: View {
    @Environment(AppContent.self) private var content
    @Environment(SubscriptionStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @Query private var profiles: [UserProfile]
    @Query(sort: \WorkoutLog.finishedAt) private var logs: [WorkoutLog]
    @AppStorage(DebugKeys.dayOffset) private var dayOffset = 0
    @AppStorage(DebugKeys.unlockAll) private var unlockAll = false
    @AppStorage(SettingsKeys.appearance) private var appearance = Appearance.system.rawValue
    @State private var router = AppRouter()
    @State private var now = Date()

    var body: some View {
        Group {
            if content.catalog == nil {
                ContentUnavailableView("error.content.title", systemImage: "exclamationmark.triangle", description: Text(content.loadError ?? ""))
            } else if let context {
                MainTabs(context: context)
                    .environment(router)
            } else if let profile = profiles.first {
                PlanRecoveryView(profile: profile)
            } else {
                OnboardingFlow()
            }
        }
        .preferredColorScheme(Appearance(rawValue: appearance)?.colorScheme)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                now = Date()
                Task { await store.refresh() }
            }
        }
    }

    private var context: PlanContext? {
        guard let profile = profiles.first, let plan = content.plan(from: profile.planJSON), let start = LocalDay(profile.planStart) else { return nil }
        return PlanContext(
            profile: profile,
            plan: plan,
            planStart: start,
            completed: logs.compactMap(\.completed),
            today: LocalDay.from(now).adding(days: debugDayOffset),
            isSubscribed: store.isSubscribed || debugUnlock,
            history: profile.history
        )
    }
}

extension RootView {
    // The @AppStorage values keep the screen in step with the debug switches; release builds ignore them.
    private var debugUnlock: Bool {
        #if DEBUG
        unlockAll
        #else
        false
        #endif
    }

    private var debugDayOffset: Int {
        #if DEBUG
        dayOffset
        #else
        0
        #endif
    }
}

struct MainTabs: View {
    let context: PlanContext
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    /// Set by a Siri shortcut or a widget; read once and cleared.
    @AppStorage(AppLink.key) private var pendingLink = ""

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            NavigationStack { TodayScreen(context: context) }
                .tabItem { Label(AppTab.today.title, systemImage: AppTab.today.symbol) }
                .tag(AppTab.today)
            NavigationStack { PlanScreen(context: context) }
                .tabItem { Label(AppTab.plan.title, systemImage: AppTab.plan.symbol) }
                .tag(AppTab.plan)
            NavigationStack { PlayScreen(context: context) }
                .tabItem { Label(AppTab.play.title, systemImage: AppTab.play.symbol) }
                .tag(AppTab.play)
            NavigationStack { ProgressScreen(context: context) }
                .tabItem { Label(AppTab.progress.title, systemImage: AppTab.progress.symbol) }
                .tag(AppTab.progress)
            NavigationStack { SettingsScreen(context: context) }
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.symbol) }
                .tag(AppTab.settings)
        }
        .fullScreenCover(item: $router.playing) { session in
            WorkoutPlayerScreen(session: session, context: context)
        }
        .sheet(isPresented: $router.showPaywall) {
            PaywallScreen()
        }
        .onChange(of: pendingLink, initial: true) { _, link in
            guard !link.isEmpty else { return }
            switch link {
            case AppLink.play: router.tab = .play
            case AppLink.report: router.tab = .progress
            default: router.tab = .today
            }
            pendingLink = ""
        }
        .task(id: context.reminderKey) {
            await syncReminders()
            WidgetSync.update(context)
        }
        .task {
            if router.playing == nil { LiveWorkout.endLeftovers() }
        }
        .onChange(of: context.completed.count, initial: true) { _, _ in
            WidgetSync.update(context)
        }
        .onChange(of: scenePhase) { _, phase in
            // Permission may have changed in iOS Settings.
            if phase == .active {
                Task { await syncReminders() }
                WidgetSync.update(context)
            }
        }
    }

    private func syncReminders() async {
        let profile = context.profile
        await ReminderScheduler.reschedule(
            enabled: profile.remindersEnabled,
            hour: profile.reminderHour,
            minute: profile.reminderMinute,
            days: context.reminderDays
        )
    }
}
