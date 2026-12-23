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
        original.appearance.theme = .aurora
        original.appearance.accent = .auroraPurple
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

    func testV1ConfigBackwardCompatibility() throws {
        let v1JSON = """
        {
          "engineEnabled": true,
          "hapticsEnabled": false,
          "swipeThreshold": 0.18
        }
        """
        let decoded = try JSONDecoder().decode(NovaPadConfig.self, from: Data(v1JSON.utf8))
        XCTAssertEqual(decoded.hapticsEnabled, false)
        XCTAssertEqual(decoded.swipeThreshold, 0.18, accuracy: 0.001)
        XCTAssertEqual(decoded.appearance.theme, .darkGlass)
    }

    func testPresetApplication() {
        var cfg = NovaPadConfig.default
        XCTAssertTrue(PresetManager.apply(presetID: "cad-3d", to: &cfg))
        XCTAssertEqual(cfg.activePresetName, "CAD / 3D Studio")
        XCTAssertTrue(cfg.linearTuning.disableScrollAcceleration)
    }

    func testArchitectureInfoAndSystemMonitor() {
        let arch = ArchitectureInfo.current
        XCTAssertFalse(arch.architecture.isEmpty)
        let snap = SystemMonitor().sample()
        XCTAssertGreaterThan(snap.cpuCores, 0)
        XCTAssertGreaterThan(snap.ramTotalGB, 0)
    }
}
