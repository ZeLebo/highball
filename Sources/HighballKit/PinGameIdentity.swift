import Foundation

/// Pinned EXEs start in their own Mac app, including programs without a Steam app id.
enum PinGameIdentity {
    static func prepare(pin: Pin, bottle: Bottle, engine: InstalledEngine) throws -> URL? {
        guard engine.manifest.nativeGameIdentity == true, !engine.manifest.isNativeARM64,
              !LibraryIndex.isLauncherPin(pin) else { return nil }
        let fm = FileManager.default
        let executable = pin.executableURL(driveC: bottle.driveC).resolvingSymlinksInPath()
        guard fm.fileExists(atPath: executable.path) else { throw HighballError.missing(executable.path) }
        let root = bottle.url.appending(path: "highball-identities/pin-\(pin.id.uuidString)", directoryHint: .isDirectory)
        let app = root.appending(path: MacAppStub.appName(for: pin.name) + ".app", directoryHint: .isDirectory)
        let contents = app.appending(path: "Contents", directoryHint: .isDirectory)
        let macOS = contents.appending(path: "MacOS", directoryHint: .isDirectory)
        let plist = contents.appending(path: "Info.plist")
        let identifier = "app.highball.game.pin.\(pin.id.uuidString.lowercased())"
        if fm.fileExists(atPath: plist.path) {
            let old = try PropertyListSerialization.propertyList(from: Data(contentsOf: plist), format: nil) as? [String: Any]
            guard old?["CFBundleIdentifier"] as? String == identifier else { throw HighballError.invalid("Another application occupies \(app.path)") }
        }
        let unix = engine.engineDir.appending(path: "lib/wine/\(engine.manifest.unixLibDir)")
        let source = unix.appending(path: "wine")
        guard fm.isExecutableFile(atPath: source.path), fm.fileExists(atPath: unix.appending(path: "ntdll.so").path) else {
            throw HighballError.missing("The engine's Wine loader or ntdll.so")
        }
        try fm.createDirectory(at: macOS, withIntermediateDirectories: true)
        let loader = macOS.appending(path: "wine")
        if !fm.contentsEqual(atPath: loader.path, andPath: source.path) {
            if fm.fileExists(atPath: loader.path) { try fm.removeItem(at: loader) }
            try fm.copyItem(at: source, to: loader)
        }
        let ntdll = macOS.appending(path: "ntdll.so")
        let linked = try? fm.destinationOfSymbolicLink(atPath: ntdll.path)
        if linked != unix.appending(path: "ntdll.so").path {
            if linked != nil || fm.fileExists(atPath: ntdll.path) { try fm.removeItem(at: ntdll) }
            try fm.createSymbolicLink(at: ntdll, withDestinationURL: unix.appending(path: "ntdll.so"))
        }
        var info: [String: Any] = [
            "CFBundleExecutable": "wine", "CFBundleIdentifier": identifier,
            "CFBundleName": pin.name, "CFBundleDisplayName": pin.name,
            "CFBundlePackageType": "APPL", "CFBundleVersion": "1",
            "NSHighResolutionCapable": true, "LSSupportsGameMode": true,
            "LSApplicationCategoryType": "public.app-category.games",
            "NSMicrophoneUsageDescription": "This Windows game can use the microphone for voice chat."
        ]
        let resources = contents.appending(path: "Resources", directoryHint: .isDirectory)
        let icon = resources.appending(path: "GameIcon.icns")
        if !fm.fileExists(atPath: icon.path), let png = PEIcon.png(from: executable) {
            try fm.createDirectory(at: resources, withIntermediateDirectories: true)
            let input = root.appending(path: "icon.png")
            try png.write(to: input, options: .atomic)
            defer { try? fm.removeItem(at: input) }
            try MacAppStub.makeIcon(from: input, to: icon)
        }
        if fm.fileExists(atPath: icon.path) { info["CFBundleIconFile"] = icon.lastPathComponent }
        try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0).write(to: plist, options: .atomic)
        return loader
    }

    static func launcher() throws -> URL {
        let candidates = [HighballBundle.current?.appending(path: "Contents/Helpers/highball-game-launcher"),
                          Bundle.main.executableURL?.deletingLastPathComponent().appending(path: "highball-game-launcher")].compactMap { $0 }
        guard let found = candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) else {
            throw HighballError.missing("Highball's game launcher helper; reinstall the updated Highball app")
        }
        return found
    }
}
