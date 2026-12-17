import SwiftUI

/// Shared sizes, so screens stay consistent.
enum Theme {
    enum Spacing {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }

    enum Radius {
        static let card: CGFloat = 16
        static let tile: CGFloat = 22
        static let panel: CGFloat = 28
        static let controls: CGFloat = 44
    }

    /// Widest a column of text should get on iPad or an unfolded phone.
    static let readableWidth: CGFloat = 720
    /// Widest the workout player and single-purpose screens should get.
    static let focusedWidth: CGFloat = 640
}

/// On wide screens (iPad, unfolded foldable) lists keep a readable width instead of stretching.
struct ReadableWidth: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        if sizeClass == .regular {
            GeometryReader { proxy in
                content.contentMargins(.horizontal, max(0, (proxy.size.width - Theme.readableWidth) / 2), for: .scrollContent)
            }
        } else {
            content
        }
    }
}

extension View {
    func readableWidth() -> some View {
        modifier(ReadableWidth())
    }
}
