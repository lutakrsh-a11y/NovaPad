import Foundation

/// Pure, deterministic gesture state machine combining:
/// - MiddleClick (multi-finger tap -> button 2 click)
/// - MiddleDrag (multi-finger drag -> button 2 drag for CAD/3D)
/// - Glide (left/right edge sliders, multi-finger window snap swipes, TrackPoint mode)
/// - OpenGestures (custom multi-finger taps & swipes)
public final class GestureRecognizer {
    public var config: NovaPadConfig

    private var sessionStartTime: Double?
    private var sessionPeakFingers: Int = 0
    private var sessionStartCentroid: TouchPoint?
    private var lastCentroid: TouchPoint?
    private var sessionMaxDisplacement: Float = 0

    private var isMiddleDragging: Bool = false
    private var swipeFiredInSession: Bool = false

    private var activeEdgeSide: EdgeSide?
    private var lastEdgeY: Float?

    private var lastSingleTapEndTime: Double = -10
    private var isTrackPointActive: Bool = false
    private var lastTrackPointPos: TouchPoint?

    public init(config: NovaPadConfig = .default) {
        self.config = config
    }

    public func reset() {
        sessionStartTime = nil
        sessionPeakFingers = 0
        sessionStartCentroid = nil
        lastCentroid = nil
        sessionMaxDisplacement = 0
        isMiddleDragging = false
        swipeFiredInSession = false
        activeEdgeSide = nil
        lastEdgeY = nil
        isTrackPointActive = false
        lastTrackPointPos = nil
    }

