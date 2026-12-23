import Foundation

public struct TouchPoint: Equatable, Codable, Sendable {
    public var x: Float
    public var y: Float

    public init(x: Float, y: Float) {
        self.x = x
        self.y = y
    }

    public func distance(to other: TouchPoint) -> Float {
        let dx = x - other.x
        let dy = y - other.y
        return (dx * dx + dy * dy).squareRoot()
    }
}

public enum TouchState: Int32, Equatable, Sendable {
    case notTracking = 0
    case startInRange = 1
    case hoverInRange = 2
    case makeTouch = 3
    case touching = 4
    case breakTouch = 5
    case lingerInRange = 6
    case outOfRange = 7

    public var isContacting: Bool {
        self == .makeTouch || self == .touching
    }
}

public struct TouchContact: Equatable, Sendable {
    public let fingerID: Int32
    public let state: TouchState
    public let position: TouchPoint
    public let velocity: TouchPoint
    public let size: Float
    public let pressure: Float

    public init(
        fingerID: Int32,
        state: TouchState,
        position: TouchPoint,
        velocity: TouchPoint = TouchPoint(x: 0, y: 0),
        size: Float = 1.0,
        pressure: Float = 1.0
    ) {
        self.fingerID = fingerID
        self.state = state
        self.position = position
        self.velocity = velocity
        self.size = size
        self.pressure = pressure
    }
}

public struct TouchFrame: Equatable, Sendable {
    public let timestamp: Double
    public let contacts: [TouchContact]

    public init(timestamp: Double, contacts: [TouchContact]) {
        self.timestamp = timestamp
        self.contacts = contacts
    }

    public var activeContacts: [TouchContact] {
        contacts.filter { $0.state.isContacting }
    }

    public var centroid: TouchPoint? {
        let active = activeContacts
        guard !active.isEmpty else { return nil }
        let sumX = active.reduce(Float(0)) { $0 + $1.position.x }
        let sumY = active.reduce(Float(0)) { $0 + $1.position.y }
        let n = Float(active.count)
        return TouchPoint(x: sumX / n, y: sumY / n)
    }
}

public enum SwipeDirection: String, Codable, CaseIterable, Sendable {
    case left
    case right
    case up
    case down
}

public enum EdgeSide: String, Codable, CaseIterable, Sendable {
    case left
    case right
}

public enum GestureEvent: Equatable, Sendable {
    case middleClick
    case middleDragBegan
    case middleDragMoved(dx: Float, dy: Float)
    case middleDragEnded
    case multiTap(fingers: Int)
    case swipe(fingers: Int, direction: SwipeDirection)
    case edgeSlide(side: EdgeSide, deltaY: Float)
    case trackPointMove(vx: Float, vy: Float)
}

public struct ArchitectureInfo: Codable, Equatable, Sendable {
    public let architecture: String
    public let friendlyName: String
    public let isAppleSilicon: Bool

    public static var current: ArchitectureInfo {
        #if arch(arm64)
        return ArchitectureInfo(
            architecture: "arm64",
            friendlyName: "Apple Silicon (arm64)",
            isAppleSilicon: true
        )
        #elseif arch(x86_64)
        return ArchitectureInfo(
            architecture: "x86_64",
            friendlyName: "Intel (x86_64)",
            isAppleSilicon: false
        )
        #else
        return ArchitectureInfo(
            architecture: "unknown",
            friendlyName: "Unknown Architecture",
            isAppleSilicon: false
        )
        #endif
    }
}
