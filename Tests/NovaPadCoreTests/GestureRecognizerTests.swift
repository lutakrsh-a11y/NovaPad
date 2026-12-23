import XCTest
@testable import NovaPadCore

final class GestureRecognizerTests: XCTestCase {
    func testThreeFingerTapTriggersMiddleClick() {
        let recognizer = GestureRecognizer(config: .default)

        let down = TouchFrame(
            timestamp: 1.00,
            contacts: [
                TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.40, y: 0.50)),
                TouchContact(fingerID: 2, state: .touching, position: TouchPoint(x: 0.50, y: 0.50)),
                TouchContact(fingerID: 3, state: .touching, position: TouchPoint(x: 0.60, y: 0.50))
            ]
        )
        XCTAssertTrue(recognizer.process(frame: down).isEmpty)

        let up = TouchFrame(timestamp: 1.12, contacts: [])
        let events = recognizer.process(frame: up)

        XCTAssertEqual(events, [.multiTap(fingers: 3), .middleClick])
    }

    func testThreeFingerDragEmitsBeginMoveAndEnd() {
        var config = NovaPadConfig.default
        config.middleClickDrag.dragActivationDistance = 0.02
        config.middleClickDrag.dragSensitivity = 1000
        let recognizer = GestureRecognizer(config: config)

        let f1 = TouchFrame(
            timestamp: 2.00,
            contacts: [
                TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.40, y: 0.50)),
                TouchContact(fingerID: 2, state: .touching, position: TouchPoint(x: 0.50, y: 0.50)),
                TouchContact(fingerID: 3, state: .touching, position: TouchPoint(x: 0.60, y: 0.50))
            ]
        )
        XCTAssertTrue(recognizer.process(frame: f1).isEmpty)

        let f2 = TouchFrame(
            timestamp: 2.08,
            contacts: [
                TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.45, y: 0.50)),
                TouchContact(fingerID: 2, state: .touching, position: TouchPoint(x: 0.55, y: 0.50)),
                TouchContact(fingerID: 3, state: .touching, position: TouchPoint(x: 0.65, y: 0.50))
            ]
        )
        let dragEvents = recognizer.process(frame: f2)
        XCTAssertEqual(dragEvents.count, 2)
        XCTAssertEqual(dragEvents[0], .middleDragBegan)
        if case .middleDragMoved(let dx, let dy) = dragEvents[1] {
            XCTAssertEqual(dx, 50.0, accuracy: 0.5)
            XCTAssertEqual(dy, 0.0, accuracy: 0.5)
        } else {
            XCTFail("Expected middleDragMoved")
        }

        let endEvents = recognizer.process(frame: TouchFrame(timestamp: 2.15, contacts: []))
        XCTAssertEqual(endEvents, [.middleDragEnded])
    }

    func testFourFingerSwipeRight() {
        let recognizer = GestureRecognizer(config: .default)

        let start = TouchFrame(
            timestamp: 3.00,
            contacts: (1...4).map { i in
                TouchContact(fingerID: Int32(i), state: .touching, position: TouchPoint(x: 0.25 + Float(i) * 0.05, y: 0.50))
            }
        )
        _ = recognizer.process(frame: start)

        let moved = TouchFrame(
            timestamp: 3.12,
            contacts: (1...4).map { i in
                TouchContact(fingerID: Int32(i), state: .touching, position: TouchPoint(x: 0.45 + Float(i) * 0.05, y: 0.51))
            }
        )
        let events = recognizer.process(frame: moved)
        XCTAssertEqual(events, [.swipe(fingers: 4, direction: .right)])
    }

    func testLeftEdgeSliderEmitsEdgeSlide() {
        let recognizer = GestureRecognizer(config: .default)

        let start = TouchFrame(
            timestamp: 4.00,
            contacts: [TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.03, y: 0.30))]
        )
        XCTAssertTrue(recognizer.process(frame: start).isEmpty)

        let slide = TouchFrame(
            timestamp: 4.06,
            contacts: [TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.03, y: 0.40))]
        )
        let events = recognizer.process(frame: slide)
        XCTAssertEqual(events.count, 1)
        if case .edgeSlide(let side, let deltaY) = events[0] {
            XCTAssertEqual(side, .left)
            XCTAssertGreaterThan(deltaY, 0.09)
        } else {
            XCTFail("Expected edgeSlide event")
        }
    }

    func testDisabledEngineEmitsNothing() {
        var config = NovaPadConfig.default
        config.engineEnabled = false
        let recognizer = GestureRecognizer(config: config)

        let down = TouchFrame(
            timestamp: 5.0,
            contacts: (1...3).map { i in
                TouchContact(fingerID: Int32(i), state: .touching, position: TouchPoint(x: 0.4 + Float(i) * 0.05, y: 0.5))
            }
        )
        XCTAssertTrue(recognizer.process(frame: down).isEmpty)
        XCTAssertTrue(recognizer.process(frame: TouchFrame(timestamp: 5.1, contacts: [])).isEmpty)
    }

    func testRightEdgeSliderAndReset() {
        let recognizer = GestureRecognizer(config: .default)
        let start = TouchFrame(
            timestamp: 6.00,
            contacts: [TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.97, y: 0.70))]
        )
        _ = recognizer.process(frame: start)

        let slideDown = TouchFrame(
            timestamp: 6.08,
            contacts: [TouchContact(fingerID: 1, state: .touching, position: TouchPoint(x: 0.97, y: 0.55))]
        )
        let events = recognizer.process(frame: slideDown)
        XCTAssertEqual(events.count, 1)
        if case .edgeSlide(let side, let deltaY) = events[0] {
            XCTAssertEqual(side, .right)
            XCTAssertLessThan(deltaY, -0.14)
        } else {
            XCTFail("Expected right edge slide")
        }

        // Release should not emit a tap after edge slide
        XCTAssertTrue(recognizer.process(frame: TouchFrame(timestamp: 6.15, contacts: [])).isEmpty)
    }
}
