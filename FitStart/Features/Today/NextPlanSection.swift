import FitStartCore
import SwiftUI

/// After the last session: start the next 4 weeks, one level up or at the same level.
/// The goals and days per week stay the same; Settings can build a different plan.
struct NextPlanSection: View {
    let context: PlanContext

    @Environment(AppContent.self) private var content
    @Environment(AppRouter.self) private var router
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            Text("nextPlan.title")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if context.plan.level < 3 {
                Button {
                    start(level: context.plan.level + 1)
                } label: {
                    RowLabel("nextPlan.stepUp", symbol: "arrow.up.forward", color: Palette.pink)
                }
                Divider()
            }
            Button {
                start(level: context.plan.level)
            } label: {
                RowLabel("nextPlan.repeat", symbol: "arrow.clockwise", color: Palette.blue)
            }
            Text(footer)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .alert("onboarding.error.title", isPresented: $failed) {
            Button("common.ok", role: .cancel) {}
        }
    }

    private var footer: LocalizedStringKey {
        context.isSubscribed ? "nextPlan.footer" : "nextPlan.footer.pro"
    }

    private func start(level: Int) {
        guard context.isSubscribed else {
            router.showPaywall = true
            return
        }
        guard let catalog = content.catalog,
              let plan = try? PlanGenerator.generate(
                goals: context.plan.goals,
                level: level,
                daysPerWeek: context.plan.daysPerWeek,
                catalog: catalog,
                blockIndex: context.plan.blockIndex + 1
              ) else {
            failed = true
            return
        }
        context.profile.startPlan(plan, on: context.today)
    }
}
