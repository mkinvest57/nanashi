import SwiftUI

/// Native sizing for the 21st Pill Morph Tabs and Stats Bento adaptations.
public enum NoopColdGlassMetrics {
    public static let labelTracking: CGFloat = 1.4
    public static let dockWidth: CGFloat = 390
    public static let dockCellHeight: CGFloat = 56

    /// Bounds of the visible selection inside the dock's equal, adjoining touch targets.
    /// Only the plate has a gap. Its centre always coincides with its target, in either reading direction.
    public static func dockSelectionBounds(in size: CGSize, index: Int, count: Int,
                                           rightToLeft: Bool) -> CGRect {
        guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0,
              index >= 0, index < count else { return .zero }
        let slotWidth = size.width / CGFloat(count)
        let physicalIndex = rightToLeft ? count - 1 - index : index
        let width = max(0, slotWidth - NoopMetrics.dockGap)
        return CGRect(x: (CGFloat(physicalIndex) + 0.5) * slotWidth - width / 2,
                      y: 0, width: width, height: size.height)
    }

    public static let heroRingDiameter: CGFloat = 120
    public static let heroValueSize: CGFloat = 64
    public static let compactValueSize: CGFloat = 28
    public static let sleepRingDiameter: CGFloat = 80
    public static let sleepRingWidth: CGFloat = 6
    public static let sleepDurationSize: CGFloat = 36
    public static let sleepSceneHeight: CGFloat = 320
    public static let sleepHeartRateHeight: CGFloat = 124
}
