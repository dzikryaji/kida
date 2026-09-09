#if DEBUG
import CoreGraphics

@MainActor
final class UISmokeCharacterSceneController: CharacterSceneControlling {
    private(set) var hasPlacedCharacter = true
    private(set) var hasPersonalityAccessory = true
    private(set) var currentSceneID: CharacterSceneID? = CharacterSceneID(rawValue: 1)

    func place(at point: CGPoint, in arView: ARViewReference) -> CharacterSceneID? {
        currentSceneID
    }

    func isCurrent(_ sceneID: CharacterSceneID) -> Bool {
        hasPlacedCharacter && currentSceneID == sceneID
    }

    func remove() {
        hasPlacedCharacter = false
        hasPersonalityAccessory = false
        currentSceneID = nil
    }

    func showNeutralFace(in sceneID: CharacterSceneID, animated: Bool) async {}

    func showPersonality(
        _ personality: CharacterFaceFactory.Personality,
        in sceneID: CharacterSceneID,
        animated: Bool
    ) async {}

    func setExpression(_ expression: CharacterFaceFactory.Expression) {}
    func showBubble(_ text: String, in sceneID: CharacterSceneID) {}
    func setBubbleText(_ text: String, in sceneID: CharacterSceneID) {}
}
#endif
