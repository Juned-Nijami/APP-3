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

extension QuickPreset {
    var titleKey: LocalizedStringKey {
        switch id {
        case "wake": "play.preset.wake"
        case "core": "play.preset.core"
        case "legs": "play.preset.legs"
        case "strong": "play.preset.strong"
        case "max": "play.preset.max"
        default: "play.preset.full"
        }
    }
}

extension ExerciseCategory {
    var titleKey: LocalizedStringKey {
        switch self {
        case .lower: "category.lower"
        case .upper: "category.upper"
        case .core: "category.core"
        case .cardio: "category.cardio"
        case .mobility: "category.mobility"
        }
    }

    var color: Color {
        switch self {
        case .lower: Palette.violet
        case .upper: Palette.orange
        case .core: Palette.pink
        case .cardio: Palette.blue
        case .mobility: Palette.green
        }
    }
}

extension Achievement {
    var titleKey: LocalizedStringKey {
        switch self {
        case .firstWorkout: "badge.firstWorkout"
        case .workouts10: "badge.workouts10"
        case .workouts25: "badge.workouts25"
        case .workouts50: "badge.workouts50"
        case .workouts100: "badge.workouts100"
        case .streak3: "badge.streak3"
        case .streak7: "badge.streak7"
        case .streak14: "badge.streak14"
        case .streak30: "badge.streak30"
        case .minutes60: "badge.minutes60"
        case .minutes300: "badge.minutes300"
        case .minutes1000: "badge.minutes1000"
        case .perfectWeek: "badge.perfectWeek"
        case .perfectWeeks4: "badge.perfectWeeks4"
        case .planDone: "badge.planDone"
        case .quick5: "badge.quick5"
        }
    }

    var symbol: String {
        switch kind {
        case .workouts: "medal.fill"
        case .streak: "flame.fill"
        case .minutes: "stopwatch.fill"
        case .perfectWeeks: "checkmark.seal.fill"
        case .plans: "trophy.fill"
        case .quickWorkouts: "bolt.fill"
        }
    }

    var color: Color {
        switch kind {
        case .workouts: Palette.blue
        case .streak: Palette.orange
        case .minutes: Palette.teal
        case .perfectWeeks: Palette.green
        case .plans: Palette.gold
        case .quickWorkouts: Palette.violet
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

/// The app's own muscle type, under a name that cannot be confused with the body figure
/// library's `Muscle`. (The package also has an enum called `FitStartCore`, so writing
/// `FitStartCore.Muscle` does not reach the type.)
typealias CoreMuscle = Muscle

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
