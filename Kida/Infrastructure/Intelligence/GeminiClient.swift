import Foundation


struct GeminiClient: VisualUnderstandingProviding {
    var isAvailable: Bool {
        configuration != nil
    }

    private let configuration: GeminiConfiguration?
    private let transport: any HTTPTransport

    init(
        configuration: GeminiConfiguration? = GeminiConfiguration.load(),
        transport: any HTTPTransport = URLSession.shared
    ) {
        self.configuration = configuration
        self.transport = transport
    }

    func makeObjectUnderstanding(for detectedObject: DetectedObject) async throws -> ObjectUnderstandingResult {
        guard let configuration else {
            throw GeminiVisualUnderstandingError.missingConfiguration
        }

        guard let imageData = ObjectFrameJPEGData.make(from: detectedObject) else {
            throw GeminiVisualUnderstandingError.missingImage
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "generativelanguage.googleapis.com"
        components.path = "/v1beta/models/\(configuration.modelID):generateContent"
        components.queryItems = [
            URLQueryItem(name: "key", value: configuration.apiKey)
        ]

        guard let url = components.url else {
            throw GeminiVisualUnderstandingError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            GeminiGenerateContentRequest(
                contents: [
                    GeminiContent(
                        parts: [
                            GeminiPart(text: Self.prompt(for: detectedObject)),
                            GeminiPart(
                                inlineData: GeminiInlineData(
                                    mimeType: "image/jpeg",
                                    data: imageData.base64EncodedString()
                                )
                            )
                        ]
                    )
                ],
                generationConfig: GeminiGenerationConfig(
                    temperature: 0.15,
                    responseMimeType: "application/json"
                )
            )
        )

        let data = try await transport.validatedData(for: request)

        let text = try Self.outputText(from: data)
        let json = Self.extractJSONObject(from: text)
        let card = try JSONDecoder().decode(ObjectIntelligenceCard.self, from: Data(json.utf8))
        return ObjectUnderstandingResult(objectIntelligence: card, source: "gemini")
    }

    private static func prompt(for detectedObject: DetectedObject) -> String {
        let alternatives = detectedObject.alternatives.isEmpty
            ? "none"
            : detectedObject.alternatives.joined(separator: ", ")
        let confidence = Int((detectedObject.confidence * 100).rounded())

        return """
        Analyze the whole camera image, but focus on the object inside the target area.
        The target area is \(VLMFocusRegion.make(from: detectedObject).promptDescription).
        Treat other visible things as background unless they help identify the target object.

        Detector hint:
        - label: \(detectedObject.label)
        - confidence: \(confidence)%
        - alternatives: \(alternatives)

        Return JSON only with exactly these keys:
        {
          "primaryLabel": "common object noun, lowercase",
          "characterName": "short playful character name, 1-3 words",
          "confidence": 0.0,
          "visualSummary": "one short factual visual description",
          "colors": ["visible color names"],
          "material": "likely material or null",
          "shape": "simple shape description or null",
          "brand": "visible brand/logo text or null",
          "readableText": ["short visible words or letters"],
          "likelyUses": ["safe everyday use"],
          "safetyNotes": ["child-safety caveat if relevant"],
          "riskLevel": "one of: none, contextual, high",
          "riskReason": "one short object-specific reason or null",
          "uncertainty": "low, medium, or high",
          "personality": "one of: boss, cool, fancy, caregiver, cautious",
          "emotion": "one of: happy, sad, angry",
          "voiceGender": "one of: man, woman",
          "voiceFamily": "one of: bright, gentle, confident, careful"
        }

        Use simple object labels such as bottle, cup, book, plant, toy, chair, table, bag, phone, laptop, pen, or object.
        Be the eyes only: describe what is visible. Do not explain general object knowledge beyond obvious safe everyday uses.
        Do not guess brand names. Only set brand when readable brand/logo text is clearly visible.
        Do not identify people. Do not claim invisible details.
        For confidence, use 0.0 to 1.0.
        Give characterName a fun, specific, kid-friendly name inspired by the object, color, shape, use, or personality.
        Avoid generic repeated names like "Sunny Bottle". Do not use a different object word in the name, such as calling a fork a toaster. Use Title Case. Do not use real people's names. Do not use a brand unless brand is visible.
        Choose personality by what the object is:
        - boss: authority, money, control, status, or important household items; examples: cash, wallet, credit card, safe/piggy bank, remote control, keys, calculator, phone, laptop
        - cool: fun, sport, play, style, trend, activity, or entertainment; examples: ball, skateboard, sneakers, headphones, sunglasses, bicycle, controller, guitar
        - fancy: formal, elegant, decorative, special-occasion, or treated carefully because it is nice; examples: fancy glassware, watch, perfume bottle, framed photo, trophy, vase, fancy tableware
        - caregiver: comfort, softness, care, affection, or nurturing; examples: pillow, blanket, stuffed toy, plush, teapot, baby bottle, tissue box, flower
        - cautious: inherently hazardous objects that need grown-up handling; examples: knife, scissors, medicine bottle, chemical cleaner, lighter, exposed outlet, power saw, broken glass
        Choose emotion as the friendly mood that suits the object, using only happy, sad, or angry.
        Classify object risk separately:
        - none: ordinary object with no special concern in normal use
        - contextual: generally ordinary, but a particular use or state needs care; examples: fork, cable, battery, pan, pot, unlit candle, ordinary hand tool
        - high: inherently hazardous or a clearly visible active hazard; examples: knife, razor, medicine, chemical cleaner, lighter, broken glass, visible flame, boiling liquid, exposed sparking wire
        A generic precaution or hypothetical possibility is not high risk. A cup that could hold a hot drink is contextual at most.
        Only high risk forces personality to cautious, emotion to angry, voiceFamily to careful, and a grown-up safety note.
        For contextual risk, choose the object's normal personality and a friendly emotion.
        Choose voiceGender and voiceFamily as a stable character identity. Do not output raw TTS provider voice IDs.
        Keep arrays short: at most 4 items each.
        """
    }

    private static func outputText(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(GeminiGenerateContentResponse.self, from: data)
        guard let text = response.candidates.first?.content.parts.compactMap(\.text).joined(separator: "\n"),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw GeminiVisualUnderstandingError.emptyResponse
        }

        return text
    }

