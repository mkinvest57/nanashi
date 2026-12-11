import XCTest
import WhoopStore
@testable import Strand

final class DashboardRefreshTests: XCTestCase {
    @MainActor
    func testBurstDuringReadRunsOneTrailingPassAndWaitsForItsResult() async {
        var input = 1
        var readings: [Int] = []
        var published: [Int] = []
        var duringRead: (() -> Void)?
        var queue: DashboardRefreshQueue!
        queue = DashboardRefreshQueue {
            let snapshot = input
            readings.append(snapshot)
            duringRead?()
            if !queue.hasPendingRequest { published.append(snapshot) }
        }
        defer { queue = nil }
        duringRead = {
            duringRead = nil
            // A write commits after this pass read its inputs. Multiple consumers
            // ask for the new state before it can publish the old snapshot.
            input = 2
            for _ in 0..<12 { _ = queue.request() }
        }
        let first = queue.request()
        for _ in 0..<12 { _ = queue.request() }
        await first.value
        XCTAssertEqual(readings, [1, 2])
        XCTAssertEqual(published, [2])

        input = 3
        await queue.request().value
        XCTAssertEqual(readings, [1, 2, 3])
        XCTAssertEqual(published, [2, 3])
    }

    @MainActor
    func testRefreshKeepsOldSleepWhenRecentSleepArrivesAndOnDuplicate() async throws {
        let store = try await WhoopStore.inMemory()
        let device = "my-whoop"
        try await store.upsertDevice(id: device, mac: nil, name: "WHOOP")
        let repo = Repository(deviceId: device)
        repo.setStoreForTesting(store)

        let recent = Int(Date().timeIntervalSince1970) - 86_400
        let archived = recent - 365 * 86_400
        func night(_ start: Int) -> CachedSleepSession {
            CachedSleepSession(startTs: start, endTs: start + 28_800, efficiency: 0.9,
                               restingHr: 52, avgHrv: 60, stagesJSON: nil)
        }

        _ = try await store.upsertSleepSessions([night(archived)], deviceId: device)
        await repo.refresh()
        XCTAssertEqual(repo.sleeps.map(\.startTs), [archived])
        _ = try await store.upsertSleepSessions([night(recent)], deviceId: device)
        await repo.refresh()
        XCTAssertEqual(Set(repo.sleeps.map(\.startTs)), [archived, recent])
        let version = repo.refreshSeq
        await repo.refresh()
        XCTAssertEqual(repo.refreshSeq, version)
        XCTAssertEqual(Set(repo.sleeps.map(\.startTs)), [archived, recent])
    }
}
