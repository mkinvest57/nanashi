import XCTest
@testable import StrandDesign

final class NestedRadiusTests: XCTestCase {
    func testBorderAndContentPaddingAreCountedOnce() {
        XCTAssertEqual(NoopVisualStyle.nestedRadius(outer: 12, padding: 4, border: 0, preferred: 10), 8)
        XCTAssertEqual(NoopVisualStyle.nestedRadius(outer: 12, padding: 4, border: 1, preferred: 10), 7)
    }

    func testDeepInsetContinuouslyRecoversIndependentRadius() {
        let radii = [6, 9, 12, 30].map {
            NoopVisualStyle.nestedRadius(outer: 12, padding: CGFloat($0), border: 0, preferred: 10)
        }
        XCTAssertEqual(radii, [6, 8, 10, 10])
    }
}
