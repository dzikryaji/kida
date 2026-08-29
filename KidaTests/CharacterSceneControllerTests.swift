import CoreGraphics
import CoreVideo
import Foundation
import RealityKit
import Testing
@testable import Kida


@Suite("Character scene ownership")
struct CharacterSceneControllerTests {
    @MainActor
    @Test("Placement lifecycle rejects failure/duplicate and invalidates removed scenes")
    func placementLifecycle() throws {
        let placement = FakePlacementService()
        let controller = CharacterSceneController(placementService: placement)
        let arView = ARView(frame: .zero)
        let reference = ARViewReference(value: arView)

        #expect(controller.place(at: .zero, in: reference) == nil)
        placement.resolveResult = matrix_identity_float4x4
        let sceneID = try #require(controller.place(at: CGPoint(x: 4, y: 5), in: reference))

        #expect(controller.hasPlacedCharacter)
        #expect(controller.isCurrent(sceneID))
        #expect(controller.place(at: .zero, in: reference) == nil)
        controller.showBubble("Thinking", in: sceneID)
        controller.setExpression(.happy)
        controller.remove()
        #expect(controller.hasPlacedCharacter == false)
        #expect(controller.currentSceneID == nil)
        #expect(controller.isCurrent(sceneID) == false)
    }

    @MainActor
    @Test("ViewModel forwards presentation actions and cleanup through the scene boundary")
    func viewModelForwarding() async throws {
        let scene = RecordingCharacterSceneController()
        let viewModel = ScanViewModel(dependencies: ScanDependencies(
            placementService: FakePlacementService(),
            segmenter: FakeSegmenter(),
            personaGenerator: FakePersonaGenerator(),
            understanding: FakeUnderstandingProvider(),
            stickerService: FakeStickerProvider(),
            voice: FakeObjectVoice(),
            clock: ImmediateScanClock(),
            phraseChooser: FirstScanPhraseChooser(),
            prepareCharacter: {},
            shouldPrepareDependencies: false,
            sceneController: scene
        ))

        viewModel.placeObject(
            at: CGPoint(x: 10, y: 20),
            pixelBuffer: PixelBufferReference(value: try makePixelBuffer()),
            viewSize: CGSize(width: 100, height: 100),
            in: ARViewReference(value: ARView(frame: .zero))
        )
        await waitUntil { scene.neutralFaceCount == 1 }
        viewModel.changeExpression(to: .happy)
        viewModel.setBubbleText("Hello")
        viewModel.removePlacedObject()

        #expect(scene.expressions.last == .happy)
        #expect(scene.bubbles.last == "Hello")
        #expect(scene.removeCount == 1)
        #expect(viewModel.hasPlacedCharacter == false)
    }

    private func makePixelBuffer() throws -> CVPixelBuffer {
        var buffer: CVPixelBuffer?
        #expect(CVPixelBufferCreate(
            kCFAllocatorDefault, 2, 2, kCVPixelFormatType_32BGRA, nil, &buffer
        ) == kCVReturnSuccess)
        return try #require(buffer)
    }

    @MainActor
    private func waitUntil(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() { await Task.yield() }
        #expect(condition())
    }
}

@MainActor
private final class RecordingCharacterSceneController: CharacterSceneControlling {
    private(set) var hasPlacedCharacter = false
    private(set) var hasPersonalityAccessory = false
    private(set) var currentSceneID: CharacterSceneID?
    var neutralFaceCount = 0
    var expressions: [CharacterEntityFactory.Expression] = []
    var bubbles: [String] = []
    var removeCount = 0

    func place(at point: CGPoint, in arView: ARViewReference) -> CharacterSceneID? {
        guard !hasPlacedCharacter else { return nil }
        let id = CharacterSceneID(rawValue: 1)
        hasPlacedCharacter = true
        currentSceneID = id
        return id
    }

    func isCurrent(_ sceneID: CharacterSceneID) -> Bool { currentSceneID == sceneID }
    func remove() { hasPlacedCharacter = false; currentSceneID = nil; removeCount += 1 }
    func showNeutralFace(in sceneID: CharacterSceneID, animated: Bool) async { neutralFaceCount += 1 }
    func showPersonality(_ personality: CharacterEntityFactory.Personality, in sceneID: CharacterSceneID, animated: Bool) async { hasPersonalityAccessory = true }
    func setExpression(_ expression: CharacterEntityFactory.Expression) { expressions.append(expression) }
    func showBubble(_ text: String, in sceneID: CharacterSceneID) { bubbles.append(text) }
    func setBubbleText(_ text: String, in sceneID: CharacterSceneID) { bubbles.append(text) }
}
