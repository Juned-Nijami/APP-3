import FitStartCore
import MuscleMap
import SwiftUI

/// Front and back body figures with the worked muscles filled in: primary muscles in the accent
/// colour, secondary ones lighter. Decorative; the same muscles are listed as text next to it.
struct BodyMapView: View {
    let primary: [FitStartCore.Muscle]
    let secondary: [FitStartCore.Muscle]

    @AppStorage(SettingsKeys.bodyFigure) private var figure = BodyFigure.male.rawValue

    var body: some View {
        let gender: BodyGender = figure == BodyFigure.female.rawValue ? .female : .male
        HStack(spacing: Theme.Spacing.l) {
            ForEach([BodySide.front, BodySide.back], id: \.self) { side in
                BodyView(gender: gender, side: side)
                    .highlight(Self.mapped(secondary), color: .accentColor, opacity: 0.35)
                    .highlight(Self.mapped(primary), color: .accentColor, opacity: 1)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 240)
        .accessibilityHidden(true)
    }

    /// Our muscle names onto the figure's regions. Abductors have no region of their own.
    static func mapped(_ muscles: [FitStartCore.Muscle]) -> [MuscleMap.Muscle] {
        var result: [MuscleMap.Muscle] = []
        for muscle in muscles {
            switch muscle {
            case .quadriceps: result.append(.quadriceps)
            case .hamstrings: result.append(.hamstring)
            case .glutes, .abductors: result.append(.gluteal)
            case .calves: result.append(.calves)
            case .hipFlexors: result.append(.hipFlexors)
            case .adductors: result.append(.adductors)
            case .abs: result.append(.abs)
            case .obliques: result.append(.obliques)
            case .lowerBack: result.append(.lowerBack)
            case .upperBack: result.append(contentsOf: [.upperBack, .trapezius])
            case .chest: result.append(.chest)
            case .shoulders: result.append(.deltoids)
            case .biceps: result.append(.biceps)
            case .triceps: result.append(.triceps)
            case .forearms: result.append(.forearm)
            case .neck: result.append(.neck)
            }
        }
        return result
    }
}

enum BodyFigure: String {
    case male, female
}
