import XCTest
@testable import HighballKit

final class PinArtworkTests: XCTestCase {
    func testCatalogueAndExplicitImagesKeepPinsAsPins() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "hb-pin-art-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        try Data(#"{"id":"game","title":"A Game","steam_appid":10,"status":"community"}"#.utf8).write(to: root.appending(path: "game.json"))
        let db = GameDB(directories: [root])
        var bottle = Bottle(url: root, settings: BottleSettings(name: "Copied from CrossOver", engineID: "e"))
        var pin = Pin(name: "A Game", path: "Game.exe")
        bottle.settings.pins = [pin]
        let first = try XCTUnwrap(LibraryIndex.build(bottles: [bottle], steamByBottle: [:], epicOwned: [], epicInstalls: [:], gameDB: db).first)
        XCTAssertEqual(first.source, .pin)
        XCTAssertEqual(first.artworkTall?.host, "shared.steamstatic.com")
        XCTAssertNil(first.steamAppID, "artwork metadata must not route Play through Steam")
        XCTAssertTrue(first.artworkTall?.path.hasSuffix("/10/library_600x900.jpg") == true)
        pin.artworkTall = URL(string: "https://images.example/custom.png")
        bottle.settings.pins = [pin]
        let second = try XCTUnwrap(LibraryIndex.build(bottles: [bottle], steamByBottle: [:], epicOwned: [], epicInstalls: [:], gameDB: db).first)
        XCTAssertEqual(second.artworkTall, pin.artworkTall)
        let decoded = try JSONDecoder().decode(Pin.self, from: JSONEncoder().encode(pin))
        XCTAssertEqual(decoded.artworkTall, pin.artworkTall)
    }
}
