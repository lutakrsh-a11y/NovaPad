import AppKit
import ApplicationServices
import Combine
import Foundation
import NovaPadCore
import SwiftUI
import UniformTypeIdentifiers

final class NovaPadViewModel: ObservableObject, MultitouchEngineDelegate {
    @Published var config: NovaPadConfig
    @Published var systemState: TrackpadSystemState
    @Published var diagnostics: DiagnosticsReport
    @Published var hardware: HardwareSnapshot
    @Published var engineRunning: Bool = false
    @Published var engineStatus: String = "Idle"
    @Published var lastEventLabel: String = "Touch trackpad to test live radar"
    @Published var liveContacts: [TouchContact] = []
    @Published var logs: [NovaLogEntry] = []
    @Published var statusBanner: String?
    @Published var launchAtLogin: Bool = LaunchAtLogin.isEnabled

    private let store = ConfigStore()
    private let engine = MultitouchEngine.shared
    private let monitor = SystemMonitor()
    private let executor = ActionExecutor()
    private var clearTimer: Timer?
    private var telemetryTimer: Timer?

    init() {
        let loaded = store.load()
        self.config = loaded
        self.systemState = SystemTweaks.readCurrentState()
        self.hardware = monitor.sample()
        self.diagnostics = DiagnosticsReport.collect(version: novaPadVersion, monitor: monitor)
        self.engine.delegate = self
        self.engine.updateConfig(loaded)

        AppLogger.shared.log("NovaPad v\(novaPadVersion) launched on \(ArchitectureInfo.current.friendlyName)")

        if loaded.engineEnabled {
            self.engineRunning = self.engine.start()
            self.engineStatus = self.engine.lastStatus
        }

        self.logs = AppLogger.shared.recentEntries()
        startTelemetryTimer()
    }

    deinit {
        telemetryTimer?.invalidate()
        clearTimer?.invalidate()
    }

