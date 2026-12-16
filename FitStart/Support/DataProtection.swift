import Foundation

/// Keeps the app's stored data encrypted while the device is locked.
/// Files already open when the device locks stay usable, so a workout in progress can still be saved.
enum DataProtection {
    static func apply() {
        let files = FileManager.default
        guard let folder = try? files.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true) else { return }
        let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.completeUnlessOpen]
        try? files.setAttributes(protection, ofItemAtPath: folder.path)
        for name in (try? files.contentsOfDirectory(atPath: folder.path)) ?? [] {
            try? files.setAttributes(protection, ofItemAtPath: folder.appendingPathComponent(name).path)
        }
    }
}
