import XCTest

final class PulsePresentationTests: XCTestCase {
    func testFreshReadingCanAppearBeforeThereAreEnoughPointsForATrace() {
        let value = NanashiPulseData(bpm: 75, recovery: nil, effort: nil, isStale: false, samples: [])
        XCTAssertEqual(value.reading, 75)
        XCTAssertFalse(value.hasTrace)
        XCTAssertFalse(value.hasScores)
    }

    func testStaleOrMissingReadingHidesHistoryButPreservesDailyScores() {
        let start = Date(timeIntervalSince1970: 100)
        let samples = [(time: start, bpm: 73), (time: start.addingTimeInterval(3), bpm: 75)]
        for (bpm, stale) in [(75 as Int?, true), (nil, false), (0, false)] {
            let value = NanashiPulseData(bpm: bpm, recovery: 0, effort: nil, isStale: stale, samples: samples)
            XCTAssertNil(value.reading)
            XCTAssertFalse(value.hasTrace)
            XCTAssertTrue(value.hasScores)
        }
        let live = NanashiPulseData(bpm: 75, recovery: nil, effort: 41, isStale: false, samples: samples)
        XCTAssertTrue(live.hasTrace)
    }
}