    private func startTelemetryTimer() {
        telemetryTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.hardware = self.monitor.sample()
            self.logs = AppLogger.shared.recentEntries().reversed()
        }
    }

    func saveAndApply() {
        do {
            try store.save(config)
        } catch {
            let msg = "Config save failed: \(error.localizedDescription)"
            engineStatus = msg
            AppLogger.shared.log(msg, level: "ERROR")
        }
        engine.updateConfig(config)
        if config.engineEnabled && !engineRunning {
            engineRunning = engine.start()
        } else if !config.engineEnabled && engineRunning {
            engine.stop()
            engineRunning = false
        }
        engineStatus = engine.lastStatus
    }

    func toggleEngine() {
        config.engineEnabled.toggle()
        saveAndApply()
    }

    func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        AppLogger.shared.log("Opened Accessibility permission prompt")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            self.refreshDiagnostics()
        }
    }

    func refreshDiagnostics() {
        hardware = monitor.sample()
        diagnostics = DiagnosticsReport.collect(version: novaPadVersion, monitor: monitor)
        systemState = SystemTweaks.readCurrentState()
        logs = AppLogger.shared.recentEntries().reversed()
    }

    func runActionNow(_ action: GestureAction) {
        AppLogger.shared.log("Manual action triggered: \(action.displayName)")
        executor.execute(action: action, config: config)
        showBanner("Executed: \(action.displayName)")
    }

    func applyPreset(id: String) {
        if PresetManager.apply(presetID: id, to: &config) {
            saveAndApply()
            AppLogger.shared.log("Applied preset: \(config.activePresetName)")
            showBanner("Applied preset: \(config.activePresetName)")
        }
    }

    func setTapToClick(_ enabled: Bool) {
        SystemTweaks.setTapToClick(enabled)
        systemState.tapToClick = enabled
        AppLogger.shared.log("System tweak Tap to Click -> \(enabled)")
    }

    func setThreeFingerDrag(_ enabled: Bool) {
        SystemTweaks.setThreeFingerDrag(enabled)
        systemState.threeFingerDrag = enabled
        AppLogger.shared.log("System tweak 3-Finger Drag -> \(enabled)")
    }

    func setNaturalScrolling(_ enabled: Bool) {
        SystemTweaks.setNaturalScrolling(enabled)
        systemState.naturalScrolling = enabled
        AppLogger.shared.log("System tweak Natural Scrolling -> \(enabled)")
    }

    func setSystemHaptics(_ enabled: Bool) {
        SystemTweaks.setHaptics(enabled)
        systemState.hapticsEnabled = enabled
        AppLogger.shared.log("System tweak Force Touch Haptics -> \(enabled)")
    }

    func setTrackingSpeed(_ speed: Double) {
        SystemTweaks.setTrackingSpeed(speed)
        systemState.trackingSpeed = speed
    }

    func addCustomRule(
        name: String,
        fingers: Int,
        direction: SwipeDirection?,
        action: GestureAction,
        appBundleID: String?
    ) {
        let trimmedBundle = appBundleID?.trimmingCharacters(in: .whitespacesAndNewlines)
        let trigger: GestureRule.Trigger = direction.map { .swipe(fingers: fingers, direction: $0) } ?? .tap(fingers: fingers)
        let rule = GestureRule(
            name: name.isEmpty ? "\(fingers)-Finger → \(action.displayName)" : name,
            enabled: true,
            trigger: trigger,
            action: action,
            appBundleID: (trimmedBundle?.isEmpty == true) ? nil : trimmedBundle
        )
        config.gestureRules.append(rule)
        saveAndApply()
        AppLogger.shared.log("Added rule: \(rule.name)")
        showBanner("Rule saved: \(rule.name)")
    }

    func removeRule(id: UUID) {
        config.gestureRules.removeAll { $0.id == id }
        saveAndApply()
        AppLogger.shared.log("Deleted gesture rule")
    }

    func exportConfigJSON() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "novapad-config.json"
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let text = try store.jsonString(for: config)
                try text.write(to: url, atomically: true, encoding: .utf8)
                AppLogger.shared.log("Exported config to \(url.path)")
                showBanner("Exported config to \(url.lastPathComponent)")
            } catch {
                showBanner("Export failed: \(error.localizedDescription)")
            }
        }
    }

    func importConfigJSON() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            do {
                let data = try Data(contentsOf: url)
                let decoded = try JSONDecoder().decode(NovaPadConfig.self, from: data)
                config = decoded
                saveAndApply()
                AppLogger.shared.log("Imported config from \(url.path)")
                showBanner("Imported \(url.lastPathComponent)")
            } catch {
                showBanner("Invalid JSON: \(error.localizedDescription)")
            }
        }
    }

    func copyDiagnosticsJSON() {
        refreshDiagnostics()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        if let data = try? enc.encode(diagnostics) {
            let text = String(decoding: data, as: UTF8.self)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            showBanner("Diagnostics JSON copied to clipboard")
        }
    }

    func clearLogs() {
        AppLogger.shared.clear()
        logs = []
        showBanner("Logs cleared")
    }

    func resetDefaults() {
        config = .default
        saveAndApply()
        AppLogger.shared.log("Configuration reset to defaults")
        showBanner("Reset to Default Pro")
    }

    func openConfigFolder() {
        let dir = store.fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    func cleanUninstallPrepare() {
        engine.stop()
        _ = LaunchAtLogin.setEnabled(false)
        let dir = store.fileURL.deletingLastPathComponent()
        try? FileManager.default.removeItem(at: dir)
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
        showBanner("Config & login item removed. Move NovaPad.app to Trash to finish.")
    }

    func toggleLaunchAtLogin(_ enabled: Bool) {
        if LaunchAtLogin.setEnabled(enabled) {
            launchAtLogin = enabled
            AppLogger.shared.log("Launch at login -> \(enabled)")
        } else {
            showBanner("Launch at Login requires app inside /Applications")
        }
    }

    private func showBanner(_ text: String) {
        statusBanner = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            if self?.statusBanner == text {
                self?.statusBanner = nil
            }
        }
    }

    // MARK: - MultitouchEngineDelegate
    func multitouchEngine(_ engine: MultitouchEngine, didEmit event: GestureEvent) {
        switch event {
        case .middleClick: lastEventLabel = "Middle Click"
        case .middleDragBegan: lastEventLabel = "Middle Drag Started"
        case .middleDragMoved: lastEventLabel = "Middle Dragging…"
        case .middleDragEnded: lastEventLabel = "Middle Drag Ended"
        case .multiTap(let f): lastEventLabel = "\(f)-Finger Tap"
        case .swipe(let f, let dir): lastEventLabel = "\(f)-Finger Swipe \(dir.rawValue.capitalized)"
        case .edgeSlide(let side, _): lastEventLabel = "\(side.rawValue.capitalized) Edge Slide"
        case .trackPointMove: lastEventLabel = "TrackPoint Moving"
        }
    }

    func multitouchEngine(_ engine: MultitouchEngine, didUpdateStatus status: String) {
        engineStatus = status
        engineRunning = engine.isRunning
    }

    func multitouchEngine(_ engine: MultitouchEngine, didUpdateContacts contacts: [TouchContact]) {
        liveContacts = contacts
        clearTimer?.invalidate()
        if !contacts.isEmpty {
            clearTimer = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: false) { [weak self] _ in
                self?.liveContacts = []
            }
        }
    }
}
