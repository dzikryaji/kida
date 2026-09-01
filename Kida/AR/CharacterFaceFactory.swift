import Foundation
import RealityKit

@MainActor
protocol CharacterFaceBuilding: AnyObject {
    func makeBaseFace() async throws -> Entity
    func preloadBaseFace() async
    func makeFace(personality: CharacterFaceFactory.Personality) async throws -> Entity
    func setExpression(
        _ expression: CharacterFaceFactory.Expression,
        on face: Entity,
        duration: TimeInterval,
        timingFunction: AnimationTimingFunction
    )
    func popIn(_ face: Entity, duration: TimeInterval, timingFunction: AnimationTimingFunction)
    func prepareAccessoryForWearAnimation(
        on face: Entity,
        personality: CharacterFaceFactory.Personality
    )
    func wearAccessory(
        on face: Entity,
        personality: CharacterFaceFactory.Personality,
        duration: TimeInterval,
        delay: TimeInterval
    )
    func stopAnimations(for face: Entity)
    func startBlinking(on face: Entity)
}

@MainActor
final class CharacterFaceFactory: CharacterFaceBuilding {
    // ============================================================
    // MARK: - Face
    // ============================================================
    //
    //  Builds the full 3D "face" placed on top of a tapped object: a pair
    //  of eyes, an eyebrow pair, a mouth, plus one signature accessory
    //  that expresses a "personality" for that object (glasses, a bowtie,
    //  a ribbon, or a safety helmet). Owns the pop-in animation for the
    //  whole assembled face, same way EyeEntityFactory owns "how eyes
    //  come to life" -- "how a personality presents itself" is a property
    //  of the face, not something callers should hand-roll.
    //
    //  Also owns "expression" -- sad, happy, or angry. There's only one
    //  mouth mesh and one eyebrow mesh (no separate per-expression
    //  models), so expression is entirely a transform trick: rotate/
    //  nudge/scale the mouth and eyebrows into a different pose. The
    //  mouth in particular is modeled as a frown (that's the unedited
    //  "sad" you're seeing), so "happy" is produced by flipping it
    //  upside down via a negative Y scale rather than swapping in a
    //  different mesh.
    //
    //  Plain-English primer: the parts here are NOT built procedurally
    //  (`generateSphere`, `generateBox`, etc., as in EyeEntityFactory) --
    //  they're pre-modeled `.usdz` files, so this section's job is
    //  loading + positioning + grouping them, not describing their
    //  geometry. `Entity(named:in:)` is RealityKit's async loader for a
    //  `.usdz` asset already sitting in an app target/bundle -- the
    //  RealityKit equivalent of `UIImage(named:)`. NOTE: verify this
    //  throwing async initializer's minimum OS availability against your
    //  deployment target, same caution as the `BillboardComponent` note
    //  in EyeEntityFactory.
    //
    //  Asset inventory (base filename, no extension, expected in the
    //  bundle):
    //    "eye"            -- a single eyeball, mirrored into a pair on demand
    //    "eyes"           -- a pre-built, already-matched eye pair
    //    "eyebrow"        -- a single eyebrow; there is no pre-built pair, so
    //                        this factory always mirrors it into one
    //    "mouth"          -- a single centered mouth (modeled as a frown),
    //                        used as-is for "sad" and transformed for the
    //                        other expressions
    //    "round-glasses"  -- accessory: The Boss
    //    "square-glasses" -- accessory: The Cool
    //    "bowtie"         -- accessory: The Boss (Fancy)
    //    "ribbon"         -- accessory: The Caregiver / Sweet
    //    "safety-hat"     -- accessory: The Cautious
    //
    //  If these assets live in a Reality Composer Pro package rather than
    //  a plain bundle folder, swap `Bundle.main` below for that package's
    //  generated `realityKitContentBundle`.
    //

