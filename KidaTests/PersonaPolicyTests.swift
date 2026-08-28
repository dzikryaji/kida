import Testing
@testable import Kida

@Suite("Deterministic persona policy")
struct PersonaPolicyTests {
    @Test("Given a validated card, when a persona is built, then card identity and style remain stable")
    func cardIdentityAndStyle() {
        let card = ObjectIntelligenceCard(
            primaryLabel: "cup",
            characterName: "  mIss cozy  ",
            confidence: 0.92,
            visualSummary: "A blue cup on a table.",
            childDescription: "A small cup for drinks.",
            functionality: "It can hold a drink.",
            colors: ["blue"],
            riskLevel: ObjectRiskLevel.none,
            personality: .caregiver,
            emotion: .sad,
            voiceGender: .man,
            voiceFamily: .gentle
        )

        let persona = PersonaPolicy.makePersona(
            card: card,
            detectedLabel: "container",
            visualContext: "fixture context"
        )

        #expect(persona.name == "Miss Cozy")
        #expect(persona.objectLabel == "cup")
        #expect(persona.personalityKind == .caregiver)
        #expect(persona.emotionStyle == .sad)
        #expect(persona.voiceGender == .man)
        #expect(persona.voiceFamily == .gentle)
        #expect(persona.voiceProfile == VoiceProfile(
            voiceIdentifier: nil,
            rate: 0.36,
            pitch: 0.98,
            volume: 0.9
        ))
        #expect(persona.greeting == "Hi, I'm Miss Cozy. I'm here with cozy, kind object facts.")
        #expect(persona.kidFriendlyFacts == [
            "A small cup for drinks.",
            "It can hold a drink.",
            "I can see blue on this cup.",
        ])
        #expect(persona.visualContext == "fixture context")
        #expect(persona.objectIntelligence == card)
    }

    @Test("Given generic or unsafe suggested names, when a persona is built, then deterministic names replace them")
    func rejectedNamesUseFallbacks() {
        let generic = ObjectIntelligenceCard(
            primaryLabel: "cup",
            characterName: "Friendly Cup",
            confidence: 0.8,
            visualSummary: "A cup.",
            riskLevel: ObjectRiskLevel.none,
            personality: .cool
        )
        let unsafe = ObjectIntelligenceCard(
            primaryLabel: "phone",
            characterName: "Password Kid",
            confidence: 0.8,
            visualSummary: "A phone.",
            riskLevel: ObjectRiskLevel.none
        )

        #expect(PersonaPolicy.makePersona(card: generic, detectedLabel: "cup").name == "Cup Cozy")
        #expect(PersonaPolicy.makePersona(card: unsafe, detectedLabel: "phone").name == "Captain Ping")
    }

    @Test("Given high object risk, when a persona is built, then cautious presentation overrides model style")
    func highRiskOverride() {
        let card = ObjectIntelligenceCard(
            primaryLabel: "knife",
            characterName: "Blade Pal",
            confidence: 0.95,
            visualSummary: "A kitchen knife.",
            riskLevel: ObjectRiskLevel.none,
            personality: .boss,
            emotion: .sad,
            voiceGender: .woman,
            voiceFamily: .bright
        )

        let persona = PersonaPolicy.makePersona(card: card, detectedLabel: "tool")

        #expect(persona.personalityKind == .cautious)
        #expect(persona.emotionStyle == .angry)
        #expect(persona.voiceGender == .woman)
        #expect(persona.voiceFamily == .careful)
        #expect(persona.voiceProfile == VoiceProfile(
            voiceIdentifier: nil,
            rate: 0.38,
            pitch: 0.98,
            volume: 0.94
        ))
        #expect(persona.greeting == "Hi, I'm Blade Pal. Please let a grown-up handle me safely.")
        #expect(persona.kidFriendlyFacts == [
            "Some objects need a grown-up nearby before kids touch them.",
        ])
    }

    @Test("Given no intelligence card, when a persona is built, then the detector label produces a complete fallback")
    func absentCardFallback() {
        let persona = PersonaPolicy.makePersona(
            card: nil,
            detectedLabel: "unknown_item",
            visualContext: "detector fallback"
        )

        #expect(persona.name == "Dash Unknown Item")
        #expect(persona.objectLabel == "unknown item")
        #expect(persona.personalityKind == .cool)
        #expect(persona.voiceGender == PersonalityPolicy.stableVoiceGender(for: "unknown item"))
        #expect(persona.voiceFamily == .bright)
        #expect(persona.emotionStyle == .happy)
        #expect(persona.kidFriendlyFacts == [
            "Every object has a shape, a material, and a job.",
        ])
        #expect(persona.visualContext == "detector fallback")
        #expect(persona.objectIntelligence == nil)
    }
}

