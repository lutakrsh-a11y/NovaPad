import AppKit
import ApplicationServices
import Combine
import Foundation
import NovaPadCore
import SwiftUI

final class NovaPadViewModel: ObservableObject, MultitouchEngineDelegate {
    @Published var config: NovaPadConfig
    @Published var systemState: TrackpadSystemState
    @Published var diagnostics: DiagnosticsReport
    @Published var engineRunning: Bool = false
    @Published var engineStatus: String = "Idle"
    @Published var lastEventLabel: String = "Waiting for gesture…"
    @Published var launchAtLogin: Bool = LaunchAtLogin.isEnabled

    private let store = ConfigStore()
    private let engine = MultitouchEngine.shared

    init() {
        let loaded = store.load()
        self.config = loaded
        self.systemState = SystemTweaks.readCurrentState()
        self.diagnostics = DiagnosticsReport.collect(version: novaPadVersion)
        self.engine.delegate = self
        self.engine.updateConfig(loaded)

        if loaded.engineEnabled {
            self.engineRunning = self.engine.start()
            self.engineStatus = self.engine.lastStatus
        }
    }

    func saveAndApply() {
        do {
            try store.save(config)
        } catch {
            engineStatus = "Config save failed: \(error.localizedDescription)"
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
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.refreshDiagnostics()
        }
    }

    func refreshDiagnostics() {
        diagnostics = DiagnosticsReport.collect(version: novaPadVersion)
        systemState = SystemTweaks.readCurrentState()
    }

    func setTapToClick(_ enabled: Bool) {
        SystemTweaks.setTapToClick(enabled)
        systemState.tapToClick = enabled
    }

    func setThreeFingerDrag(_ enabled: Bool) {
        SystemTweaks.setThreeFingerDrag(enabled)
        systemState.threeFingerDrag = enabled
    }

    func setNaturalScrolling(_ enabled: Bool) {
        SystemTweaks.setNaturalScrolling(enabled)
        systemState.naturalScrolling = enabled
    }

    func setSystemHaptics(_ enabled: Bool) {
        SystemTweaks.setHaptics(enabled)
        systemState.hapticsEnabled = enabled
    }

    func setTrackingSpeed(_ speed: Double) {
        SystemTweaks.setTrackingSpeed(speed)
        systemState.trackingSpeed = speed
    }

    func addCustomRule(name: String, fingers: Int, direction: SwipeDirection?, action: GestureAction) {
        let trigger: GestureRule.Trigger = direction.map { .swipe(fingers: fingers, direction: $0) } ?? .tap(fingers: fingers)
        config.gestureRules.append(GestureRule(name: name, enabled: true, trigger: trigger, action: action))
        saveAndApply()
    }

    func removeRule(id: UUID) {
        config.gestureRules.removeAll { $0.id == id }
        saveAndApply()
    }

    func resetDefaults() {
        config = .default
        saveAndApply()
    }

    func openConfigFolder() {
        let dir = store.fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    func toggleLaunchAtLogin(_ enabled: Bool) {
        if LaunchAtLogin.setEnabled(enabled) {
            launchAtLogin = enabled
        }
    }

    // MARK: - MultitouchEngineDelegate
    func multitouchEngine(_ engine: MultitouchEngine, didEmit event: GestureEvent) {
        switch event {
        case .middleClick:
            lastEventLabel = "Middle Click"
        case .middleDragBegan:
            lastEventLabel = "Middle Drag Started"
        case .middleDragMoved:
            lastEventLabel = "Middle Dragging…"
        case .middleDragEnded:
            lastEventLabel = "Middle Drag Ended"
        case .multiTap(let fingers):
            lastEventLabel = "\(fingers)-Finger Tap"
        case .swipe(let fingers, let dir):
            lastEventLabel = "\(fingers)-Finger Swipe \(dir.rawValue.capitalized)"
        case .edgeSlide(let side, _):
            lastEventLabel = "\(side.rawValue.capitalized) Edge Slide"
        case .trackPointMove:
            lastEventLabel = "TrackPoint Moving"
        }
    }

    func multitouchEngine(_ engine: MultitouchEngine, didUpdateStatus status: String) {
        engineStatus = status
        engineRunning = engine.isRunning
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var viewModel: NovaPadViewModel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel = NovaPadViewModel()

        popover = NSPopover()
        popover.contentSize = NSSize(width: 440, height: 560)
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: NovaPadView(viewModel: viewModel)
        )

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            let symbolName = "hand.point.up.left.fill"
            if let img = NSImage(systemSymbolName: symbolName, accessibilityDescription: "NovaPad") {
                img.isTemplate = true
                button.image = img
            } else {
                button.title = "NP"
            }
            button.action = #selector(togglePopover(_:))
            button.target = self
            button.toolTip = "NovaPad — Futuristic Trackpad Suite"
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        MultitouchEngine.shared.stop()
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            viewModel.refreshDiagnostics()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
