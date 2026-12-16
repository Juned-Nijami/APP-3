import FitStartCore
import SwiftUI

/// One drawing frame, scaled from its 512 x 512 canvas to fit the available space.
struct FrameShape: Shape {
    let source: Path

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 512
        let transform = CGAffineTransform(translationX: rect.midX - 256 * scale, y: rect.midY - 256 * scale)
            .scaledBy(x: scale, y: scale)
        return source.applying(transform)
    }
}

/// A single still frame of an exercise, for list rows.
struct ExerciseFrameView: View {
    let exercise: Exercise
    var frame = 0
    @Environment(AppContent.self) private var content

    var body: some View {
        let frames = content.frames(for: exercise)
        Group {
            if frames.indices.contains(frame) {
                FrameShape(source: frames[frame])
                    .fill(Color.accentColor.gradient, style: FillStyle(eoFill: true))
            } else {
                Image(systemName: "figure.stand")
                    .foregroundStyle(.tint)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// The exercise drawing, looping between its start and end pose with a short cross-fade.
struct ExerciseAnimationView: View {
    let exercise: Exercise
    var isPlaying = true

    @Environment(AppContent.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0

    /// Hold the start pose, pass through the middle, hold the end pose, and come back.
    static func sequence(frameCount: Int) -> [(frame: Int, milliseconds: Int)] {
        switch frameCount {
        case ...1: []
        case 2: [(0, 800), (1, 800)]
        default: [(0, 750), (1, 150), (frameCount - 1, 750), (1, 150)]
        }
    }

    var body: some View {
        let frames = content.frames(for: exercise)
        let sequence = Self.sequence(frameCount: frames.count)
        let current = sequence.isEmpty ? 0 : sequence[step % sequence.count].frame
        ZStack {
            if frames.isEmpty {
                Image(systemName: "figure.stand")
                    .font(.largeTitle)
                    .foregroundStyle(.tint)
            }
            ForEach(frames.indices, id: \.self) { index in
                FrameShape(source: frames[index])
                    .fill(Color.accentColor.gradient, style: FillStyle(eoFill: true))
                    .opacity(index == current ? 1 : 0)
            }
        }
        .animation(.easeInOut(duration: 0.12), value: current)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
        .task(id: isPlaying) {
            guard isPlaying, sequence.count > 1 else { return }
            while !Task.isCancelled {
                let hold = sequence[step % sequence.count].milliseconds * (reduceMotion ? 2 : 1)
                try? await Task.sleep(for: .milliseconds(hold))
                if Task.isCancelled { break }
                step += 1
            }
        }
    }
}
