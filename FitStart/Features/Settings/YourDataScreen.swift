import CoreTransferable
import FitStartCore
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// The user's data as a JSON file for the share sheet.
struct ExportFile: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { file in
            file.data
        }
        .suggestedFileName("workout-data.json")
    }
}

/// Export everything, or erase everything. All data lives only on this device.
struct YourDataScreen: View {
    let context: PlanContext

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutLog.finishedAt) private var logs: [WorkoutLog]
    @Query(sort: \WeightEntry.date) private var weights: [WeightEntry]
    @State private var confirmingErase = false

    var body: some View {
        List {
            Section {
                if let data = exportData {
                    ShareLink(item: ExportFile(data: data), preview: SharePreview("data.export.preview")) {
                        RowLabel("data.export", symbol: "square.and.arrow.up.fill", color: Palette.blue)
                    }
                }
            } footer: {
                Text("data.export.footer")
            }

            Section {
                Button(role: .destructive) {
                    confirmingErase = true
                } label: {
                    Label {
                        Text("data.erase")
                    } icon: {
                        IconBadge("trash.fill", color: .red, size: 30)
                    }
                }
                .accessibilityIdentifier("data.erase")
            } footer: {
                Text("data.erase.footer")
            }
        }
        .navigationTitle("settings.data")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("data.erase.confirm.title", isPresented: $confirmingErase, titleVisibility: .visible) {
            Button("data.erase.confirm.action", role: .destructive, action: eraseEverything)
            Button("common.cancel", role: .cancel) {}
        } message: {
            Text("data.erase.confirm.message")
        }
    }

    private var exportData: Data? {
        let profile = context.profile
        let export = DataExport(
            exportedOn: LocalDay.from(Date()),
            profile: .init(
                goals: context.plan.goals,
                level: profile.level,
                daysPerWeek: profile.daysPerWeek,
                units: profile.units,
                planStart: context.planStart
            ),
            plan: context.plan,
            workouts: logs.compactMap { log in
                LocalDay(log.day).map {
                    DataExport.Workout(sessionID: log.sessionID, day: $0, activeSec: log.activeSec, completedItems: log.completedItems, skippedItems: log.skippedItems)
                }
            },
            weights: weights.map { DataExport.Weight(day: LocalDay.from($0.date), kilograms: $0.kilograms) }
        )
        return try? export.encoded()
    }

    /// Removes every record and reminder. The app then returns to onboarding.
    private func eraseEverything() {
        for item in logs { modelContext.delete(item) }
        for item in weights { modelContext.delete(item) }
        for item in (try? modelContext.fetch(FetchDescriptor<UserProfile>())) ?? [] { modelContext.delete(item) }
        for key in [DebugKeys.dayOffset, DebugKeys.unlockAll, DebugKeys.fastTimers, SettingsKeys.soundCues] {
            UserDefaults.standard.removeObject(forKey: key)
        }
        for key in [SettingsKeys.appearance, SettingsKeys.stepsEnabled, SettingsKeys.stepGoal, SettingsKeys.heartEnabled,
                    SettingsKeys.voiceCues, SettingsKeys.chartStyle, SettingsKeys.favorites, SettingsKeys.healthSave, AppLink.key] {
            UserDefaults.standard.removeObject(forKey: key)
        }
        ReminderScheduler.cancelAll()
        ResumeStore.clear()
        WidgetSync.clear()
    }
}
