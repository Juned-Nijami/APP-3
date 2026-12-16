import FitStartCore
import SwiftUI

struct PlanScreen: View {
    let context: PlanContext

    var body: some View {
        List {
            if context.plan.isCombined {
                Section {
                    Label {
                        Text("plan.combined")
                    } icon: {
                        Image(systemName: "square.stack.3d.up")
                    }
                    .font(.subheadline)
                }
            }

            ForEach(1...PlanGenerator.weeks, id: \.self) { week in
                Section {
                    ForEach(context.plan.sessions(inWeek: week)) { session in
                        NavigationLink {
                            SessionDetailScreen(session: session, context: context)
                        } label: {
                            SessionRow(session: session, status: status(of: session))
                        }
                    }
                } header: {
                    HStack {
                        Text("plan.week \(week)")
                        Spacer()
                        if week == 1 && context.plan.blockIndex == 1 && !context.isSubscribed {
                            Text("plan.free")
                        }
                    }
                }
            }
        }
        .readableWidth()
        .navigationTitle("tab.plan")
    }

    private func status(of session: PlanSession) -> SessionRow.Status {
        if context.doneSessionIDs.contains(session.id) { return .done }
        if !context.isUnlocked(session) { return .locked }
        if context.nextSession?.id == session.id { return .next }
        return .upcoming
    }
}

/// "12 min · 10 exercises", with correct plural forms in each language.
struct SessionMetaText: View {
    let session: PlanSession

    var body: some View {
        Text("unit.minutes \(session.estimatedMinutes)")
            + Text(verbatim: " · ")
            + Text("count.exercises \(session.exerciseIDs.count)")
    }
}

struct SessionRow: View {
    enum Status { case done, next, upcoming, locked }

    let session: PlanSession
    let status: Status

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(status == .done || status == .next ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.focus.titleKey)
                SessionMetaText(session: session)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(statusKey))
    }

    private var symbol: String {
        switch status {
        case .done: "checkmark.circle.fill"
        case .next: "play.circle.fill"
        case .upcoming: "circle"
        case .locked: "lock.fill"
        }
    }

    private var statusKey: LocalizedStringKey {
        switch status {
        case .done: "status.done"
        case .next: "status.next"
        case .upcoming: "status.upcoming"
        case .locked: "status.locked"
        }
    }
}
