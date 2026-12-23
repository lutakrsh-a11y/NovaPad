import Foundation

public enum GestureAction: Codable, Equatable, Sendable {
    case middleClick
    case snapLeft
    case snapRight
    case snapTop
    case snapBottom
    case snapMaximize
    case snapCenter
    case appSwitcherNext
    case appSwitcherPrevious
    case volumeUp
    case volumeDown
    case brightnessUp
    case brightnessDown
    case mediaPlayPause
    case missionControl
    case launchApp(bundleIdentifier: String)
    case shortcut(keyCode: Int, modifiers: [String])
    case shell(command: String)
    case none

    public var displayName: String {
        switch self {
        case .middleClick: return "Middle Click"
        case .snapLeft: return "Snap Window Left"
        case .snapRight: return "Snap Window Right"
        case .snapTop: return "Snap Window Top"
        case .snapBottom: return "Snap Window Bottom"
        case .snapMaximize: return "Maximize Window"
        case .snapCenter: return "Center Window"
        case .appSwitcherNext: return "Next App (⌘Tab)"
        case .appSwitcherPrevious: return "Previous App (⇧⌘Tab)"
        case .volumeUp: return "Volume Up"
        case .volumeDown: return "Volume Down"
        case .brightnessUp: return "Brightness Up"
        case .brightnessDown: return "Brightness Down"
        case .mediaPlayPause: return "Play / Pause Media"
        case .missionControl: return "Mission Control"
        case .launchApp(let bundleID): return "Launch \(bundleID)"
        case .shortcut(let keyCode, let modifiers):
            let modText = modifiers.joined(separator: "+")
            return modText.isEmpty ? "Key \(keyCode)" : "\(modText)+\(keyCode)"
        case .shell(let command): return "Shell: \(command)"
        case .none: return "Disabled"
        }
    }

    public var category: String {
        switch self {
        case .middleClick: return "Pointer"
        case .snapLeft, .snapRight, .snapTop, .snapBottom, .snapMaximize, .snapCenter: return "Window"
        case .appSwitcherNext, .appSwitcherPrevious, .missionControl: return "Workspace"
        case .volumeUp, .volumeDown, .brightnessUp, .brightnessDown, .mediaPlayPause: return "Media"
        case .launchApp, .shortcut, .shell: return "Automation"
        case .none: return "Other"
        }
    }
}

public enum EdgeControlTarget: String, Codable, CaseIterable, Sendable {
    case brightness
    case volume
    case scroll
    case disabled
}

public enum NovaThemeMode: String, Codable, CaseIterable, Sendable {
    case darkGlass = "dark_glass"
    case lightGlass = "light_glass"
    case aurora = "aurora"

    public var displayName: String {
        switch self {
        case .darkGlass: return "Dark Glass"
        case .lightGlass: return "Light Glass"
        case .aurora: return "Aurora"
        }
    }
}

public enum NovaAccentColor: String, Codable, CaseIterable, Sendable {
    case cyan = "cyan"
    case electricBlue = "electric_blue"
    case auroraPurple = "aurora_purple"
    case softTeal = "soft_teal"
    case indigo = "indigo"
    case emerald = "emerald"

    public var displayName: String {
        switch self {
        case .cyan: return "Cyan"
        case .electricBlue: return "Electric Blue"
        case .auroraPurple: return "Aurora Purple"
        case .softTeal: return "Soft Teal"
        case .indigo: return "Indigo"
        case .emerald: return "Emerald"
        }
    }

    public var hex: String {
        switch self {
        case .cyan: return "#22D3EE"
        case .electricBlue: return "#3B82F6"
        case .auroraPurple: return "#A855F7"
        case .softTeal: return "#2DD4BF"
        case .indigo: return "#6366F1"
        case .emerald: return "#10B981"
        }
    }
}

public struct AppearanceConfig: Codable, Equatable, Sendable {
    public var theme: NovaThemeMode
    public var accent: NovaAccentColor
    public var radarGlowEnabled: Bool
    public var compactSidebar: Bool

