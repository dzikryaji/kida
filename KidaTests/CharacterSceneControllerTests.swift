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

    @MainActor
    @Test("Failed personality construction keeps the existing neutral face")
    func failedReplacementKeepsNeutralFace() async throws {
        let placement = FakePlacementService()
        placement.resolveResult = matrix_identity_float4x4
        let factory = ControllableCharacterFaceFactory()
        factory.failingPersonalities.insert(.boss)
        let controller = CharacterSceneController(
            placementService: placement,
            faceFactory: factory
        )
        let sceneID = try #require(controller.place(
            at: .zero,
            in: ARViewReference(value: ARView(frame: .zero))
        ))

        await controller.showNeutralFace(in: sceneID, animated: false)
        await controller.showPersonality(.boss, in: sceneID, animated: false)

        #expect(factory.baseFaceBuildCount == 1)
        #expect(factory.startedBlinkingKinds == ["neutral"])
        #expect(factory.stopCount == 1)
        #expect(controller.hasPlacedCharacter)
        #expect(controller.hasPersonalityAccessory == false)
    }

    @MainActor
    @Test("A superseded face build cannot replace the newest personality")
    func supersededFaceBuildIsDiscarded() async throws {
        let placement = FakePlacementService()
        placement.resolveResult = matrix_identity_float4x4
        let factory = ControllableCharacterFaceFactory()
        factory.suspendsPersonalityBuilds = true
        let controller = CharacterSceneController(
            placementService: placement,
            faceFactory: factory
        )
        let sceneID = try #require(controller.place(
            at: .zero,
            in: ARViewReference(value: ARView(frame: .zero))
        ))

        let olderBuild = Task {
            await controller.showPersonality(.boss, in: sceneID, animated: false)
        }
        await waitUntil { factory.pendingPersonalities.contains(.boss) }

        let newerBuild = Task {
            await controller.showPersonality(.cool, in: sceneID, animated: false)
        }
        await waitUntil { factory.pendingPersonalities.contains(.cool) }

        factory.resume(.cool)
        await newerBuild.value
        factory.resume(.boss)
        await olderBuild.value

        #expect(factory.requestedPersonalities == [.boss, .cool])
        #expect(factory.startedBlinkingKinds == ["cool"])
        #expect(controller.hasPersonalityAccessory)
        #expect(controller.isCurrent(sceneID))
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
private final class ControllableCharacterFaceFactory: CharacterFaceBuilding {
    enum Failure: Error { case expected }

    var failingPersonalities: Set<CharacterFaceFactory.Personality> = []
    var suspendsPersonalityBuilds = false
    private(set) var baseFaceBuildCount = 0
    private(set) var stopCount = 0
    private(set) var requestedPersonalities: [CharacterFaceFactory.Personality] = []
    private(set) var pendingPersonalities: [CharacterFaceFactory.Personality] = []
    private(set) var startedBlinkingKinds: [String] = []

    private var continuations: [
        CharacterFaceFactory.Personality: CheckedContinuation<Entity, Error>
    ] = [:]
    private var kindsByEntity: [ObjectIdentifier: String] = [:]

    func makeBaseFace() async throws -> Entity {
        baseFaceBuildCount += 1
        return makeEntity(kind: "neutral")
    }

    func preloadBaseFace() async {}

    func makeFace(personality: CharacterFaceFactory.Personality) async throws -> Entity {
        requestedPersonalities.append(personality)
        if failingPersonalities.contains(personality) { throw Failure.expected }
        guard suspendsPersonalityBuilds else {
            return makeEntity(kind: personalityKind(personality))
        }

        pendingPersonalities.append(personality)
        return try await withCheckedThrowingContinuation { continuation in
            continuations[personality] = continuation
        }
    }

    func resume(_ personality: CharacterFaceFactory.Personality) {
        pendingPersonalities.removeAll { $0 == personality }
        continuations.removeValue(forKey: personality)?.resume(
            returning: makeEntity(kind: personalityKind(personality))
        )
    }

    func setExpression(
        _ expression: CharacterFaceFactory.Expression,
        on face: Entity,
        duration: TimeInterval,
        timingFunction: AnimationTimingFunction
    ) {}

    func popIn(
        _ face: Entity,
        duration: TimeInterval,
        timingFunction: AnimationTimingFunction
    ) {}

    func prepareAccessoryForWearAnimation(
        on face: Entity,
        personality: CharacterFaceFactory.Personality
    ) {}

    func wearAccessory(
        on face: Entity,
        personality: CharacterFaceFactory.Personality,
        duration: TimeInterval,
        delay: TimeInterval
    ) {}

    func stopAnimations(for face: Entity) { stopCount += 1 }

    func startBlinking(on face: Entity) {
        if let kind = kindsByEntity[ObjectIdentifier(face)] {
            startedBlinkingKinds.append(kind)
        }
    }

    private func makeEntity(kind: String) -> Entity {
        let entity = Entity()
        kindsByEntity[ObjectIdentifier(entity)] = kind
        return entity
    }

    private func personalityKind(_ personality: CharacterFaceFactory.Personality) -> String {
        switch personality {
        case .boss: return "boss"
        case .cool: return "cool"
        case .fancy: return "fancy"
        case .caregiver: return "caregiver"
        case .cautious: return "cautious"
        }
    }
}

@MainActor
private final class RecordingCharacterSceneController: CharacterSceneControlling {
    private(set) var hasPlacedCharacter = false
    private(set) var hasPersonalityAccessory = false
    private(set) var currentSceneID: CharacterSceneID?
    var neutralFaceCount = 0
    var expressions: [CharacterFaceFactory.Expression] = []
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
    func showPersonality(_ personality: CharacterFaceFactory.Personality, in sceneID: CharacterSceneID, animated: Bool) async { hasPersonalityAccessory = true }
    func setExpression(_ expression: CharacterFaceFactory.Expression) { expressions.append(expression) }
    func showBubble(_ text: String, in sceneID: CharacterSceneID) { bubbles.append(text) }
    func setBubbleText(_ text: String, in sceneID: CharacterSceneID) { bubbles.append(text) }
}
