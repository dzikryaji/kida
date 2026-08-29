import Foundation


struct ResolvedScanCharacter: Sendable {
    let persona: ObjectPersona
    let personality: PersonalityKind
    let emotion: Emotion
    let riskLevel: ObjectRiskLevel
}

@MainActor
final class ScanPersonaCoordinator {
    private let understanding: any VisualUnderstandingProviding
    private let personaGenerator: any PersonaGenerating

    init(
        understanding: any VisualUnderstandingProviding,
        personaGenerator: any PersonaGenerating
    ) {
        self.understanding = understanding
        self.personaGenerator = personaGenerator
    }

    static let thinkingPersona = ObjectPersona(
        name: "Kida Object",
        objectLabel: "object",
        personality: "curious and upbeat while studying the object",
        personalityKind: .cool,
        voiceProfile: .cheerful,
        voiceGender: .woman,
        voiceFamily: .bright,
        emotionStyle: .happy,
        greeting: "Thinking",
        kidFriendlyFacts: ["I am looking at the whole camera frame before I answer."],
        visualContext: "Waiting for Qwen3 vision understanding."
    )

    func resolve(image: CapturedImagePayload?) async -> ResolvedScanCharacter {
        var detected = DetectedObject(
            label: "object",
            confidence: 0.5,
            capturedImage: image,
            boundingBox: nil,
            segmentation: nil,
            alternatives: [],
            visualContext: nil
        )
        var facts: RetrievedObjectFacts?
        AIDebugLogger.trace("VLM request summary", """
        imageAvailable=\(image != nil)
        providerAvailable=\(understanding.isAvailable)
        labelHint=\(detected.label)
        confidenceHint=\(detected.confidence)
        """)

        if image != nil {
            do {
                let result = try await understanding.makeObjectUnderstanding(for: detected)
                detected.objectIntelligence = result.objectIntelligence
                detected.label = result.objectIntelligence.primaryLabel
                facts = result.retrievedFacts
                AIDebugLogger.trace("VLM response source", result.source ?? "unknown")
                AIDebugLogger.json("VLM object card", result.objectIntelligence)
                if let facts {
                    AIDebugLogger.json("VLM retrieved facts", facts)
                } else {
                    AIDebugLogger.trace("VLM retrieved facts", "none returned by provider")
                }
            } catch is CancellationError {
                // Cancellation is represented by stale-session rejection at the caller.
            } catch {
                AIDebugLogger.trace("VLM failed", String(describing: error))
            }
        }

        if facts == nil {
            facts = ObjectFactStore().retrieve(for: detected)
            if let facts {
                AIDebugLogger.json("Local facts fallback", facts)
            }
        }

        var persona = await personaGenerator.makePersona(for: detected)
        persona.objectIntelligence = detected.objectIntelligence
        persona.retrievedFacts = facts
        AIDebugLogger.json("Final persona for chat", persona)

        let risk = persona.objectIntelligence?.resolvedRiskLevel
            ?? PersonalityMapper.resolvedRiskLevel(
                suggested: nil,
                label: persona.objectLabel
            )
        let personality = PersonalityMapper.resolve(
            suggested: persona.personalityKind,
            label: persona.objectLabel,
            riskLevel: risk
        )
        persona.personalityKind = personality

        return ResolvedScanCharacter(
            persona: persona,
            personality: personality,
            emotion: persona.emotionStyle,
            riskLevel: risk
        )
    }
}
