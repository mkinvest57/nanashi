import XCTest
@testable import Strand

final class TodayPullGestureTests: XCTestCase {
    func testNativeReleaseSubmitsOnceAndInertiaCannotRearm() {
        var pull = TodayPullGesture()
        XCTAssertFalse(pull.update(distance: 100, available: true))
        pull.begin()
        XCTAssertFalse(pull.update(distance: 40, available: true))
        XCTAssertEqual(pull.progress, 0.5)
        XCTAssertTrue(pull.update(distance: 80, available: true))
        XCTAssertFalse(pull.update(distance: 77, available: true))
        XCTAssertTrue(pull.end(available: true))
        XCTAssertFalse(pull.update(distance: 95, available: true))
        XCTAssertFalse(pull.end(available: true))
        XCTAssertEqual(pull.distance, 0)
    }

    func testRetractionDisarmsAndRecrossingDoesNotRepeatFeedback() {
        var pull = TodayPullGesture()
        pull.begin()
        XCTAssertTrue(pull.update(distance: 96, available: true))
        XCTAssertFalse(pull.update(distance: 55, available: true))
        XCTAssertFalse(pull.end(available: true))
        pull.begin()
        XCTAssertTrue(pull.update(distance: 85, available: true))
        XCTAssertFalse(pull.update(distance: 45, available: true))
        XCTAssertFalse(pull.update(distance: 88, available: true))
        XCTAssertTrue(pull.end(available: true))
    }

    func testUnavailableInterruptedAndPartialGesturesDoNotRequestSync() {
        var pull = TodayPullGesture()
        pull.begin()
        XCTAssertFalse(pull.update(distance: 100, available: false))
        XCTAssertFalse(pull.end(available: true))
        pull.begin()
        XCTAssertTrue(pull.update(distance: 100, available: true))
        XCTAssertFalse(pull.end(available: false))
        pull.begin()
        XCTAssertTrue(pull.update(distance: 100, available: true))
        pull.cancel()
        XCTAssertFalse(pull.end(available: true))
        pull.begin()
        XCTAssertFalse(pull.update(distance: 65, available: true))
        XCTAssertFalse(pull.end(available: true))
    }
}