    public func process(frame: TouchFrame) -> [GestureEvent] {
        guard config.engineEnabled else {
            return []
        }

        let active = frame.activeContacts
        var events: [GestureEvent] = []

        if active.isEmpty {
            events.append(contentsOf: finalizeSession(at: frame.timestamp))
            return events
        }

        guard let centroid = frame.centroid else {
            return events
        }

        // Single-finger handling: Edge Sliders (Glide) & optional TrackPoint velocity mode
        if active.count == 1 && sessionPeakFingers <= 1 {
            let contact = active[0]

            if sessionStartTime == nil {
                sessionStartTime = frame.timestamp
                sessionPeakFingers = 1
                sessionStartCentroid = contact.position
                lastCentroid = contact.position
                sessionMaxDisplacement = 0

                // Edge slider initiation
                if config.edgeSliders.enabled {
                    let edge = config.edgeSliders.edgeWidth
                    if contact.position.x <= edge && config.edgeSliders.leftTarget != .disabled {
                        activeEdgeSide = .left
                        lastEdgeY = contact.position.y
                    } else if contact.position.x >= (1.0 - edge) && config.edgeSliders.rightTarget != .disabled {
                        activeEdgeSide = .right
                        lastEdgeY = contact.position.y
                    }
                }

                // TrackPoint double-tap-and-hold initiation
                if config.linearTuning.trackPointModeEnabled && activeEdgeSide == nil {
                    if (frame.timestamp - lastSingleTapEndTime) <= 0.25 {
                        isTrackPointActive = true
                        lastTrackPointPos = contact.position
                    }
                }

                return events
            }

            if let start = sessionStartCentroid {
                sessionMaxDisplacement = max(sessionMaxDisplacement, contact.position.distance(to: start))
            }

            if let side = activeEdgeSide, let prevY = lastEdgeY {
                let dy = (contact.position.y - prevY) * config.edgeSliders.sensitivity
                if abs(dy) >= 0.008 {
                    events.append(.edgeSlide(side: side, deltaY: dy))
                    lastEdgeY = contact.position.y
                }
                return events
            }

            if isTrackPointActive, let prev = lastTrackPointPos {
                let dx = (contact.position.x - prev.x) * config.linearTuning.trackPointSensitivity
                let dy = (contact.position.y - prev.y) * config.linearTuning.trackPointSensitivity
                if abs(dx) > 0.2 || abs(dy) > 0.2 {
                    events.append(.trackPointMove(vx: dx, vy: -dy))
                }
                lastTrackPointPos = contact.position
                return events
            }

            lastCentroid = contact.position
            return events
        }

        // Entering multi-finger mode cancels single-finger edge/trackpoint tracking
        activeEdgeSide = nil
        lastEdgeY = nil
        isTrackPointActive = false
        lastTrackPointPos = nil

        if sessionStartTime == nil || active.count > sessionPeakFingers {
            if sessionStartTime == nil {
                sessionStartTime = frame.timestamp
            }
            if active.count > sessionPeakFingers {
                sessionPeakFingers = active.count
                // Re-anchor centroid when the chord settles to a higher finger count
                sessionStartCentroid = centroid
                lastCentroid = centroid
                sessionMaxDisplacement = 0
                swipeFiredInSession = false
            }
        }

        guard let startCentroid = sessionStartCentroid else {
            sessionStartCentroid = centroid
            lastCentroid = centroid
            return events
        }

        let totalDx = centroid.x - startCentroid.x
        let totalDy = centroid.y - startCentroid.y
        let totalDist = (totalDx * totalDx + totalDy * totalDy).squareRoot()
        sessionMaxDisplacement = max(sessionMaxDisplacement, totalDist)

        let deltaX = centroid.x - (lastCentroid?.x ?? centroid.x)
        let deltaY = centroid.y - (lastCentroid?.y ?? centroid.y)
        lastCentroid = centroid

        // MiddleDrag (CAD / Blender / Figma 3-finger pan)
        if config.middleClickDrag.middleDragEnabled &&
            active.count == config.middleClickDrag.middleDragFingers &&
            sessionPeakFingers == config.middleClickDrag.middleDragFingers {
            if !isMiddleDragging && totalDist >= config.middleClickDrag.dragActivationDistance {
                isMiddleDragging = true
                events.append(.middleDragBegan)
            }
            if isMiddleDragging && (abs(deltaX) > 0.0005 || abs(deltaY) > 0.0005) {
                let s = config.middleClickDrag.dragSensitivity
                // Trackpad y=0 is bottom, y=1 is top; screen dy is inverted
                events.append(.middleDragMoved(dx: deltaX * s, dy: -deltaY * s))
            }
            return events
        }

        // Multi-finger swipe (Glide window snapping + OpenGestures custom swipes)
        if !swipeFiredInSession && active.count >= 3 && totalDist >= config.swipeThreshold {
            let direction: SwipeDirection
            if abs(totalDx) >= abs(totalDy) {
                direction = totalDx > 0 ? .right : .left
            } else {
                direction = totalDy > 0 ? .up : .down
            }
            swipeFiredInSession = true
            events.append(.swipe(fingers: sessionPeakFingers, direction: direction))
        }

        return events
    }

    private func finalizeSession(at timestamp: Double) -> [GestureEvent] {
        var events: [GestureEvent] = []
        defer { reset() }

        guard let startTime = sessionStartTime else {
            return events
        }

        let duration = timestamp - startTime

        if isMiddleDragging {
            events.append(.middleDragEnded)
            return events
        }

        if activeEdgeSide != nil || isTrackPointActive {
            return events
        }

        if sessionPeakFingers == 1 && duration <= 0.25 && sessionMaxDisplacement <= 0.04 {
            lastSingleTapEndTime = timestamp
            return events
        }

        // Multi-finger tap detection (MiddleClick + OpenGestures)
        if !swipeFiredInSession &&
            sessionPeakFingers >= 2 &&
            duration <= config.middleClickDrag.maxTapDuration &&
            sessionMaxDisplacement <= config.middleClickDrag.maxTapMovement {
            events.append(.multiTap(fingers: sessionPeakFingers))

            if config.middleClickDrag.middleClickEnabled &&
                sessionPeakFingers == config.middleClickDrag.middleClickFingers {
                events.append(.middleClick)
            }
        }

        return events
    }
}
