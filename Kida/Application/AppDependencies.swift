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
    let personaGenerator: any PersonaGenerating
    let understanding: any VisualUnderstandingProviding
    let stickerService: any StickerProviding
    let voice: any ObjectVoicing
    let clock: any ScanClock
    let phraseChooser: any ScanPhraseChoosing
    let prepareCharacter: @MainActor @Sendable () async -> Void
    let shouldPrepareDependencies: Bool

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
        sceneController: (any CharacterSceneControlling)? = nil
    ) {
        self.placementService = placementService
        self.segmenter = segmenter
        self.frameProcessor = frameProcessor ?? ScanFrameProcessor(
            segmenter: segmenter,
            capturer: CoreImageScanFrameCapturer()
        )
        self.sceneController = sceneController
            ?? CharacterSceneController(placementService: placementService)
        self.personaGenerator = personaGenerator
        self.understanding = understanding
        self.stickerService = stickerService
        self.voice = voice
        self.clock = clock
        self.phraseChooser = phraseChooser
        self.prepareCharacter = prepareCharacter
        self.shouldPrepareDependencies = shouldPrepareDependencies
    }

    static func live(processArguments: [String]) -> ScanDependencies {
        ScanDependencies(
            placementService: ARPlacementService(),
            segmenter: SAM2ObjectSegmenter(),
            personaGenerator: FoundationPersonaGenerator(),
            understanding: CascadingVisualUnderstandingProvider(
                providers: [MacVLMClient(), GeminiClient()]
            ),
            stickerService: StickerService(),
            voice: ObjectVoice(),
            clock: SystemScanClock(),
            phraseChooser: RandomScanPhraseChooser(),
            prepareCharacter: { await CharacterEntityFactory.preloadBaseFace() },
            shouldPrepareDependencies: !processArguments.contains("-kida-ui-smoke-test")
        )
    }

    static var preview: ScanDependencies {
        live(processArguments: ["-kida-ui-smoke-test"])
    }
}
