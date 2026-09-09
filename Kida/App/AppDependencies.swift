import Foundation


@MainActor
struct AppDependencies {
    let scan: ScanDependencies

    static func live(
        processArguments: [String] = ProcessInfo.processInfo.arguments
    ) -> AppDependencies {
        AppDependencies(scan: .live(processArguments: processArguments))
    }
}


@MainActor
struct ScanDependencies {
    let placementService: ARPlacementServicing
    let segmenter: any ObjectSegmenting
    let frameProcessor: any ScanFrameProcessing
    let sceneController: any CharacterSceneControlling
    let faceFactory: any CharacterFaceBuilding
    let bubbleFactory: any CharacterBubbleBuilding
    let personaGenerator: any PersonaGenerating
    let understanding: any VisualUnderstandingProviding
    let stickerService: any StickerProviding
    let voice: any ObjectVoicing
    let clock: any ScanClock
    let phraseChooser: any ScanPhraseChoosing
    let prepareCharacter: @MainActor @Sendable () async -> Void
    let shouldPrepareDependencies: Bool
    let initialViewState: ScanViewState

    init(
        placementService: ARPlacementServicing,
        segmenter: any ObjectSegmenting,
        personaGenerator: any PersonaGenerating,
        understanding: any VisualUnderstandingProviding,
        stickerService: any StickerProviding,
        voice: any ObjectVoicing,
        clock: any ScanClock,
        phraseChooser: any ScanPhraseChoosing,
        prepareCharacter: @escaping @MainActor @Sendable () async -> Void,
        shouldPrepareDependencies: Bool,
        frameProcessor: (any ScanFrameProcessing)? = nil,
        sceneController: (any CharacterSceneControlling)? = nil,
        faceFactory: (any CharacterFaceBuilding)? = nil,
        bubbleFactory: (any CharacterBubbleBuilding)? = nil,
        initialViewState: ScanViewState? = nil
    ) {
        self.placementService = placementService
        self.segmenter = segmenter
        self.frameProcessor = frameProcessor ?? ScanFrameProcessor(
            segmenter: segmenter,
            capturer: CoreImageScanFrameCapturer()
        )
        let resolvedFaceFactory = faceFactory ?? CharacterFaceFactory()
        let resolvedBubbleFactory = bubbleFactory ?? CharacterBubbleFactory()
        self.faceFactory = resolvedFaceFactory
        self.bubbleFactory = resolvedBubbleFactory
        self.sceneController = sceneController
            ?? CharacterSceneController(
                placementService: placementService,
                faceFactory: resolvedFaceFactory,
                bubbleFactory: resolvedBubbleFactory
            )
        self.personaGenerator = personaGenerator
        self.understanding = understanding
        self.stickerService = stickerService
        self.voice = voice
        self.clock = clock
        self.phraseChooser = phraseChooser
        self.prepareCharacter = prepareCharacter
        self.shouldPrepareDependencies = shouldPrepareDependencies
        self.initialViewState = initialViewState ?? ScanViewState()
    }

    static func live(processArguments: [String]) -> ScanDependencies {
        let faceFactory = CharacterFaceFactory()
        let bubbleFactory = CharacterBubbleFactory()
        let segmenter: any ObjectSegmenting
#if DEBUG
        if processArguments.contains("-kida-force-vision-segmentation") {
            segmenter = VisionObjectSegmenter()
        } else {
            segmenter = HybridObjectSegmenter()
        }
        let sceneController: (any CharacterSceneControlling)? = processArguments.contains(
            "-kida-ui-smoke-placed"
        ) ? UISmokeCharacterSceneController() : nil
#else
        segmenter = HybridObjectSegmenter()
        let sceneController: (any CharacterSceneControlling)? = nil
#endif
        return ScanDependencies(
            placementService: ARPlacementService(),
            segmenter: segmenter,
            personaGenerator: FoundationPersonaGenerator(),
            understanding: CascadingVisualUnderstandingProvider(
                providers: [MacVLMClient(), GeminiClient()]
            ),
            stickerService: StickerService(),
            voice: ObjectVoice(),
            clock: SystemScanClock(),
            phraseChooser: RandomScanPhraseChooser(),
            prepareCharacter: { await faceFactory.preloadBaseFace() },
            shouldPrepareDependencies: !processArguments.contains("-kida-ui-smoke-test"),
            sceneController: sceneController,
            faceFactory: faceFactory,
            bubbleFactory: bubbleFactory,
            initialViewState: processArguments.contains("-kida-ui-smoke-placed")
                ? ScanViewState(phase: .placed)
                : ScanViewState()
        )
    }

    static var preview: ScanDependencies {
        live(processArguments: ["-kida-ui-smoke-test"])
    }
}