    /// The five expressive "personalities" a face can be assembled as.
    /// Each one is defined entirely by which accessory it wears -- eyes,
    /// eyebrows, and mouth are shared across all personalities.
    enum Personality: CaseIterable, Hashable {
        case boss       // The Boss            -- round glasses
        case cool       // The Cool            -- square glasses
        case fancy      // The Boss / Fancy    -- bowtie
        case caregiver  // The Caregiver/Sweet -- ribbon
        case cautious   // The Cautious        -- safety helmet

        /// Base filename (no extension) of the .usdz accessory that
        /// expresses this personality.
        var accessoryAssetName: String {
            switch self {
            case .boss: return "round-glasses"
            case .cool: return "square-glasses"
            case .fancy: return "bowtie"
            case .caregiver: return "ribbon"
            case .cautious: return "safety-hat"
            }
        }

        /// Corrective scale applied to *this* accessory only.
        ///
        /// Unlike the face parts (eyes/eyebrows/mouth), which all share
        /// one `assetScale` because they were modeled together at a
        /// consistent size, each accessory is a separate asset that may
        /// have been exported at its own arbitrary scale. Tune each case
        /// independently against its actual `.usdz` until it reads at
        /// the right size sitting on the face.
        var accessoryScale: Float {
            switch self {
            case .boss: return 0.1
            case .cool: return 0.1
            case .fancy: return 0.05
            case .caregiver: return 0.05
            case .cautious: return 0.15
            }
        }

        /// Where the accessory sits relative to the face group's local
        /// origin (which itself sits at the eyes' center). Glasses sit
        /// right over the eyes; the bowtie/ribbon sit below the mouth at
        /// a "collar" height; the helmet sits above the eyebrows, on top
        /// of the head.
        var accessoryOffset: SIMD3<Float> {
            switch self {
            case .boss, .cool:
                return [0, 0, 0.1]
            case .fancy, .caregiver:
                return [0, -CharacterFaceFactory.mouthVerticalOffset - 0.1, 0]
            case .cautious:
                return [0, CharacterFaceFactory.eyebrowVerticalOffset + 0.08, -0.1]
            }
        }

        /// Human-readable label, useful for debug UI / accessibility.
        var displayName: String {
            switch self {
            case .boss: return "The Boss"
            case .cool: return "The Cool"
            case .fancy: return "The Boss (Fancy)"
            case .caregiver: return "The Caregiver"
            case .cautious: return "The Cautious"
            }
        }
    }

    /// The three expressions a face can be posed in. `.sad` is the
    /// baked/neutral pose -- exactly how the mouth and eyebrow meshes
    /// were modeled, no transform changes applied.
    enum Expression: CaseIterable, Hashable {
        case sad
        case happy
        case angry

        var displayName: String {
            switch self {
            case .sad: return "Sad"
            case .happy: return "Happy"
            case .angry: return "Angry"
            }
        }

        var pose: Pose {
            switch self {
            case .sad:
                return Pose()

            case .happy:
                return Pose(
                    mouthScaleY: -1,
                    mouthVerticalNudge: -0.06,
                    eyebrowRotation: -(.pi / 10),
                    eyebrowVerticalNudge: 0.002
                )

            case .angry:
                return Pose(
                    mouthScaleX: 0.85,
                    mouthVerticalNudge: -0.001,
                    eyebrowRotation: .pi / 6,
                    eyebrowVerticalNudge: -0.02,
                    eyeSeparation: -0.05
                )
            }
        }

        struct Pose {
            var mouthRotation: Float = 0
            var mouthScaleX: Float = 1
            var mouthScaleY: Float = 1
            var mouthVerticalNudge: Float = 0

            var eyebrowRotation: Float = 0
            var eyebrowVerticalNudge: Float = 0
            var eyeSeparation: Float = 0
        }
    }

    private var faces: [Personality: Entity] = [:]
    private let accessoryEntityName = "personalityAccessory"