    public init(
        theme: NovaThemeMode = .darkGlass,
        accent: NovaAccentColor = .cyan,
        radarGlowEnabled: Bool = true,
        compactSidebar: Bool = false
    ) {
        self.theme = theme
        self.accent = accent
        self.radarGlowEnabled = radarGlowEnabled
        self.compactSidebar = compactSidebar
    }
}

public struct GestureRule: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    public var enabled: Bool
    public var trigger: Trigger
    public var action: GestureAction
    /// Optional bundle identifier filter (nil or empty = applies globally)
    public var appBundleID: String?

    public enum Trigger: Codable, Equatable, Sendable {
        case tap(fingers: Int)
        case swipe(fingers: Int, direction: SwipeDirection)
    }

    public init(
        id: UUID = UUID(),
        name: String,
        enabled: Bool = true,
        trigger: Trigger,
        action: GestureAction,
        appBundleID: String? = nil
    ) {
        self.id = id
        self.name = name
        self.enabled = enabled
        self.trigger = trigger
        self.action = action
        self.appBundleID = appBundleID
    }

    public var triggerDescription: String {
        switch trigger {
        case .tap(let fingers):
            return "\(fingers)-Finger Tap"
        case .swipe(let fingers, let direction):
            return "\(fingers)-Finger Swipe \(direction.rawValue.capitalized)"
        }
    }

    public var scopeDescription: String {
        if let id = appBundleID, !id.trimmingCharacters(in: .whitespaces).isEmpty {
            return id
        }
        return "All Apps"
    }
}

public struct EdgeSliderConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var edgeWidth: Float
    public var sensitivity: Float
    public var leftTarget: EdgeControlTarget
    public var rightTarget: EdgeControlTarget

    public init(
        enabled: Bool = true,
        edgeWidth: Float = 0.08,
        sensitivity: Float = 1.0,
        leftTarget: EdgeControlTarget = .brightness,
        rightTarget: EdgeControlTarget = .volume
    ) {
        self.enabled = enabled
        self.edgeWidth = edgeWidth
        self.sensitivity = sensitivity
        self.leftTarget = leftTarget
        self.rightTarget = rightTarget
    }
}

public struct MiddleClickDragConfig: Codable, Equatable, Sendable {
    public var middleClickEnabled: Bool
    public var middleClickFingers: Int
    public var maxTapDuration: Double
    public var maxTapMovement: Float
    public var middleDragEnabled: Bool
    public var middleDragFingers: Int
    public var dragActivationDistance: Float
    public var dragSensitivity: Float

    public init(
        middleClickEnabled: Bool = true,
        middleClickFingers: Int = 3,
        maxTapDuration: Double = 0.28,
        maxTapMovement: Float = 0.04,
        middleDragEnabled: Bool = true,
        middleDragFingers: Int = 3,
        dragActivationDistance: Float = 0.025,
        dragSensitivity: Float = 1200.0
    ) {
        self.middleClickEnabled = middleClickEnabled
        self.middleClickFingers = middleClickFingers
        self.maxTapDuration = maxTapDuration
        self.maxTapMovement = maxTapMovement
        self.middleDragEnabled = middleDragEnabled
        self.middleDragFingers = middleDragFingers
        self.dragActivationDistance = dragActivationDistance
        self.dragSensitivity = dragSensitivity
    }
}

public struct LinearTuningConfig: Codable, Equatable, Sendable {
    public var reverseVerticalScroll: Bool
    public var scrollMultiplier: Double
    public var disableScrollAcceleration: Bool
    public var trackPointModeEnabled: Bool
    public var trackPointSensitivity: Float

    public init(
        reverseVerticalScroll: Bool = false,
        scrollMultiplier: Double = 1.0,
        disableScrollAcceleration: Bool = false,
        trackPointModeEnabled: Bool = false,
        trackPointSensitivity: Float = 900.0
    ) {
        self.reverseVerticalScroll = reverseVerticalScroll
        self.scrollMultiplier = scrollMultiplier
        self.disableScrollAcceleration = disableScrollAcceleration
        self.trackPointModeEnabled = trackPointModeEnabled
        self.trackPointSensitivity = trackPointSensitivity
    }
}

