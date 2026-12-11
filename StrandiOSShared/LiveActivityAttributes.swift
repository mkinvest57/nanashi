import Foundation
#if os(iOS)
import ActivityKit
#endif

/// Live Activity attributes for an active live-HR / workout session. Shared between the app (which
/// starts/updates the activity) and the widget extension (which renders it on the Lock Screen and in
/// the Dynamic Island).
public struct NOOPActivityAttributes {
    /// A heart-rate publication from the live sensor stream, timestamped when received.
    public struct PulseSample: Codable, Hashable, Sendable {
        public let receivedAt: Date
        public let bpm: Int

        public init(receivedAt: Date, bpm: Int) {
            self.receivedAt = receivedAt
            self.bpm = bpm
        }
    }

    public struct ContentState: Codable, Hashable {
        public var bpm: Int?
        public var recovery: Int?
        public var bonded: Bool
        // Effort / strain on NOOP's 0–100 axis (#446) — one more stat in the Dynamic Island expanded
        // region. OPTIONAL with a nil default so an activity started by an older build still decodes.
        public var effort: Int?
        public var recentPulse: [PulseSample]?

        public init(bpm: Int?, recovery: Int?, bonded: Bool, effort: Int? = nil, recentPulse: [PulseSample]? = nil) {
            self.bpm = bpm
            self.recovery = recovery
            self.bonded = bonded
            self.effort = effort
            self.recentPulse = recentPulse
        }

        /// Trace points ride an existing update and never schedule one. Keep every other
        /// displayed field in the original ActivityKit cadence comparison.
        var withoutPulseTrace: Self {
            var headline = self
            headline.recentPulse = nil
            return headline
        }
    }

    /// Static title shown for the session.
    public var title: String

    public init(title: String = "Live HR") {
        self.title = title
    }
}

#if os(iOS)
@available(iOS 16.1, *)
extension NOOPActivityAttributes: ActivityAttributes {}
#endif

/// One continuous segment of actual sensor publications. Snapshot reads never append a point.
struct LiveActivityPulseHistory {
    static let capacity = 16
    static let maximumGap: TimeInterval = 10
    static let window: TimeInterval = 45
    private var points: [NOOPActivityAttributes.PulseSample] = []
    private var sourceID: String?
    private var lastRRReceipt: Date?

    mutating func selectSource(_ id: String) {
        guard sourceID != id else { return }
        sourceID = id
        reset()
    }

    mutating func reset() {
        points.removeAll(keepingCapacity: true)
        lastRRReceipt = nil
    }

    mutating func receive(_ bpm: Int?, from source: String, at now: Date) {
        selectSource(source)
        guard let bpm, (30...220).contains(bpm) else {
            points.removeAll(keepingCapacity: true)
            return
        }
        let point = NOOPActivityAttributes.PulseSample(receivedAt: now, bpm: bpm)
        if let latest = points.last {
            let gap = now.timeIntervalSince(latest.receivedAt)
            if gap == 0 {
                points[points.count - 1] = point
                return
            }
            if gap < 0 || gap >= Self.maximumGap { reset() }
        }
        points.append(point)
        if points.count > Self.capacity { points.removeFirst() }
    }

    /// The existing headline falls back to the last R-R beat only when raw HR is unavailable.
    /// Keep its evidence separate so a beat cannot extend a cached raw HR measurement.
    mutating func receiveRR(_ intervals: [Int], from source: String, at now: Date) {
        selectSource(source)
        guard let last = intervals.last, last > 0, (30...220).contains(60_000.0 / Double(last)) else {
            lastRRReceipt = nil
            return
        }
        lastRRReceipt = now
    }

    func headline(bpm: Int?, rawHR: Int?, from source: String, at now: Date,
                  staleAfter: TimeInterval) -> (bpm: Int?, staleDate: Date) {
        let receivedAt = (30...220).contains(rawHR ?? 0) ? points.last?.receivedAt : lastRRReceipt
        guard let bpm, sourceID == source, let receivedAt, receivedAt <= now else {
            return (nil, now.addingTimeInterval(staleAfter))
        }
        let expiry = receivedAt.addingTimeInterval(staleAfter)
        return (now < expiry ? bpm : nil, expiry)
    }

    func recent(from source: String, at now: Date) -> [NOOPActivityAttributes.PulseSample]? {
        guard sourceID == source, let latest = points.last,
              (0..<Self.maximumGap).contains(now.timeIntervalSince(latest.receivedAt)) else { return nil }
        let cutoff = now.addingTimeInterval(-Self.window)
        let visible = points.drop(while: { $0.receivedAt < cutoff })
        return visible.count >= 2 ? Array(visible) : nil
    }
}
