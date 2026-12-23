import XCTest
@testable import NovaPadCore

final class ConfigStoreTests: XCTestCase {
    func testConfigRoundTripPersistence() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("novapad-tests-\(UUID().uuidString)", isDirectory: true)
        let configURL = tmpDir.appendingPathComponent("config.json")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        let store = ConfigStore(fileURL: configURL)
        var original = NovaPadConfig.default
        original.edgeSliders.leftTarget = .volume
        original.edgeSliders.rightTarget = .brightness
        original.linearTuning.reverseVerticalScroll = true
        original.linearTuning.scrollMultiplier = 1.75
        original.middleClickDrag.middleClickFingers = 4

        try store.save(original)
        let loaded = store.load()

        XCTAssertEqual(loaded, original)
    }

    func testCorruptedConfigFallsBackToDefault() throws {
        let tmpDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("novapad-corrupt-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmpDir, withIntermediateDirectories: true)
        let configURL = tmpDir.appendingPathComponent("config.json")
        defer { try? FileManager.default.removeItem(at: tmpDir) }

        try Data("{ invalid json !!!".utf8).write(to: configURL)

        let store = ConfigStore(fileURL: configURL)
        XCTAssertEqual(store.load(), .default)
    }

    func testArchitectureInfoIsPopulated() {
        let arch = ArchitectureInfo.current
        XCTAssertFalse(arch.architecture.isEmpty)
        XCTAssertFalse(arch.friendlyName.isEmpty)
    }
}
