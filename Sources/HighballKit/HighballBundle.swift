import Foundation

/// The GUI and its bundled CLI share the same helpers and resources.
enum HighballBundle {
    static func containing(_ executable: URL) -> URL? {
        let directory = executable.deletingLastPathComponent()
        let contents = directory.deletingLastPathComponent()
        let app = contents.deletingLastPathComponent()
        guard ["MacOS", "Helpers"].contains(directory.lastPathComponent),
              contents.lastPathComponent == "Contents", app.pathExtension == "app" else { return nil }
        return app
    }

    static var current: URL? {
        if Bundle.main.bundleURL.pathExtension == "app" { return Bundle.main.bundleURL }
        return Bundle.main.executableURL.flatMap(containing)
    }
}
