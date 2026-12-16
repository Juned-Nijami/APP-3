import SwiftData
import SwiftUI

@main
struct FitStartApp: App {
    @State private var content = AppContent()
    @State private var store = SubscriptionStore()
    @State private var showIntro = !LaunchOptions.isUITesting
    private let container: ModelContainer?
    private let storeError: String?

    init() {
        LaunchOptions.prepare()
        DataProtection.apply()
        do {
            container = try Persistence.makeContainer(inMemory: LaunchOptions.isUITesting)
            storeError = nil
        } catch {
            // Never delete the user's data to recover; show what happened instead.
            container = nil
            storeError = String(describing: error)
        }
        // The store files exist now, so this covers them too.
        DataProtection.apply()
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                ZStack {
                    RootView()
                    if showIntro {
                        LaunchIntroView { showIntro = false }
                    }
                }
                .environment(content)
                .environment(store)
                .modelContainer(container)
            } else {
                ContentUnavailableView {
                    Label("error.store.title", systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text("error.store.message")
                    Text(verbatim: storeError ?? "")
                        .font(.footnote)
                }
            }
        }
    }
}

/// Launch arguments used by the UI tests. Ignored in release builds.
enum LaunchOptions {
    static var isUITesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-ui-testing")
        #else
        false
        #endif
    }

    static func prepare() {
        #if DEBUG
        guard isUITesting else { return }
        let defaults = UserDefaults.standard
        for key in [DebugKeys.dayOffset, DebugKeys.unlockAll, SettingsKeys.soundCues] {
            defaults.removeObject(forKey: key)
        }
        defaults.set(true, forKey: DebugKeys.fastTimers)
        defaults.set(false, forKey: SettingsKeys.soundCues)
        ResumeStore.clear()
        #endif
    }
}
