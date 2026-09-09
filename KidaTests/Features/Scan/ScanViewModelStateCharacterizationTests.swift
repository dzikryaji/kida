import ARKit
import CoreVideo
import RealityKit
import Testing
@testable import Kida


@Suite("Scan presentation state characterization")
struct ScanViewModelStateCharacterizationTests {
    @MainActor
    @Test("Initial state is ready with no captured or placed object")
    func initialState() {
        let viewModel = makeViewModel(
            segmenter: FakeSegmenter(),
            placement: FakePlacementService()
        )

        #expect(snapshot(of: viewModel) == LegacyScanSnapshot(
            hasPlacedCharacter: false,
            isScanning: false,
            isUnderstanding: false,
            isReplying: false,
            hasPersona: false,
            hasRawImage: false,
            hasStickerImage: false,
            itemName: "Object",
            itemDescription: "A scanned object from Kida."
        ))
        #expect(viewModel.currentPersonality == .caregiver)
        #expect(viewModel.currentExpression == .sad)
    }

    @MainActor
    @Test("Active segmentation exposes scanning, captures raw image, and rejects duplicate scan")
    func scanningAndDuplicateIntent() async throws {
        let segmenter = ControllableSegmenter()
        let placement = FakePlacementService()
        let viewModel = makeViewModel(segmenter: segmenter, placement: placement)
        let pixelBuffer = try makePixelBuffer()
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: CGPoint(x: 20, y: 30),
            pixelBuffer: PixelBufferReference(value: pixelBuffer),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )
        await waitUntil { segmenter.segmentCallCount == 1 }

        viewModel.placeObject(
            at: CGPoint(x: 70, y: 80),
            pixelBuffer: PixelBufferReference(value: pixelBuffer),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )

        #expect(viewModel.isScanning)
        #expect(viewModel.capturedImageData != nil)
        #expect(viewModel.hasPlacedCharacter == false)
        #expect(viewModel.persona == nil)
        #expect(segmenter.segmentCallCount == 1)

        viewModel.cancelActiveScan()
        segmenter.resume(returning: nil)
        await Task.yield()
    }

    @MainActor
    @Test("Cancelling before placement preserves the captured raw image under current behavior")
    func prePlacementCancellationContract() async throws {
        let segmenter = ControllableSegmenter()
        let viewModel = makeViewModel(
            segmenter: segmenter,
            placement: FakePlacementService()
        )
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: CGPoint(x: 10, y: 10),
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )
        await waitUntil { segmenter.segmentCallCount == 1 }

        viewModel.removePlacedObject()
        segmenter.resume(returning: nil)
        await Task.yield()

        #expect(viewModel.isScanning == false)
        #expect(viewModel.hasPlacedCharacter == false)
        #expect(viewModel.capturedImageData != nil)
        #expect(viewModel.persona == nil)
    }

    @MainActor
    @Test("Failed placement returns to ready observation and message intents without a persona are ignored")
    func failedPlacementAndUnavailableConversation() async throws {
        let placement = FakePlacementService()
        let viewModel = makeViewModel(
            segmenter: FakeSegmenter(result: nil),
            placement: placement
        )
        let arView = ARView(frame: .zero)

        viewModel.placeObject(
            at: CGPoint(x: 44, y: 55),
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: arView)
        )
        await waitUntil { !viewModel.isScanning }

        viewModel.sendMessage("hello")
        viewModel.sendMessage("   ")

        #expect(placement.resolvedPoints == [CGPoint(x: 44, y: 55)])
        #expect(viewModel.hasPlacedCharacter == false)
        #expect(viewModel.isUnderstandingObject == false)
        #expect(viewModel.isReplying == false)
        #expect(viewModel.persona == nil)
        #expect(viewModel.capturedImageData != nil)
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

    @MainActor
    private func snapshot(of viewModel: ScanViewModel) -> LegacyScanSnapshot {
        LegacyScanSnapshot(
            hasPlacedCharacter: viewModel.hasPlacedCharacter,
            isScanning: viewModel.isScanning,
            isUnderstanding: viewModel.isUnderstandingObject,
            isReplying: viewModel.isReplying,
            hasPersona: viewModel.persona != nil,
            hasRawImage: viewModel.capturedImageData != nil,
            hasStickerImage: viewModel.capturedStickerImageData != nil,
            itemName: viewModel.collectionItemName,
            itemDescription: viewModel.collectionItemDescription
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

    @MainActor
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            await Task.yield()
        }
        #expect(condition())
    }
}


private struct LegacyScanSnapshot: Equatable {
    let hasPlacedCharacter: Bool
    let isScanning: Bool
    let isUnderstanding: Bool
    let isReplying: Bool
    let hasPersona: Bool
    let hasRawImage: Bool
    let hasStickerImage: Bool
    let itemName: String
    let itemDescription: String
}
