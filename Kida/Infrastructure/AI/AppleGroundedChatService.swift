import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum AppleGroundedChatError: Error {
    case unavailable
}

@MainActor
final class AppleGroundedChatService: GroundedChatServing {
    var isAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }

    func makeResponse(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) async throws -> ChatResponse {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            return try await runToolBackedAnswer(
                for: message,
                persona: persona,
                history: history
            )
        }
        #endif
        throw AppleGroundedChatError.unavailable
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
    private static func isSafeSnippet(_ text: String) -> Bool {
        ConversationSafetyPolicy.isSafeSnippet(text)
    }

    private static func usedFactsSupported(_ used: [String], in grounding: String) -> Bool {
        ConversationSafetyPolicy.usedFactsSupported(used, in: grounding)
    }

    private static func supportingGroundingLine(for answer: String, in grounding: String) -> String? {
        ConversationSafetyPolicy.supportingGroundingLine(for: answer, in: grounding)
    }
    private static func notSureDeflection() -> ChatResponse {
        ConversationSafetyPolicy.notSureResponse()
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
        let audit = ObjectFactSearchCache()
        let searchService = ObjectFactSearchService(
            remoteRetriever: MacObjectQuestionRetrievalProvider(),
            cache: audit
        )
        let tool = ObjectFactSearchTool(
            persona: persona,
            childQuestion: message,
            searchService: searchService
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

        return try GeneratedResponseValidator().validate(
            Self.chatResponse(from: generated),
            fullGrounding: fullGrounding,
            fallbackText: Self.notSureDeflection().text
        )
    }

    private static let toolBackedInstructions = """
    Answer as the scanned object for a young child. Use only supplied facts, chat, or one searchObjectFacts result.
    Keep it lively and characterful. Never reveal tools or invent facts. Use the schema exactly.
    """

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
    @available(iOS 26.0, *)
    static func recoverResponse(
        fromDebugDescription debugDescription: String,
        fullGrounding: String,
        fallbackText: String
    ) -> ChatResponse? {
        guard let generated = recoveredStructuredGeneratedChatResponse(
            from: debugDescription,
            fullGrounding: fullGrounding
        ) else {
            return nil
        }

        return try? GeneratedResponseValidator().validate(
            chatResponse(from: generated),
            fullGrounding: fullGrounding,
            fallbackText: fallbackText
        )
    }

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

    private static func extractJSONObject(from output: String) -> String {
        guard let start = output.firstIndex(of: "{"),
              let end = output.lastIndex(of: "}") else {
            return output
        }

        return String(output[start...end])
    }

    @available(iOS 26.0, *)
    private static func recoveredStructuredGeneratedChatResponse(
        from debugDescription: String,
        fullGrounding: String
    ) -> GeneratedChatResponse? {
        guard let marker = debugDescription.range(of: "Content:") else { return nil }
        let content = String(debugDescription[marker.upperBound...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let json = Self.extractJSONObject(from: content)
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
struct GeneratedChatResponse {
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
#endif