    /// The in-flight/completed base-face build, shared by
    /// `preloadBaseFace()` and `makeFace(personality:)`. Caching the
    /// `Task` itself (rather than a "did it start" bool + an optional
    /// result) is what makes concurrent callers safe: whoever calls in
    /// while a build is already running just awaits the same task
    /// instead of racing it or reading a not-yet-populated result.
    private var baseFaceTask: Task<Entity, Error>?

    /// Per-face running animation loops, keyed by the face entity's
    /// identity so multiple faces can each independently blink or talk
    /// without stepping on each other, and so switching a given face's
    /// state cancels only that face's previous loop.
    private var blinkTasks: [ObjectIdentifier: Task<Void, Never>] = [:]

    // MARK: Face layout constants

    /// Horizontal distance between the two eyes' (or eyebrows') centers,
    /// matching the separation baked into EyeEntityFactory so a face
    /// built here lines up with procedural eyes at the same scale.
    static let eyeSeparation: Float = 0
    static let eyebrowVerticalOffset: Float = 0.016
    static let mouthVerticalOffset: Float = 0.02

    /// Corrective scale applied to the shared face parts only -- eyes,
    /// eyebrows, and mouth.
    ///
    /// Unlike EyeEntityFactory's procedural spheres -- which are
    /// generated directly at their final real-world size (a
    /// `scleraRadius` of 0.009m, an `eyeSeparation` of 0.028m, a few
    /// centimeters total) -- these assets carry whatever scale they were
    /// modeled/exported at, which has no reason to already match that.
    /// This constant brings them down into the same few-centimeters
    /// range so a face sits on an object the way the procedural eyes
    /// used to. Tune this against your actual assets: shrink it further
    /// if the face still reads as oversized, or the reverse if it's too
    /// small.
    ///
    /// Accessories do NOT use this constant -- each one is scaled by its
    /// own `Personality.accessoryScale` instead, since they're separate
    /// assets with no reason to share a common export scale.
    static let assetScale: Float = 0.1

    // MARK: Base face

    /// Builds the shared base face (eyes + eyebrows + mouth, no
    /// accessory) if it hasn't been built yet, caching the build as a
    /// `Task` in `baseFaceTask`. Every personality's face is cloned from
    /// this, so the actual asset loading only ever happens once no
    /// matter how many times/which personalities `makeFace` is called
    /// with afterward.
    ///
    /// Safe to call concurrently with itself or with `makeFace` -- a
    /// second caller arriving while a build is already in flight (e.g.
    /// `makeFace` called right after `preloadBaseFace()` kicked off but
    /// before it finished) awaits the *same* `Task` rather than starting
    /// a redundant load or reading `face` before it's populated.
    ///
    /// The returned entity carries no `BillboardComponent` of its own --
    /// it's meant to be attached (via `attachFace`) under a character
    /// container that owns the one, shared billboard for the whole
    /// character.
    @discardableResult
    func makeBaseFace() async throws -> Entity {
        if let baseFaceTask {
            return try await baseFaceTask.value
        }

        let task = Task<Entity, Error> {
            let baseFace = Entity()

            // Loaded sequentially on purpose -- concurrent Entity(named:)
            // calls for *different* asset names can race in RealityKit's
            // resource loader and come back with mismatched geometry
            // (e.g. the entity named "mouth" ending up with the eyebrow
            // mesh inside it). preloadBaseFace() already runs this ahead
            // of time from the view model's init, so the extra latency
            // from not parallelizing these three loads is invisible in
            // practice.
            let eyes = try await loadAsset(named: "eyes", scale: Self.assetScale)
            let eyebrows = try await makeEyebrowPair()
            let mouth = try await loadAsset(named: "mouth", scale: Self.assetScale)

            eyes.name = "eyes"
            mouth.name = "mouth"

            eyes.position = .zero
            eyebrows.position = [0, Self.eyebrowVerticalOffset, 0]
            mouth.position = [0, -Self.mouthVerticalOffset, 0]

            baseFace.addChild(eyes)
            baseFace.addChild(eyebrows)
            baseFace.addChild(mouth)

            return baseFace
        }

        baseFaceTask = task

        do {
            return try await task.value
        } catch {
            baseFaceTask = nil
            throw error
        }
    }