    private static func extractJSONObject(from output: String) -> String {
        guard let start = output.firstIndex(of: "{"),
              let end = output.lastIndex(of: "}") else {
            return output
        }

        return String(output[start...end])
    }
}
private struct GeminiGenerateContentRequest: Encodable {
    var contents: [GeminiContent]
    var generationConfig: GeminiGenerationConfig
}
private struct GeminiContent: Encodable {
    var parts: [GeminiPart]
}

private struct GeminiPart: Encodable {
    var text: String?
    var inlineData: GeminiInlineData?

    enum CodingKeys: String, CodingKey {
        case text
        case inlineData = "inline_data"
    }

    init(text: String) {
        self.text = text
        inlineData = nil
    }

    init(inlineData: GeminiInlineData) {
        text = nil
        self.inlineData = inlineData
    }
}

private struct GeminiInlineData: Encodable {
    var mimeType: String
    var data: String

    enum CodingKeys: String, CodingKey {
        case mimeType = "mime_type"
        case data
    }
}

private struct GeminiGenerationConfig: Encodable {
    var temperature: Double
    var responseMimeType: String
}

private struct GeminiGenerateContentResponse: Decodable {
    var candidates: [GeminiCandidate]
}

private struct GeminiCandidate: Decodable {
    var content: GeminiResponseContent
}

private struct GeminiResponseContent: Decodable {
    var parts: [GeminiResponsePart]
}

private struct GeminiResponsePart: Decodable {
    var text: String?
}
