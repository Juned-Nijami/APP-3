import FitStartCore
import Observation
import SwiftUI

/// Bundled, read-only content: the exercise catalogue and its drawings.
@Observable
final class AppContent {
    let catalog: ExerciseCatalog?
    let loadError: String?

    @ObservationIgnored private var frameCache: [String: [Path]] = [:]
    @ObservationIgnored private var planCache: (data: Data, plan: Plan)?
    @ObservationIgnored private let bundle: Bundle

    init(bundle: Bundle = .main) {
        self.bundle = bundle
        guard let url = bundle.url(forResource: "exercises", withExtension: "json") else {
            catalog = nil
            loadError = "exercises.json is missing from the app bundle."
            return
        }
        do {
            catalog = try ExerciseCatalog.load(from: Data(contentsOf: url))
            loadError = nil
        } catch {
            catalog = nil
            loadError = String(describing: error)
        }
    }

    /// Decodes a stored plan once and reuses it until the stored data changes.
    func plan(from data: Data) -> Plan? {
        if let planCache, planCache.data == data { return planCache.plan }
        guard let plan = try? JSONDecoder().decode(Plan.self, from: data) else { return nil }
        planCache = (data, plan)
        return plan
    }

    func exercise(id: String) -> Exercise? {
        catalog?.exercise(id: id)
    }

    /// The drawing frames of an exercise on a 512 x 512 canvas, parsed once and cached.
    func frames(for exercise: Exercise) -> [Path] {
        let asset = exercise.illustration.asset
        if let cached = frameCache[asset] { return cached }
        let url = bundle.url(forResource: asset, withExtension: "txt")
            ?? bundle.url(forResource: asset, withExtension: "txt", subdirectory: "art")
        var frames: [Path] = []
        if let url, let text = try? String(contentsOf: url, encoding: .utf8) {
            for line in text.split(separator: "\n") where !line.isEmpty {
                if let commands = try? SVGPath.parse(String(line)) {
                    frames.append(Path(commands: commands))
                }
            }
        }
        frameCache[asset] = frames
        return frames
    }
}

extension Path {
    init(commands: [PathCommand]) {
        self.init()
        for command in commands {
            switch command {
            case let .move(x, y):
                move(to: CGPoint(x: x, y: y))
            case let .line(x, y):
                addLine(to: CGPoint(x: x, y: y))
            case let .quad(cx, cy, x, y):
                addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: cx, y: cy))
            case let .cubic(c1x, c1y, c2x, c2y, x, y):
                addCurve(to: CGPoint(x: x, y: y), control1: CGPoint(x: c1x, y: c1y), control2: CGPoint(x: c2x, y: c2y))
            case .close:
                closeSubpath()
            }
        }
    }
}
