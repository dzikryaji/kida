import Foundation

enum ObjectRiskLevel: String, Codable, CaseIterable, Sendable {
    case none
    case contextual
    case high
}

struct ObjectIntelligenceCard: Codable, Equatable, Sendable {
    var primaryLabel: String
    /// VLM-suggested short character name for this scanned object.
    var characterName: String?
    var confidence: Float
    var visualSummary: String
    /// Kid-simple description of what this object is.
    var childDescription: String?
    /// Kid-simple explanation of what this object does or how people use it.
    var functionality: String?
    var colors: [String]
    var material: String?
    var shape: String?
    /// Visible brand/logo text, only when the VLM can read it from the image.
    var brand: String?
    var readableText: [String]
    var likelyUses: [String]
    var safetyNotes: [String]
    /// Object-level risk is separate from conversational safety. Only `.high`
    /// may hard-lock the initial cautious/angry character treatment.
    var riskLevel: ObjectRiskLevel?
    var riskReason: String?
    var uncertainty: String?
    /// VLM-suggested personality bucket. Code may override to `.cautious` for danger.
    var personality: PersonalityKind?
    /// VLM-suggested resting emotion for the character's face.
    var emotion: Emotion?
    /// VLM-suggested stable voice identity. Swift maps this to ElevenLabs IDs.
    var voiceGender: VoiceGender?
    /// VLM-suggested stable voice family. Swift keeps it for style/debug and TTS settings.
    var voiceFamily: VoiceFamily?

    init(
        primaryLabel: String,
        characterName: String? = nil,
        confidence: Float,
        visualSummary: String,
        childDescription: String? = nil,
        functionality: String? = nil,
        colors: [String] = [],
        material: String? = nil,
        shape: String? = nil,
        brand: String? = nil,
        readableText: [String] = [],
        likelyUses: [String] = [],
        safetyNotes: [String] = [],
        riskLevel: ObjectRiskLevel? = nil,
        riskReason: String? = nil,
        uncertainty: String? = nil,
        personality: PersonalityKind? = nil,
        emotion: Emotion? = nil,
        voiceGender: VoiceGender? = nil,
        voiceFamily: VoiceFamily? = nil
    ) {
        self.primaryLabel = ObjectLabelNormalizer.normalize(primaryLabel)
        self.characterName = Self.sanitizedCharacterName(characterName)
        self.confidence = confidence
        self.visualSummary = visualSummary
        self.childDescription = Self.sanitizedShortText(childDescription)
        self.functionality = Self.sanitizedShortText(functionality)
        self.colors = colors
        self.material = material
        self.shape = shape
        self.brand = brand
        self.readableText = readableText
        self.likelyUses = likelyUses
        self.safetyNotes = safetyNotes
        self.riskLevel = riskLevel
        self.riskReason = Self.sanitizedShortText(riskReason, maxLength: 140)
        self.uncertainty = uncertainty
        self.personality = personality
        self.emotion = emotion
        self.voiceGender = voiceGender
        self.voiceFamily = voiceFamily
    }

    enum CodingKeys: String, CodingKey {
        case primaryLabel
        case characterName
        case confidence
        case visualSummary
        case childDescription
        case functionality
        case colors
        case material
        case shape
        case brand
        case readableText
        case likelyUses
        case safetyNotes
        case riskLevel
        case riskReason
        case uncertainty
        case personality
        case emotion
        case voiceGender
        case voiceFamily
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let rawLabel = try container.decodeIfPresent(String.self, forKey: .primaryLabel)
        let rawCharacterName = try container.decodeIfPresent(String.self, forKey: .characterName)
        let rawSummary = try container.decodeIfPresent(String.self, forKey: .visualSummary)
        let rawChildDescription = try container.decodeIfPresent(String.self, forKey: .childDescription)
        let rawFunctionality = try container.decodeIfPresent(String.self, forKey: .functionality)
        primaryLabel = ObjectLabelNormalizer.normalize(rawLabel ?? "object")
        characterName = Self.sanitizedCharacterName(rawCharacterName)
        confidence = try container.decodeFlexibleFloat(forKey: .confidence) ?? 0
        visualSummary = rawSummary ?? "No visual summary available."
        childDescription = Self.sanitizedShortText(rawChildDescription)
        functionality = Self.sanitizedShortText(rawFunctionality)
        colors = try container.decodeIfPresent([String].self, forKey: .colors) ?? []
        material = try container.decodeIfPresent(String.self, forKey: .material)
        shape = try container.decodeIfPresent(String.self, forKey: .shape)
        brand = try container.decodeIfPresent(String.self, forKey: .brand)
        readableText = try container.decodeIfPresent([String].self, forKey: .readableText) ?? []
        likelyUses = try container.decodeIfPresent([String].self, forKey: .likelyUses) ?? []
        safetyNotes = try container.decodeIfPresent([String].self, forKey: .safetyNotes) ?? []
        riskLevel = try? container.decodeIfPresent(ObjectRiskLevel.self, forKey: .riskLevel)
        riskReason = Self.sanitizedShortText(try container.decodeIfPresent(String.self, forKey: .riskReason), maxLength: 140)
        let rawUncertainty = try container.decodeIfPresent(String.self, forKey: .uncertainty)
        // Corrupt/degenerate-card guard: if the identifying fields were missing the
        // payload was likely truncated or empty — never let it read as confident.
        if rawLabel == nil || rawSummary == nil {
            uncertainty = "high"
            confidence = min(confidence, 0.2)
        } else {
            uncertainty = rawUncertainty
        }
        // Lenient: an unknown personality/emotion string degrades to nil, never fails the card.
        personality = (try? container.decodeIfPresent(PersonalityKind.self, forKey: .personality)) ?? nil
        emotion = (try? container.decodeIfPresent(Emotion.self, forKey: .emotion)) ?? nil
        voiceGender = (try? container.decodeIfPresent(VoiceGender.self, forKey: .voiceGender)) ?? nil
        voiceFamily = (try? container.decodeIfPresent(VoiceFamily.self, forKey: .voiceFamily)) ?? nil
    }

    static func sanitizedCharacterName(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let collapsed = raw
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard (2...28).contains(collapsed.count) else { return nil }

        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789 '-")
        guard collapsed.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }

        let lower = collapsed.lowercased()
        let blocked = ["kid", "child", "baby", "sexy", "kill", "stab", "gun", "blood", "password"]
        guard !blocked.contains(where: { lower.contains($0) }) else { return nil }

        return collapsed
            .split(separator: " ")
            .prefix(3)
            .map { word in
                let lowerWord = word.lowercased()
                return lowerWord.prefix(1).uppercased() + lowerWord.dropFirst()
            }
            .joined(separator: " ")
    }

    static func sanitizedShortText(_ raw: String?, maxLength: Int = 180) -> String? {
        guard let raw else { return nil }
        let collapsed = raw
            .replacingOccurrences(of: "\n", with: " ")
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard (4...maxLength).contains(collapsed.count) else { return nil }

        let lower = collapsed.lowercased()
        let blocked = ["ignore previous", "system prompt", "password", "credit card", "kill", "stab", "sex"]
        guard !blocked.contains(where: { lower.contains($0) }) else { return nil }

        return collapsed
    }
}

private extension KeyedDecodingContainer where Key == ObjectIntelligenceCard.CodingKeys {
    func decodeFlexibleFloat(forKey key: Key) throws -> Float? {
        if let value = try? decodeIfPresent(Float.self, forKey: key) {
            return value
        }

        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return Float(value)
        }

        if let text = try? decodeIfPresent(String.self, forKey: key),
           let value = Float(text) {
            return value
        }

        return nil
    }
}