    /// Warms the shared base-face cache (eyes + eyebrows + mouth) ahead
    /// of time, so the *first* real `makeFace(personality:)` call --
    /// typically triggered by the user's first tap-to-place -- doesn't
    /// have to pay for loading those three assets itself, only for the
    /// personality's own accessory.
    ///
    /// Intended to be fired once, as soon as possible -- e.g. from the
    /// owning view model's `init` -- so the load has time to finish in
    /// the background while the user is still finding a surface to tap.
    /// Swallows its own errors (logging instead) since a failed preload
    /// isn't fatal: `makeFace` will simply retry the same load itself
    /// the first time it's actually needed.
    func preloadBaseFace() async {
        do {
            _ = try await makeBaseFace()
        } catch {
            print("Failed to preload base face: \(error)")
        }
    }

    // MARK: Public entry point (face)

    /// Loads and assembles a complete face -- eyes, eyebrows, mouth, and
    /// the accessory for `personality` -- centered on its own local
    /// origin, so the caller can freely position it before attaching it
    /// (via `attachFace`) to a character container. Always comes back in
    /// the "sad" (baked/neutral) expression -- call `setExpression`
    /// afterward if you want a different one.
    func makeFace(personality: Personality) async throws -> Entity {
        // Build the base face (eyes + eyebrows + mouth) once. If
        // `preloadBaseFace()` already ran and finished (e.g. kicked off
        // when the view model started), `makeBaseFace` sees the cached,
        // already-completed task and returns immediately. If the preload
        // is still running, this awaits that *same* task instead of
        // racing it -- so `makeFace` called mid-preload waits for it
        // rather than reading a not-yet-populated face.
        let baseFace = try await makeBaseFace()

        // Build this personality once.
        if faces[personality] == nil {
            let personalityFace = baseFace.clone(recursive: true)

            let accessory = try await loadAsset(
                named: personality.accessoryAssetName,
                scale: personality.accessoryScale
            )
            accessory.name = accessoryEntityName
            accessory.position = personality.accessoryOffset
            personalityFace.addChild(accessory)

            faces[personality] = personalityFace
        }

        // Return a clone so callers can modify it independently.
        return faces[personality]!.clone(recursive: true)
    }


    // MARK: Expression

    /// Poses `face` -- a live entity previously returned by `makeFace`
    /// (or a clone of one) -- into `expression`, animating the mouth and
    /// eyebrows into place over `duration`.
    ///
    /// Each part's target transform is always recomputed from scratch
    /// from the layout constants above rather than nudged relative to
    /// wherever it currently sits, so switching sad -> happy -> angry ->
    /// sad repeatedly lands on the exact same pose every time instead of
    /// drifting or compounding rotations.
    ///
    /// Safe to call on a face that hasn't finished its `popIn` yet, and
    /// safe to call repeatedly/rapidly -- each call simply re-targets the
    /// same three parts' animations.
    func setExpression(
        _ expression: Expression,
        on face: Entity,
        duration: TimeInterval,
        timingFunction: AnimationTimingFunction = .easeInOut
    ) {
        let pose = expression.pose

        if let mouth = face.findEntity(named: "mouth") {
            var target = mouth.transform
            target.translation = [0, -Self.mouthVerticalOffset + pose.mouthVerticalNudge, 0]
            target.rotation = simd_quatf(angle: pose.mouthRotation, axis: [0, 0, 1])
            target.scale = [
                Self.assetScale * pose.mouthScaleX,
                Self.assetScale * pose.mouthScaleY,
                Self.assetScale
            ]

            mouth.move(
                to: target,
                relativeTo: mouth.parent,
                duration: duration,
                timingFunction: timingFunction
            )
        }

        if let leftBrow = face.findEntity(named: "eyebrowLeft") {
            var target = leftBrow.transform
            target.translation = [-pose.eyeSeparation / 2, Self.eyebrowVerticalOffset + pose.eyebrowVerticalNudge, 0]
            target.rotation = simd_quatf(angle: pose.eyebrowRotation, axis: [0, 0, 1])
            target.scale = SIMD3<Float>(repeating: Self.assetScale)

            leftBrow.move(
                to: target,
                relativeTo: leftBrow.parent,
                duration: duration,
                timingFunction: timingFunction
            )
        }

        if let rightBrow = face.findEntity(named: "eyebrowRight") {
            var target = rightBrow.transform
            target.translation = [pose.eyeSeparation / 2, Self.eyebrowVerticalOffset + pose.eyebrowVerticalNudge, 0]
            target.rotation = simd_quatf(angle: -pose.eyebrowRotation, axis: [0, 0, 1])
            target.scale = [-Self.assetScale, Self.assetScale, Self.assetScale]

            rightBrow.move(
                to: target,
                relativeTo: rightBrow.parent,
                duration: duration,
                timingFunction: timingFunction
            )
        }
    }

