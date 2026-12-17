import FitStartCore
import SwiftUI

struct TodayScreen: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            Section {
                StatGrid {
                    StatTile(title: "progress.currentStreak", value: context.snapshot.currentStreak, symbol: "flame.fill", color: Palette.orange)
                    StatTile(title: "progress.totalMinutes", value: context.snapshot.totalMinutes, symbol: "timer", color: Palette.blue)
                }
            }

            switch context.todayState {
            case .due(let session):
                workout(session, header: "today.header.due")
            case .done(let next):
                status(symbol: "checkmark.seal.fill", color: Palette.green, title: "today.done.title", message: "today.done.message")
                if let next {
                    upNext(next)
                }
            case .rest(let next):
                status(symbol: "moon.zzz.fill", color: Palette.blue, title: "today.rest.title", message: "today.rest.message")
                if context.isUnlocked(next) {
                    workout(next, header: "today.header.bonus")
                } else {
                    locked
                }
            case .locked:
                locked
            case .finished:
                status(symbol: "trophy.fill", color: Palette.gold, title: "today.finished.title", message: "today.finished.message")
                NextPlanSection(context: context)
            }

            CoachSection(tips: context.coachTips)
        }
        .readableWidth()
        .navigationTitle("tab.today")
    }

    private func workout(_ session: PlanSession, header: LocalizedStringKey) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 14) {
                if let exercise = heroExercise(of: session) {
                    ExerciseAnimationView(exercise: exercise)
                        .frame(maxWidth: .infinity)
                        .frame(height: 200)
                }
                HStack(spacing: 12) {
                    IconBadge(session.focus.symbol, color: session.focus.color, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(session.focus.titleKey)
                            .font(.title2.bold())
                        SessionMetaText(session: session)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                if let goal = session.goal {
                    Label {
                        Text(goal.titleKey)
                    } icon: {
                        Image(systemName: goal.symbol)
                            .foregroundStyle(goal.color)
                    }
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(goal.color.opacity(0.14), in: Capsule())
                }
                Button {
                    router.playing = session
                } label: {
                    Label(startTitle(for: session), systemImage: "play.fill")
                }
                .accessibilityIdentifier("today.start")
                .buttonStyle(.vivid)
            }
            .padding(.vertical, 6)
            .listRowBackground(
                ZStack {
                    Color(.secondarySystemGroupedBackground)
                    LinearGradient(
                        colors: [session.focus.color.opacity(0.16), Palette.violet.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                }
            )

            NavigationLink {
                SessionDetailScreen(session: session, context: context)
            } label: {
                RowLabel("today.seeExercises", symbol: "list.bullet", color: Palette.violet)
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

    private func status(symbol: String, color: Color, title: LocalizedStringKey, message: LocalizedStringKey) -> some View {
        Section {
            VStack(spacing: 10) {
                IconBadge(symbol, color: color, size: 72)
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
            VStack(spacing: 10) {
                IconBadge("crown.fill", color: Palette.gold, size: 72)
                Text("today.locked.title")
                    .font(.title3.bold())
                Text("today.locked.message")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button {
                    router.showPaywall = true
                } label: {
                    Text("paywall.open")
                }
                .buttonStyle(.vivid)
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
