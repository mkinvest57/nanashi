import XCTest
@testable import Strand

final class LiveActivityPulseHistoryTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    func testReadsNeverMakePointsAndEqualPublishedMeasurementsRemainDistinct() throws {
        var history = LiveActivityPulseHistory()
        history.receive(70, from: "strap", at: start)
        XCTAssertNil(history.recent(from: "strap", at: start.addingTimeInterval(1)))
        history.receive(70, from: "strap", at: start.addingTimeInterval(3))
        let points = try XCTUnwrap(history.recent(from: "strap", at: start.addingTimeInterval(4)))
        XCTAssertEqual(points.map(\.bpm), [70, 70])
        XCTAssertEqual(points.map(\.receivedAt), [start, start.addingTimeInterval(3)])
        XCTAssertEqual(history.recent(from: "strap", at: start.addingTimeInterval(5)), points)
        XCTAssertNil(history.recent(from: "strap", at: start.addingTimeInterval(13)))
    }

    func testDisconnectPauseSourceChangesAndSilenceBreakTheSegment() {
        var history = LiveActivityPulseHistory()
        func read(_ bpm: Int?, at seconds: TimeInterval) {
            history.receive(bpm, from: "strap", at: start.addingTimeInterval(seconds))
        }
        func visible(at seconds: TimeInterval) -> [Int]? {
            history.recent(from: "strap", at: start.addingTimeInterval(seconds))?.map(\.bpm)
        }
        read(71, at: 0)
        read(72, at: 1)
        history.reset()
        read(73, at: 2)
        XCTAssertNil(visible(at: 2))
        read(74, at: 3)
        read(nil, at: 4)
        read(75, at: 5)
        XCTAssertNil(visible(at: 5))
        history.selectSource("another strap")
        history.selectSource("strap")
        read(76, at: 6)
        XCTAssertNil(visible(at: 6))
        read(77, at: 16)
        XCTAssertNil(visible(at: 16))
        read(78, at: 17)
        XCTAssertEqual(visible(at: 17), [77, 78])
        read(79, at: 10)
        XCTAssertNil(visible(at: 10))
    }

    func testTraceIsBoundedByTimeAndCountAndFitsTheActivityPayload() throws {
        var history = LiveActivityPulseHistory()
        for offset in 0..<100 {
            history.receive(60 + offset % 10, from: "strap", at: start.addingTimeInterval(Double(offset)))
        }
        let now = start.addingTimeInterval(99)
        let dense = try XCTUnwrap(history.recent(from: "strap", at: now))
        XCTAssertEqual(dense.count, LiveActivityPulseHistory.capacity)
        XCTAssertEqual(dense.last?.receivedAt, now)
        let state = NOOPActivityAttributes.ContentState(bpm: 69, recovery: 85, bonded: true, effort: 40, recentPulse: dense)
        let data = try JSONEncoder().encode(state)
        XCTAssertLessThan(data.count, 4096)
        XCTAssertEqual(try JSONDecoder().decode(NOOPActivityAttributes.ContentState.self, from: data), state)

        history.reset()
        for offset in stride(from: 0, through: 90, by: 9) {
            history.receive(68, from: "strap", at: start.addingTimeInterval(Double(offset)))
        }
        let sparse = try XCTUnwrap(history.recent(from: "strap", at: start.addingTimeInterval(90)))
        XCTAssertEqual(sparse.first?.receivedAt, start.addingTimeInterval(45))
        XCTAssertNil(history.recent(from: "another strap", at: start.addingTimeInterval(90)))
    }

    func testOldPayloadDecodesAndTraceAloneNeverMakesAPushDue() throws {
        let legacy = Data(#"{"bpm":70,"recovery":80,"bonded":true}"#.utf8)
        let prior = try JSONDecoder().decode(NOOPActivityAttributes.ContentState.self, from: legacy)
        XCTAssertNil(prior.recentPulse)
        let sample = NOOPActivityAttributes.PulseSample(receivedAt: start, bpm: 71)
        var enriched = prior
        enriched.recentPulse = [sample]
        XCTAssertEqual(enriched.withoutPulseTrace, prior)
        XCTAssertFalse(LiveHRBannerPushPolicy.due(shown: enriched.withoutPulseTrace, next: prior,
                                                  reading: \.bpm, sinceLastPush: 3, staleAfter: 30))
        XCTAssertTrue(LiveHRBannerPushPolicy.due(shown: enriched.withoutPulseTrace, next: prior,
                                                 reading: \.bpm, sinceLastPush: 15, staleAfter: 30))
        var paused = prior
        paused.bpm = nil
        XCTAssertTrue(LiveHRBannerPushPolicy.due(shown: enriched.withoutPulseTrace, next: paused,
                                                 reading: \.bpm, sinceLastPush: 1, staleAfter: 30))
    }
}
