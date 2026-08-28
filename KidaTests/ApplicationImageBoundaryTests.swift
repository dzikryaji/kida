import Testing
import UIKit
@testable import Kida

@Suite("Application image boundary")
struct ApplicationImageBoundaryTests {
    @Test("Detected objects carry opaque image payloads instead of exposing UIImage")
    func capturedImagePayload() {
        let image = UIImage()
        let payload = CapturedImagePayload(image: image)
        let detected = DetectedObject(
            label: "cup",
            confidence: 0.8,
            capturedImage: payload,
            boundingBox: nil,
            segmentation: nil,
            alternatives: []
        )

        #expect(detected.capturedImage?.image === image)
    }

    @Test("Segmentation previews use the same opaque payload boundary")
    func segmentationPreviewPayload() {
        let image = UIImage()
        let segmentation = ObjectSegmentation(
            boundingBox: .zero,
            centroid: .zero,
            areaFraction: 0,
            selectedInstanceIndex: 0,
            instanceCount: 1,
            maskPreviewImage: CapturedImagePayload(image: image)
        )

        #expect(segmentation.maskPreviewImage?.image === image)
    }
}

