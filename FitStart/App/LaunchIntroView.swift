import FitStartCore
import SwiftUI

/// A three-second opening: a white line figure doing a squat inside a ring that draws itself,
/// on deep navy. Tap to skip. With Reduce Motion on, a still figure shows briefly instead.
struct LaunchIntroView: View {
    let onFinished: () -> Void

    @Environment(AppContent.self) private var content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ring: CGFloat = 0
    @State private var frame = 0
    @State private var visible = true

    static let duration: Double = 3
    private static let navy = Color(red: 0.04, green: 0.08, blue: 0.19)

    var body: some View {
        let frames = content.catalog?.exercise(id: "bodyweight_squat").map(content.frames(for:)) ?? []
        ZStack {
            Self.navy.ignoresSafeArea()
            RadialGradient(colors: [Color(hex: 0x2563EB).opacity(0.5), .clear], center: .top, startRadius: 0, endRadius: 520)
                .ignoresSafeArea()
            RadialGradient(colors: [Color(hex: 0xD97757).opacity(0.3), .clear], center: .bottomTrailing, startRadius: 0, endRadius: 480)
                .ignoresSafeArea()
            VStack(spacing: Theme.Spacing.xl) {
                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.12), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: ring)
                        .stroke(
                            AngularGradient(colors: [Color(hex: 0x38BDF8), Color(hex: 0x5EEA8A), Color(hex: 0xFFD45E), Color(hex: 0xFF7AA2), Color(hex: 0x38BDF8)], center: .center),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                    ForEach(frames.indices, id: \.self) { index in
                        FrameShape(source: frames[index])
                            .fill(.white, style: FillStyle(eoFill: true))
                            .padding(36)
                            .opacity(index == frame ? 1 : 0)
                    }
                }
                .frame(width: 220, height: 220)
                Text("onboarding.welcome.message")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, Theme.Spacing.xl)
            }
        }
        .opacity(visible ? 1 : 0)
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityHidden(true)
        .task { await run(frameCount: frames.count) }
    }

    private func run(frameCount: Int) async {
        if reduceMotion {
            ring = 1
            frame = frameCount > 2 ? frameCount - 1 : 0
            try? await Task.sleep(for: .seconds(1))
            finish()
            return
        }
        withAnimation(.easeInOut(duration: Self.duration * 0.8)) { ring = 1 }
        // Down and up twice: start, middle, bottom, middle, start ...
        let poses = frameCount >= 3 ? [0, 1, 2, 1, 0, 1, 2, 1, 0] : [0]
        let step = (Self.duration - 0.4) / Double(poses.count)
        for pose in poses {
            withAnimation(.easeInOut(duration: 0.12)) { frame = pose }
            try? await Task.sleep(for: .seconds(step))
            if Task.isCancelled || !visible { return }
        }
        finish()
    }

    private func finish() {
        guard visible else { return }
        withAnimation(.easeOut(duration: 0.4)) { visible = false }
        Task {
            try? await Task.sleep(for: .seconds(0.4))
            onFinished()
        }
    }
}
