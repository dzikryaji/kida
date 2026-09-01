import Combine
import CoreGraphics
import Foundation

@MainActor
class ScanViewModel: ObservableObject {

    var hasPlacedCharacter: Bool { viewState.hasPlacedObject }
    @Published private(set) var viewState: ScanViewState
    var isScanning: Bool { viewState.isScanning }
    @Published private(set) var currentPersonality: CharacterFaceFactory.Personality = .caregiver
    @Published private(set) var currentExpression: CharacterFaceFactory.Expression = .sad
    @Published private(set) var capturedImageData: Data?
    @Published private(set) var capturedStickerImageData: Data?

    private let sceneController: any CharacterSceneControlling
    private let frameProcessor: any ScanFrameProcessing

    // --- AI: persona (VLM + personality) + chat (Foundation Model) + voice (ElevenLabs) ---
    private let conversationCoordinator: ConversationCoordinator
    private let personaCoordinator: ScanPersonaCoordinator
    private let collectionSaving: CollectionSavingUseCase
    private let voice: any ObjectVoicing
    private let clock: any ScanClock
    private let thinkingCoordinator: ThinkingMessageCoordinator
    private let sessionCoordinator = ScanSessionCoordinator()
    @Published private(set) var persona: ObjectPersona?
    var isReplying: Bool { viewState.isReplying }
    var isUnderstandingObject: Bool { viewState.isUnderstanding }
    private var capturedImage: CapturedImagePayload?
    private var capturedSegmentation: ObjectSegmentation?

    private var thinkingBubbleTask: Task<Void, Never>?

    private let faceAnimationDuration: TimeInterval = 0.3
    private let bubbleAppearDelayAfterFace: TimeInterval = 0.2

    var collectionItemName: String {
        let rawName = persona?.objectLabel ?? persona?.name ?? "object"
        let cleaned = rawName
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard !cleaned.isEmpty else { return "Object" }
        return cleaned
            .split(separator: " ")
            .map { word in
                let lower = word.lowercased()
                return lower.prefix(1).uppercased() + lower.dropFirst()
            }
            .joined(separator: " ")
    }

    var collectionItemDescription: String {
        guard let persona else {
            return "A scanned object from Kida."
        }

        var parts: [String] = []
        let greeting = persona.greeting.trimmingCharacters(in: .whitespacesAndNewlines)
        if !greeting.isEmpty {
            parts.append(greeting)
        }

        let facts = persona.kidFriendlyFacts
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(3)
        if !facts.isEmpty {
            parts.append(facts.joined(separator: " "))
        }

        let visualSummary = persona.objectIntelligence?.visualSummary
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let visualSummary, !visualSummary.isEmpty {
            parts.append(visualSummary)
        }

        return parts.isEmpty ? "A scanned \(collectionItemName) from Kida." : parts.joined(separator: "\n\n")
    }

    init(dependencies: ScanDependencies) {
        self.viewState = dependencies.initialViewState
        self.sceneController = dependencies.sceneController
        self.frameProcessor = dependencies.frameProcessor
        self.conversationCoordinator = ConversationCoordinator(
            personaGenerator: dependencies.personaGenerator
        )
        self.personaCoordinator = ScanPersonaCoordinator(
            understanding: dependencies.understanding,
            personaGenerator: dependencies.personaGenerator
        )
        self.collectionSaving = CollectionSavingUseCase(
            stickerProvider: dependencies.stickerService
        )
        self.voice = dependencies.voice
        self.clock = dependencies.clock
        self.thinkingCoordinator = ThinkingMessageCoordinator(
            clock: dependencies.clock,
            phraseChooser: dependencies.phraseChooser
        )

        if dependencies.shouldPrepareDependencies {
            Task {
                await self.frameProcessor.prepare()
                await dependencies.prepareCharacter()
            }
        }
    }

