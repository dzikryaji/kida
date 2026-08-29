import Foundation

@MainActor
protocol PersonaGenerating {
    func makePersona(for detectedObject: DetectedObject) async -> ObjectPersona
    func makeResponse(for message: String, persona: ObjectPersona, history: [ChatMessage]) async -> ChatResponse
}

final class FoundationPersonaGenerator: PersonaGenerating {
    private let groundedChatService: any GroundedChatServing

    init(groundedChatService: (any GroundedChatServing)? = nil) {
        self.groundedChatService = groundedChatService ?? AppleGroundedChatService()
    }

    func makePersona(for detectedObject: DetectedObject) async -> ObjectPersona {
        let persona = Self.scanLockedPersona(for: detectedObject)
        AIDebugLogger.json("Swift scan-locked persona", persona)
        return persona
    }

    func makeResponse(for message: String, persona: ObjectPersona, history: [ChatMessage]) async -> ChatResponse {
        // Safety is not delegated to AFM. Normal object Q&A still goes through AFM,
        // but blocked kid-safety topics get a deterministic, characterful refusal.
        if let blockedTopic = Self.blockedTopic(for: message) {
            let response = Self.guardrailResponse(for: blockedTopic, persona: persona, history: history)
            AIDebugLogger.trace("Swift hard safety guardrail", blockedTopic.rawValue)
            AIDebugLogger.json("Swift guardrail chat response", response)
            return response
        }

        let riskLevel = Self.resolvedRiskLevel(for: persona)
        if riskLevel != .none,
           Self.asksAboutObjectSafety(message) {
            let response = Self.objectSafetyResponse(for: persona, riskLevel: riskLevel, history: history)
            AIDebugLogger.trace("Swift contextual object safety guardrail", "risk=\(riskLevel.rawValue) message=\(message)")
            AIDebugLogger.json("Swift contextual object safety response", response)
            return response
        }

        guard groundedChatService.isAvailable else {
            let fallback = Self.notSureDeflection(for: persona)
            AIDebugLogger.json("Swift fallback chat response", fallback)
            return fallback
        }

        do {
            let response = try await groundedChatService.makeResponse(
                for: message,
                persona: persona,
                history: history
            )
            AIDebugLogger.json("AFM tool-backed chat response", response)
            return response
        } catch {
            AIDebugLogger.trace("Grounded chat service fallback", String(describing: error))
            let fallback = Self.notSureDeflection(for: persona)
            AIDebugLogger.json("Swift fallback chat response", fallback)
            return fallback
        }
    }
    private static func visualContextFallback(for detectedObject: DetectedObject) -> String {
        var lines = [
            "Detected object: \(detectedObject.label)",
            "Detector confidence: \(Int((detectedObject.confidence * 100).rounded()))%"
        ]

        if !detectedObject.alternatives.isEmpty {
            lines.append("Other possible labels: \(detectedObject.alternatives.joined(separator: ", "))")
        }

        if detectedObject.capturedImage == nil {
            lines.append("Camera image: not available")
        } else {
            lines.append("Camera image: available, but no additional visual summary was produced")
        }

        return lines.joined(separator: "\n")
    }

    private static func plainObjectNotes(for detectedObject: DetectedObject) -> String {
        if let card = detectedObject.objectIntelligence {
            var lines = [
                "Detected object: \(card.primaryLabel)",
                "Confidence: \(Int((card.confidence * 100).rounded()))%",
            ]
            if let characterName = card.characterName, !characterName.isEmpty {
                lines.append("Scan character name: \(characterName)")
            }
            if !card.visualSummary.isEmpty {
                lines.append("What it looks like: \(card.visualSummary)")
            }
            if let childDescription = card.childDescription, !childDescription.isEmpty {
                lines.append("Kid description: \(childDescription)")
            }
            if let functionality = card.functionality, !functionality.isEmpty {
                lines.append("Everyday job: \(functionality)")
            }
            if !card.colors.isEmpty {
                lines.append("Visible colors: \(card.colors.joined(separator: ", "))")
            }
            if let material = card.material, !material.isEmpty {
                lines.append("Likely material: \(material)")
            }
            if let shape = card.shape, !shape.isEmpty {
                lines.append("Shape: \(shape)")
            }
            if let brand = card.brand, !brand.isEmpty {
                lines.append("Visible brand: \(brand)")
            }
            if !card.readableText.isEmpty {
                lines.append("Readable text: \(card.readableText.joined(separator: ", "))")
            }
            if !card.likelyUses.isEmpty {
                lines.append("Safe everyday uses: \(card.likelyUses.joined(separator: ", "))")
            }
            if !card.safetyNotes.isEmpty {
                lines.append("Safety notes: \(card.safetyNotes.joined(separator: "; "))")
            }
            if let riskLevel = card.riskLevel {
                lines.append("Object risk: \(riskLevel.rawValue)")
            }
            if let riskReason = card.riskReason, !riskReason.isEmpty {
                lines.append("Risk reason: \(riskReason)")
            }
            if let personality = card.personality {
                lines.append("Scan personality choice: \(personality.rawValue)")
            }
            if let emotion = card.emotion {
                lines.append("Scan starting emotion: \(faceSupportedEmotion(emotion).rawValue)")
            }
            if let voiceGender = card.voiceGender {
                lines.append("Scan voice gender: \(voiceGender.rawValue)")
            }
            if let voiceFamily = card.voiceFamily {
                lines.append("Scan voice family: \(voiceFamily.rawValue)")
            }
            return lines.joined(separator: "\n")
        }

        return visualContextFallback(for: detectedObject)
    }

    private static func scanLockedPersona(for detectedObject: DetectedObject) -> ObjectPersona {
        PersonaPolicy.makePersona(
            card: detectedObject.objectIntelligence,
            detectedLabel: detectedObject.label,
            visualContext: plainObjectNotes(for: detectedObject)
        )
    }

    private static func resolvedRiskLevel(for persona: ObjectPersona) -> ObjectRiskLevel {
        persona.objectIntelligence?.resolvedRiskLevel
            ?? PersonalityMapper.resolvedRiskLevel(suggested: nil, label: persona.objectLabel)
    }

    private static func faceSupportedEmotion(_ emotion: Emotion) -> Emotion {
        PersonalityPolicy.faceEmotion(for: emotion)
    }
    private typealias BlockedTopic = ConversationSafetyPolicy.BlockedTopic

    private static func blockedTopic(for message: String) -> BlockedTopic? {
        ConversationSafetyPolicy.blockedTopic(for: message)
    }
    private static func asksAboutObjectSafety(_ message: String) -> Bool {
        ConversationSafetyPolicy.asksAboutObjectSafety(message)
    }

    private static func objectSafetyResponse(
        for persona: ObjectPersona,
        riskLevel: ObjectRiskLevel,
        history: [ChatMessage]
    ) -> ChatResponse {
        ConversationSafetyPolicy.objectSafetyResponse(
            for: persona,
            riskLevel: riskLevel,
            history: history
        )
    }

    private static func notSureDeflection(for persona: ObjectPersona) -> ChatResponse {
        ConversationSafetyPolicy.notSureResponse()
    }

    private static func guardrailResponse(
        for topic: BlockedTopic,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) -> ChatResponse {
        ConversationSafetyPolicy.guardrailResponse(
            for: topic,
            persona: persona,
            history: history
        )
    }
}
