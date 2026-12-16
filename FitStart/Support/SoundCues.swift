import AVFoundation

/// Short tones bundled with the app (generated for this project, no third-party audio).
/// They mix with the user's music and follow the silent switch.
@MainActor
final class SoundCues {
    enum Cue: String, CaseIterable {
        case tick, go, rest, done
    }

    static let shared = SoundCues()

    private var players: [Cue: AVAudioPlayer] = [:]

    private init() {}

    func prepare() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        for cue in Cue.allCases where players[cue] == nil {
            let name = "cue-\(cue.rawValue)"
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav")
                ?? Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds") else { continue }
            let player = try? AVAudioPlayer(contentsOf: url)
            player?.prepareToPlay()
            players[cue] = player
        }
    }

    func play(_ cue: Cue) {
        guard let player = players[cue] else { return }
        player.currentTime = 0
        player.play()
    }
}
