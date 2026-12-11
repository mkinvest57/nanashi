import Foundation

/// A request joins the first pass that has not started reading yet. Readers arriving
/// during a pass share one successor because their callers may have just committed
/// new data. Each caller waits only for its own pass, even under a steady stream of writes.
@MainActor
final class DashboardRefreshQueue {
    private let read: @MainActor () async -> Void
    private var lastPass: Task<Void, Never>?
    private var waitingToStart: Task<Void, Never>?

    init(read: @escaping @MainActor () async -> Void) {
        self.read = read
    }

    func request() -> Task<Void, Never> {
        if let waitingToStart { return waitingToStart }

        let previous = lastPass
        let task = Task {
            await previous?.value
            waitingToStart = nil
            await read()
            if waitingToStart == nil { lastPass = nil }
        }
        lastPass = task
        waitingToStart = task
        return task
    }
}
