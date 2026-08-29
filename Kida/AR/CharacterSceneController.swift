import ARKit
import RealityKit


struct ARViewReference: @unchecked Sendable {
    let value: ARView
}

struct CharacterSceneID: Equatable, Hashable, Sendable {
    let rawValue: UInt64
}

@MainActor
protocol CharacterSceneControlling: AnyObject {
    var hasPlacedCharacter: Bool { get }
    var hasPersonalityAccessory: Bool { get }
    var currentSceneID: CharacterSceneID? { get }
    func place(at point: CGPoint, in arView: ARViewReference) -> CharacterSceneID?
    func isCurrent(_ sceneID: CharacterSceneID) -> Bool
    func remove()
    func showNeutralFace(in sceneID: CharacterSceneID, animated: Bool) async
    func showPersonality(_ personality: CharacterEntityFactory.Personality, in sceneID: CharacterSceneID, animated: Bool) async
    func setExpression(_ expression: CharacterEntityFactory.Expression)
    func showBubble(_ text: String, in sceneID: CharacterSceneID)
    func setBubbleText(_ text: String, in sceneID: CharacterSceneID)
}

@MainActor
final class CharacterSceneController: CharacterSceneControlling {
    private let placementCoordinator: ScanPlacementCoordinator
    private var anchor: AnchorEntity?
    private weak var face: Entity?
    private weak var bubble: Entity?
    private weak var character: Entity?
    private var faceHasAccessory = false
    private var currentPersonality: CharacterEntityFactory.Personality = .caregiver
    private var currentExpression: CharacterEntityFactory.Expression = .sad
    private var faceBuildGeneration = 0
    private var nextSceneID: UInt64 = 0
    private(set) var currentSceneID: CharacterSceneID?

    private let faceAnimationDuration: TimeInterval = 0.3
    private let bubbleAnimationDuration: TimeInterval = 0.3
    private let bubbleSlideOffset: Float = 0.03
    private let bubbleYOffset: Float = CharacterEntityFactory.eyebrowVerticalOffset + 0.10
    private let bubbleZOffset: Float = 0.025

    var hasPlacedCharacter: Bool { anchor != nil }
    var hasPersonalityAccessory: Bool { faceHasAccessory }

    init(placementService: ARPlacementServicing) {
        placementCoordinator = ScanPlacementCoordinator(service: placementService)
    }

    func place(at point: CGPoint, in arView: ARViewReference) -> CharacterSceneID? {
        guard anchor == nil,
              let anchor = placementCoordinator.place(at: point, in: arView.value)
        else { return nil }

        nextSceneID &+= 1
        let sceneID = CharacterSceneID(rawValue: nextSceneID)
        self.anchor = anchor
        currentSceneID = sceneID
        return sceneID
    }

    func isCurrent(_ sceneID: CharacterSceneID) -> Bool {
        currentSceneID == sceneID && anchor != nil
    }

    func remove() {
        faceBuildGeneration += 1
        if let face { CharacterEntityFactory.stopAnimations(for: face) }
        anchor?.removeFromParent()
        anchor = nil
        face = nil
        bubble = nil
        character = nil
        faceHasAccessory = false
        currentSceneID = nil
    }

    func showNeutralFace(in sceneID: CharacterSceneID, animated: Bool) async {
        await addFace(personality: nil, in: sceneID, animated: animated)
    }

    func showPersonality(
        _ personality: CharacterEntityFactory.Personality,
        in sceneID: CharacterSceneID,
        animated: Bool
    ) async {
        currentPersonality = personality
        if let face { CharacterEntityFactory.stopAnimations(for: face) }
        await addFace(personality: personality, in: sceneID, animated: animated)
    }

