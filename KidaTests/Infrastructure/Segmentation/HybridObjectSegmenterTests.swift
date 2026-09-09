import CoreVideo
import Testing
import UIKit
@testable import Kida


@Suite("Hybrid object segmentation")
struct HybridObjectSegmenterTests {
    @MainActor
    @Test("SAM success returns immediately and preserves request arguments")
    func primarySuccessSkipsFallback() async throws {
        let expected = segmentation(at: CGPoint(x: 0.2, y: 0.7))
        let primary = RecordingSegmenter(result: expected)
        let fallback = RecordingSegmenter(result: segmentation(at: .zero))
        let segmenter = HybridObjectSegmenter(primary: primary, fallback: fallback)
        let pixelBuffer = PixelBufferReference(value: try makePixelBuffer())
        let target = CGPoint(x: 0.25, y: 0.75)

        let result = await segmenter.segment(
            pixelBuffer: pixelBuffer,
            targetPoint: target,
            includePreview: true
        )

        #expect(result?.centroid == expected.centroid)
        #expect(primary.calls.count == 1)
        #expect(primary.calls[0].targetPoint == target)
        #expect(primary.calls[0].includePreview)
        #expect(primary.calls[0].pixelBuffer === pixelBuffer.value)
        #expect(fallback.calls.isEmpty)
    }

    @MainActor
    @Test("SAM failure calls Vision once with the same request")
    func primaryFailureUsesFallback() async throws {
        let expected = segmentation(at: CGPoint(x: 0.6, y: 0.4))
        let primary = RecordingSegmenter(result: nil)
        let fallback = RecordingSegmenter(result: expected)
        let segmenter = HybridObjectSegmenter(primary: primary, fallback: fallback)
        let pixelBuffer = PixelBufferReference(value: try makePixelBuffer())
        let target = CGPoint(x: 0.4, y: 0.3)

        let result = await segmenter.segment(
            pixelBuffer: pixelBuffer,
            targetPoint: target,
            includePreview: false
        )

        #expect(result?.centroid == expected.centroid)
        #expect(primary.calls.count == 1)
        #expect(fallback.calls.count == 1)
        #expect(fallback.calls[0].targetPoint == target)
        #expect(fallback.calls[0].includePreview == false)
        #expect(fallback.calls[0].pixelBuffer === pixelBuffer.value)
    }

    @MainActor
    @Test("Missing target skips SAM and lets Vision choose a foreground instance")
    func missingTargetUsesFallbackOnly() async throws {
        let fallback = RecordingSegmenter(result: segmentation(at: CGPoint(x: 0.5, y: 0.5)))
        let primary = RecordingSegmenter(result: nil)
        let segmenter = HybridObjectSegmenter(primary: primary, fallback: fallback)

        _ = await segmenter.segment(
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            targetPoint: nil,
            includePreview: false
        )

        #expect(primary.calls.isEmpty)
        #expect(fallback.calls.count == 1)
        #expect(fallback.calls[0].targetPoint == nil)
    }

    @MainActor
    @Test("Cancellation while SAM is running discards its late success")
    func cancellationDiscardsLatePrimarySuccess() async throws {
        let primary = ControllableSegmenter()
        let fallback = RecordingSegmenter(result: segmentation(at: .zero))
        let segmenter = HybridObjectSegmenter(primary: primary, fallback: fallback)
        let pixelBuffer = PixelBufferReference(value: try makePixelBuffer())
        let task = Task {
            await segmenter.segment(
                pixelBuffer: pixelBuffer,
                targetPoint: CGPoint(x: 0.5, y: 0.5),
                includePreview: false
            )
        }
        while primary.segmentCallCount == 0 { await Task.yield() }

        task.cancel()
        primary.resume(returning: segmentation(at: CGPoint(x: 0.4, y: 0.6)))
        let result = await task.value

        #expect(result == nil)
        #expect(fallback.calls.isEmpty)
    }

    @MainActor
    @Test("Cancellation before segmentation prevents all model work")
    func cancellationBeforeStartSkipsBothSegmenters() async throws {
        let primary = RecordingSegmenter(result: segmentation(at: .zero))
        let fallback = RecordingSegmenter(result: segmentation(at: .zero))
        let segmenter = HybridObjectSegmenter(primary: primary, fallback: fallback)
        let pixelBuffer = PixelBufferReference(value: try makePixelBuffer())

        let result = await Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await segmenter.segment(
                pixelBuffer: pixelBuffer,
                targetPoint: CGPoint(x: 0.5, y: 0.5),
                includePreview: false
            )
        }.value

        #expect(result == nil)
        #expect(primary.calls.isEmpty)
        #expect(fallback.calls.isEmpty)
    }

    private func segmentation(at centroid: CGPoint) -> ObjectSegmentation {
        ObjectSegmentation(
            boundingBox: CGRect(x: 0.1, y: 0.1, width: 0.5, height: 0.5),
            centroid: centroid,
            maskPreviewImage: nil
        )
    }

    private func makePixelBuffer() throws -> CVPixelBuffer {
        var pixelBuffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            2,
            2,
            kCVPixelFormatType_32BGRA,
            nil,
            &pixelBuffer
        )
        #expect(status == kCVReturnSuccess)
        return try #require(pixelBuffer)
    }
}

@MainActor
private final class RecordingSegmenter: ObjectSegmenting, @unchecked Sendable {
    struct Call {
        let pixelBuffer: CVPixelBuffer
        let targetPoint: CGPoint?
        let includePreview: Bool
    }

    let result: ObjectSegmentation?
    var calls: [Call] = []

    init(result: ObjectSegmentation?) {
        self.result = result
    }

    func segment(
        pixelBuffer: PixelBufferReference,
        targetPoint: CGPoint?,
        includePreview: Bool
    ) async -> ObjectSegmentation? {
        calls.append(Call(
            pixelBuffer: pixelBuffer.value,
            targetPoint: targetPoint,
            includePreview: includePreview
        ))
        return result
    }
}
