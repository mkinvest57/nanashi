import XCTest
@testable import Strand

final class WidgetSnapshotTests: XCTestCase {
    @MainActor
    func testLiveActivityTapDeliversOnlyThePulseAfterLaunchAndWhenAlreadyOpen() throws {
        let router = NavRouter()
        let link = try XCTUnwrap(LiveHeartRateActivityLink.url)
        router.openActiveWorkout()
        LiveHeartRateActivityLink.handle(link, openLiveHeartRate: router.openLiveHeartRate)
        XCTAssertFalse(router.presentActiveWorkout)
        XCTAssertNil(router.takePendingDestination(whenReady: false))
        XCTAssertEqual(router.takePendingDestination(whenReady: true), .liveHeartRate)
        XCTAssertNil(router.takePendingDestination(whenReady: true))

        router.openCoach()
        for address in ["noop://coach", "noop://import-health", "noop://oura/callback",
                        "noop://live-heart-rate?startWorkout=1", "https://live-heart-rate"] {
            LiveHeartRateActivityLink.handle(try XCTUnwrap(URL(string: address)), openLiveHeartRate: router.openLiveHeartRate)
        }
        XCTAssertEqual(router.takePendingDestination(whenReady: true), .coach)
        LiveHeartRateActivityLink.handle(link, openLiveHeartRate: router.openLiveHeartRate)
        XCTAssertEqual(router.takePendingDestination(whenReady: true), .liveHeartRate)
        XCTAssertFalse(router.presentActiveWorkout)
    }

    @MainActor
    func testColdCoachWidgetLinkWaitsForLaunchGatesAndIsDeliveredOnce() throws {
        let router = NavRouter()
        let link = try XCTUnwrap(CoachBriefWidgetLink.url)
        CoachBriefWidgetLink.handle(link, openCoach: router.openCoach)
        XCTAssertNil(router.takePendingDestination(whenReady: false))
        XCTAssertEqual(router.takePendingDestination(whenReady: true), .coach)
        XCTAssertNil(router.takePendingDestination(whenReady: true))

        for address in ["noop://import-health", "noop://oura/callback", "https://coach"] {
            CoachBriefWidgetLink.handle(try XCTUnwrap(URL(string: address)), openCoach: router.openCoach)
        }
        XCTAssertNil(router.requestedDestination)

        CoachBriefWidgetLink.handle(link, openCoach: router.openCoach)
        XCTAssertEqual(router.takePendingDestination(whenReady: true), .coach)
    }

    func testAltStoreProvisionedGroupWinsOverBuildTimeIdentifier() {
        let configured = "group.com.noopapp.noop.staging"
        let remapped = configured + ".TEAM123456"

        XCTAssertEqual(
            WidgetSnapshot.resolveSuiteName(infoDictionary: [
                "AppGroupIdentifier": configured,
                "ALTAppGroups": [remapped]
            ]),
            remapped
        )
    }

    func testXcodeBuildFallsBackToConfiguredGroup() {
        XCTAssertEqual(
            WidgetSnapshot.resolveSuiteName(infoDictionary: [
                "AppGroupIdentifier": "group.example.noop"
            ]),
            "group.example.noop"
        )
    }

    func testUnrelatedAltStoreGroupsDoNotOverrideConfiguredGroup() {
        XCTAssertEqual(
            WidgetSnapshot.resolveSuiteName(infoDictionary: [
                "AppGroupIdentifier": "group.example.noop",
                "ALTAppGroups": [
                    "group.example.first",
                    "group.example.second"
                ]
            ]),
            "group.example.noop"
        )
    }

    func testSingleProvisionedGroupIsUsableWithoutConfiguredIdentifier() {
        XCTAssertEqual(
            WidgetSnapshot.resolveSuiteName(infoDictionary: [
                "ALTAppGroups": ["group.example.noop.TEAM123456"]
            ]),
            "group.example.noop.TEAM123456"
        )
    }

    func testRuntimeUnavailableSnapshotContainsNoDemoValues() {
        let snapshot = WidgetSnapshot.unavailable

        XCTAssertNil(snapshot.recovery)
        XCTAssertNil(snapshot.bpm)
        XCTAssertNil(snapshot.batteryPct)
        XCTAssertFalse(snapshot.bonded)
    }

    private func renderedSnapshot(updated: Date = Date(timeIntervalSince1970: 1_700_000_000)) -> WidgetSnapshot {
        WidgetSnapshot(recovery: 72, bpm: 58, batteryPct: 84, bonded: true, updated: updated,
                       effort: 38, rest: 81, hrv: 64, restingHr: 52,
                       effortDisplay: "38", effortWhoop: false)
    }

    func testRenderedContentFirstPublishAlwaysChanges() {
        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: nil, to: renderedSnapshot()))
    }

    func testRenderedContentIgnoresTimestampOnlyChange() {
        let previous = renderedSnapshot()
        let next = renderedSnapshot(updated: previous.updated.addingTimeInterval(900))

        XCTAssertFalse(WidgetSnapshot.renderedContentChanged(from: previous, to: next))
    }

    func testRenderedContentDetectsLiveFieldChange() {
        let previous = renderedSnapshot()
        var next = previous
        next.bpm = 59

        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: previous, to: next))
    }

    func testRenderedContentDetectsScoreFieldChange() {
        let previous = renderedSnapshot()
        var next = previous
        next.rest = 82

        XCTAssertTrue(WidgetSnapshot.renderedContentChanged(from: previous, to: next))
    }

    func testLiveUpdateReusesSnapshotWithinSameLocalDay() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let previous = renderedSnapshot(updated: Date(timeIntervalSince1970: 1_700_000_000))
        let oneHourLater = previous.updated.addingTimeInterval(3_600)

        XCTAssertFalse(WidgetSnapshot.liveUpdateRequiresFullBuild(
            previous: previous, now: oneHourLater, calendar: calendar))
    }

    func testLiveUpdateRequiresFullBuildAfterLocalDayRollover() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let previous = renderedSnapshot(updated: Date(timeIntervalSince1970: 1_700_000_000))
        let nextDay = previous.updated.addingTimeInterval(86_400)

        XCTAssertTrue(WidgetSnapshot.liveUpdateRequiresFullBuild(
            previous: previous, now: nextDay, calendar: calendar))
        XCTAssertTrue(WidgetSnapshot.liveUpdateRequiresFullBuild(
            previous: nil, now: nextDay, calendar: calendar))
    }
}
