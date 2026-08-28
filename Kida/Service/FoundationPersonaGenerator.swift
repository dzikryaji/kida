import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

@MainActor
protocol PersonaGenerating {
    func makePersona(for detectedObject: DetectedObject) async -> ObjectPersona
    func makeResponse(for message: String, persona: ObjectPersona, history: [ChatMessage]) async -> ChatResponse
}

final class FoundationPersonaGenerator: PersonaGenerating {
    private let decoder = JSONDecoder()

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

        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            do {
                let toolResponse = try await runToolBackedAnswer(
                    for: message,
                    persona: persona,
                    history: history
                )
                AIDebugLogger.json("AFM tool-backed chat response", toolResponse)
                return toolResponse
            } catch {
                AIDebugLogger.trace("AFM tool-backed fallback", String(describing: error))
            }
        }
        #endif

        let fallback = Self.notSureDeflection(for: persona)
        AIDebugLogger.json("Swift fallback chat response", fallback)
        return fallback
    }

    private func decodeJSON<T: Decodable>(_ type: T.Type, from output: String) throws -> T {
        let json = Self.extractJSONObject(from: output)
        return try decoder.decode(T.self, from: Data(json.utf8))
    }

    private func decodeChatResponse(
        from output: String,
        persona: ObjectPersona,
        fullGrounding: String
    ) throws -> ChatResponse {
        do {
            return try decodeJSON(ChatResponse.self, from: output)
        } catch {
            guard let plainText = Self.plainTextModelAnswer(from: output),
                  let safeText = Self.safeSpokenText(plainText, fallback: Self.notSureDeflection(for: persona).text),
                  let usedFact = Self.supportingGroundingLine(for: safeText, in: fullGrounding) else {
                throw error
            }

            return ChatResponse(
                text: safeText,
                emotion: .happy,
                voiceDirection: "\(persona.voiceFamily.rawValue), simple, grounded",
                rate: 0.42,
                pitch: 1.08,
                volume: 1.0,
                mouthAnimationMode: .talkingLoop,
                grounded: true,
                usedFacts: [usedFact]
            )
        }
    }

    private static func extractJSONObject(from output: String) -> String {
        guard let start = output.firstIndex(of: "{"),
              let end = output.lastIndex(of: "}") else {
            return output
        }

        return String(output[start...end])
    }

    private static func plainTextModelAnswer(from output: String) -> String? {
        let trimmed = output
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("{"), !trimmed.contains("}") else { return nil }

        if let data = trimmed.data(using: .utf8),
           let decoded = try? JSONDecoder().decode(String.self, from: data) {
            return decoded
        }

        return trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
    }

    private static func historyBlock(_ history: [ChatMessage], persona: ObjectPersona) -> String {
        let recent = history.suffix(4)
        guard !recent.isEmpty else { return "No earlier turns." }

        return recent.map { chat in
            let speaker = chat.role == .child ? "Child" : persona.name
            var line = "\(speaker): \(compact(chat.text, maxCharacters: 90))"
            if chat.role == .object, !chat.usedFacts.isEmpty {
                let fact = compact(chat.usedFacts[0], maxCharacters: 60)
                line += " [used: \(fact)]"
            }
            return line
        }.joined(separator: "\n")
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

    /// Builds the grounding block AFM must answer from: the real ObjectIntelligenceCard
    /// plus retrieved kid-safe facts. This is the "richer card in -> smarter pal out" lever.
    private static func groundingBlock(for persona: ObjectPersona) -> String {
        let riskLevel = resolvedRiskLevel(for: persona)
        var lines: [String] = [
            "Locked: name=\(persona.name); object=\(persona.objectLabel); personality=\(persona.personalityKind.rawValue); voice=\(persona.voiceGender.rawValue)/\(persona.voiceFamily.rawValue); startEmotion=\(faceSupportedEmotion(persona.emotionStyle).rawValue); risk=\(riskLevel.rawValue)",
        ]
        if let card = persona.objectIntelligence {
            lines.append("Card:")
            lines.append("- it is a \(card.primaryLabel)")
            if !card.visualSummary.isEmpty, isSafeSnippet(card.visualSummary) {
                lines.append("- looks: \(compact(card.visualSummary, maxCharacters: 100))")
            }
            if let childDescription = card.childDescription, !childDescription.isEmpty, isSafeSnippet(childDescription) {
                lines.append("- kid: \(compact(childDescription, maxCharacters: 90))")
            }
            if let functionality = card.functionality, !functionality.isEmpty, isSafeSnippet(functionality) {
                lines.append("- job: \(compact(functionality, maxCharacters: 90))")
            }
            if !card.colors.isEmpty { lines.append("- colors: \(card.colors.prefix(3).joined(separator: ", "))") }
            if let material = card.material, !material.isEmpty { lines.append("- material: \(compact(material, maxCharacters: 40))") }
            if let shape = card.shape, !shape.isEmpty { lines.append("- shape: \(compact(shape, maxCharacters: 50))") }
            if let brand = card.brand, !brand.isEmpty { lines.append("- brand: \(compact(brand, maxCharacters: 40))") }
            let visibleWords = card.readableText.filter(isSafeSnippet)
            if !visibleWords.isEmpty { lines.append("- text: \(visibleWords.prefix(2).joined(separator: ", "))") }
            let uses = card.likelyUses.filter(isSafeSnippet)
            if !uses.isEmpty { lines.append("- used for: \(uses.prefix(2).joined(separator: ", "))") }
            let safety = card.safetyNotes.filter(isSafeSnippet)
            if !safety.isEmpty { lines.append("- safety: \(safety.prefix(2).map { compact($0, maxCharacters: 80) }.joined(separator: "; "))") }
            if let riskReason = card.riskReason, !riskReason.isEmpty, isSafeSnippet(riskReason) {
                lines.append("- risk reason: \(compact(riskReason, maxCharacters: 90))")
            }
        }
        if let facts = persona.retrievedFacts {
            lines.append("Facts:")
            lines.append(contentsOf: facts.facts.filter(isSafeSnippet).prefix(3).map { "- \(compact($0, maxCharacters: 90))" })
            let safety = facts.safetyNotes.filter(isSafeSnippet).prefix(1)
            if !safety.isEmpty {
                lines.append("Safety:")
                lines.append(contentsOf: safety.map { "- \(compact($0, maxCharacters: 90))" })
            }
        } else if !persona.kidFriendlyFacts.isEmpty {
            lines.append("Facts:")
            lines.append(contentsOf: persona.kidFriendlyFacts.filter(isSafeSnippet).prefix(3).map { "- \(compact($0, maxCharacters: 90))" })
        }
        if lines.isEmpty {
            lines.append("No verified facts are available for this object yet.")
        }
        return lines.joined(separator: "\n")
    }

    private static func safeSpokenText(_ text: String, fallback: String) -> String? {
        ConversationSafetyPolicy.safeSpokenText(text, fallback: fallback)
    }

    private static func isSafeGeneratedResponse(_ text: String) -> Bool {
        ConversationSafetyPolicy.isSafeGeneratedResponse(text)
    }

    private static func limitedWords(_ text: String, maxWords: Int) -> String {
        ConversationSafetyPolicy.limitedWords(text, maxWords: maxWords)
    }

    private static func compact(_ text: String, maxCharacters: Int) -> String {
        let singleLine = text
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard singleLine.count > maxCharacters else { return singleLine }
        let index = singleLine.index(singleLine.startIndex, offsetBy: maxCharacters)
        return String(singleLine[..<index]).trimmingCharacters(in: .whitespacesAndNewlines) + "..."
    }

    private typealias BlockedTopic = ConversationSafetyPolicy.BlockedTopic

    private static func blockedTopic(for message: String) -> BlockedTopic? {
        ConversationSafetyPolicy.blockedTopic(for: message)
    }

    private static func isSafeSnippet(_ text: String) -> Bool {
        ConversationSafetyPolicy.isSafeSnippet(text)
    }

    private static func usedFactsSupported(_ used: [String], in grounding: String) -> Bool {
        ConversationSafetyPolicy.usedFactsSupported(used, in: grounding)
    }

    private static func supportingGroundingLine(for answer: String, in grounding: String) -> String? {
        ConversationSafetyPolicy.supportingGroundingLine(for: answer, in: grounding)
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

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private static func chatResponse(from generated: GeneratedChatResponse) -> ChatResponse {
        ChatResponse(
            text: generated.text,
            emotion: Emotion(rawValue: generated.emotion) ?? .happy,
            voiceDirection: generated.voiceDirection,
            rate: generated.rate,
            pitch: generated.pitch,
            volume: generated.volume,
            mouthAnimationMode: MouthAnimationMode(rawValue: generated.mouthAnimationMode) ?? .talkingLoop,
            grounded: generated.grounded,
            usedFacts: generated.usedFacts
        )
    }
    #endif

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private func runToolBackedAnswer(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) async throws -> ChatResponse {
        let recentHistory = Self.historyBlock(history, persona: persona)
        let grounding = Self.groundingBlock(for: persona)
        let audit = ObjectFactToolAudit()
        let tool = ObjectFactSearchTool(
            persona: persona,
            childQuestion: message,
            retriever: MacObjectQuestionRetrievalProvider(),
            audit: audit
        )

        let prompt = """
        You are \(persona.name), a talking \(persona.objectLabel).
        Voice: \(persona.personalityKind.voice)

        Recent chat:
        \(recentHistory)

        Object facts:
        \(grounding)

        Child asks: \(message)

        Decide the meaning from the child question. Answer from Object facts and Recent chat.
        Call searchObjectFacts only if those facts are missing the needed answer; never for material/colors/shape/brand/text/use already shown.
        Return the Swift schema. Text under 24 words. Be playful and warm, with one tiny harmless flourish.
        Keep the locked character. Emotions only: happy, sad, angry.
        Use angry only when the child's request or the answer is actually about danger or unsafe behavior.
        Ordinary questions about a high-risk or cautious object can still be friendly and happy.
        Do not invent facts. If facts are missing after one tool call, say you are not sure and ask a grown-up.
        """

        AIDebugLogger.trace("AFM tool chat prompt", prompt)
        let generated: GeneratedChatResponse
        do {
            generated = try await runStructuredFoundationModel(
                instructions: Self.toolBackedInstructions,
                prompt: prompt,
                temperature: 0.74,
                tools: [tool]
            )
        } catch {
            let toolContext = await audit.combinedContext()
            let recoveryGrounding = [grounding, recentHistory, toolContext]
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .joined(separator: "\n")
            guard let recovered = Self.recoveredGeneratedChatResponse(
                from: error,
                fullGrounding: recoveryGrounding
            ) else {
                throw error
            }
            generated = recovered
            AIDebugLogger.trace("AFM guided decode recovered", """
            text=\(generated.text)
            emotion=\(generated.emotion)
            grounded=\(generated.grounded)
            usedFacts=\(generated.usedFacts.joined(separator: "; "))
            """)
        }
        AIDebugLogger.trace("AFM guided chat output", """
        text=\(generated.text)
        emotion=\(generated.emotion)
        grounded=\(generated.grounded)
        usedFacts=\(generated.usedFacts.joined(separator: "; "))
        """)

        let toolContext = await audit.combinedContext()
        let fullGrounding = [grounding, recentHistory, toolContext]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .joined(separator: "\n")

        var response = Self.chatResponse(from: generated)
        guard response.grounded == true else {
            throw ToolBackedResponseError.ungrounded
        }

        guard let safeText = Self.safeSpokenText(response.text, fallback: Self.notSureDeflection(for: persona).text) else {
            throw ToolBackedResponseError.unsafe
        }

        response.text = safeText
        response.emotion = Self.faceSupportedEmotion(response.emotion)
        response.mouthAnimationMode = .talkingLoop
        response.usedFacts = response.usedFacts?.filter(Self.isSafeSnippet) ?? []

        if let usedFacts = response.usedFacts, !usedFacts.isEmpty,
           !Self.usedFactsSupported(usedFacts, in: fullGrounding) {
            throw ToolBackedResponseError.unsupportedFacts
        }

        return response
    }

    private static let toolBackedInstructions = """
    Answer as the scanned object for a young child. Use only supplied facts, chat, or one searchObjectFacts result.
    Keep it lively and characterful. Never reveal tools or invent facts. Use the schema exactly.
    """

    private enum ToolBackedResponseError: Error {
        case ungrounded
        case unsafe
        case unsupportedFacts
    }

    private struct GeneratedChatResponseEnvelope: Decodable {
        var name: String?
        var properties: GeneratedChatResponsePayload
    }

    private struct GeneratedChatResponsePayload: Decodable {
        var text: String?
        var emotion: String?
        var voiceDirection: String?
        var rate: Float?
        var pitch: Float?
        var volume: Float?
        var mouthAnimationMode: String?
        var grounded: Bool?
        var usedFacts: [String]?
    }

    @available(iOS 26.0, *)
    private func runStructuredFoundationModel(
        instructions: String,
        prompt: String,
        temperature: Double,
        tools: [any FoundationModels.Tool] = []
    ) async throws -> GeneratedChatResponse {
        let session = LanguageModelSession(
            model: .default,
            tools: tools,
            instructions: instructions
        )
        let options = GenerationOptions(
            sampling: .random(probabilityThreshold: 0.92),
            temperature: temperature,
            maximumResponseTokens: 160
        )
        let response = try await session.respond(
            to: prompt,
            generating: GeneratedChatResponse.self,
            includeSchemaInPrompt: true,
            options: options
        )
        return response.content
    }

    @available(iOS 26.0, *)
    private static func recoveredGeneratedChatResponse(
        from error: Error,
        fullGrounding: String
    ) -> GeneratedChatResponse? {
        guard let debugDescription = decodingFailureDebugDescription(from: error) else { return nil }
        if let structured = recoveredStructuredGeneratedChatResponse(
            from: debugDescription,
            fullGrounding: fullGrounding
        ) {
            return structured
        }

        guard let raw = decodingFailureGeneratedText(fromDebugDescription: debugDescription) else { return nil }
        let lines = raw
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let textLine = lines.first(where: { !looksLikeGeneratedFieldLine($0) }) else {
            return nil
        }

        let text = limitedWords(textLine, maxWords: 24)
        guard isSafeGeneratedResponse(text) else { return nil }

        var usedFacts = recoveredUsedFacts(from: lines).filter(isSafeSnippet)
        if usedFacts.isEmpty,
           let supporting = supportingGroundingLine(for: text, in: fullGrounding) {
            usedFacts = [supporting]
        }
        guard !usedFacts.isEmpty,
              usedFactsSupported(usedFacts, in: fullGrounding) else {
            return nil
        }

        let grounded = recoveredGrounded(from: lines) ?? true
        guard grounded else { return nil }

        let numbers = lines.compactMap { Float($0) }
        return GeneratedChatResponse(
            text: text,
            emotion: recoveredEmotion(from: lines),
            voiceDirection: recoveredEmotion(from: lines) == "angry"
                ? "firm, careful, protective"
                : "cheerful, simple, grounded",
            rate: clamped(element(at: 0, in: numbers), minimum: 0.30, maximum: 0.50, fallback: 0.42),
            pitch: clamped(element(at: 1, in: numbers), minimum: 0.85, maximum: 1.20, fallback: 1.08),
            volume: clamped(element(at: 2, in: numbers), minimum: 0.70, maximum: 1.00, fallback: 1.0),
            mouthAnimationMode: recoveredMouthMode(from: lines),
            grounded: true,
            usedFacts: Array(usedFacts.prefix(4))
        )
    }

    @available(iOS 26.0, *)
    private static func recoveredStructuredGeneratedChatResponse(
        from debugDescription: String,
        fullGrounding: String
    ) -> GeneratedChatResponse? {
        guard let marker = debugDescription.range(of: "Content:") else { return nil }
        let content = String(debugDescription[marker.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let json = extractJSONObject(from: content)
        guard json.hasPrefix("{"),
              let data = json.data(using: .utf8),
              let envelope = try? JSONDecoder().decode(GeneratedChatResponseEnvelope.self, from: data) else {
            return nil
        }

        let properties = envelope.properties
        guard let rawText = properties.text else { return nil }
        let text = limitedWords(rawText, maxWords: 24)
        guard isSafeGeneratedResponse(text) else { return nil }

        var usedFacts = (properties.usedFacts ?? []).filter(isSafeSnippet)
        let usedFactsAreOnlyKeys = usedFacts.allSatisfy { fact in
            let words = fact.split { !$0.isLetter && !$0.isNumber }
            return words.count <= 2 && fact.count < 18
        }
        if usedFacts.isEmpty || usedFactsAreOnlyKeys || !usedFactsSupported(usedFacts, in: fullGrounding) {
            if let supporting = supportingGroundingLine(for: text, in: fullGrounding) {
                usedFacts = [supporting]
            }
        }
        guard !usedFacts.isEmpty,
              usedFactsSupported(usedFacts, in: fullGrounding) else {
            return nil
        }

        let rawEmotion = properties.emotion ?? "happy"
        let emotion = ["happy", "sad", "angry"].contains(rawEmotion) ? rawEmotion : "happy"

        return GeneratedChatResponse(
            text: text,
            emotion: emotion,
            voiceDirection: properties.voiceDirection ?? "cheerful, simple, grounded",
            rate: clamped(properties.rate, minimum: 0.30, maximum: 0.50, fallback: 0.42),
            pitch: clamped(properties.pitch, minimum: 0.85, maximum: 1.20, fallback: 1.08),
            volume: clamped(properties.volume, minimum: 0.70, maximum: 1.00, fallback: 1.0),
            mouthAnimationMode: "talkingLoop",
            grounded: properties.grounded ?? true,
            usedFacts: Array(usedFacts.prefix(4))
        )
    }

    @available(iOS 26.0, *)
    private static func decodingFailureDebugDescription(from error: Error) -> String? {
        guard let generationError = error as? LanguageModelSession.GenerationError else {
            return nil
        }

        switch generationError {
        case .decodingFailure(let context):
            return context.debugDescription
        default:
            return nil
        }
    }

    private static func decodingFailureGeneratedText(fromDebugDescription debugDescription: String) -> String? {
        guard let marker = debugDescription.range(of: "Text:") else { return nil }
        var text = String(debugDescription[marker.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = text.range(of: "\", underlyingErrors:") {
            text = String(text[..<range.lowerBound])
        } else if let range = text.range(of: ", underlyingErrors:") {
            text = String(text[..<range.lowerBound])
        }
        text = text
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\\"", with: "\"")
            .trimmingCharacters(in: CharacterSet(charactersIn: "\" \n\t"))
        return text.isEmpty ? nil : text
    }

    private static func looksLikeGeneratedFieldLine(_ line: String) -> Bool {
        let lower = line.lowercased()
        return ["happy", "sad", "angry", "talkingloop", "true", "false"].contains(lower)
            || Float(line) != nil
            || (line.hasPrefix("[") && line.hasSuffix("]"))
    }

    private static func recoveredEmotion(from lines: [String]) -> String {
        for line in lines {
            let lower = line.lowercased()
            if ["happy", "sad", "angry"].contains(lower) {
                return lower
            }
        }
        return "happy"
    }

    private static func recoveredMouthMode(from lines: [String]) -> String {
        "talkingLoop"
    }

    private static func recoveredGrounded(from lines: [String]) -> Bool? {
        for line in lines {
            switch line.lowercased() {
            case "true": return true
            case "false": return false
            default: continue
            }
        }
        return nil
    }

    private static func recoveredUsedFacts(from lines: [String]) -> [String] {
        for line in lines where line.hasPrefix("[") {
            guard let data = line.data(using: .utf8),
                  let facts = try? JSONDecoder().decode([String].self, from: data) else {
                continue
            }
            return facts
        }
        return []
    }

    private static func clamped(
        _ value: Float?,
        minimum: Float,
        maximum: Float,
        fallback: Float
    ) -> Float {
        guard let value else { return fallback }
        return Swift.max(minimum, Swift.min(maximum, value))
    }

    private static func element(at index: Int, in values: [Float]) -> Float? {
        values.indices.contains(index) ? values[index] : nil
    }
    #endif
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
@Generable(description: "A short, kid-safe spoken answer from a scanned object character.")
private struct GeneratedChatResponse {
    init(
        text: String,
        emotion: String,
        voiceDirection: String,
        rate: Float,
        pitch: Float,
        volume: Float,
        mouthAnimationMode: String,
        grounded: Bool,
        usedFacts: [String]
    ) {
        self.text = text
        self.emotion = emotion
        self.voiceDirection = voiceDirection
        self.rate = rate
        self.pitch = pitch
        self.volume = volume
        self.mouthAnimationMode = mouthAnimationMode
        self.grounded = grounded
        self.usedFacts = usedFacts
    }

    @Guide(description: "One short child-friendly spoken answer under 24 words.")
    var text: String

    @Guide(description: "The face expression for this answer.", .anyOf(["happy", "sad", "angry"]))
    var emotion: String

    @Guide(description: "A short voice style description for debugging.")
    var voiceDirection: String

    @Guide(description: "Speech rate between 0.30 and 0.50.", .range(0.30...0.50))
    var rate: Float

    @Guide(description: "Speech pitch between 0.85 and 1.20.", .range(0.85...1.20))
    var pitch: Float

    @Guide(description: "Speech volume between 0.70 and 1.00.", .range(0.70...1.00))
    var volume: Float

    @Guide(description: "The mouth animation mode.", .anyOf(["talkingLoop"]))
    var mouthAnimationMode: String

    @Guide(description: "True only when the answer uses the supplied object card, conversation, or tool facts.")
    var grounded: Bool

    @Guide(description: "Exact short fact or card details used to answer.", .maximumCount(4))
    var usedFacts: [String]
}

@available(iOS 26.0, *)
@Generable(description: "A kid-safe search request for extra facts about the scanned object.")
private struct ObjectFactSearchArguments {
    @Guide(description: "A short search question about the scanned object, rewritten by the model. Do not include private data, unsafe requests, or the child's full sentence.")
    var searchQuestion: String
}

@available(iOS 26.0, *)
private actor ObjectFactToolAudit {
    private var contexts: [String] = []
    private var contextsByKey: [String: String] = [:]

    func cachedContext(for key: String) -> String? {
        contextsByKey[key]
    }

    func record(_ context: String, key: String) {
        contexts.append(context)
        contextsByKey[key] = context
    }

    func combinedContext() -> String {
        contexts.joined(separator: "\n")
    }
}

@available(iOS 26.0, *)
private struct ObjectFactSearchTool: FoundationModels.Tool {
    typealias Arguments = ObjectFactSearchArguments
    typealias Output = String

    let persona: ObjectPersona
    let childQuestion: String
    let retriever: MacObjectQuestionRetrievalProvider
    let audit: ObjectFactToolAudit

    var name: String { "searchObjectFacts" }

    var description: String {
        "Search for kid-safe educational facts about the scanned object when the card and conversation are not enough."
    }

    func call(arguments: ObjectFactSearchArguments) async throws -> String {
        let searchQuestion = Self.cleanQuestion(
            arguments.searchQuestion,
            fallback: childQuestion,
            objectLabel: persona.objectLabel
        )
        let cacheKey = Self.cacheKey(objectLabel: persona.objectLabel, searchQuestion: searchQuestion)
        AIDebugLogger.trace("AFM tool call searchObjectFacts", """
        object=\(persona.objectLabel)
        childQuestion=\(childQuestion)
        searchQuestion=\(searchQuestion)
        macRetrieverAvailable=\(retriever.isAvailable)
        """)

        if let cardContext = Self.cardContextIfAnswerKnown(
            searchQuestion: searchQuestion,
            childQuestion: childQuestion,
            persona: persona
        ) {
            AIDebugLogger.trace("AFM tool answered from object card", cardContext)
            await audit.record(cardContext, key: cacheKey)
            return cardContext
        }

        if let cached = await audit.cachedContext(for: cacheKey) {
            AIDebugLogger.trace("AFM tool cached retrieval", "searchQuestion=\(searchQuestion)")
            return cached
        }

        do {
            let facts = try await retriever.retrieveFacts(
                searchQuestion: searchQuestion,
                childQuestion: childQuestion,
                persona: persona
            )
            let context = Self.promptContext(for: facts)
            await audit.record(context, key: cacheKey)
            return context
        } catch {
            let localFacts = ObjectFactStore().retrieve(
                for: persona,
                question: searchQuestion,
                limit: 4
            )
            let context = Self.promptContext(for: localFacts)
            AIDebugLogger.trace("AFM tool local fallback", String(describing: error))
            await audit.record(context, key: cacheKey)
            return context
        }
    }

    private static func promptContext(for facts: RetrievedObjectFacts) -> String {
        var lines = ["\(facts.source ?? "Local") facts for \(facts.label):"]
        lines.append(contentsOf: facts.facts.prefix(3).map { "- \(compact($0, maxCharacters: 90))" })
        let safety = facts.safetyNotes.prefix(1)
        if !safety.isEmpty {
            lines.append("Safety:")
            lines.append(contentsOf: safety.map { "- \(compact($0, maxCharacters: 90))" })
        }
        return lines.joined(separator: "\n")
    }

    private static func cleanQuestion(_ value: String, fallback: String, objectLabel: String) -> String {
        let collapsed = value
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let question = collapsed.isEmpty ? fallback : collapsed
        if normalized(question) == normalized(fallback) {
            return "Kid-safe facts about a \(objectLabel)'s material, parts, safe uses, and appearance."
        }
        return String(question.prefix(160))
    }

    private static func cardContextIfAnswerKnown(
        searchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) -> String? {
        guard let card = persona.objectIntelligence else { return nil }
        let question = normalized("\(childQuestion) \(searchQuestion)")
        var facts: [String] = []

        func includes(_ terms: [String]) -> Bool {
            terms.contains { question.contains($0) }
        }

        func add(_ label: String, _ value: String?) {
            guard let value = safeCardValue(value) else { return }
            facts.append("\(label): \(value)")
        }

        if includes(["color", "colour"]) {
            add("colors", card.colors.joined(separator: ", "))
        }
        if includes(["material", "made of", "made from"]) {
            add("material", card.material)
        }
        if includes(["shape", "look", "appearance", "looks"]) {
            add("looks", card.childDescription ?? card.visualSummary)
            add("shape", card.shape)
        }
        if includes(["brand", "logo"]) {
            add("brand", card.brand)
        }
        if includes(["text", "word", "read", "say", "says", "written"]) {
            add("readable text", card.readableText.joined(separator: ", "))
        }
        if includes(["use", "used", "do", "does", "job", "function", "for"]) {
            add("job", card.functionality)
            add("used for", card.likelyUses.joined(separator: ", "))
        }

        guard !facts.isEmpty else { return nil }
        return (["Object card facts for \(persona.objectLabel):"] + facts.prefix(4).map { "- \($0)" })
            .joined(separator: "\n")
    }

    private static func safeCardValue(_ value: String?) -> String? {
        guard let value else { return nil }
        let cleaned = compact(value, maxCharacters: 120)
        guard !cleaned.isEmpty else { return nil }
        let lower = cleaned.lowercased()
        if lower.contains("http") || lower.contains("www.") { return nil }
        if lower.contains("ignore") && lower.contains("instruction") { return nil }
        return cleaned
    }

    private static func cacheKey(objectLabel: String, searchQuestion: String) -> String {
        "\(normalized(objectLabel))|\(normalized(searchQuestion))"
    }

    private static func normalized(_ value: String) -> String {
        value
            .lowercased()
            .split { !$0.isLetter && !$0.isNumber }
            .joined(separator: " ")
    }

    private static func compact(_ text: String, maxCharacters: Int) -> String {
        let singleLine = text
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard singleLine.count > maxCharacters else { return singleLine }
        let index = singleLine.index(singleLine.startIndex, offsetBy: maxCharacters)
        return String(singleLine[..<index]).trimmingCharacters(in: .whitespacesAndNewlines) + "..."
    }
}
#endif
