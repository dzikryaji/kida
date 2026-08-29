import CoreGraphics
import Foundation


struct CapturedScanFrame: @unchecked Sendable {
    let image: CapturedImagePayload?
    let jpegData: Data?
}

protocol ScanFrameCapturing: Sendable {
    func capture(from pixelBuffer: PixelBufferReference) -> CapturedScanFrame
}

struct ScanFrameResult: @unchecked Sendable {
    let image: CapturedImagePayload?
    let jpegData: Data?
    let segmentation: ObjectSegmentation?
    let placementPoint: CGPoint
}

protocol ScanFrameProcessing: Sendable {
    func prepare() async
    func capture(from pixelBuffer: PixelBufferReference) -> CapturedScanFrame

    func process(
        pixelBuffer: PixelBufferReference,
        guidePoint: CGPoint,
        viewSize: CGSize,
        capturedFrame: CapturedScanFrame?
    ) async throws -> ScanFrameResult
}

struct ScanFrameProcessor: ScanFrameProcessing {
    let segmenter: any ObjectSegmenting
    let capturer: any ScanFrameCapturing

    func prepare() async {
        await segmenter.prepare()
    }

    func capture(from pixelBuffer: PixelBufferReference) -> CapturedScanFrame {
        capturer.capture(from: pixelBuffer)
    }

    func process(
        pixelBuffer: PixelBufferReference,
        guidePoint: CGPoint,
        viewSize: CGSize,
        capturedFrame: CapturedScanFrame? = nil
    ) async throws -> ScanFrameResult {
        try Task.checkCancellation()
        let capture = capturedFrame ?? capture(from: pixelBuffer)
        let normalizedTarget = SAMAnchorMath.normalizedTargetPoint(
            tapInView: guidePoint,
            viewSize: viewSize
        )
        let segmentation = await segmenter.segment(
            pixelBuffer: pixelBuffer,
            targetPoint: normalizedTarget,
            includePreview: false
        )
        try Task.checkCancellation()

        let placementPoint = segmentation.map {
            SAMAnchorMath.screenPoint(
                fromNormalizedPoint: $0.centroid,
                viewSize: viewSize
            )
        } ?? guidePoint

        return ScanFrameResult(
            image: capture.image,
            jpegData: capture.jpegData,
            segmentation: segmentation,
            placementPoint: placementPoint
        )
    }
}