    /// Entry point from the tap gesture. Runs SAM on the fixed center guide first;
    /// only once segmentation resolves do we raycast/place the AR object.
    /// `isScanning` stays true for exactly as long as segmentation takes -
    /// there's no artificial delay layered on top.
    func placeObject(
        at point: CGPoint,
        pixelBuffer: PixelBufferReference,
        viewSize: CGSize,
        in arView: ARViewReference
    ) {
        guard !sceneController.hasPlacedCharacter, viewState.canStartScan else { return }

        guard let sessionID = sessionCoordinator.startSession(),
              viewState.transition(.startScan)
        else {
            sessionCoordinator.cancelActiveSession()
            return
        }
        let capturedFrame = frameProcessor.capture(from: pixelBuffer)
        capturedImage = capturedFrame.image
        capturedImageData = capturedFrame.jpegData
        capturedStickerImageData = nil
        collectionSaving.reset()
        capturedSegmentation = nil

        sessionCoordinator.launch(for: sessionID) { [weak self] in
            guard let self else { return }

            let result: ScanFrameResult
            do {
                result = try await self.frameProcessor.process(
                    pixelBuffer: pixelBuffer,
                    guidePoint: point,
                    viewSize: viewSize,
                    capturedFrame: capturedFrame
                )
            } catch is CancellationError {
                return
            } catch {
                _ = self.viewState.transition(.placementFailed)
                self.sessionCoordinator.finishSession(sessionID)
                return
            }

            guard self.sessionCoordinator.isCurrent(sessionID) else { return }
            self.capturedSegmentation = result.segmentation
            if result.segmentation == nil {
                print("SAM segmentation failed, falling back to center guide point")
            }

            guard let sceneID = self.sceneController.place(
                at: result.placementPoint,
                in: arView
            ), self.viewState.transition(.placementSucceeded) else {
                _ = self.viewState.transition(.placementFailed)
                self.sessionCoordinator.finishSession(sessionID)
                return
            }
            await self.setUpPersonaAndFace(in: sceneID)
            guard self.sessionCoordinator.isCurrent(sessionID) else { return }
            if self.viewState.isScanning {
                _ = self.viewState.transition(.placementFailed)
                self.sessionCoordinator.finishSession(sessionID)
            }
        }
    }

    /// Invalidates an in-flight segmentation result without changing a placed object.
    func cancelActiveScan() {
        sessionCoordinator.cancelActiveSession()
        _ = viewState.transition(.cancelScan)
    }

    func removePlacedObject() {
        cancelActiveScan()
        guard sceneController.hasPlacedCharacter else { return }
        stopThinkingBubbleAnimation()
        sceneController.remove()
        persona = nil
        conversationCoordinator.reset()
        capturedImage = nil
        capturedSegmentation = nil
        capturedImageData = nil
        capturedStickerImageData = nil
        collectionSaving.reset()
        _ = viewState.transition(.reset)
    }

    func saveCurrentObject(in repository: any ScannedItemStoring) async throws {
        guard let sessionID = sessionCoordinator.activeSessionID,
              viewState.transition(.startSave)
        else { throw CollectionSavingError.staleScan }

        do {
            let result = try await collectionSaving.save(
                input: CollectionSaveInput(
                    image: capturedImage,
                    rawImageData: capturedImageData,
                    segmentation: capturedSegmentation,
                    itemDescription: collectionItemDescription,
                    objectName: collectionItemName
                ),
                in: repository,
                isCurrent: { [weak self] in
                    self?.sessionCoordinator.isCurrent(sessionID) == true
                }
            )
            capturedStickerImageData = result.stickerData
            _ = viewState.transition(.saveSucceeded)
        } catch {
            _ = viewState.transition(.saveFailed)
            throw error
        }
    }

    /// Swaps which personality's face is showing. If an object is already
    /// placed, the current face is torn down and the new one is built and
    /// popped in immediately. If nothing is placed yet, this just changes
    /// which personality the *next* placement will use.
    func changeExpression(to expression: CharacterFaceFactory.Expression) {
        currentExpression = expression
        sceneController.setExpression(expression)
    }

    private func startThinkingBubbleAnimation(in sceneID: CharacterSceneID, afterDelay delay: TimeInterval) {
        stopThinkingBubbleAnimation()
        guard let sessionID = sessionCoordinator.activeSessionID else { return }
        thinkingBubbleTask = sessionCoordinator.launch(for: sessionID) { [weak self] in
            guard let self else { return }
            await self.thinkingCoordinator.run(
                flows: ThinkingFlowCatalog.scan,
                initialDelay: delay,
                frameDelay: 0.34,
                holdDelay: 0.8,
                isActive: { [weak self] in
                    guard let self else { return false }
                    return self.sceneController.isCurrent(sceneID)
                        && self.sessionCoordinator.isCurrent(sessionID)
                        && self.isUnderstandingObject
                },
                emit: { [weak self] label in
                    self?.sceneController.showBubble(label, in: sceneID)
                }
            )
        }
    }