    // MARK: Face animation

    /// Animates a freshly-assembled (scaled-to-zero) face growing up to
    /// full size, mirroring `EyeEntityFactory.popIn`. Callers are expected
    /// to have already set the entity's initial scale (e.g. near-zero)
    /// before calling this.
    func popIn(_ face: Entity, duration: TimeInterval, timingFunction: AnimationTimingFunction = .easeOut) {
        var target = face.transform
        target.scale = SIMD3<Float>(repeating: 1)
        face.move(to: target, relativeTo: face.parent, duration: duration, timingFunction: timingFunction)
    }

    /// Makes the signature personality accessory feel like it gets "put on"
    /// after the base face appears instead of being visible immediately.
    func prepareAccessoryForWearAnimation(on face: Entity, personality: Personality) {
        guard let accessory = face.findEntity(named: accessoryEntityName) else { return }

        var start = accessory.transform
        start.translation = accessoryStartOffset(for: personality)
        start.scale = SIMD3<Float>(repeating: 0.001)
        accessory.transform = start
        accessory.components.set(OpacityComponent(opacity: 0))
    }

    func wearAccessory(
        on face: Entity,
        personality: Personality,
        duration: TimeInterval = 0.42,
        delay: TimeInterval = 0.16
    ) {
        guard let accessory = face.findEntity(named: accessoryEntityName) else { return }

        Task { @MainActor [weak accessory] in
            if delay > 0 {
                try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            }
            guard let accessory else { return }

            var target = accessory.transform
            target.translation = personality.accessoryOffset
            target.scale = SIMD3<Float>(repeating: personality.accessoryScale)
            accessory.move(to: target, relativeTo: accessory.parent, duration: duration, timingFunction: .easeOut)

            let fadeDefinition = FromToByAnimation<Float>(
                from: 0,
                to: 1,
                duration: duration,
                timing: .easeOut,
                bindTarget: .opacity
            )
            if let fade = try? AnimationResource.generate(with: fadeDefinition) {
                accessory.playAnimation(fade)
            } else {
                accessory.components.set(OpacityComponent(opacity: 1))
            }

            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            accessory.components.set(OpacityComponent(opacity: 1))
        }
    }

    private func accessoryStartOffset(for personality: Personality) -> SIMD3<Float> {
        let final = personality.accessoryOffset
        switch personality {
        case .boss, .cool:
            return final + SIMD3<Float>(0, 0.035, 0.035)
        case .fancy, .caregiver:
            return final + SIMD3<Float>(0, -0.04, 0.035)
        case .cautious:
            return final + SIMD3<Float>(0, 0.055, 0.035)
        }
    }

    /// Cancels any running idle/talking loop on `face` without starting
    /// a new one, leaving the mouth/eyes wherever they currently are.
    /// `attachFace` already calls this before detaching an old face;
    /// call it directly if you just want everything to go still (e.g.
    /// the whole character is about to be removed from the scene).
    func stopAnimations(for face: Entity) {
        let id = ObjectIdentifier(face)

        blinkTasks[id]?.cancel()
        blinkTasks[id] = nil
    }

