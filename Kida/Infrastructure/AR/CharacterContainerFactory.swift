import RealityKit

/// Builds and maintains the shared billboard container that owns one face and one bubble.
enum CharacterContainerFactory {

    // MARK: - Character container (the one entity)

    /// Root container name, useful for `AnchorEntity.findEntity(named:)`
    /// lookups after e.g. a scene reload.
    static let containerName = "kida.character"

    /// Name given to the face part when it's attached via `attachFace`.
    static let faceChildName = "face"

    /// Name given to the speech-bubble part when attached via
    /// `attachBubble`.
    static let bubbleChildName = "bubble"

    /// Builds the single entity that a placed object's whole visible
    /// character lives inside -- face and bubble both end up as its
    /// children via `attachFace`/`attachBubble`. Owns the only
    /// `BillboardComponent` in the character: face and bubble parts
    /// themselves are plain (non-billboarded) children, so they turn to
    /// face the camera together, as one rigid unit, rather than each
    /// resolving its own camera-facing rotation independently.
    static func makeCharacterContainer() -> Entity {
        let container = Entity()
        container.name = containerName
        container.components.set(BillboardComponent())
        return container
    }

    /// Attaches `face` to `container` as *the* face child, replacing
    /// (and cleanly stopping the animations of) whatever face was
    /// attached before. Safe to call repeatedly, e.g. once per
    /// personality swap -- each call simply retargets which entity is
    /// "the" face.
    ///
    /// Deliberately does not touch any bubble child: swapping the face
    /// must never interrupt a bubble that's mid fade-in/out.
    static func attachFace(_ face: Entity, to container: Entity) {
        if let existing = container.findEntity(named: faceChildName), existing !== face {
            existing.removeFromParent()
        }
        face.name = faceChildName
        container.addChild(face)
    }

    /// Attaches `bubble` to `container` as *the* bubble child. Does not
    /// remove any bubble already present -- callers that need "replace
    /// instantly" semantics remove the old bubble themselves first since whether the old one
    /// should be torn down immediately or animated out first is a
    /// caller-level policy decision, not something this factory should
    /// assume.
    static func attachBubble(_ bubble: Entity, to container: Entity) {
        bubble.name = bubbleChildName
        container.addChild(bubble)
    }



}
