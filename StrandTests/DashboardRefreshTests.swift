import XCTest
import WhoopStore
@testable import Strand

final class DashboardRefreshTests: XCTestCase {
    @MainActor
    func testBurstDuringReadRunsOneTrailingPassAndWaitsForItsResult() async {
        var input = 1
        var readings: [Int] = []
        var duringRead: (() -> Void)?
        var trailingPass: Task<Void, Never>?
        let trailingStarted = expectation(description: "trailing pass started")
        let firstFinished = expectation(description: "first caller returned while the trailing pass is paused")
        var releaseTrailing: CheckedContinuation<Void, Never>?
        var queue: DashboardRefreshQueue!
        queue = DashboardRefreshQueue {
            readings.append(input)
            if readings.count == 1 { duringRead?() }
            if readings.count == 2 {
                await withCheckedContinuation { wait in
                    releaseTrailing = wait
                    trailingStarted.fulfill()
                }
            }
        }
        defer { queue = nil }
        duringRead = {
            input = 2
            for _ in 0..<12 { trailingPass = queue.request() }
        }
        let first = queue.request()
        for _ in 0..<12 { _ = queue.request() }
        Task { await first.value; firstFinished.fulfill() }
        await fulfillment(of: [trailingStarted, firstFinished], timeout: 5)
        releaseTrailing?.resume()
        await trailingPass?.value
        XCTAssertEqual(readings, [1, 2])

        input = 3
        await queue.request().value
        XCTAssertEqual(readings, [1, 2, 3])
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
