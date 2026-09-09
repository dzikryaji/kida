import CoreGraphics
import Foundation

struct DetectedObject: Identifiable, @unchecked Sendable {
    let id = UUID()
    var label: String
    var confidence: Float
    var capturedImage: CapturedImagePayload?
    var alternatives: [String]
    var visualContext: String?
    var objectIntelligence: ObjectIntelligenceCard?
}

struct ObjectSegmentation: @unchecked Sendable {
    var boundingBox: CGRect
    var centroid: CGPoint
    var maskPreviewImage: CapturedImagePayload?
}

enum SAMAnchorMath {
    static func normalizedTargetPoint(
        tapInView: CGPoint,
        viewSize: CGSize
    ) -> CGPoint {
        guard viewSize.width > 0, viewSize.height > 0 else {
            return CGPoint(x: 0.5, y: 0.5)
        }

        return CGPoint(
            x: clamp(tapInView.x / viewSize.width),
            y: clamp(1 - (tapInView.y / viewSize.height))
        )
    }

    static func screenPoint(
        fromNormalizedPoint point: CGPoint,
        viewSize: CGSize
    ) -> CGPoint {
        CGPoint(
            x: clamp(point.x) * viewSize.width,
            y: (1 - clamp(point.y)) * viewSize.height
        )
    }

    static func screenRect(
        fromNormalizedBoundingBox boundingBox: CGRect,
        viewSize: CGSize
    ) -> CGRect {
        let minX = clamp(boundingBox.minX)
        let maxX = clamp(boundingBox.maxX)
        let minY = clamp(boundingBox.minY)
        let maxY = clamp(boundingBox.maxY)

        return CGRect(
            x: minX * viewSize.width,
            y: (1 - maxY) * viewSize.height,
            width: max(0, maxX - minX) * viewSize.width,
            height: max(0, maxY - minY) * viewSize.height
        )
    }

    private static func clamp(_ value: CGFloat) -> CGFloat {
        min(max(value, 0), 1)
    }
}
