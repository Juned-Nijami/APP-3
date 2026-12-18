import AppIntents
import Foundation

/// Where a shortcut wants the app to go. The intent stores it; the main screen reads and clears it.
enum AppLink {
    static let key = "link.pending"
    static let play = "play"
    static let today = "today"
    static let report = "progress"
}

/// "Start a quick workout": opens the app on the Play tab.
struct OpenQuickWorkoutsIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.quick.title"
    static var description = IntentDescription("intent.quick.description")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(AppLink.play, forKey: AppLink.key)
        return .result()
    }
}

/// "Open today's workout": opens the app on the home screen.
struct OpenTodayIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.today.title"
    static var description = IntentDescription("intent.today.description")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(AppLink.today, forKey: AppLink.key)
        return .result()
    }
}

/// "Show my progress": opens the app on the Progress tab.
struct OpenProgressIntent: AppIntent {
    static var title: LocalizedStringResource = "intent.progress.title"
    static var description = IntentDescription("intent.progress.description")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        UserDefaults.standard.set(AppLink.report, forKey: AppLink.key)
        return .result()
    }
}

/// The shortcuts that appear in the Shortcuts app and Spotlight without any setup.
struct WorkoutDailyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenQuickWorkoutsIntent(),
            phrases: ["Start a quick workout in \(.applicationName)", "Quick workout with \(.applicationName)"],
            shortTitle: "intent.quick.title",
            systemImageName: "bolt.fill"
        )
        AppShortcut(
            intent: OpenTodayIntent(),
            phrases: ["Open today's workout in \(.applicationName)", "Start my workout in \(.applicationName)"],
            shortTitle: "intent.today.title",
            systemImageName: "figure.strengthtraining.functional"
        )
        AppShortcut(
            intent: OpenProgressIntent(),
            phrases: ["Show my progress in \(.applicationName)"],
            shortTitle: "intent.progress.title",
            systemImageName: "chart.bar.fill"
        )
    }
}
