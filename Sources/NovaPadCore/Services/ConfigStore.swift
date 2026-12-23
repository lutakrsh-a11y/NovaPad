import Foundation

public final class ConfigStore {
    public let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public static var defaultConfigURL: URL {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return home
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("novapad", isDirectory: true)
            .appendingPathComponent("config.json", isDirectory: false)
    }

    public init(fileURL: URL = ConfigStore.defaultConfigURL) {
        self.fileURL = fileURL
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.encoder = enc
        self.decoder = JSONDecoder()
    }

    public func load() -> NovaPadConfig {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return .default
        }
        do {
            let data = try Data(contentsOf: fileURL)
            let config = try decoder.decode(NovaPadConfig.self, from: data)
            return config
        } catch {
            // Gracefully fall back to defaults if user JSON is corrupted
            return .default
        }
    }

    public func save(_ config: NovaPadConfig) throws {
        let dir = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let data = try encoder.encode(config)
        try data.write(to: fileURL, options: [.atomic])
    }

    public func jsonString(for config: NovaPadConfig) throws -> String {
        let data = try encoder.encode(config)
        return String(decoding: data, as: UTF8.self)
    }
}