    private func addFace(
        personality: CharacterEntityFactory.Personality?,
        in sceneID: CharacterSceneID,
        animated: Bool
    ) async {
        faceBuildGeneration += 1
        let generation = faceBuildGeneration
        do {
            let newFace: Entity
            if let personality {
                newFace = try await CharacterEntityFactory.makeFace(personality: personality)
            } else {
                newFace = try await CharacterEntityFactory.makeBaseFace()
            }
            newFace.position = personality == .cautious
                ? SIMD3<Float>(0, -0.05, 0)
                : SIMD3<Float>.zero
            newFace.scale = animated ? SIMD3<Float>(repeating: 0.01) : SIMD3<Float>(repeating: 1)
            if animated, let personality {
                CharacterEntityFactory.prepareAccessoryForWearAnimation(on: newFace, personality: personality)
            }

            guard isCurrent(sceneID), generation == faceBuildGeneration,
                  personality == nil || personality == currentPersonality,
                  let anchor
            else { return }

            let character = characterEntity(for: anchor)
            CharacterEntityFactory.attachFace(newFace, to: character)
            face = newFace
            faceHasAccessory = personality != nil
            CharacterEntityFactory.setExpression(currentExpression, on: newFace, duration: 0)
            if animated {
                CharacterEntityFactory.popIn(newFace, duration: faceAnimationDuration)
                if let personality {
                    CharacterEntityFactory.wearAccessory(on: newFace, personality: personality)
                }
            }
            CharacterEntityFactory.startBlinking(on: newFace)
        } catch {
            print("Failed to build character face: \(error)")
        }
    }

    func setExpression(_ expression: CharacterEntityFactory.Expression) {
        let animated = expression != currentExpression
        currentExpression = expression
        guard let face else { return }
        CharacterEntityFactory.setExpression(expression, on: face, duration: animated ? 0.25 : 0)
    }

    func showBubble(_ text: String, in sceneID: CharacterSceneID) {
        guard isCurrent(sceneID), let anchor else { return }
        bubble?.removeFromParent()
        let newBubble = CharacterEntityFactory.makeTextBubble(text: text)
        newBubble.position = bubbleFinalPosition()
        newBubble.components.set(OpacityComponent(opacity: 1))
        CharacterEntityFactory.attachBubble(newBubble, to: characterEntity(for: anchor))
        bubble = newBubble
    }

    func setBubbleText(_ text: String, in sceneID: CharacterSceneID) {
        guard isCurrent(sceneID), let anchor else { return }
        removeBubbleAnimated { [weak self, weak anchor] in
            guard let self, let anchor, self.isCurrent(sceneID) else { return }
            self.addBubble(text, to: anchor)
        }
    }

    private func addBubble(_ text: String, to anchor: AnchorEntity) {
        let newBubble = CharacterEntityFactory.makeTextBubble(text: text)
        let finalPosition = bubbleFinalPosition()
        newBubble.position = finalPosition - SIMD3<Float>(0, bubbleSlideOffset, 0)
        newBubble.components.set(OpacityComponent(opacity: 0))
        CharacterEntityFactory.attachBubble(newBubble, to: characterEntity(for: anchor))
        bubble = newBubble
        DispatchQueue.main.async { [weak self, weak newBubble] in
            guard let self, let newBubble, newBubble === self.bubble else { return }
            CharacterEntityFactory.animateIn(newBubble, to: finalPosition, duration: self.bubbleAnimationDuration)
        }
    }

    private func removeBubbleAnimated(completion: @escaping () -> Void) {
        guard let bubble else { completion(); return }
        CharacterEntityFactory.animateOut(
            bubble,
            offset: SIMD3<Float>(0, bubbleSlideOffset, 0),
            duration: bubbleAnimationDuration
        ) { [weak self, weak bubble] in
            bubble?.removeFromParent()
            if let self, self.bubble === bubble { self.bubble = nil }
            completion()
        }
    }

    private func bubbleFinalPosition() -> SIMD3<Float> {
        SIMD3<Float>(0, bubbleYOffset, bubbleZOffset)
    }

    private func characterEntity(for anchor: AnchorEntity) -> Entity {
        if let character, character.parent === anchor { return character }
        if let existing = anchor.findEntity(named: CharacterEntityFactory.containerName) {
            character = existing
            return existing
        }
        let newCharacter = CharacterEntityFactory.makeCharacterContainer()
        anchor.addChild(newCharacter)
        character = newCharacter
        return newCharacter
    }
}
