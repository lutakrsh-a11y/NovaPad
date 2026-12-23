import AppKit
import ApplicationServices

public enum WindowSnapPosition: Sendable {
    case left
    case right
    case top
    case bottom
    case maximize
    case center
}

public enum WindowSnapper {
    @discardableResult
    public static func snapFocusedWindow(to position: WindowSnapPosition) -> Bool {
        guard AXIsProcessTrusted(),
              let frontApp = NSWorkspace.shared.frontmostApplication,
              let screen = NSScreen.main else {
            return false
        }

        let appElement = AXUIElementCreateApplication(frontApp.processIdentifier)
        var focusedWindowObj: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            appElement,
            kAXFocusedWindowAttribute as CFString,
            &focusedWindowObj
        )
        guard result == .success, let windowObj = focusedWindowObj else {
            return false
        }

        let window = windowObj as! AXUIElement

        // Convert NSScreen visibleFrame (bottom-left origin) to AX coordinates (top-left origin)
        guard let primaryScreen = NSScreen.screens.first else {
            return false
        }
        let visible = screen.visibleFrame
        let primaryTop = primaryScreen.frame.maxY

        let axOriginX = visible.origin.x
        let axOriginY = primaryTop - visible.maxY
        let w = visible.width
        let h = visible.height

        let target: CGRect
        switch position {
        case .left:
            target = CGRect(x: axOriginX, y: axOriginY, width: w / 2.0, height: h)
        case .right:
            target = CGRect(x: axOriginX + w / 2.0, y: axOriginY, width: w / 2.0, height: h)
        case .top:
            target = CGRect(x: axOriginX, y: axOriginY, width: w, height: h / 2.0)
        case .bottom:
            target = CGRect(x: axOriginX, y: axOriginY + h / 2.0, width: w, height: h / 2.0)
        case .maximize:
            target = CGRect(x: axOriginX, y: axOriginY, width: w, height: h)
        case .center:
            let cw = w * 0.72
            let ch = h * 0.78
            target = CGRect(
                x: axOriginX + (w - cw) / 2.0,
                y: axOriginY + (h - ch) / 2.0,
                width: cw,
                height: ch
            )
        }

        var origin = target.origin
        var size = target.size
        guard let posVal = AXValueCreate(.cgPoint, &origin),
              let sizeVal = AXValueCreate(.cgSize, &size) else {
            return false
        }

        let posErr = AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, posVal)
        let sizeErr = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, sizeVal)
        return posErr == .success && sizeErr == .success
    }
}
