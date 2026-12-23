import Foundation

public struct TrackpadSystemState: Codable, Equatable, Sendable {
    public var tapToClick: Bool
    public var threeFingerDrag: Bool
    public var naturalScrolling: Bool
    public var hapticsEnabled: Bool
    public var trackingSpeed: Double

    public init(
        tapToClick: Bool = true,
        threeFingerDrag: Bool = false,
        naturalScrolling: Bool = true,
        hapticsEnabled: Bool = true,
        trackingSpeed: Double = 1.0
    ) {
        self.tapToClick = tapToClick
        self.threeFingerDrag = threeFingerDrag
        self.naturalScrolling = naturalScrolling
        self.hapticsEnabled = hapticsEnabled
        self.trackingSpeed = trackingSpeed
    }
}

public enum SystemTweaks {
    private static let trackpadDomain = "com.apple.AppleMultitouchTrackpad"
    private static let bluetoothTrackpadDomain = "com.apple.driver.AppleBluetoothMultitouch.trackpad"

    public static func readCurrentState() -> TrackpadSystemState {
        let tpDefaults = UserDefaults(suiteName: trackpadDomain)
        let globalDefaults = UserDefaults.standard

        let tapToClick = tpDefaults?.object(forKey: "Clicking") as? Bool ?? true
        let threeFingerDrag = tpDefaults?.object(forKey: "TrackpadThreeFingerDrag") as? Bool ?? false
        let hapticsEnabled = tpDefaults?.object(forKey: "ActuateDetents") as? Bool ?? true
        let naturalScrolling = globalDefaults.object(forKey: "com.apple.swipescrolldirection") as? Bool ?? true
        let trackingSpeed = globalDefaults.object(forKey: "com.apple.trackpad.scaling") as? Double ?? 1.0

        return TrackpadSystemState(
            tapToClick: tapToClick,
            threeFingerDrag: threeFingerDrag,
            naturalScrolling: naturalScrolling,
            hapticsEnabled: hapticsEnabled,
            trackingSpeed: trackingSpeed
        )
    }

    @discardableResult
    public static func setTapToClick(_ enabled: Bool) -> Bool {
        let val = enabled ? "true" : "false"
        return runDefaultsWrite(domain: trackpadDomain, key: "Clicking", type: "-bool", value: val) &&
            runDefaultsWrite(domain: bluetoothTrackpadDomain, key: "Clicking", type: "-bool", value: val) &&
            runDefaultsWrite(domain: "-currentHost", extraArgs: ["write", "-globalDomain", "com.apple.mouse.tapBehavior", "-int", enabled ? "1" : "0"])
    }

    @discardableResult
    public static func setThreeFingerDrag(_ enabled: Bool) -> Bool {
        let val = enabled ? "true" : "false"
        return runDefaultsWrite(domain: trackpadDomain, key: "TrackpadThreeFingerDrag", type: "-bool", value: val) &&
            runDefaultsWrite(domain: bluetoothTrackpadDomain, key: "TrackpadThreeFingerDrag", type: "-bool", value: val) &&
            notifyPreferencesChanged()
    }

    @discardableResult
    public static func setNaturalScrolling(_ enabled: Bool) -> Bool {
        let val = enabled ? "true" : "false"
        return runDefaultsWrite(domain: "-g", key: "com.apple.swipescrolldirection", type: "-bool", value: val)
    }

    @discardableResult
    public static func setHaptics(_ enabled: Bool) -> Bool {
        let val = enabled ? "1" : "0"
        return runDefaultsWrite(domain: trackpadDomain, key: "ActuateDetents", type: "-int", value: val)
    }

    @discardableResult
    public static func setTrackingSpeed(_ speed: Double) -> Bool {
        let clamped = max(0.0, min(3.0, speed))
        return runDefaultsWrite(
            domain: "-g",
            key: "com.apple.trackpad.scaling",
            type: "-float",
            value: String(format: "%.2f", clamped)
        )
    }

    private static func runDefaultsWrite(domain: String, key: String, type: String, value: String) -> Bool {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        proc.arguments = ["write", domain, key, type, value]
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return false
        }
    }

    private static func runDefaultsWrite(domain: String, extraArgs: [String]) -> Bool {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        proc.arguments = [domain] + extraArgs
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return false
        }
    }

    private static func notifyPreferencesChanged() -> Bool {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings")
        proc.arguments = ["-u"]
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return true
        }
    }
}
