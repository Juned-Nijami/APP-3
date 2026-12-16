import FitStartCore
import SwiftUI

struct SessionDetailScreen: View {
    let session: PlanSession
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router
    @Environment(\.locale) private var locale

    var body: some View {
        List {
            Section {
                LabeledContent("session.duration") {
                    Text("unit.minutes \(session.estimatedMinutes)")
                }
                LabeledContent("session.rounds") {
                    Text("\(session.rounds)")
                }
                if let goal = session.goal {
                    LabeledContent("session.goal") {
                        Text(goal.titleKey)
                    }
                }
            }

            let summary = MuscleSummary(exercises: session.exerciseIDs.compactMap(content.exercise(id:)))
            if !summary.isEmpty {
                Section("exercise.muscles") {
                    BodyMapView(primary: summary.primary, secondary: summary.secondary)
                    if !summary.primary.isEmpty {
                        LabeledContent("exercise.muscles.primary", value: summary.primary.localizedList)
                    }
                    if !summary.secondary.isEmpty {
                        LabeledContent("exercise.muscles.secondary", value: summary.secondary.localizedList)
                    }
                }
            }

            ForEach(ExerciseRole.allCases, id: \.self) { role in
                let items = uniqueItems(for: role)
                if !items.isEmpty {
                    Section {
                        ForEach(items, id: \.order) { item in
                            row(for: item)
                        }
                    } header: {
                        Text(role.titleKey)
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle(session.focus.titleKey)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if context.canStart(session) {
                Button {
                    router.playing = session
                } label: {
                    Label("today.start", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
                .background(.bar)
            } else if !context.isUnlocked(session) {
                Button {
                    router.showPaywall = true
                } label: {
                    Label("paywall.open", systemImage: "lock.open.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
                .background(.bar)
            }
        }
    }

    /// Each exercise once per section; work exercises repeat every round, so only round one is listed.
    private func uniqueItems(for role: ExerciseRole) -> [SessionItem] {
        session.items.filter { $0.role == role && ($0.round ?? 1) == 1 }
    }

    @ViewBuilder
    private func row(for item: SessionItem) -> some View {
        if let exercise = content.exercise(id: item.exerciseID) {
            NavigationLink {
                ExerciseDetailScreen(exercise: exercise)
            } label: {
                HStack(spacing: 12) {
                    ExerciseFrameView(exercise: exercise)
                        .frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(exercise.displayName(locale))
                        Text("unit.seconds \(item.workSec)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
