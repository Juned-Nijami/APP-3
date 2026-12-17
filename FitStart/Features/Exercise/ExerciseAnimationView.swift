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
                ExerciseDrawing(source: frames[frame], color: Palette.ink)
            } else {
                Image(systemName: "figure.stand")
                    .foregroundStyle(Palette.ink)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// One pose of an exercise: the drawing filled and lightly outlined in the same colour, so the
/// thin lines stay clear at small sizes.
struct ExerciseDrawing: View {
    let source: Path
    let color: Color

    var body: some View {
        FrameShape(source: source)
            .fill(color, style: FillStyle(eoFill: true))
            .overlay {
                FrameShape(source: source)
                    .stroke(color, style: StrokeStyle(lineWidth: 0.9, lineJoin: .round))
            }
    }
}

/// The exercise drawing, looping between its start and end pose. Each pose melts into the next
/// with a slow cross-fade, which reads as one smooth movement.
struct ExerciseAnimationView: View {
    let exercise: Exercise
    var isPlaying = true
    /// The drawing's colour; dark ink (white in dark mode) when not set.
    var color: Color?

    @Environment(AppContent.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0

    /// Hold the start pose, pass through the middle, hold the end pose, and come back.
    static func sequence(frameCount: Int) -> [(frame: Int, milliseconds: Int)] {
        switch frameCount {
        case ...1: []
        case 2: [(0, 900), (1, 900)]
        default: [(0, 800), (1, 260), (frameCount - 1, 800), (1, 260)]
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
                    .foregroundStyle(color ?? Palette.ink)
            }
            ForEach(frames.indices, id: \.self) { index in
                ExerciseDrawing(source: frames[index], color: color ?? Palette.ink)
                    .opacity(index == current ? 1 : 0)
            }
        }
        .drawingGroup()
        .animation(.easeInOut(duration: reduceMotion ? 0.15 : 0.32), value: current)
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
