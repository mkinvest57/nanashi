import Foundation

/// Dashboard readers wait for a single worker. Requests received during its reads
/// require another pass because their callers may have just committed new data.
@MainActor
final class DashboardRefreshQueue {
    private let read: @MainActor () async -> Void
    private var worker: Task<Void, Never>?
    private(set) var hasPendingRequest = false

    init(read: @escaping @MainActor () async -> Void) {
        self.read = read
    }

    func request() -> Task<Void, Never> {
        hasPendingRequest = true
        if let worker { return worker }

        let task = Task {
            repeat {
                hasPendingRequest = false
                await read()
            } while hasPendingRequest
            worker = nil
        }
        worker = task
        return task
    }
}