public struct NovaPadConfig: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 2

    public var schemaVersion: Int
    public var activePresetName: String
    public var engineEnabled: Bool
    public var hapticsEnabled: Bool
    public var appearance: AppearanceConfig
    public var edgeSliders: EdgeSliderConfig
    public var middleClickDrag: MiddleClickDragConfig
    public var linearTuning: LinearTuningConfig
    public var swipeThreshold: Float
    public var gestureRules: [GestureRule]

    enum CodingKeys: String, CodingKey {
        case schemaVersion
        case activePresetName
        case engineEnabled
        case hapticsEnabled
        case appearance
        case edgeSliders
        case middleClickDrag
        case linearTuning
        case swipeThreshold
        case gestureRules
    }

    public init(
        schemaVersion: Int = NovaPadConfig.currentSchemaVersion,
        activePresetName: String = "Default Pro",
        engineEnabled: Bool = true,
        hapticsEnabled: Bool = true,
        appearance: AppearanceConfig = AppearanceConfig(),
        edgeSliders: EdgeSliderConfig = EdgeSliderConfig(),
        middleClickDrag: MiddleClickDragConfig = MiddleClickDragConfig(),
        linearTuning: LinearTuningConfig = LinearTuningConfig(),
        swipeThreshold: Float = 0.14,
        gestureRules: [GestureRule] = NovaPadConfig.defaultRules
    ) {
        self.schemaVersion = schemaVersion
        self.activePresetName = activePresetName
        self.engineEnabled = engineEnabled
        self.hapticsEnabled = hapticsEnabled
        self.appearance = appearance
        self.edgeSliders = edgeSliders
        self.middleClickDrag = middleClickDrag
        self.linearTuning = linearTuning
        self.swipeThreshold = swipeThreshold
        self.gestureRules = gestureRules
    }

    // Backward-compatible decoder for v1 JSON configs
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.schemaVersion = try c.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? NovaPadConfig.currentSchemaVersion
        self.activePresetName = try c.decodeIfPresent(String.self, forKey: .activePresetName) ?? "Default Pro"
        self.engineEnabled = try c.decodeIfPresent(Bool.self, forKey: .engineEnabled) ?? true
        self.hapticsEnabled = try c.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true
        self.appearance = try c.decodeIfPresent(AppearanceConfig.self, forKey: .appearance) ?? AppearanceConfig()
        self.edgeSliders = try c.decodeIfPresent(EdgeSliderConfig.self, forKey: .edgeSliders) ?? EdgeSliderConfig()
        self.middleClickDrag = try c.decodeIfPresent(MiddleClickDragConfig.self, forKey: .middleClickDrag) ?? MiddleClickDragConfig()
        self.linearTuning = try c.decodeIfPresent(LinearTuningConfig.self, forKey: .linearTuning) ?? LinearTuningConfig()
        self.swipeThreshold = try c.decodeIfPresent(Float.self, forKey: .swipeThreshold) ?? 0.14
        self.gestureRules = try c.decodeIfPresent([GestureRule].self, forKey: .gestureRules) ?? NovaPadConfig.defaultRules
    }

    public static let defaultRules: [GestureRule] = [
        GestureRule(
            name: "3-Finger Tap → Middle Click",
            enabled: true,
            trigger: .tap(fingers: 3),
            action: .middleClick
        ),
        GestureRule(
            name: "4-Finger Swipe Left → Snap Left",
            enabled: true,
            trigger: .swipe(fingers: 4, direction: .left),
            action: .snapLeft
        ),
        GestureRule(
            name: "4-Finger Swipe Right → Snap Right",
            enabled: true,
            trigger: .swipe(fingers: 4, direction: .right),
            action: .snapRight
        ),
        GestureRule(
            name: "4-Finger Swipe Up → Maximize Window",
            enabled: true,
            trigger: .swipe(fingers: 4, direction: .up),
            action: .snapMaximize
        ),
        GestureRule(
            name: "4-Finger Swipe Down → Center Window",
            enabled: true,
            trigger: .swipe(fingers: 4, direction: .down),
            action: .snapCenter
        ),
        GestureRule(
            name: "5-Finger Tap → Play/Pause Media",
            enabled: true,
            trigger: .tap(fingers: 5),
            action: .mediaPlayPause
        )
    ]

    public static var `default`: NovaPadConfig {
        NovaPadConfig()
    }
}