    private func startReplyBubbleAnimation(in sceneID: CharacterSceneID) {
        stopThinkingBubbleAnimation()
        guard let sessionID = sessionCoordinator.activeSessionID else { return }
        thinkingBubbleTask = sessionCoordinator.launch(for: sessionID) { [weak self] in
            guard let self else { return }
            await self.thinkingCoordinator.run(
                flows: ThinkingFlowCatalog.reply,
                initialDelay: 0,
                frameDelay: 0.32,
                holdDelay: 0.9,
                isActive: { [weak self] in
                    guard let self else { return false }
                    return self.sceneController.isCurrent(sceneID)
                        && self.sessionCoordinator.isCurrent(sessionID)
                        && self.isReplying
                },
                emit: { [weak self] label in
                    self?.sceneController.showBubble(label, in: sceneID)
                }
            )
        }
    }

    private func showReplyFoundBubble(in sceneID: CharacterSceneID) {
        sceneController.showBubble("AHA! Found It!", in: sceneID)
    }

    private func streamBubblePhrase(
        _ phrase: String,
        in sceneID: CharacterSceneID,
        sessionID: ScanSessionCoordinator.SessionID,
        frameDelay: TimeInterval,
        holdDelay: TimeInterval,
        isStillWaiting: @escaping () -> Bool
    ) async -> Bool {
        await thinkingCoordinator.stream(
            phrase,
            frameDelay: frameDelay,
            holdDelay: holdDelay,
            isActive: { [weak self] in
                guard let self else { return false }
                return self.sceneController.isCurrent(sceneID)
                    && self.sessionCoordinator.isCurrent(sessionID)
                    && isStillWaiting()
            },
            emit: { [weak self] frame in
                self?.sceneController.showBubble(frame, in: sceneID)
            }
        )
    }

    private func stopThinkingBubbleAnimation() {
        thinkingBubbleTask?.cancel()
        thinkingBubbleTask = nil
    }

    // MARK: - AI persona + chat

    /// After placement: show an immediate default face + thinking bubble, then let the
    /// VLM/Foundation persona arrive in the background and update the same object.
    private func setUpPersonaAndFace(in sceneID: CharacterSceneID) async {
        let image = capturedImage
        let thinkingPersona = ScanPersonaCoordinator.thinkingPersona

        guard viewState.phase == .understanding,
              let sessionID = sessionCoordinator.activeSessionID
        else { return }
        persona = thinkingPersona
        conversationCoordinator.reset()
        currentExpression = thinkingPersona.emotionStyle.faceExpression
        await sceneController.showNeutralFace(in: sceneID, animated: true)

        guard sceneController.isCurrent(sceneID),
              sessionCoordinator.isCurrent(sessionID)
        else { return }
        startThinkingBubbleAnimation(
            in: sceneID,
            afterDelay: faceAnimationDuration + bubbleAppearDelayAfterFace
        )

        sessionCoordinator.launch(for: sessionID) { [weak self] in
            guard let self else { return }
            let resolvedCharacter = await self.personaCoordinator.resolve(
                image: image
            )
            guard self.sceneController.isCurrent(sceneID),
                  self.sessionCoordinator.isCurrent(sessionID)
            else { return }

            await self.applyResolvedPersona(
                resolvedCharacter,
                in: sceneID,
                sessionID: sessionID
            )
        }
    }

