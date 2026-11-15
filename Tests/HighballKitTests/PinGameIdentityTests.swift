import XCTest
@testable import HighballKit

final class PinGameIdentityTests: XCTestCase {
    private func fixture() throws -> (URL, InstalledEngine, Bottle, Pin) {
        let root = FileManager.default.temporaryDirectory.appending(path: "hb-pin-identity-\(UUID().uuidString)")
        let manifest = try JSONDecoder().decode(EngineManifest.self, from: Data("""
        {"id":"fixture","displayName":"Fixture","arch":"x86_64","minMacOS":"14.0","nativeGameIdentity":true,"components":{}}
        """.utf8))
        let engine = InstalledEngine(manifest: manifest, root: root.appending(path: "engine"))
        let unix = engine.engineDir.appending(path: "lib/wine/x86_64-unix")
        try FileManager.default.createDirectory(at: unix, withIntermediateDirectories: true)
        try Data("#!/bin/sh\nexit 0\n".utf8).write(to: unix.appending(path: "wine"))
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: unix.appending(path: "wine").path)
        try Data("fixture".utf8).write(to: unix.appending(path: "ntdll.so"))
        let bottle = Bottle(url: root.appending(path: "prefix"), settings: BottleSettings(name: "Game", engineID: "fixture"))
        try FileManager.default.createDirectory(at: bottle.driveC, withIntermediateDirectories: true)
        try Data("fixture".utf8).write(to: bottle.driveC.appending(path: "Game.exe"))
        return (root, engine, bottle, Pin(name: "A / Game", path: "Game.exe"))
    }

    func testPinsWithoutSteamGetAStableNamedAppAndCurrentEngine() throws {
        let (root, engine, bottle, pin) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let loader = try XCTUnwrap(PinGameIdentity.prepare(pin: pin, bottle: bottle, engine: engine))
        XCTAssertTrue(loader.path.contains("pin-\(pin.id.uuidString)/A Game.app/Contents/MacOS/wine"))
        let plist = loader.deletingLastPathComponent().deletingLastPathComponent().appending(path: "Info.plist")
        let info = try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: plist), format: nil) as? [String: Any])
        XCTAssertEqual(info["CFBundleName"] as? String, pin.name)
        XCTAssertEqual(info["CFBundleIdentifier"] as? String, "app.highball.game.pin.\(pin.id.uuidString.lowercased())")
        XCTAssertEqual(try FileManager.default.destinationOfSymbolicLink(atPath: loader.deletingLastPathComponent().appending(path: "ntdll.so").path), engine.engineDir.appending(path: "lib/wine/x86_64-unix/ntdll.so").path)
        XCTAssertEqual(try PinGameIdentity.prepare(pin: pin, bottle: bottle, engine: engine), loader)
    }

    func testForeignBundlesAreNotOverwrittenAndLaunchersAreExcluded() throws {
        let (root, engine, bottle, pin) = try fixture()
        defer { try? FileManager.default.removeItem(at: root) }
        let loader = try XCTUnwrap(PinGameIdentity.prepare(pin: pin, bottle: bottle, engine: engine))
        let plist = loader.deletingLastPathComponent().deletingLastPathComponent().appending(path: "Info.plist")
        try PropertyListSerialization.data(fromPropertyList: ["CFBundleIdentifier":"foreign"], format: .xml, options: 0).write(to: plist)
        XCTAssertThrowsError(try PinGameIdentity.prepare(pin: pin, bottle: bottle, engine: engine))
        XCTAssertNil(try PinGameIdentity.prepare(pin: Pin(name: "Steam", path: "steam.exe"), bottle: bottle, engine: engine))
    }

    func testBundledCLIFindsItsOwnAppRatherThanAnotherInstallation() {
        let app = URL(fileURLWithPath: "/Applications/Highball.app")
        XCTAssertEqual(HighballBundle.containing(app.appending(path: "Contents/Helpers/highball"))?.path, app.path)
        XCTAssertEqual(HighballBundle.containing(app.appending(path: "Contents/MacOS/Highball"))?.path, app.path)
        XCTAssertNil(HighballBundle.containing(URL(fileURLWithPath: "/tmp/highball")))
    }
}