    /// Loops forever: wait a random few-second beat, blink once, repeat.
    /// The random gap (rather than a fixed interval) is what keeps it
    /// reading as a living face instead of a metronome.
    func startBlinking(on face: Entity) {
        guard face.findEntity(named: "eyes") != nil else { return }

        let task = Task { [weak face] in
            while !Task.isCancelled {
                let gap = Double.random(in: 2.0...5.5)
                try? await Task.sleep(nanoseconds: UInt64(gap * 1_000_000_000))
                guard let face, !Task.isCancelled else { return }
                await blinkOnce(face)
            }
        }

        blinkTasks[ObjectIdentifier(face)] = task
    }

    /// A single blink: squash the eyes' Y scale down to nearly flat then
    /// back up to full, close-then-open, awaiting each leg so the loop
    /// above doesn't queue the next blink's wait on top of this one.
    private func blinkOnce(_ face: Entity) async {
        guard let eyes = face.findEntity(named: "eyes") else { return }

        let closeDuration = 0.07
        let openDuration = 0.09

        var closed = eyes.transform
        closed.scale.y = Self.assetScale * 0.05
        eyes.move(to: closed, relativeTo: eyes.parent, duration: closeDuration, timingFunction: .easeIn)
        try? await Task.sleep(nanoseconds: UInt64(closeDuration * 1_000_000_000))

        guard !Task.isCancelled else { return }

        var open = eyes.transform
        open.scale.y = Self.assetScale
        eyes.move(to: open, relativeTo: eyes.parent, duration: openDuration, timingFunction: .easeOut)
        try? await Task.sleep(nanoseconds: UInt64(openDuration * 1_000_000_000))
    }

    // MARK: Shared part-pair building

    /// Builds a symmetric left/right pair by loading the same named asset
    /// twice and mirroring the right copy across x. Used for eyebrows
    /// (no pre-built pair asset exists) and available for eyes too, via
    /// `makeEyePair`. Names the two children "\(assetName)Left" /
    /// "\(assetName)Right" (e.g. "eyebrowLeft"/"eyebrowRight") so callers
    /// like `setExpression` can find them again after cloning.
    private func makeMirroredPair(
        assetName: String,
        separation: Float,
        scale: Float
    ) async throws -> Entity {
        let group = Entity()

        // Only one actual load call now -- the right side is a clone of
        // the left, not a second concurrent Entity(named:) call for the
        // same asset. Cheaper, and removes another spot where concurrent
        // loads could theoretically race.
        let left = try await loadAsset(named: assetName, scale: scale)
        let right = left.clone(recursive: true)

        left.name = "\(assetName)Left"
        right.name = "\(assetName)Right"

        left.position = [-separation / 2, 0, 0]
        right.position = [separation / 2, 0, 0]
        right.scale.x = -right.scale.x

        group.addChild(left)
        group.addChild(right)

        return group
    }

    private func makeEyebrowPair() async throws -> Entity {
        try await makeMirroredPair(assetName: "eyebrow", separation: Self.eyeSeparation, scale: Self.assetScale)
    }

    // MARK: Asset loading

    /// Loads a single named `.usdz` asset from the app bundle. Each
    /// exported file's `defaultPrim` is `"Root"`, so the returned entity
    /// is that root Xform -- safe to reposition/reparent directly.
    ///
    /// `scale` is required rather than defaulted so every call site has
    /// to be explicit about which corrective scale applies: face parts
    /// pass the shared `assetScale`, accessories pass their own
    /// `Personality.accessoryScale`.
    private func loadAsset(named name: String, scale: Float, in bundle: Bundle = .main) async throws -> Entity {
        let entity = try await Entity(named: name, in: bundle)
        entity.scale = SIMD3<Float>(repeating: scale)
        return entity
    }

}
