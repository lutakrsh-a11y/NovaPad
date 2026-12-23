import Foundation

public struct NovaLogEntry: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public let timestamp: String
    public let level: String
    public let message: String

    public init(id: UUID = UUID(), timestamp: String, level: String, message: String) {
        self.id = id
        self.timestamp = timestamp
        self.level = level
        self.message = message
    }
}

public final class AppLogger {
    public static let shared = AppLogger()

    private let queue = DispatchQueue(label: "com.novapad.logger")
    private var ring: [NovaLogEntry] = []
    private let maxEntries = 200
    private let formatter: ISO8601DateFormatter

    public let logFileURL: URL

    private init() {
        let dir = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".config", isDirectory: true)
            .appendingPathComponent("novapad", isDirectory: true)
        self.logFileURL = dir.appendingPathComponent("novapad.log", isDirectory: false)
        self.formatter = ISO8601DateFormatter()
        self.formatter.formatOptions = [.withInternetDateTime]
    }

    public func log(_ message: String, level: String = "INFO") {
        let ts = formatter.string(from: Date())
        let entry = NovaLogEntry(timestamp: ts, level: level, message: message)
        queue.async { [weak self] in
            guard let self = self else { return }
            self.ring.append(entry)
            if self.ring.count > self.maxEntries {
                self.ring.removeFirst(self.ring.count - self.maxEntries)
            }
            self.appendToDisk("[\(ts)] [\(level)] \(message)\n")
        }
    }

    public func recentEntries() -> [NovaLogEntry] {
        queue.sync { ring }
    }

    public func clear() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.ring.removeAll()
            try? FileManager.default.removeItem(at: self.logFileURL)
        }
    }

    private func appendToDisk(_ line: String) {
        let dir = logFileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        guard let data = line.data(using: .utf8) else { return }
        if FileManager.default.fileExists(atPath: logFileURL.path) {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: logFileURL.path),
               let size = attrs[.size] as? UInt64, size > 1_048_576 {
                // Keep log file bounded below 1 MB
                try? data.write(to: logFileURL, options: [.atomic])
                return
            }
            if let handle = try? FileHandle(forWritingTo: logFileURL) {
                defer { try? handle.close() }
                _ = try? handle.seekToEnd()
                try? handle.write(contentsOf: data)
            }
        } else {
            try? data.write(to: logFileURL, options: [.atomic])
        }
    }
}
