import FitStartCore
import SwiftData
import SwiftUI

/// The four top-level destinations of the app.
enum AppTab: Hashable, CaseIterable {
    case today, plan, progress, settings

    var title: LocalizedStringKey {
        switch self {
        case .today: "tab.today"
        case .plan: "tab.plan"
        case .progress: "tab.progress"
        case .settings: "tab.settings"
        }
    }

    var symbol: String {
        switch self {
        case .today: "house"
        case .plan: "calendar"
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
    @State private var router = AppRouter()
    @State private var now = Date()

    var body: some View {
        Group {
            if content.catalog == nil {
                ContentUnavailableView("error.content.title", systemImage: "exclamationmark.triangle", description: Text(content.loadError ?? ""))
            } else if let context {
                MainTabs(context: context)
                    .environment(router)
            } else {
                OnboardingFlow()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                now = Date()
                Task { await store.refresh() }
            }
        }
    }

    private var context: PlanContext? {
        guard let profile = profiles.first, let plan = profile.plan, let start = LocalDay(profile.planStart) else { return nil }
        return PlanContext(
            profile: profile,
            plan: plan,
            planStart: start,
            completed: logs.compactMap(\.completed),
            today: LocalDay.from(now).adding(days: debugDayOffset),
            isSubscribed: store.isSubscribed || debugUnlock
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

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            NavigationStack { TodayScreen(context: context) }
                .tabItem { Label(AppTab.today.title, systemImage: AppTab.today.symbol) }
                .tag(AppTab.today)
            NavigationStack { PlanScreen(context: context) }
                .tabItem { Label(AppTab.plan.title, systemImage: AppTab.plan.symbol) }
                .tag(AppTab.plan)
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
    }
}
