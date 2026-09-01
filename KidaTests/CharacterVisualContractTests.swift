import CoreGraphics
import RealityKit
import Testing
@testable import Kida

@Suite("Character visual contracts")
struct CharacterVisualContractTests {
    @MainActor
    @Test("Canonical face factory satisfies the injectable scene boundary")
    func canonicalFaceFactoryBoundary() {
        let factory: any CharacterFaceBuilding = CharacterFaceFactory()
        #expect(factory is CharacterFaceFactory)
    }

    @MainActor
    @Test("Canonical bubble factory satisfies the injectable scene boundary")
    func canonicalBubbleFactoryBoundary() {
        let factory: any CharacterBubbleBuilding = CharacterBubbleFactory()
        #expect(factory is CharacterBubbleFactory)
    }

    @MainActor
    @Test("Base face preload caches one stable named hierarchy")
    func baseFacePreloadAndCache() async throws {
        let factory = CharacterFaceFactory()

        await factory.preloadBaseFace()
        let first = try await factory.makeBaseFace()
        let second = try await factory.makeBaseFace()

        #expect(first === second)
        #expect(first.findEntity(named: "eyes") != nil)
        #expect(first.findEntity(named: "eyebrowLeft") != nil)
        #expect(first.findEntity(named: "eyebrowRight") != nil)
        #expect(first.findEntity(named: "mouth") != nil)
        #expect(first.findEntity(named: "eyes")?.position == .zero)
        #expect(
            first.findEntity(named: "mouth")?.position
                == [0, -CharacterFaceFactory.mouthVerticalOffset, 0]
        )
    }

    @MainActor
    @Test("Character container is the sole billboard and replaces named parts independently")
    func containerHierarchy() throws {
        let container = CharacterContainerFactory.makeCharacterContainer()
        let firstFace = Entity()
        let replacementFace = Entity()
        let bubble = Entity()

        #expect(container.name == "kida.character")
        #expect(container.components[BillboardComponent.self] != nil)

        CharacterContainerFactory.attachFace(firstFace, to: container)
        CharacterContainerFactory.attachBubble(bubble, to: container)

        #expect(firstFace.name == "face")
        #expect(bubble.name == "bubble")
        #expect(firstFace.parent === container)
        #expect(bubble.parent === container)
        #expect(firstFace.components[BillboardComponent.self] == nil)
        #expect(bubble.components[BillboardComponent.self] == nil)
        #expect(container.findEntity(named: CharacterContainerFactory.faceChildName) === firstFace)
        #expect(container.findEntity(named: CharacterContainerFactory.bubbleChildName) === bubble)

        CharacterContainerFactory.attachFace(replacementFace, to: container)

        #expect(firstFace.parent == nil)
        #expect(replacementFace.parent === container)
        #expect(bubble.parent === container)
        #expect(container.findEntity(named: CharacterContainerFactory.faceChildName) === replacementFace)
        #expect(container.findEntity(named: CharacterContainerFactory.bubbleChildName) === bubble)
    }

    @Test("Every personality retains its asset, scale, offset, and visible label")
    func personalityMappings() {
        let expected: [(CharacterFaceFactory.Personality, String, Float, SIMD3<Float>, String)] = [
            (.boss, "round-glasses", 0.1, [0, 0, 0.1], "The Boss"),
            (.cool, "square-glasses", 0.1, [0, 0, 0.1], "The Cool"),
            (
                .fancy,
                "bowtie",
                0.05,
                [0, -CharacterFaceFactory.mouthVerticalOffset - 0.1, 0],
                "The Boss (Fancy)"
            ),
            (
                .caregiver,
                "ribbon",
                0.05,
                [0, -CharacterFaceFactory.mouthVerticalOffset - 0.1, 0],
                "The Caregiver"
            ),
            (
                .cautious,
                "safety-hat",
                0.15,
                [0, CharacterFaceFactory.eyebrowVerticalOffset + 0.08, -0.1],
                "The Cautious"
            )
        ]

        #expect(CharacterFaceFactory.Personality.allCases.count == expected.count)
        for (personality, asset, scale, offset, label) in expected {
            #expect(personality.accessoryAssetName == asset)
            #expect(personality.accessoryScale == scale)
            #expect(personality.accessoryOffset == offset)
            #expect(personality.displayName == label)
        }
    }

    @Test("Expression poses retain exact transform recipes")
    func expressionPoses() {
        let sad = CharacterFaceFactory.Expression.sad.pose
        #expect(sad.mouthRotation == 0)
        #expect(sad.mouthScaleX == 1)
        #expect(sad.mouthScaleY == 1)
        #expect(sad.mouthVerticalNudge == 0)
        #expect(sad.eyebrowRotation == 0)
        #expect(sad.eyebrowVerticalNudge == 0)
        #expect(sad.eyeSeparation == 0)

        let happy = CharacterFaceFactory.Expression.happy.pose
        #expect(happy.mouthScaleY == -1)
        #expect(happy.mouthVerticalNudge == -0.06)
        #expect(happy.eyebrowRotation == -(.pi / 10))
        #expect(happy.eyebrowVerticalNudge == 0.002)
        #expect(happy.eyeSeparation == 0)

        let angry = CharacterFaceFactory.Expression.angry.pose
        #expect(angry.mouthScaleX == 0.85)
        #expect(angry.mouthScaleY == 1)
        #expect(angry.mouthVerticalNudge == -0.001)
        #expect(angry.eyebrowRotation == .pi / 6)
        #expect(angry.eyebrowVerticalNudge == -0.02)
        #expect(angry.eyeSeparation == -0.05)
    }

    @MainActor
    @Test("Bubble construction retains its child graph, material constants, and width cap")
    func bubbleConstruction() {
        let factory = CharacterBubbleFactory()
        let empty = factory.makeTextBubble(text: "")
        let short = factory.makeTextBubble(text: "Hi")
        let long = factory.makeTextBubble(
            text: "This intentionally long sentence characterizes the existing wrapped bubble layout."
        )

        #expect(empty.children.count == 3)
        #expect(short.children.count == 3)
        #expect(long.children.count == 3)
        #expect(short.components[BillboardComponent.self] == nil)
        #expect(long.components[BillboardComponent.self] == nil)
        #expect(CharacterBubbleFactory.fontSize == 0.014)
        #expect(CharacterBubbleFactory.extrusionDepth == 0.002)
        #expect(CharacterBubbleFactory.horizontalPadding == 0.04)
        #expect(CharacterBubbleFactory.verticalPadding == 0.03)
        #expect(CharacterBubbleFactory.backgroundOpacity == 0.7)
        #expect(CharacterBubbleFactory.maxTextWidth == 0.24)

        let shortBounds = short.visualBounds(relativeTo: short)
        let longBounds = long.visualBounds(relativeTo: long)
        #expect(shortBounds.extents.x > 0)
        #expect(shortBounds.extents.y > 0)
        #expect(longBounds.extents.x <= CharacterBubbleFactory.maxTextWidth + CharacterBubbleFactory.horizontalPadding + 0.02)
        #expect(longBounds.extents.y > shortBounds.extents.y)
    }

    @MainActor
    @Test("Removed or stale scenes reject visual updates")
    func staleSceneVisualUpdates() throws {
        let placement = FakePlacementService()
        placement.resolveResult = matrix_identity_float4x4
        let controller = CharacterSceneController(placementService: placement)
        let arView = ARView(frame: .zero)
        let sceneID = try #require(controller.place(
            at: CGPoint(x: 12, y: 20),
            in: ARViewReference(value: arView)
        ))

        controller.showBubble("Current", in: sceneID)
        controller.remove()
        controller.showBubble("Stale", in: sceneID)
        controller.setBubbleText("Still stale", in: sceneID)

        #expect(controller.hasPlacedCharacter == false)
        #expect(controller.currentSceneID == nil)
        #expect(controller.isCurrent(sceneID) == false)
        #expect(arView.scene.anchors.isEmpty)
    }
}
