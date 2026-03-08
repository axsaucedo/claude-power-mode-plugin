import XCTest
@testable import PowerMode

final class ComboTrackerTests: XCTestCase {
    func testInitialState() {
        let tracker = ComboTracker()
        XCTAssertEqual(tracker.streak, 0)
        XCTAssertEqual(tracker.level, 0)
        XCTAssertEqual(tracker.maxStreak, 0)
    }

    func testIncrement() {
        let tracker = ComboTracker()
        tracker.increment()
        XCTAssertEqual(tracker.streak, 1)
        tracker.increment()
        XCTAssertEqual(tracker.streak, 2)
    }

    func testLevelEscalation() {
        let tracker = ComboTracker()
        // Level 0 → 1 at threshold 10
        for _ in 0..<10 {
            tracker.increment()
        }
        XCTAssertEqual(tracker.level, 1)

        // Level 1 → 2 at threshold 25
        for _ in 0..<15 {
            tracker.increment()
        }
        XCTAssertEqual(tracker.level, 2)

        // Level 2 → 3 at threshold 50
        for _ in 0..<25 {
            tracker.increment()
        }
        XCTAssertEqual(tracker.level, 3)
    }

    func testMaxStreak() {
        let tracker = ComboTracker()
        for _ in 0..<42 {
            tracker.increment()
        }
        XCTAssertEqual(tracker.maxStreak, 42)
        tracker.reset()
        XCTAssertEqual(tracker.maxStreak, 42)
        XCTAssertEqual(tracker.streak, 0)
    }

    func testReset() {
        let tracker = ComboTracker()
        for _ in 0..<20 {
            tracker.increment()
        }
        tracker.reset()
        XCTAssertEqual(tracker.streak, 0)
        XCTAssertEqual(tracker.level, 0)
    }

    func testExclamation() {
        let tracker = ComboTracker()
        // Exclamation at every 10 increments
        for _ in 0..<9 {
            tracker.increment()
        }
        XCTAssertNil(tracker.exclamation)
        tracker.increment() // 10th
        XCTAssertEqual(tracker.exclamation, "NICE!")

        for _ in 0..<10 {
            tracker.increment()
        }
        // At 20, should be "GREAT!"
        XCTAssertEqual(tracker.exclamation, "GREAT!")
    }

    func testSimulateCombo() {
        let tracker = ComboTracker()
        tracker.simulateCombo(count: 55)
        XCTAssertEqual(tracker.streak, 55)
        XCTAssertEqual(tracker.level, 3) // Past threshold 50
    }

    func testLevelChangeCallback() {
        let tracker = ComboTracker()
        var levels: [Int] = []
        tracker.onLevelChange = { level in
            levels.append(level)
        }
        for _ in 0..<25 {
            tracker.increment()
        }
        XCTAssertEqual(levels, [1, 2]) // Level changed at 10 and 25
    }

    func testResetCallback() {
        let tracker = ComboTracker()
        var resetCalled = false
        tracker.onReset = {
            resetCalled = true
        }
        tracker.increment()
        tracker.reset()
        XCTAssertTrue(resetCalled)
    }
}
