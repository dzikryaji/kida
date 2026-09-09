import CoreGraphics
import Testing
@testable import Kida


@Suite("SAM coordinate conversions")
struct SAMAnchorMathTests {
    @Test("Given UIKit coordinates, when normalized and restored, then the vertical axis is inverted exactly once")
    func pointRoundTrip() {
        let viewSize = CGSize(width: 200, height: 400)
        let tap = CGPoint(x: 50, y: 100)

        let normalized = SAMAnchorMath.normalizedTargetPoint(tapInView: tap, viewSize: viewSize)
        let restored = SAMAnchorMath.screenPoint(fromNormalizedPoint: normalized, viewSize: viewSize)

        #expect(normalized == CGPoint(x: 0.25, y: 0.75))
        #expect(restored == tap)
    }

    @Test("Given invalid or out-of-range values, when converted, then current center fallback and clamping remain stable")
    func fallbackAndClamping() {
        #expect(SAMAnchorMath.normalizedTargetPoint(
            tapInView: CGPoint(x: 9, y: 9),
            viewSize: .zero
        ) == CGPoint(x: 0.5, y: 0.5))

        #expect(SAMAnchorMath.screenPoint(
            fromNormalizedPoint: CGPoint(x: -1, y: 2),
            viewSize: CGSize(width: 100, height: 200)
        ) == CGPoint(x: 0, y: 0))
    }

    @Test("Given a normalized bounding box, when projected, then origin and size match UIKit coordinates")
    func boundingBoxProjection() {
        let result = SAMAnchorMath.screenRect(
            fromNormalizedBoundingBox: CGRect(x: 0.2, y: 0.3, width: 0.4, height: 0.5),
            viewSize: CGSize(width: 100, height: 200)
        )

        #expect(abs(result.origin.x - 20) < 0.0001)
        #expect(abs(result.origin.y - 40) < 0.0001)
        #expect(abs(result.width - 40) < 0.0001)
        #expect(abs(result.height - 100) < 0.0001)
    }
}
