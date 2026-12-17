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
    private let synthesizer = AVSpeechSynthesizer()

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

    /// Says a short line with the device's built-in voice. Works offline.
    func speak(_ text: String, language: String) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
            ?? AVSpeechSynthesisVoice(language: language.hasPrefix("ar") ? "ar-001" : "en-US")
        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
    }
}
