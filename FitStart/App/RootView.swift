import SwiftUI
import FitStartCore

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
    @State private var selection: AppTab = .today

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                NavigationStack {
                    PlaceholderScreen(tab: tab)
                        .navigationTitle(tab.title)
                }
                .tabItem { Label(tab.title, systemImage: tab.symbol) }
                .tag(tab)
            }
        }
    }
}

/// Temporary content until each feature task replaces it.
private struct PlaceholderScreen: View {
    let tab: AppTab

    var body: some View {
        ContentUnavailableView {
            Label(tab.title, systemImage: tab.symbol)
        } description: {
            Text("placeholder.comingSoon")
        }
    }
}

#Preview {
    RootView()
}

#Preview("Arabic") {
    RootView()
        .environment(\.locale, Locale(identifier: "ar"))
        .environment(\.layoutDirection, .rightToLeft)
}
