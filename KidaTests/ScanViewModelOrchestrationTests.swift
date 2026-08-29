import ARKit
import CoreVideo
import RealityKit
import Testing
@testable import Kida


@Suite("Initial scan orchestration")
struct ScanViewModelOrchestrationTests {
    @MainActor
    @Test("Given two immediate scan intents, when the first is active, then duplicate work is rejected")
    func duplicateScanGuard() async throws {
        let segmenter = FakeSegmenter()
        let placement = FakePlacementService()
        let viewModel = makeViewModel(segmenter: segmenter, placement: placement)
        let pixelBuffer = try makePixelBuffer()
        let arView = ARView(frame: .zero)

        viewModel.placeObject(at: CGPoint(x: 20, y: 30), pixelBuffer: PixelBufferReference(value: pixelBuffer), viewSize: CGSize(width: 100, height: 100), in: ARViewReference(value: arView))
        viewModel.placeObject(at: CGPoint(x: 40, y: 50), pixelBuffer: PixelBufferReference(value: pixelBuffer), viewSize: CGSize(width: 100, height: 100), in: ARViewReference(value: arView))
        await waitUntil { !viewModel.isScanning }

        #expect(segmenter.segmentCallCount == 1)
        #expect(placement.resolvedPoints == [CGPoint(x: 20, y: 30)])
    }

    @MainActor
    @Test("Given a segmentation centroid, when placement is resolved, then the centroid screen point is preferred")
    func segmentationCentroidPlacement() async throws {
        let segmentation = ObjectSegmentation(
            boundingBox: CGRect(x: 0.1, y: 0.2, width: 0.4, height: 0.5),
            centroid: CGPoint(x: 0.25, y: 0.75),
            areaFraction: 0.2,
            selectedInstanceIndex: 1,
            instanceCount: 1,
            maskPreviewImage: nil
        )
        let segmenter = FakeSegmenter(result: segmentation)
        let placement = FakePlacementService()
        let viewModel = makeViewModel(segmenter: segmenter, placement: placement)
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: CGPoint(x: 80, y: 90),
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 200, height: 400),
            in: ARViewReference(value: arView)
        )
        await waitUntil { !viewModel.isScanning }

        #expect(placement.resolvedPoints == [CGPoint(x: 50, y: 100)])
    }

    @MainActor
    @Test("Given segmentation failure, when placement is resolved, then the original tap is used and scanning resets")
    func segmentationFailureFallback() async throws {
        let segmenter = FakeSegmenter(result: nil)
        let placement = FakePlacementService()
        let viewModel = makeViewModel(segmenter: segmenter, placement: placement)
        let tap = CGPoint(x: 44, y: 55)
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: tap,
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )
        await waitUntil { !viewModel.isScanning }

        #expect(placement.resolvedPoints == [tap])
        #expect(viewModel.hasPlacedCharacter == false)
    }

    @MainActor
    @Test("Given an in-flight segmentation, when cancelled, then its stale result cannot reach placement")
    func staleResultAfterCancellation() async throws {
        let segmenter = ControllableSegmenter()
        let placement = FakePlacementService()
        let viewModel = makeViewModel(segmenter: segmenter, placement: placement)
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: CGPoint(x: 10, y: 10),
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )
        await waitUntil { segmenter.segmentCallCount == 1 }
        viewModel.cancelActiveScan()
        segmenter.resume(returning: nil)
        await Task.yield()

        #expect(viewModel.isScanning == false)
        #expect(placement.resolvedPoints.isEmpty)
    }

    @MainActor
    private func makeViewModel(
        segmenter: any ObjectSegmenting,
        placement: ARPlacementServicing
    ) -> ScanViewModel {
        ScanViewModel(dependencies: ScanDependencies(
            placementService: placement,
            segmenter: segmenter,
            personaGenerator: FakePersonaGenerator(),
            understanding: FakeUnderstandingProvider(),
            stickerService: FakeStickerProvider(),
            voice: FakeObjectVoice(),
            clock: ImmediateScanClock(),
            phraseChooser: FirstScanPhraseChooser(),
            prepareCharacter: {},
            shouldPrepareDependencies: false
        ))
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

    @MainActor
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            await Task.yield()
        }
        #expect(condition())
    }
}
