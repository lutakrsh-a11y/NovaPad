import CoreGraphics
import Foundation

/// LinearMouse-style scroll event interceptor:
/// supports scroll reversal, speed multiplier, and optional acceleration flattening.
public final class LinearTuningEngine {
    public var config: LinearTuningConfig
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var isRunning = false

    public init(config: LinearTuningConfig = LinearTuningConfig()) {
        self.config = config
    }

    deinit {
        stop()
    }

    @discardableResult
    public func start() -> Bool {
        guard !isRunning else { return true }
        let mask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: { _, type, event, userInfo -> Unmanaged<CGEvent>? in
                guard let userInfo = userInfo else {
                    return Unmanaged.passUnretained(event)
                }
                let engine = Unmanaged<LinearTuningEngine>.fromOpaque(userInfo).takeUnretainedValue()
                if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                    if let tap = engine.eventTap {
                        CGEvent.tapEnable(tap: tap, enable: true)
                    }
                    return Unmanaged.passUnretained(event)
                }
                if type == .scrollWheel {
                    engine.applyTuning(to: event)
                }
                return Unmanaged.passUnretained(event)
            },
            userInfo: selfPtr
        ) else {
            return false
        }

        eventTap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        isRunning = true
        return true
    }

    public func stop() {
        guard isRunning else { return }
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isRunning = false
    }

    private func applyTuning(to event: CGEvent) {
        let cfg = config
        let sign: Double = cfg.reverseVerticalScroll ? -1.0 : 1.0
        let mult = cfg.scrollMultiplier * sign

        guard abs(mult - 1.0) > 0.001 || cfg.disableScrollAcceleration else {
            return
        }

        let deltaAxis1 = event.getDoubleValueField(.scrollWheelEventDeltaAxis1)
        let pointAxis1 = event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1)
        let fixedAxis1 = event.getDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1)

        if cfg.disableScrollAcceleration {
            let step: Double = deltaAxis1 > 0 ? 1.0 : (deltaAxis1 < 0 ? -1.0 : 0.0)
            event.setDoubleValueField(.scrollWheelEventDeltaAxis1, value: step * mult)
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: step * 10.0 * mult)
            event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: step * 10.0 * mult)
        } else {
            event.setDoubleValueField(.scrollWheelEventDeltaAxis1, value: deltaAxis1 * mult)
            event.setDoubleValueField(.scrollWheelEventPointDeltaAxis1, value: pointAxis1 * mult)
            event.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: fixedAxis1 * mult)
        }
    }
}
