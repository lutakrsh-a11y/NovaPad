import Foundation

public struct NovaPreset: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let subtitle: String
    public let icon: String
    public let apply: @Sendable (inout NovaPadConfig) -> Void

    public static func == (lhs: NovaPreset, rhs: NovaPreset) -> Bool {
        lhs.id == rhs.id && lhs.name == rhs.name
    }
}

public enum PresetManager {
    public static let allPresets: [NovaPreset] = [
        NovaPreset(
            id: "default-pro",
            name: "Default Pro",
            subtitle: "Balanced edge sliders, middle-click, CAD pan & window snapping",
            icon: "sparkles",
            apply: { cfg in
                cfg.activePresetName = "Default Pro"
                cfg.edgeSliders = EdgeSliderConfig(enabled: true, edgeWidth: 0.08, sensitivity: 1.0, leftTarget: .brightness, rightTarget: .volume)
                cfg.middleClickDrag = MiddleClickDragConfig(middleClickEnabled: true, middleClickFingers: 3, middleDragEnabled: true, middleDragFingers: 3)
                cfg.linearTuning = LinearTuningConfig(reverseVerticalScroll: false, scrollMultiplier: 1.0, disableScrollAcceleration: false, trackPointModeEnabled: false)
                cfg.gestureRules = NovaPadConfig.defaultRules
            }
        ),
        NovaPreset(
            id: "creator-media",
            name: "Creator & Media",
            subtitle: "Fast media scrubbing, audio/brightness rims & Aurora glow",
            icon: "waveform.path.ecg",
            apply: { cfg in
                cfg.activePresetName = "Creator & Media"
                cfg.appearance.theme = .aurora
                cfg.appearance.accent = .auroraPurple
                cfg.edgeSliders = EdgeSliderConfig(enabled: true, edgeWidth: 0.10, sensitivity: 1.35, leftTarget: .brightness, rightTarget: .volume)
                cfg.middleClickDrag = MiddleClickDragConfig(middleClickEnabled: true, middleClickFingers: 3, middleDragEnabled: false, middleDragFingers: 3)
                cfg.linearTuning = LinearTuningConfig(reverseVerticalScroll: false, scrollMultiplier: 1.25, disableScrollAcceleration: false, trackPointModeEnabled: false)
                cfg.gestureRules = [
                    GestureRule(name: "3-Finger Tap → Middle Click", trigger: .tap(fingers: 3), action: .middleClick),
                    GestureRule(name: "4-Finger Tap → Play/Pause", trigger: .tap(fingers: 4), action: .mediaPlayPause),
                    GestureRule(name: "4-Finger Swipe Left → Snap Left", trigger: .swipe(fingers: 4, direction: .left), action: .snapLeft),
                    GestureRule(name: "4-Finger Swipe Right → Snap Right", trigger: .swipe(fingers: 4, direction: .right), action: .snapRight),
                    GestureRule(name: "4-Finger Swipe Up → Maximize", trigger: .swipe(fingers: 4, direction: .up), action: .snapMaximize),
                    GestureRule(name: "5-Finger Tap → Mission Control", trigger: .tap(fingers: 5), action: .missionControl)
                ]
            }
        ),
        NovaPreset(
            id: "cad-3d",
            name: "CAD / 3D Studio",
            subtitle: "Optimized 3-finger middle-drag orbit & linear zero-accel scroll",
            icon: "cube.transparent",
            apply: { cfg in
                cfg.activePresetName = "CAD / 3D Studio"
                cfg.appearance.theme = .darkGlass
                cfg.appearance.accent = .softTeal
                cfg.edgeSliders = EdgeSliderConfig(enabled: true, edgeWidth: 0.06, sensitivity: 0.9, leftTarget: .scroll, rightTarget: .volume)
                cfg.middleClickDrag = MiddleClickDragConfig(
                    middleClickEnabled: true,
                    middleClickFingers: 3,
                    maxTapDuration: 0.22,
                    middleDragEnabled: true,
                    middleDragFingers: 3,
                    dragActivationDistance: 0.018,
                    dragSensitivity: 1500.0
                )
                cfg.linearTuning = LinearTuningConfig(reverseVerticalScroll: false, scrollMultiplier: 1.0, disableScrollAcceleration: true, trackPointModeEnabled: true, trackPointSensitivity: 1000)
                cfg.gestureRules = [
                    GestureRule(name: "3-Finger Tap → Middle Click", trigger: .tap(fingers: 3), action: .middleClick),
                    GestureRule(name: "4-Finger Swipe Up → Maximize", trigger: .swipe(fingers: 4, direction: .up), action: .snapMaximize),
                    GestureRule(name: "4-Finger Swipe Down → Center", trigger: .swipe(fingers: 4, direction: .down), action: .snapCenter)
                ]
            }
        ),
        NovaPreset(
            id: "minimal-dev",
            name: "Minimal Developer",
            subtitle: "Clean tab middle-click, fast tiling & zero accidental edge triggers",
            icon: "terminal",
            apply: { cfg in
                cfg.activePresetName = "Minimal Developer"
                cfg.appearance.theme = .darkGlass
                cfg.appearance.accent = .electricBlue
                cfg.edgeSliders = EdgeSliderConfig(enabled: false, edgeWidth: 0.06, sensitivity: 1.0, leftTarget: .disabled, rightTarget: .volume)
                cfg.middleClickDrag = MiddleClickDragConfig(middleClickEnabled: true, middleClickFingers: 3, middleDragEnabled: false, middleDragFingers: 3)
                cfg.linearTuning = LinearTuningConfig(reverseVerticalScroll: false, scrollMultiplier: 1.15, disableScrollAcceleration: true, trackPointModeEnabled: false)
                cfg.gestureRules = [
                    GestureRule(name: "3-Finger Tap → Middle Click", trigger: .tap(fingers: 3), action: .middleClick),
                    GestureRule(name: "4-Finger Swipe Left → Snap Left", trigger: .swipe(fingers: 4, direction: .left), action: .snapLeft),
                    GestureRule(name: "4-Finger Swipe Right → Snap Right", trigger: .swipe(fingers: 4, direction: .right), action: .snapRight),
                    GestureRule(name: "4-Finger Swipe Up → Maximize", trigger: .swipe(fingers: 4, direction: .up), action: .snapMaximize),
                    GestureRule(name: "4-Finger Swipe Down → App Switcher", trigger: .swipe(fingers: 4, direction: .down), action: .appSwitcherNext)
                ]
            }
        )
    ]

    public static func apply(presetID: String, to config: inout NovaPadConfig) -> Bool {
        guard let preset = allPresets.first(where: { $0.id == presetID }) else { return false }
        preset.apply(&config)
        return true
    }
}
