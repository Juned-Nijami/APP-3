import FitStartCore
import SwiftUI
import UIKit

/// The app's colours. Each area has its own colour, shown as a bold coloured symbol on a plain
/// card, in the style of the Health app. Every colour has a lighter version for dark mode.
enum Palette {
    static let pink = Color(light: 0xE11D5C, dark: 0xFF6B92)
    static let violet = Color(light: 0x6A4DFF, dark: 0x9D8BFF)
    /// Warm coral, the second brand colour next to ocean blue (#D97757, a shade deeper in light
    /// mode so symbols keep 3:1 contrast on white).
    static let orange = Color(light: 0xC4603F, dark: 0xE38B6B)
    static let coral = Color(hex: 0xD97757)
    static let blue = Color(light: 0x2563EB, dark: 0x6AA5FF)
    static let green = Color(light: 0x15803D, dark: 0x4ADE80)
    static let gold = Color(light: 0xB87400, dark: 0xFFC94D)
    static let teal = Color(light: 0x0F8A88, dark: 0x2DD4BF)

    /// Ocean blue to turquoise, matching the app icon. Main buttons and charts.
    /// Both ends keep white text readable (contrast above 4.5:1).
    /// Exercise drawings: deep navy ink on light backgrounds, near-white in dark mode.
    static let ink = Color(light: 0x14224D, dark: 0xEEF3FF)

    /// The four ring colours of the app icon: blue, green, yellow, pink.
    static let ring = LinearGradient(
        colors: [Color(hex: 0x2563EB), Color(hex: 0x16A34A), Color(hex: 0xF59E0B), Color(hex: 0xE11D5C)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let brand = LinearGradient(
        colors: [Color(hex: 0x2563EB), Color(hex: 0x0E7490)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Goal {
    var color: Color {
        switch self {
        case .strength: Palette.pink
        case .moveMore: Palette.blue
        case .mobility: Palette.green
        case .general: Palette.violet
        }
    }
}

extension SessionFocus {
    var color: Color {
        switch self {
        case .fullBody: Palette.pink
        case .lower: Palette.violet
        case .upperCore: Palette.orange
        }
    }
}

/// A bold coloured SF Symbol with no background, as in the Health app. Symbols that have their
/// own colours (flame, trophy, crown) use them. Grows with Dynamic Type.
struct IconBadge: View {
    let symbol: String
    let color: Color
    @ScaledMetric private var size: CGFloat

    init(_ symbol: String, color: Color, size: CGFloat = 32) {
        self.symbol = symbol
        self.color = color
        _size = ScaledMetric(wrappedValue: size, relativeTo: .body)
    }

    var body: some View {
        Image(systemName: symbol)
            .symbolRenderingMode(.multicolor)
            .font(.system(size: size * 0.74, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// A list row title with a coloured badge, for settings-style rows.
struct RowLabel: View {
    let title: LocalizedStringKey
    let symbol: String
    let color: Color

    init(_ title: LocalizedStringKey, symbol: String, color: Color) {
        self.title = title
        self.symbol = symbol
        self.color = color
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(.primary)
        } icon: {
            IconBadge(symbol, color: color, size: 30)
        }
    }
}

/// One number with its symbol and caption, on a plain rounded card.
struct StatTile: View {
    let title: LocalizedStringKey
    let value: Int
    let symbol: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            IconBadge(symbol, color: color, size: 34)
            Text(value, format: .number)
                .font(.title.bold())
                .monospacedDigit()
                .foregroundStyle(.primary)
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value, format: .number))
    }
}

/// Tiles side by side, wrapping on narrow screens and large text sizes.
struct StatGrid<Content: View>: View {
    var minimum: CGFloat = 150
    @ViewBuilder let content: () -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: minimum), spacing: 12)], spacing: 12) {
            content()
        }
        .listRowBackground(Color.clear)
        .listRowInsets(EdgeInsets())
    }
}

/// The main call to action: white text on the ocean gradient.
struct VividButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.vertical, 15)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(Palette.brand, in: Capsule())
            .shadow(color: Color(hex: 0x2563EB).opacity(isEnabled ? 0.3 : 0), radius: 10, y: 4)
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == VividButtonStyle {
    static var vivid: VividButtonStyle { VividButtonStyle() }
}

/// The call to action on a coloured card: blue text on white.
struct OnCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(hex: 0x1D4ED8))
            .padding(.vertical, 15)
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

extension ButtonStyle where Self == OnCardButtonStyle {
    static var onCard: OnCardButtonStyle { OnCardButtonStyle() }
}

extension View {
    /// A plain rounded card, for screens that are not lists.
    func card(padding: CGFloat = Theme.Spacing.l) -> some View {
        self
            .padding(padding)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: Theme.Radius.tile, style: .continuous))
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    /// A colour that switches with light and dark mode.
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}
