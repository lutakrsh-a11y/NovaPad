import AppKit
import NovaPadCore
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private var mainWindow: NSWindow!
    private var viewModel: NovaPadViewModel!

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel = NovaPadViewModel()

        let hostingController = NSHostingController(rootView: NovaPadView(viewModel: viewModel))
        mainWindow = NSWindow(contentViewController: hostingController)
        mainWindow.title = "NovaPad Ultimate"
        mainWindow.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        mainWindow.titleVisibility = .hidden
        mainWindow.titlebarAppearsTransparent = true
        mainWindow.isReleasedWhenClosed = false
        mainWindow.setContentSize(NSSize(width: 980, height: 680))
        mainWindow.minSize = NSSize(width: 820, height: 580)
        mainWindow.center()
        mainWindow.delegate = self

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
            button.toolTip = "Open NovaPad Ultimate Studio"
        }

        showMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showMainWindow()
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        MultitouchEngine.shared.stop()
        AppLogger.shared.log("NovaPad exiting cleanly")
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
