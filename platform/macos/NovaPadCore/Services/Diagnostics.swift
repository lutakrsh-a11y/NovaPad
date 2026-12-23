import Foundation
import ApplicationServices
import CMultitouchBridge

public struct DiagnosticsReport: Codable, Equatable, Sendable {
    public let appName: String
    public let version: String
    public let architecture: ArchitectureInfo
    public let macOSVersion: String
    public let modelIdentifier: String
    public let accessibilityTrusted: Bool
    public let multitouchFrameworkAvailable: Bool
    public let multitouchStatus: String
    public let trackpadState: TrackpadSystemState
    public let hardware: HardwareSnapshot
    public let configPath: String
    public let logPath: String

    public static func collect(
        version: String = "2.0.1",
        configURL: URL = ConfigStore.defaultConfigURL,
        monitor: SystemMonitor = SystemMonitor()
    ) -> DiagnosticsReport {
        let mtAvailable = nova_mt_is_available()
        let mtStatus = String(cString: nova_mt_last_status())
        let trusted = AXIsProcessTrusted()

        return DiagnosticsReport(
            appName: "NovaPad",
            version: version,
            architecture: .current,
            macOSVersion: ProcessInfo.processInfo.operatingSystemVersionString,
            modelIdentifier: sysctlString("hw.model") ?? "Unknown",
            accessibilityTrusted: trusted,
            multitouchFrameworkAvailable: mtAvailable,
            multitouchStatus: mtStatus,
            trackpadState: SystemTweaks.readCurrentState(),
            hardware: monitor.sample(),
            configPath: configURL.path,
            logPath: AppLogger.shared.logFileURL.path
        )
    }

    private static func sysctlString(_ name: String) -> String? {
        var size: Int = 0
        sysctlbyname(name, nil, &size, nil, 0)
        guard size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname(name, &buffer, &size, nil, 0)
        return String(cString: buffer)
    }
}
