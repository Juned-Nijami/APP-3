import FitStartCore
import SwiftUI

extension Goal {
    var titleKey: LocalizedStringKey {
        switch self {
        case .strength: "goal.strength.title"
        case .moveMore: "goal.moveMore.title"
        case .mobility: "goal.mobility.title"
        case .general: "goal.general.title"
        }
    }

    var detailKey: LocalizedStringKey {
        switch self {
        case .strength: "goal.strength.detail"
        case .moveMore: "goal.moveMore.detail"
        case .mobility: "goal.mobility.detail"
        case .general: "goal.general.detail"
        }
    }

    var symbol: String {
        switch self {
        case .strength: "figure.strengthtraining.functional"
        case .moveMore: "figure.walk"
        case .mobility: "figure.flexibility"
        case .general: "figure.mixed.cardio"
        }
    }
}

extension SessionFocus {
    var titleKey: LocalizedStringKey {
        switch self {
        case .fullBody: "focus.fullBody"
        case .lower: "focus.lower"
        case .upperCore: "focus.upperCore"
        }
    }

    var symbol: String {
        switch self {
        case .fullBody: "figure.arms.open"
        case .lower: "figure.step.training"
        case .upperCore: "figure.core.training"
        }
    }
}

extension ExerciseRole {
    var titleKey: LocalizedStringKey {
        switch self {
        case .warmup: "role.warmup"
        case .work: "role.work"
        case .cooldown: "role.cooldown"
        }
    }
}

extension Muscle {
    var localizedName: String {
        String(localized: String.LocalizationValue("muscle." + rawValue))
    }
}

extension Array where Element == Muscle {
    /// "Quadriceps, glutes and calves" in the user's language.
    var localizedList: String {
        ListFormatter.localizedString(byJoining: map(\.localizedName))
    }
}

extension Locale {
    var contentLanguage: String {
        language.languageCode?.identifier ?? "en"
    }
}

extension Exercise {
    func displayName(_ locale: Locale) -> String {
        name.resolve(locale.contentLanguage) ?? id
    }

    func steps(_ locale: Locale) -> [String] {
        instructions.resolve(locale.contentLanguage) ?? []
    }
}

extension View {
    /// Liquid Glass where the system has it, a material panel elsewhere.
    @ViewBuilder
    func glassPanel(cornerRadius: CGFloat = 28) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(.regularMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        }
    }
}
