import FitStartCore
import StoreKit
import SwiftData
import SwiftUI

struct SettingsScreen: View {
    let context: PlanContext

    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(AppRouter.self) private var router
    @State private var managingSubscription = false
    @AppStorage(SettingsKeys.soundCues) private var soundCues = true
    @AppStorage(DebugKeys.dayOffset) private var dayOffset = 0
    @AppStorage(DebugKeys.unlockAll) private var unlockAll = false
    @AppStorage(DebugKeys.fastTimers) private var fastTimers = false
    @State private var reminderDenied = false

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
                NavigationLink("settings.credits") {
                    CreditsScreen()
                }
            }

            #if DEBUG
            Section {
                Toggle(isOn: $unlockAll) { Text(verbatim: "Unlock all weeks") }
                Toggle(isOn: $fastTimers) { Text(verbatim: "Timers 10x faster") }
                Stepper(value: $dayOffset, in: 0...60) { Text(verbatim: "Pretend it is \(dayOffset) days later") }
                Button(role: .destructive, action: eraseEverything) { Text(verbatim: "Erase everything and restart") }
            } header: {
                Text(verbatim: "Debug")
            }
            #endif
        }
        .navigationTitle("tab.settings")
        .manageSubscriptionsSheet(isPresented: $managingSubscription)
        .onChange(of: profile.remindersEnabled) { _, enabled in
            Task { await remindersToggled(enabled) }
        }
        .onChange(of: profile.reminderHour) { _, _ in reschedule() }
        .onChange(of: profile.reminderMinute) { _, _ in reschedule() }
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

    private func remindersToggled(_ enabled: Bool) async {
        if enabled {
            let granted = await ReminderScheduler.requestAuthorization()
            reminderDenied = !granted
            if !granted {
                context.profile.remindersEnabled = false
                return
            }
        }
        reschedule()
    }

    private func reschedule() {
        let profile = context.profile
        let enabled = profile.remindersEnabled, hour = profile.reminderHour, minute = profile.reminderMinute
        let start = context.planStart, perWeek = context.plan.daysPerWeek
        Task {
            await ReminderScheduler.reschedule(enabled: enabled, hour: hour, minute: minute, planStart: start, daysPerWeek: perWeek)
        }
    }

    #if DEBUG
    private func eraseEverything() {
        for item in (try? modelContext.fetch(FetchDescriptor<WorkoutLog>())) ?? [] { modelContext.delete(item) }
        for item in (try? modelContext.fetch(FetchDescriptor<WeightEntry>())) ?? [] { modelContext.delete(item) }
        for item in (try? modelContext.fetch(FetchDescriptor<UserProfile>())) ?? [] { modelContext.delete(item) }
        dayOffset = 0
        unlockAll = false
        fastTimers = false
        Task {
            await ReminderScheduler.reschedule(enabled: false, hour: 0, minute: 0, planStart: LocalDay(ordinal: 0), daysPerWeek: 3)
        }
    }
    #endif
}

private struct TextScreen: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        ScrollView {
            Text(text)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Attribution for bundled content. CC BY-SA requires the author, the licence and a note of changes.
private struct CreditsScreen: View {
    @Environment(AppContent.self) private var content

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
        }
        .navigationTitle("settings.credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}
