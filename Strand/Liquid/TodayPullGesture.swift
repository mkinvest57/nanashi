/// Native scroll phases delimit the gesture. Momentum and programmatic scrolling never arm it.
struct TodayPullGesture: Equatable {
    static let threshold = 80
    private static let disarmDistance = threshold - 8

    private(set) var isTracking = false
    private(set) var distance = 0
    private var armed = false
    private var didTick = false

    var progress: Double { Double(distance) / Double(Self.threshold) }

    mutating func begin() {
        self = Self()
        isTracking = true
    }

    /// Returns true for the first threshold crossing of this gesture only.
    mutating func update(distance: Int, available: Bool) -> Bool {
        guard isTracking else { return false }
        self.distance = available ? max(0, min(distance, Self.threshold)) : 0
        if self.distance < Self.disarmDistance { armed = false }
        if self.distance == Self.threshold { armed = true }
        guard armed, !didTick else { return false }
        didTick = true
        return true
    }

    mutating func end(available: Bool) -> Bool {
        let commit = isTracking && armed && available
        cancel()
        return commit
    }

    mutating func cancel() {
        self = Self()
    }
}
