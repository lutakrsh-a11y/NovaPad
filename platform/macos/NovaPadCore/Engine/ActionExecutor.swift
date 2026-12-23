import AppKit
import CoreGraphics
import Foundation
import IOKit.hidsystem

public final class ActionExecutor {
    private var middleDragPosition: CGPoint = .zero
    private var edgeAccumulatorLeft: Float = 0
    private var edgeAccumulatorRight: Float = 0

    // NX system-defined media key codes
    private let nxKeySoundUp: Int32 = 0
    private let nxKeySoundDown: Int32 = 1
    private let nxKeyBrightnessUp: Int32 = 2
    private let nxKeyBrightnessDown: Int32 = 3
    private let nxKeyPlayPause: Int32 = 16

    public init() {}

    public func perform(
        event: GestureEvent,
        config: NovaPadConfig
    ) {
        switch event {
        case .middleClick:
            postMiddleClick()
            performHapticIfNeeded(config: config)

        case .middleDragBegan:
            middleDragPosition = currentCursorLocation()
            postMouseEvent(type: .otherMouseDown, button: .center, at: middleDragPosition)
            performHapticIfNeeded(config: config)

        case .middleDragMoved(let dx, let dy):
            middleDragPosition.x += CGFloat(dx)
            middleDragPosition.y += CGFloat(dy)
            postMouseEvent(type: .otherMouseDragged, button: .center, at: middleDragPosition)

        case .middleDragEnded:
            postMouseEvent(type: .otherMouseUp, button: .center, at: middleDragPosition)

        case .edgeSlide(let side, let deltaY):
            handleEdgeSlide(side: side, deltaY: deltaY, config: config)

        case .trackPointMove(let vx, let vy):
            let loc = currentCursorLocation()
            let next = CGPoint(x: loc.x + CGFloat(vx), y: loc.y + CGFloat(vy))
            postMouseEvent(type: .mouseMoved, button: .left, at: next)

        case .multiTap(let fingers):
            let activeBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            for rule in config.gestureRules where rule.enabled {
                guard ruleMatchesActiveApp(rule, activeBundleID: activeBundle) else { continue }
                if case .tap(let f) = rule.trigger, f == fingers {
                    // Middle click is already fired directly by .middleClick event when fingers match
                    if rule.action == .middleClick &&
                        config.middleClickDrag.middleClickEnabled &&
                        config.middleClickDrag.middleClickFingers == fingers {
                        continue
                    }
                    AppLogger.shared.log("Rule fired: \(rule.name) [\(rule.scopeDescription)]")
                    execute(action: rule.action, config: config)
                }
            }

        case .swipe(let fingers, let direction):
            let activeBundle = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
            for rule in config.gestureRules where rule.enabled {
                guard ruleMatchesActiveApp(rule, activeBundleID: activeBundle) else { continue }
                if case .swipe(let f, let dir) = rule.trigger, f == fingers, dir == direction {
                    AppLogger.shared.log("Rule fired: \(rule.name) [\(rule.scopeDescription)]")
                    execute(action: rule.action, config: config)
                }
            }
        }
    }

    private func ruleMatchesActiveApp(_ rule: GestureRule, activeBundleID: String?) -> Bool {
        guard let filter = rule.appBundleID?.trimmingCharacters(in: .whitespaces), !filter.isEmpty else {
            return true
        }
        guard let active = activeBundleID else { return false }
        return active.caseInsensitiveCompare(filter) == .orderedSame
    }

    public func execute(action: GestureAction, config: NovaPadConfig) {
        switch action {
        case .middleClick:
            postMiddleClick()
        case .snapLeft:
            WindowSnapper.snapFocusedWindow(to: .left)
        case .snapRight:
            WindowSnapper.snapFocusedWindow(to: .right)
        case .snapTop:
            WindowSnapper.snapFocusedWindow(to: .top)
        case .snapBottom:
            WindowSnapper.snapFocusedWindow(to: .bottom)
        case .snapMaximize:
            WindowSnapper.snapFocusedWindow(to: .maximize)
        case .snapCenter:
            WindowSnapper.snapFocusedWindow(to: .center)
        case .appSwitcherNext:
            postKeyCombo(keyCode: 48, flags: [.maskCommand]) // Cmd+Tab
        case .appSwitcherPrevious:
            postKeyCombo(keyCode: 48, flags: [.maskCommand, .maskShift]) // Shift+Cmd+Tab
        case .volumeUp:
            postMediaKey(nxKeySoundUp)
        case .volumeDown:
            postMediaKey(nxKeySoundDown)
        case .brightnessUp:
            postMediaKey(nxKeyBrightnessUp)
        case .brightnessDown:
            postMediaKey(nxKeyBrightnessDown)
        case .mediaPlayPause:
            postMediaKey(nxKeyPlayPause)
        case .missionControl:
            postKeyCombo(keyCode: 126, flags: [.maskControl]) // Ctrl+Up
        case .launchApp(let bundleID):
            launchApp(bundleIdentifier: bundleID)
        case .shortcut(let keyCode, let modifiers):
            postKeyCombo(keyCode: CGKeyCode(keyCode), flags: parseModifiers(modifiers))
        case .shell(let command):
            runShell(command)
        case .none:
            return
        }
        performHapticIfNeeded(config: config)
    }

