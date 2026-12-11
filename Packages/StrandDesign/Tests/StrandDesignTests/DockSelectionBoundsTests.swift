import XCTest
@testable import StrandDesign

final class DockSelectionBoundsTests: XCTestCase {
    func testEveryPlateIsCenteredOnItsTargetIncludingWithCoachHidden() {
        for count in [4, 5] {
            for screenWidth: CGFloat in [320, 375, 390, 430] {
                for compact in [false, true] {
                    let inset = compact ? NoopMetrics.space1 : NoopMetrics.dockInset
                    let cellHeight = compact ? NoopButtonMetrics.minHitTarget : NoopColdGlassMetrics.dockCellHeight
                    let railWidth = min(screenWidth - 2 * NoopMetrics.screenHPadding, NoopColdGlassMetrics.dockWidth)
                    let size = CGSize(width: railWidth - 2 * inset + NoopMetrics.dockGap, height: cellHeight)
                    let targetWidth = size.width / CGFloat(count)
                    XCTAssertGreaterThanOrEqual(min(targetWidth, cellHeight), NoopButtonMetrics.minHitTarget)

                    for index in 0..<count {
                        let bounds = NoopColdGlassMetrics.dockSelectionBounds(in: size, index: index,
                                                                             count: count, rightToLeft: false)
                        let mirrored = NoopColdGlassMetrics.dockSelectionBounds(in: size, index: index,
                                                                               count: count, rightToLeft: true)
                        XCTAssertEqual(bounds.midX, (CGFloat(index) + 0.5) * targetWidth, accuracy: 0.001)
                        XCTAssertEqual(bounds.width, targetWidth - NoopMetrics.dockGap, accuracy: 0.001)
                        XCTAssertEqual(bounds.height, cellHeight)
                        XCTAssertEqual(mirrored.midX, size.width - bounds.midX, accuracy: 0.001)
                        XCTAssertEqual(mirrored.size, bounds.size)
                    }
                }
            }
        }
    }

    func testUnmeasuredAndRemovedTabsHaveNoSelectionPlate() {
        let size = CGSize(width: 350, height: NoopColdGlassMetrics.dockCellHeight)
        XCTAssertEqual(NoopColdGlassMetrics.dockSelectionBounds(in: size, index: 0, count: 0, rightToLeft: false), .zero)
        XCTAssertEqual(NoopColdGlassMetrics.dockSelectionBounds(in: size, index: 4, count: 4, rightToLeft: true), .zero)
        XCTAssertEqual(NoopColdGlassMetrics.dockSelectionBounds(in: .zero, index: 0, count: 5, rightToLeft: false), .zero)
    }
}
