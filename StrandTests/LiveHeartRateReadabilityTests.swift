import XCTest
import Combine
import WhoopProtocol
@testable import Strand

/// The live heart rate NOOP shows is cleared when the strap stops measuring, instead of the last reading standing on
/// every surface for as long as the link lasts.
@MainActor
final class LiveHeartRateReadabilityTests: XCTestCase {

    func testRealSteadyWhoopPacketsCanRefreshTheBannerWithoutRepublishingTheNumber() {
        let live = LiveState()
        var changes: [Int] = []
        var repeats: [Int] = []
        let observations = [
            live.$heartRate.compactMap { $0 }.sink { changes.append($0) },
            live.repeatedHeartRateReceipts.sink { repeats.append($0) }
        ]
        defer { observations.forEach { $0.cancel() } }

        live.heartRateSilence = 10_000
        XCTAssertTrue(live.receiveWhoopHeartRate(71))
        for _ in 0..<32 { XCTAssertFalse(live.receiveWhoopHeartRate(71)) }
        XCTAssertEqual(changes, [71])
        XCTAssertTrue(repeats.isEmpty, "A packet burst is bounded by the silence timer's existing rearm gate")

        // A zero gate makes the next receipt eligible without sleeping in the test. Merely
        // re-arming the timer still cannot emit a sample, even with no rate limit.
        live.heartRateSilence = 0
        live.noteReadableHeartRate()
        XCTAssertTrue(repeats.isEmpty)
        XCTAssertFalse(live.receiveWhoopHeartRate(71))
        XCTAssertTrue(live.receiveWhoopHeartRate(72))
        XCTAssertEqual(changes, [71, 72])
        XCTAssertEqual(repeats, [71])
    }

    func testWhatCountsAsReadable() {
        XCTAssertTrue(LiveHeartRateReadability.isReadable(bpm: 62, contact: .supportedDetected))
        XCTAssertTrue(LiveHeartRateReadability.isReadable(bpm: 62, contact: .unsupported))   // no contact flag at all
        XCTAssertFalse(LiveHeartRateReadability.isReadable(bpm: 62, contact: .supportedNotDetected))
        XCTAssertFalse(LiveHeartRateReadability.isReadable(bpm: 0, contact: .unsupported))
        XCTAssertFalse(LiveHeartRateReadability.isReadable(bpm: 29, contact: .supportedDetected))
        XCTAssertFalse(LiveHeartRateReadability.isReadable(bpm: 221, contact: .supportedDetected))
    }

    /// One or two unreadable samples while worn clear nothing; a third in a row does, once.
    func testOnlyARunOfUnreadableSamplesClears() {
        var gate = LiveHeartRateReadability()
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 0, contact: .unsupported))
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 0, contact: .unsupported))
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 64, contact: .supportedDetected))   // a glitch, then back
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 0, contact: .unsupported))
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 60, contact: .supportedNotDetected))
        XCTAssertTrue(gate.clearsShownHeartRate(bpm: 0, contact: .unsupported))
        XCTAssertFalse(gate.clearsShownHeartRate(bpm: 0, contact: .unsupported))   // still off: cleared already
    }

    /// Surfaces listen to the heart rate; by the time it is cleared, the R-R packet must be gone too, or the median
    /// rebuilt from it and the banner, handed the old values, went on showing a number.
    func testClearingLeavesNothingForAHeartRateListener() {
        let live = LiveState()
        live.setRRIntervals([800])
        live.heartRate = 70
        let seqBefore = live.rrSeq
        var seen: [(hr: Int?, rr: [Int])] = []
        var subscriptions = Set<AnyCancellable>()
        live.$heartRate.dropFirst().sink { hr in seen.append((hr, live.rr)) }.store(in: &subscriptions)

        live.clearLiveHeartRate()

        XCTAssertEqual(seen.count, 1)
        XCTAssertNil(seen.first?.hr)
        XCTAssertEqual(seen.first?.rr, [])
        XCTAssertNil(live.heartRate)
        XCTAssertEqual(live.rrSeq, seqBefore)   // no new packet: packet consumers are not woken
    }

    /// A WHOOP 5.0 off the wrist can go quiet with the link up: with no readable sample for the silence wait, the live
    /// heart rate is cleared (the 23 Sep log: the Lock Screen stayed at 93 without this).
    func testSilenceClearsTheHeartRate() {
        let live = LiveState()
        live.heartRateSilence = 0.3
        live.heartRate = 93
        live.noteReadableHeartRate()
        let cleared = expectation(description: "cleared")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            XCTAssertNil(live.heartRate)
            cleared.fulfill()
        }
        wait(for: [cleared], timeout: 3)
    }

    /// Samples arriving inside the wait keep it standing.
    func testSamplesKeepTheHeartRate() {
        let live = LiveState()
        live.heartRateSilence = 0.5
        live.heartRate = 93
        for i in 0..<10 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.1) { live.noteReadableHeartRate() }
        }
        let held = expectation(description: "held")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            XCTAssertEqual(live.heartRate, 93)
            held.fulfill()
        }
        wait(for: [held], timeout: 3)
    }
}
