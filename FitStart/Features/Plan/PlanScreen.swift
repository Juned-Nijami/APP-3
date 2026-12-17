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
                            .font(.subheadline)
                    } icon: {
                        IconBadge("square.stack.3d.up.fill", color: Palette.violet, size: 30)
                    }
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
                                .font(.caption.bold())
                                .foregroundStyle(Palette.green)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Palette.green.opacity(0.15), in: Capsule())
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
            IconBadge(session.focus.symbol, color: status == .locked ? .secondary : session.focus.color, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.focus.titleKey)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(status == .locked ? .secondary : .primary)
                SessionMetaText(session: session)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if let badge {
                Image(systemName: badge.symbol)
                    .font(.title3)
                    .foregroundStyle(badge.color)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(statusKey))
    }

    private var badge: (symbol: String, color: Color)? {
        switch status {
        case .done: ("checkmark.circle.fill", Palette.green)
        case .next: ("play.circle.fill", Palette.orange)
        case .upcoming: nil
        case .locked: ("lock.fill", Palette.gold)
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
