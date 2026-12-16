import FitStartCore
import Foundation

/// Keeps a workout in progress when the app leaves the screen, so it can be resumed the same day.
/// One small file in the app's protected storage; removed when the workout ends.
enum ResumeStore {
    private struct Saved: Codable {
        let day: LocalDay
        let player: WorkoutPlayer
    }

    static var directory: URL? = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first

    private static var fileURL: URL? {
        directory?.appendingPathComponent("workout-in-progress.json")
    }

    static func save(_ player: WorkoutPlayer, day: LocalDay) {
        guard let url = fileURL, !player.isFinished, let data = try? JSONEncoder().encode(Saved(day: day, player: player)) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }

    /// The saved workout for this session and day, paused, or nil.
    static func load(sessionID: String, day: LocalDay) -> WorkoutPlayer? {
        guard let url = fileURL, let data = try? Data(contentsOf: url),
              let saved = try? JSONDecoder().decode(Saved.self, from: data),
              saved.day == day, saved.player.session.id == sessionID, !saved.player.isFinished else { return nil }
        var player = saved.player
        player.pause()
        return player
    }

    static func hasSaved(sessionID: String, day: LocalDay) -> Bool {
        load(sessionID: sessionID, day: day) != nil
    }

    static func clear() {
        guard let url = fileURL else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
