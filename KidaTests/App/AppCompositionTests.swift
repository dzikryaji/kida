import Testing
@testable import Kida


@Suite("Application composition root")
struct AppCompositionTests {
    @MainActor
    @Test("Live scan composition preserves every concrete default and provider order")
    func liveScanDefaults() throws {
        let dependencies = AppDependencies.live(processArguments: [])
        let scan = dependencies.scan

        #expect(scan.placementService is ARPlacementService)
        #expect(scan.segmenter is HybridObjectSegmenter)
        #expect(scan.personaGenerator is FoundationPersonaGenerator)
        #expect(scan.stickerService is StickerService)
        #expect(scan.voice is ObjectVoice)
        #expect(scan.clock is SystemScanClock)
        #expect(scan.phraseChooser is RandomScanPhraseChooser)
        #expect(scan.faceFactory is CharacterFaceFactory)
        #expect(scan.bubbleFactory is CharacterBubbleFactory)
        #expect(scan.shouldPrepareDependencies)

        let cascade = try #require(scan.understanding as? CascadingVisualUnderstandingProvider)
        #expect(cascade.providers.count == 2)
        #expect(cascade.providers[0] is MacVLMClient)
        #expect(cascade.providers[1] is GeminiClient)
    }

    @MainActor
    @Test("Placed UI smoke composition exposes deterministic scan controls")
    func placedUISmokeDefaults() {
        let scan = AppDependencies.live(
            processArguments: ["-kida-ui-smoke-test", "-kida-ui-smoke-placed"]
        ).scan

        #expect(scan.sceneController is UISmokeCharacterSceneController)
        #expect(scan.sceneController.hasPlacedCharacter)
        #expect(scan.initialViewState.hasPlacedObject)
    }

    @MainActor
    @Test("UI smoke composition disables expensive dependency preparation only")
    func uiSmokeDefaults() {
        let scan = AppDependencies.live(
            processArguments: ["-kida-ui-smoke-test"]
        ).scan

        #expect(scan.shouldPrepareDependencies == false)
        #expect(scan.segmenter is HybridObjectSegmenter)
        #expect(scan.understanding is CascadingVisualUnderstandingProvider)
    }

    @MainActor
    @Test("Debug physical verification can force the real Vision segmenter")
    func forcedVisionDefaults() {
        let scan = AppDependencies.live(
            processArguments: ["-kida-force-vision-segmentation"]
        ).scan

        #expect(scan.segmenter is VisionObjectSegmenter)
    }
}
