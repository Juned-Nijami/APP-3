import FitStartCore
import SwiftUI

/// Every badge, earned or not, with how far along it is.
struct AchievementsScreen: View {
    let items: [AchievementProgress]

    var body: some View {
        let earned = items.filter(\.isEarned).count
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                HStack(spacing: Theme.Spacing.m) {
                    IconBadge("trophy.fill", color: Palette.gold, size: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("badge.earnedCount \(earned) \(items.count)")
                            .font(.title3.bold())
                        Text("badge.subtitle")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(items) { item in
                        BadgeCard(item: item)
                    }
                }
            }
            .padding(.horizontal, Theme.Spacing.l)
            .padding(.bottom, Theme.Spacing.xl)
            .frame(maxWidth: Theme.readableWidth)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("badge.title")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BadgeCard: View {
    let item: AchievementProgress

    var body: some View {
        let color = item.achievement.color
        VStack(spacing: 8) {
            BadgeIcon(achievement: item.achievement, isEarned: item.isEarned, size: 68)
            Text(item.achievement.titleKey)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            ProgressView(value: item.fraction)
                .tint(color)
            Text(verbatim: "\(item.current.formatted())/\(item.target.formatted())")
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 150)
        .card()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(item.achievement.titleKey))
        .accessibilityValue(item.isEarned ? Text("badge.earned") : Text("badge.progress \(item.current) \(item.target)"))
    }
}

/// A round badge: coloured once earned, grey with a lock before that.
struct BadgeIcon: View {
    let achievement: Achievement
    let isEarned: Bool
    var size: CGFloat = 68

    var body: some View {
        let color = achievement.color
        ZStack {
            Circle()
                .fill(isEarned ? color.opacity(0.16) : Color(.tertiarySystemFill))
            Circle()
                .strokeBorder(isEarned ? color : Color.clear, lineWidth: 2)
            Image(systemName: isEarned ? achievement.symbol : "lock.fill")
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(isEarned ? color : Color.secondary)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
