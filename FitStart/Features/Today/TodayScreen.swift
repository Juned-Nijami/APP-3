import FitStartCore
import SwiftUI

struct TodayScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            Section {
                LabeledContent {
                    Text("\(context.snapshot.currentStreak)")
                        .font(.title2.bold())
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                } label: {
                    Label {
                        Text("progress.currentStreak")
                    } icon: {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }

            switch context.todayState {
            case .due(let session):
                workout(session, header: "today.header.due")
            case .done(let next):
                status(symbol: "checkmark.seal.fill", title: "today.done.title", message: "today.done.message")
                if let next {
                    upNext(next)
                }
            case .rest(let next):
                status(symbol: "moon.zzz.fill", title: "today.rest.title", message: "today.rest.message")
                if context.isUnlocked(next) {
                    workout(next, header: "today.header.bonus")
                } else {
                    locked
                }
            case .locked:
                locked
            case .finished:
                status(symbol: "trophy.fill", title: "today.finished.title", message: "today.finished.message")
                NextPlanSection(context: context)
            }

            CoachSection(tips: context.coachTips)
        }
        .readableWidth()
        .navigationTitle("tab.today")
    }

    private func workout(_ session: PlanSession, header: LocalizedStringKey) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                if let exercise = heroExercise(of: session) {
                    ExerciseAnimationView(exercise: exercise)
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                }
                Text(session.focus.titleKey)
                    .font(.title2.bold())
                SessionMetaText(session: session)
                    .foregroundStyle(.secondary)
                if let goal = session.goal {
                    Label(goal.titleKey, systemImage: goal.symbol)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Button {
                    router.playing = session
                } label: {
                    Label(startTitle(for: session), systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier("today.start")
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding(.vertical, 4)

            NavigationLink {
                SessionDetailScreen(session: session, context: context)
            } label: {
                Label("today.seeExercises", systemImage: "list.bullet")
            }
        } header: {
            Text(header)
        }
    }

    private func upNext(_ session: PlanSession) -> some View {
        Section {
            NavigationLink {
                SessionDetailScreen(session: session, context: context)
            } label: {
                SessionRow(session: session, status: context.isUnlocked(session) ? .upcoming : .locked)
            }
        } header: {
            Text("today.nextUp")
        }
    }

    private func status(symbol: String, title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        Section {
            VStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(.largeTitle))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.title3.bold())
                Text(message)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }

    private var locked: some View {
        Section {
            VStack(spacing: 8) {
                Image(systemName: "lock.fill")
                    .font(.system(.largeTitle))
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                Text("today.locked.title")
                    .font(.title3.bold())
                Text("today.locked.message")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button {
                    router.showPaywall = true
                } label: {
                    Text("paywall.open")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
    }

    private func startTitle(for session: PlanSession) -> LocalizedStringKey {
        ResumeStore.hasSaved(sessionID: session.id, day: context.today) ? "today.resume" : "today.start"
    }

    /// The first main exercise is the face of the session.
    private func heroExercise(of session: PlanSession) -> Exercise? {
        let item = session.items.first { $0.role == .work } ?? session.items.first
        return item.flatMap { content.exercise(id: $0.exerciseID) }
    }
}
