import Foundation

struct ChatResponse: Codable, Sendable {
    var text: String
    var emotion: Emotion
    var voiceDirection: String
    var rate: Float
    var pitch: Float
    var volume: Float
    var mouthAnimationMode: MouthAnimationMode
    /// Whether the model reported it answered strictly from the supplied facts/card.
    var grounded: Bool?
    /// Fact/card snippets the model said it used (grounding audit trail).
    var usedFacts: [String]?

    var voiceProfile: VoiceProfile {
        VoiceProfile(
            voiceIdentifier: nil,
            rate: rate,
            pitch: pitch,
            volume: volume
        )
    }

    init(
        text: String,
        emotion: Emotion,
        voiceDirection: String = "cheerful, gentle, playful",
        rate: Float = 0.42,
        pitch: Float = 1.08,
        volume: Float = 1.0,
        mouthAnimationMode: MouthAnimationMode,
        grounded: Bool? = nil,
        usedFacts: [String]? = nil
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

    enum CodingKeys: String, CodingKey {
        case text
        case emotion
        case voiceDirection
        case rate
        case pitch
        case volume
        case mouthAnimationMode
        case grounded
        case usedFacts
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = try container.decode(String.self, forKey: .text)
        emotion = try container.decode(Emotion.self, forKey: .emotion)
        voiceDirection = try container.decodeIfPresent(String.self, forKey: .voiceDirection) ?? "cheerful, gentle, playful"
        rate = try container.decodeIfPresent(Float.self, forKey: .rate) ?? 0.42
        pitch = try container.decodeIfPresent(Float.self, forKey: .pitch) ?? 1.08
        volume = try container.decodeIfPresent(Float.self, forKey: .volume) ?? 1.0
        mouthAnimationMode = try container.decodeIfPresent(MouthAnimationMode.self, forKey: .mouthAnimationMode) ?? .talkingLoop
        grounded = try container.decodeIfPresent(Bool.self, forKey: .grounded)
        usedFacts = try container.decodeIfPresent([String].self, forKey: .usedFacts)
    }
}

struct ChatMessage: Identifiable, Equatable, Sendable {
    enum Role: Sendable {
        case child
        case object
    }

    let id = UUID()
    var role: Role
    var text: String
    var emotion: Emotion?
    var grounded: Bool? = nil
    var usedFacts: [String] = []
    var createdAt = Date()
}
