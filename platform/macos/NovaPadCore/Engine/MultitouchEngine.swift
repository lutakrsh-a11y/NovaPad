import CMultitouchBridge
import Foundation

public protocol MultitouchEngineDelegate: AnyObject {
    func multitouchEngine(_ engine: MultitouchEngine, didEmit event: GestureEvent)
    func multitouchEngine(_ engine: MultitouchEngine, didUpdateStatus status: String)
    func multitouchEngine(_ engine: MultitouchEngine, didUpdateContacts contacts: [TouchContact])
}

public extension MultitouchEngineDelegate {
    func multitouchEngine(_ engine: MultitouchEngine, didUpdateContacts contacts: [TouchContact]) {}
}

/// Thread-safe coordinator bridging Apple's MultitouchSupport.framework,
/// GestureRecognizer, ActionExecutor, and LinearTuningEngine.
public final class MultitouchEngine {
    public static let shared = MultitouchEngine()

    public weak var delegate: MultitouchEngineDelegate?
    public private(set) var isRunning = false
    public private(set) var activeDeviceCount: Int32 = 0
    public private(set) var lastStatus: String = "Idle"

    private let processingQueue = DispatchQueue(label: "com.novapad.multitouch", qos: .userInteractive)
    private let recognizer: GestureRecognizer
    private let executor: ActionExecutor
    private let linearTuning: LinearTuningEngine
    private var currentConfig: NovaPadConfig
    private var lastVisualUpdateTime: Double = 0

    public init(config: NovaPadConfig = .default) {
        self.currentConfig = config
        self.recognizer = GestureRecognizer(config: config)
        self.executor = ActionExecutor()
        self.linearTuning = LinearTuningEngine(config: config.linearTuning)
    }

    public func updateConfig(_ config: NovaPadConfig) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }
            self.currentConfig = config
            self.recognizer.config = config
            self.linearTuning.config = config.linearTuning
        }
    }

    @discardableResult
    public func start() -> Bool {
        guard !isRunning else { return true }
        guard nova_mt_is_available() else {
            let status = String(cString: nova_mt_last_status())
            updateStatus(status)
            return false
        }

        let started = nova_mt_start(novaMTCallback)
        activeDeviceCount = started
        isRunning = started > 0
        linearTuning.start()

        let status = String(cString: nova_mt_last_status())
        AppLogger.shared.log("MultitouchEngine started: \(status)")
        updateStatus(status)
        return isRunning
    }

    public func stop() {
        nova_mt_stop()
        linearTuning.stop()
        isRunning = false
        activeDeviceCount = 0
        processingQueue.async { [weak self] in
            self?.recognizer.reset()
        }
        AppLogger.shared.log("MultitouchEngine stopped")
        updateStatus("Stopped")
    }

    fileprivate func handleRawFrame(touches: [TouchContact], timestamp: Double) {
        processingQueue.async { [weak self] in
            guard let self = self else { return }
            let frame = TouchFrame(timestamp: timestamp, contacts: touches)

            // Throttle live visualizer updates (~30 FPS) to stay ultra-lightweight
            if (timestamp - self.lastVisualUpdateTime) >= 0.033 {
                self.lastVisualUpdateTime = timestamp
                let active = frame.activeContacts
                DispatchQueue.main.async {
                    self.delegate?.multitouchEngine(self, didUpdateContacts: active)
                }
            }

            let events = self.recognizer.process(frame: frame)
            guard !events.isEmpty else { return }

            let cfg = self.currentConfig
            for event in events {
                self.executor.perform(event: event, config: cfg)
                DispatchQueue.main.async {
                    self.delegate?.multitouchEngine(self, didEmit: event)
                }
            }
        }
    }

    private func updateStatus(_ status: String) {
        lastStatus = status
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.delegate?.multitouchEngine(self, didUpdateStatus: status)
        }
    }
}

private func novaMTCallback(
    device: UnsafeRawPointer?,
    touches: UnsafePointer<NovaMTTouch>?,
    count: Int32,
    timestamp: Double,
    frame: Int32
) {
    guard let touches = touches, count > 0 else { return }
    var contacts: [TouchContact] = []
    contacts.reserveCapacity(Int(count))

    for i in 0..<Int(count) {
        let raw = touches[i]
        let state = TouchState(rawValue: raw.state) ?? .notTracking
        contacts.append(
            TouchContact(
                fingerID: raw.fingerID,
                state: state,
                position: TouchPoint(x: raw.normalizedVector.position.x, y: raw.normalizedVector.position.y),
                velocity: TouchPoint(x: raw.normalizedVector.velocity.x, y: raw.normalizedVector.velocity.y),
                size: raw.majorAxis,
                pressure: raw.zTotal
            )
        )
    }

    MultitouchEngine.shared.handleRawFrame(touches: contacts, timestamp: timestamp)
}
