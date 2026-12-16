import FitStartCore
import StoreKit
import SwiftData
import SwiftUI

struct SettingsScreen: View {
    let context: PlanContext

    @Environment(\.openURL) private var openURL
    @Environment(AppRouter.self) private var router
    @State private var managingSubscription = false
    @AppStorage(SettingsKeys.soundCues) private var soundCues = true
    @AppStorage(DebugKeys.dayOffset) private var dayOffset = 0
    @AppStorage(DebugKeys.unlockAll) private var unlockAll = false
    @AppStorage(DebugKeys.fastTimers) private var fastTimers = false
    @AppStorage(SettingsKeys.appearance) private var appearance = Appearance.system.rawValue
    @AppStorage(SettingsKeys.bodyFigure) private var bodyFigure = BodyFigure.male.rawValue
    @State private var reminderDenied = false
    @State private var buildingNewPlan = false

    var body: some View {
        @Bindable var profile = context.profile
        Form {
            Section {
                Toggle("settings.reminder", isOn: $profile.remindersEnabled)
                if profile.remindersEnabled {
                    DatePicker("settings.reminder.time", selection: reminderTime, displayedComponents: .hourAndMinute)
                }
            } footer: {
                Text(reminderFooter)
            }

            Section {
                LabeledContent("settings.plan.current") {
                    Text("settings.plan.level \(context.plan.level)")
                }
                Button("settings.plan.new") { buildingNewPlan = true }
            } header: {
                Text("settings.plan")
            } footer: {
                Text("settings.plan.footer")
            }

            Section {
                Picker("settings.appearance", selection: $appearance) {
                    Text("settings.appearance.system").tag(Appearance.system.rawValue)
                    Text("settings.appearance.light").tag(Appearance.light.rawValue)
                    Text("settings.appearance.dark").tag(Appearance.dark.rawValue)
                }
                Picker("settings.figure", selection: $bodyFigure) {
                    Text("settings.figure.male").tag(BodyFigure.male.rawValue)
                    Text("settings.figure.female").tag(BodyFigure.female.rawValue)
                }
                Picker("settings.units", selection: $profile.unitsRaw) {
                    Text("settings.units.metric").tag(Units.metric.rawValue)
                    Text("settings.units.imperial").tag(Units.imperial.rawValue)
                }
                Toggle("settings.sound", isOn: $soundCues)
                Button("settings.language") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            } footer: {
                Text("settings.language.footer")
            }

            Section("settings.subscription") {
                LabeledContent("settings.subscription.plan") {
                    Text(subscriptionStatus)
                }
                if context.isSubscribed {
                    Button("settings.subscription.manage") { managingSubscription = true }
                } else {
                    Button("paywall.open") { router.showPaywall = true }
                }
            }

            Section("settings.about") {
                NavigationLink("disclaimer.title") {
                    TextScreen(title: "disclaimer.title", text: "disclaimer.body")
                }
                NavigationLink("settings.privacy") {
                    TextScreen(title: "settings.privacy", text: "legal.privacy.body")
                }
                NavigationLink("settings.terms") {
                    TextScreen(title: "settings.terms", text: "legal.terms.body")
                }
                NavigationLink("settings.data") {
                    YourDataScreen(context: context)
                }
                .accessibilityIdentifier("settings.data")
                NavigationLink("settings.credits") {
                    CreditsScreen()
                }
            }

            #if DEBUG
            Section {
                Toggle(isOn: $unlockAll) { Text(verbatim: "Unlock all weeks") }
                Toggle(isOn: $fastTimers) { Text(verbatim: "Timers 10x faster") }
                Stepper(value: $dayOffset, in: 0...60) { Text(verbatim: "Pretend it is \(dayOffset) days later") }
            } header: {
                Text(verbatim: "Debug")
            }
            #endif
        }
        .readableWidth()
        .navigationTitle("tab.settings")
        .manageSubscriptionsSheet(isPresented: $managingSubscription)
        .fullScreenCover(isPresented: $buildingNewPlan) {
            OnboardingFlow(onDismiss: { buildingNewPlan = false })
        }
        .onChange(of: profile.remindersEnabled) { _, enabled in
            Task { await remindersToggled(enabled) }
        }
    }

    private var reminderFooter: LocalizedStringKey {
        reminderDenied ? "settings.reminder.denied" : "settings.reminder.footer"
    }

    private var subscriptionStatus: LocalizedStringKey {
        context.isSubscribed ? "settings.subscription.pro" : "settings.subscription.free"
    }

    private var reminderTime: Binding<Date> {
        let profile = context.profile
        return Binding {
            Calendar.current.date(bySettingHour: profile.reminderHour, minute: profile.reminderMinute, second: 0, of: Date()) ?? Date()
        } set: { newValue in
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            profile.reminderHour = parts.hour ?? 18
            profile.reminderMinute = parts.minute ?? 0
        }
    }

    /// Asks for permission when reminders are turned on. Scheduling itself follows the settings
    /// automatically (see MainTabs); this schedules once more after permission is granted.
    private func remindersToggled(_ enabled: Bool) async {
        guard enabled else { return }
        let granted = await ReminderScheduler.requestAuthorization()
        reminderDenied = !granted
        guard granted else {
            context.profile.remindersEnabled = false
            return
        }
        let profile = context.profile
        await ReminderScheduler.reschedule(enabled: true, hour: profile.reminderHour, minute: profile.reminderMinute, days: context.reminderDays)
    }

}

/// Attribution for bundled content. CC BY-SA requires the author, the licence and a note of changes.
private struct CreditsScreen: View {
    @Environment(AppContent.self) private var content

    /// Licence texts bundled with the app, as their licences require.
    static func license(_ name: String) -> String? {
        let url = Bundle.main.url(forResource: name, withExtension: "txt")
            ?? Bundle.main.url(forResource: name, withExtension: "txt", subdirectory: "Licenses")
        return url.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
    }

    var body: some View {
        List {
            Section("credits.illustrations") {
                let credits = (content.catalog?.credits ?? [:]).sorted { $0.key < $1.key }.map(\.value)
                ForEach(credits.indices, id: \.self) { index in
                    let credit = credits[index]
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: credit.title)
                            .font(.headline)
                        Text(verbatim: credit.author)
                        Text(verbatim: credit.license)
                            .foregroundStyle(.secondary)
                        if let changes = credit.changes {
                            Text(verbatim: changes)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        if let link = credit.sourceUrl.flatMap(URL.init(string:)) {
                            Link(destination: link) {
                                Text(verbatim: link.host() ?? link.absoluteString)
                            }
                            .font(.footnote)
                        }
                        if let link = credit.licenseUrl.flatMap(URL.init(string:)) {
                            Link("credits.licence", destination: link)
                                .font(.footnote)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
            Section("credits.bodyMap") {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: "MuscleMap")
                        .font(.headline)
                    Text(verbatim: "Melih Colpan")
                    Text(verbatim: "MIT License")
                        .foregroundStyle(.secondary)
                    if let link = URL(string: "https://github.com/melihcolpan/MuscleMap") {
                        Link(destination: link) {
                            Text(verbatim: "github.com")
                        }
                        .font(.footnote)
                    }
                }
                if let license = Self.license("MuscleMap-LICENSE") {
                    Text(verbatim: license)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .readableWidth()
        .navigationTitle("settings.credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}
