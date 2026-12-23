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
    @Published var lastEventLabel: String = "Touch trackpad to test live radar"
    @Published var liveContacts: [TouchContact] = []
    @Published var launchAtLogin: Bool = LaunchAtLogin.isEnabled

    private let store = ConfigStore()
    private let engine = MultitouchEngine.shared
    private var clearTimer: Timer?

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
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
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

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private var mainWindow: NSWindow!
    private var viewModel: NovaPadViewModel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel = NovaPadViewModel()

        // Create visible main dashboard window immediately on launch
        let hostingController = NSHostingController(rootView: NovaPadView(viewModel: viewModel))
        mainWindow = NSWindow(contentViewController: hostingController)
        mainWindow.title = "NovaPad — Futuristic Trackpad Suite"
        mainWindow.styleMask = [.titled, .closable, .miniaturizable]
        mainWindow.isReleasedWhenClosed = false
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.backgroundColor = NSColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1.0)
        mainWindow.setContentSize(NSSize(width: 480, height: 640))
        mainWindow.center()
        mainWindow.delegate = self

        // Menu bar icon for quick access anytime
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            if let img = NSImage(systemSymbolName: "rectangle.and.hand.point.up.left.filled", accessibilityDescription: "NovaPad") {
                img.isTemplate = true
                button.image = img
                button.imagePosition = .imageLeading
            }
            button.title = "Nova"
            button.action = #selector(toggleMainWindow(_:))
            button.target = self
            button.toolTip = "Click to open NovaPad Dashboard"
        }

        // Bring window right to the front on launch
        showMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        MultitouchEngine.shared.stop()
    }

    @objc private func toggleMainWindow(_ sender: Any?) {
        if mainWindow.isVisible && NSApp.isActive {
            mainWindow.orderOut(nil)
        } else {
            showMainWindow()
        }
    }

    private func showMainWindow() {
        viewModel.refreshDiagnostics()
        mainWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