    private func applyResolvedPersona(
        _ resolvedCharacter: ResolvedScanCharacter,
        in sceneID: CharacterSceneID,
        sessionID: ScanSessionCoordinator.SessionID
    ) async {
        let resolvedPersona = resolvedCharacter.persona
        stopThinkingBubbleAnimation()
        persona = resolvedPersona
        conversationCoordinator.reset()

        let resolvedPersonality = resolvedCharacter.personality.faceKind
        let resolvedExpression = resolvedCharacter.emotion.faceExpression
        let resolvedRiskLevel = resolvedCharacter.riskLevel

        AIDebugLogger.trace("VLM visual persona update", """
        personality=\(resolvedPersona.personalityKind.rawValue)
        riskLevel=\(resolvedRiskLevel.rawValue)
        riskReason=\(resolvedPersona.objectIntelligence?.riskReason ?? "none")
        emotion=\(resolvedPersona.emotionStyle.rawValue)
        faceExpression=\(resolvedExpression.displayName)
        """)

        _ = await streamBubblePhrase(
            "Got It!",
            in: sceneID,
            sessionID: sessionID,
            frameDelay: 0.3,
            holdDelay: 0.45,
            isStillWaiting: { self.isUnderstandingObject }
        )

        guard sceneController.isCurrent(sceneID),
              sessionCoordinator.isCurrent(sessionID)
        else { return }

        sceneController.showBubble("TRANSFORM!!!", in: sceneID)
        await clock.sleep(for: 0.75)

        guard sceneController.isCurrent(sceneID),
              sessionCoordinator.isCurrent(sessionID)
        else { return }

        if !sceneController.hasPersonalityAccessory || resolvedPersonality != currentPersonality {
            currentPersonality = resolvedPersonality
            await sceneController.showPersonality(resolvedPersonality, in: sceneID, animated: true)
        }

        guard sceneController.isCurrent(sceneID),
              sessionCoordinator.isCurrent(sessionID)
        else { return }

        let preparedSpeech = await voice.prepareSpeech(
            resolvedPersona.greeting,
            emotion: resolvedPersona.emotionStyle,
            persona: resolvedPersona
        )
        guard sceneController.isCurrent(sceneID),
              sessionCoordinator.isCurrent(sessionID)
        else { return }

        changeExpression(to: resolvedExpression)
        _ = viewState.transition(.understandingFinished)
        setBubbleText(resolvedPersona.greeting)
        voice.play(preparedSpeech)
    }

    /// Child sends a message → Foundation Model reply → bubble text + face expression + voice.
    func sendMessage(_ text: String) {
        let message = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty,
              let persona,
              let sessionID = sessionCoordinator.activeSessionID,
              viewState.canSendMessage
        else { return }
        guard viewState.transition(.startReply) else { return }
        if let sceneID = sceneController.currentSceneID {
            startReplyBubbleAnimation(in: sceneID)
        }
        sessionCoordinator.launch(for: sessionID) {
            guard let reply = await self.conversationCoordinator.respond(
                to: message,
                persona: persona
            ) else {
                self.viewState.transition(.finishReply)
                return
            }
            guard self.sessionCoordinator.isCurrent(sessionID),
                  let sceneID = self.sceneController.currentSceneID
            else {
                self.viewState.transition(.finishReply)
                return
            }
            AIDebugLogger.trace("Chat visual update", """
            emotion=\(reply.emotion.rawValue)
            faceExpression=\(reply.emotion.faceExpression.displayName)
            mouthAnimationMode=\(reply.mouthAnimationMode.rawValue)
            """)
            self.stopThinkingBubbleAnimation()
            self.showReplyFoundBubble(in: sceneID)
            AIDebugLogger.trace("Reply found bubble", "AHA! Found It!")

            async let preparedSpeech = self.voice.prepareSpeech(reply.text, emotion: reply.emotion, persona: persona)
            await self.clock.sleep(for: 1.35)
            let speech = await preparedSpeech

            guard self.sessionCoordinator.isCurrent(sessionID),
                  self.sceneController.isCurrent(sceneID)
            else {
                self.viewState.transition(.finishReply)
                return
            }

            self.changeExpression(to: reply.emotion.faceExpression)
            self.voice.play(speech)
            let didStreamAnswer = await self.streamBubblePhrase(
                reply.text,
                in: sceneID,
                sessionID: sessionID,
                frameDelay: 0.16,
                holdDelay: 0,
                isStillWaiting: { self.isReplying }
            )
            if !didStreamAnswer, self.sessionCoordinator.isCurrent(sessionID) {
                self.setBubbleText(reply.text)
            }
            self.viewState.transition(.finishReply)
        }
    }

    /// Replaces the current bubble with a specific string (vs the hardcoded cycle).
    func setBubbleText(_ text: String) {
        guard let sceneID = sceneController.currentSceneID else { return }
        sceneController.setBubbleText(text, in: sceneID)
    }

}
