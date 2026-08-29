import Testing
import UIKit
@testable import Kida


@Suite("Scan persona coordination")
struct ScanPersonaCoordinatorTests {
    @MainActor
    @Test("Provider understanding and retrieved facts enrich the final persona")
    func providerSuccess() async {
        let facts = RetrievedObjectFacts(
            label: "cup",
            facts: ["Reusable cups reduce waste."],
            safetyNotes: [],
            sources: []
        )
        let provider = FakeUnderstandingProvider(result: .success(
            ObjectUnderstandingResult(
                objectIntelligence: TestValues.card,
                retrievedFacts: facts,
                source: "fixture"
            )
        ))
        let generator = FakePersonaGenerator()
        let coordinator = ScanPersonaCoordinator(
            understanding: provider,
            personaGenerator: generator
        )

        let result = await coordinator.resolve(
            image: CapturedImagePayload(image: UIImage())
        )

        #expect(provider.callCount == 1)
        #expect(result.persona.objectIntelligence?.primaryLabel == "cup")
        #expect(result.persona.retrievedFacts?.label == "cup")
        #expect(result.personality == .caregiver)
        #expect(result.emotion == .happy)
        #expect(result.riskLevel == .none)
    }

    @MainActor
    @Test("Provider failure still produces a generic persona and local-fact fallback")
    func providerFailure() async {
        let generator = FakePersonaGenerator()
        let coordinator = ScanPersonaCoordinator(
            understanding: FakeUnderstandingProvider(),
            personaGenerator: generator
        )

        let result = await coordinator.resolve(
            image: CapturedImagePayload(image: UIImage())
        )

        #expect(result.persona.objectLabel == TestValues.persona.objectLabel)
        #expect(result.personality == TestValues.persona.personalityKind)
        #expect(result.emotion == TestValues.persona.emotionStyle)
    }

    @MainActor
    @Test("Thinking persona is stable and presentation-ready")
    func thinkingPersona() {
        let persona = ScanPersonaCoordinator.thinkingPersona
        #expect(persona.greeting == "Thinking")
        #expect(persona.objectLabel == "object")
        #expect(persona.emotionStyle == .happy)
    }
}
