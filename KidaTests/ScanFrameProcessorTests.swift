import CoreVideo
import Testing
import UIKit
@testable import Kida


@Suite("Scan frame processing")
struct ScanFrameProcessorTests {
    @Test("Capture, normalized center target, centroid placement, and JPEG are preserved")
    func centroidResult() async throws {
        let segmentation = ObjectSegmentation(
            boundingBox: CGRect(x: 0.1, y: 0.2, width: 0.4, height: 0.5),
            centroid: CGPoint(x: 0.25, y: 0.75),
            areaFraction: 0.2,
            selectedInstanceIndex: 1,
            instanceCount: 1,
            maskPreviewImage: nil
        )
        let segmenter = FakeSegmenter(result: segmentation)
        let capture = FakeScanFrameCapturer(jpegData: Data([1, 2, 3]))
        let processor = ScanFrameProcessor(segmenter: segmenter, capturer: capture)

        let result = try await processor.process(
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            guidePoint: CGPoint(x: 80, y: 90),
            viewSize: CGSize(width: 200, height: 400),
            capturedFrame: nil
        )

        #expect(segmenter.targetPoints == [CGPoint(x: 0.4, y: 0.775)])
        #expect(result.placementPoint == CGPoint(x: 50, y: 100))
        #expect(result.segmentation?.centroid == segmentation.centroid)
        #expect(result.jpegData == Data([1, 2, 3]))
        #expect(result.image != nil)
    }

    @Test("Nil segmentation preserves capture and falls back to the guide point")
    func nilFallback() async throws {
        let capture = FakeScanFrameCapturer(jpegData: Data([9]))
        let processor = ScanFrameProcessor(
            segmenter: FakeSegmenter(result: nil),
            capturer: capture
        )
        let guide = CGPoint(x: 44, y: 55)

        let result = try await processor.process(
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            guidePoint: guide,
            viewSize: CGSize(width: 100, height: 100),
            capturedFrame: nil
        )

        #expect(result.placementPoint == guide)
        #expect(result.segmentation == nil)
        #expect(result.jpegData == Data([9]))
    }

    @Test("Cancellation is surfaced and no result is emitted")
    func cancellation() async throws {
        let segmenter = ControllableSegmenter()
        let processor = ScanFrameProcessor(
            segmenter: segmenter,
            capturer: FakeScanFrameCapturer(jpegData: Data([1]))
        )
        let task = Task {
            try await processor.process(
                pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
                guidePoint: .zero,
                viewSize: CGSize(width: 10, height: 10),
                capturedFrame: nil
            )
        }
        while segmenter.segmentCallCount == 0 { await Task.yield() }
        task.cancel()
        segmenter.resume(returning: nil)

        await #expect(throws: CancellationError.self) {
            _ = try await task.value
        }
    }

    private func makePixelBuffer() throws -> CVPixelBuffer {
        var pixelBuffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault, 2, 2, kCVPixelFormatType_32BGRA, nil, &pixelBuffer
        )
        #expect(status == kCVReturnSuccess)
        return try #require(pixelBuffer)
    }
}

private struct FakeScanFrameCapturer: ScanFrameCapturing {
    let jpegData: Data

    func capture(from pixelBuffer: PixelBufferReference) -> CapturedScanFrame {
        CapturedScanFrame(
            image: CapturedImagePayload(image: UIImage()),
            jpegData: jpegData
        )
    }
}