    private func handleEdgeSlide(side: EdgeSide, deltaY: Float, config: NovaPadConfig) {
        let target = side == .left ? config.edgeSliders.leftTarget : config.edgeSliders.rightTarget
        guard target != .disabled else { return }

        if target == .scroll {
            let pixels = Int32(deltaY * 180.0)
            if pixels != 0,
               let event = CGEvent(
                scrollWheelEvent2Source: nil,
                units: .pixel,
                wheelCount: 1,
                wheel1: pixels,
                wheel2: 0,
                wheel3: 0
               ) {
                event.post(tap: .cghidEventTap)
            }
            return
        }

        let stepThreshold: Float = 0.055
        if side == .left {
            edgeAccumulatorLeft += deltaY
            while abs(edgeAccumulatorLeft) >= stepThreshold {
                let up = edgeAccumulatorLeft > 0
                edgeAccumulatorLeft -= up ? stepThreshold : -stepThreshold
                if target == .brightness {
                    postMediaKey(up ? nxKeyBrightnessUp : nxKeyBrightnessDown)
                } else {
                    postMediaKey(up ? nxKeySoundUp : nxKeySoundDown)
                }
            }
        } else {
            edgeAccumulatorRight += deltaY
            while abs(edgeAccumulatorRight) >= stepThreshold {
                let up = edgeAccumulatorRight > 0
                edgeAccumulatorRight -= up ? stepThreshold : -stepThreshold
                if target == .volume {
                    postMediaKey(up ? nxKeySoundUp : nxKeySoundDown)
                } else {
                    postMediaKey(up ? nxKeyBrightnessUp : nxKeyBrightnessDown)
                }
            }
        }
    }

    private func currentCursorLocation() -> CGPoint {
        CGEvent(source: nil)?.location ?? .zero
    }

    private func postMiddleClick() {
        let loc = currentCursorLocation()
        postMouseEvent(type: .otherMouseDown, button: .center, at: loc)
        postMouseEvent(type: .otherMouseUp, button: .center, at: loc)
    }

    private func postMouseEvent(type: CGEventType, button: CGMouseButton, at location: CGPoint) {
        guard let event = CGEvent(
            mouseEventSource: nil,
            mouseType: type,
            mouseCursorPosition: location,
            mouseButton: button
        ) else {
            return
        }
        event.post(tap: .cghidEventTap)
    }

    private func postKeyCombo(keyCode: CGKeyCode, flags: CGEventFlags) {
        guard let src = CGEventSource(stateID: .hidSystemState),
              let down = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true),
              let up = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false) else {
            return
        }
        down.flags = flags
        up.flags = flags
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func postMediaKey(_ key: Int32) {
        func send(down: Bool) {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00)
            let data1 = Int((key << 16) | (down ? 0xA00 : 0xB00))
            guard let ev = NSEvent.otherEvent(
                with: .systemDefined,
                location: .zero,
                modifierFlags: flags,
                timestamp: 0,
                windowNumber: 0,
                context: nil,
                subtype: 8,
                data1: data1,
                data2: -1
            ) else {
                return
            }
            ev.cgEvent?.post(tap: .cghidEventTap)
        }
        send(down: true)
        send(down: false)
    }

    private func launchApp(bundleIdentifier: String) {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) else {
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: config, completionHandler: nil)
    }

    private func runShell(_ command: String) {
        DispatchQueue.global(qos: .userInitiated).async {
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
            proc.arguments = ["-c", command]
            try? proc.run()
        }
    }

    private func performHapticIfNeeded(config: NovaPadConfig) {
        guard config.hapticsEnabled else { return }
        DispatchQueue.main.async {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
    }

    private func parseModifiers(_ modifiers: [String]) -> CGEventFlags {
        var flags: CGEventFlags = []
        for raw in modifiers {
            switch raw.lowercased() {
            case "cmd", "command", "meta":
                flags.insert(.maskCommand)
            case "shift":
                flags.insert(.maskShift)
            case "opt", "option", "alt":
                flags.insert(.maskAlternate)
            case "ctrl", "control":
                flags.insert(.maskControl)
            default:
                break
            }
        }
        return flags
    }
}
