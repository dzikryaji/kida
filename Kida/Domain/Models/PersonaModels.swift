import Foundation

enum Emotion: String, Codable, CaseIterable, Sendable {
    case neutral
    case happy
    case angry
    case sad
    case curious
    case surprised
    case thinking
    case confused
    case excited

    var displayName: String {
        rawValue.capitalized
    }
}

enum VoiceGender: String, Codable, CaseIterable, Sendable {
    case man
    case woman
}

enum VoiceFamily: String, Codable, CaseIterable, Sendable {
    case bright
    case gentle
    case confident
    case careful
}

enum MouthShape: String, Codable, Sendable {
    case closed
    case smallOpen
    case open
    case wideOpen
    case smile
    case oShape
}

enum MouthAnimationMode: String, Codable, Sendable {
    case idle
    case talkingLoop
    case thinking
    case surprised
}

struct VoiceProfile: Codable, Equatable, Sendable {
    var voiceIdentifier: String?
    var rate: Float
    var pitch: Float
    var volume: Float

    static let cheerful = VoiceProfile(voiceIdentifier: nil, rate: 0.42, pitch: 1.08, volume: 1.0)
    static let thoughtful = VoiceProfile(voiceIdentifier: nil, rate: 0.38, pitch: 1.0, volume: 1.0)
    static let excited = VoiceProfile(voiceIdentifier: nil, rate: 0.45, pitch: 1.12, volume: 1.0)
}

struct ObjectPersona: Identifiable, Codable, Sendable {
    let id: UUID
    var name: String
    var objectLabel: String
    var personality: String
    var personalityKind: PersonalityKind
    var voiceProfile: VoiceProfile
    var voiceGender: VoiceGender
    var voiceFamily: VoiceFamily
    var emotionStyle: Emotion
    var greeting: String
    var kidFriendlyFacts: [String]
    var visualContext: String?
    var objectIntelligence: ObjectIntelligenceCard?
    var retrievedFacts: RetrievedObjectFacts?

    init(
        id: UUID = UUID(),
        name: String,
        objectLabel: String,
        personality: String,
        personalityKind: PersonalityKind = .cool,
        voiceProfile: VoiceProfile,
        voiceGender: VoiceGender = .woman,
        voiceFamily: VoiceFamily = .bright,
        emotionStyle: Emotion,
        greeting: String,
        kidFriendlyFacts: [String],
        visualContext: String? = nil,
        objectIntelligence: ObjectIntelligenceCard? = nil,
        retrievedFacts: RetrievedObjectFacts? = nil
    ) {
        self.id = id
        self.name = name
        self.objectLabel = objectLabel
        self.personality = personality
        self.personalityKind = personalityKind
        self.voiceProfile = voiceProfile
        self.voiceGender = voiceGender
        self.voiceFamily = voiceFamily
        self.emotionStyle = emotionStyle
        self.greeting = greeting
        self.kidFriendlyFacts = kidFriendlyFacts
        self.visualContext = visualContext
        self.objectIntelligence = objectIntelligence
        self.retrievedFacts = retrievedFacts
    }

    enum CodingKeys: String, CodingKey {
        case name
        case objectLabel
        case personality
        case personalityKind
        case voiceProfile
        case voiceGender
        case voiceFamily
        case emotionStyle
        case greeting
        case kidFriendlyFacts
        case visualContext
        case objectIntelligence
        case retrievedFacts
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        name = try container.decode(String.self, forKey: .name)
        objectLabel = try container.decode(String.self, forKey: .objectLabel)
        personality = try container.decode(String.self, forKey: .personality)
        personalityKind = try container.decodeIfPresent(PersonalityKind.self, forKey: .personalityKind) ?? .cool
        voiceProfile = try container.decode(VoiceProfile.self, forKey: .voiceProfile)
        voiceGender = try container.decodeIfPresent(VoiceGender.self, forKey: .voiceGender) ?? VoiceGender.stableDefault(for: objectLabel)
        voiceFamily = try container.decodeIfPresent(VoiceFamily.self, forKey: .voiceFamily) ?? personalityKind.defaultVoiceFamily
        emotionStyle = try container.decode(Emotion.self, forKey: .emotionStyle)
        greeting = try container.decode(String.self, forKey: .greeting)
        kidFriendlyFacts = try container.decode([String].self, forKey: .kidFriendlyFacts)
        visualContext = try container.decodeIfPresent(String.self, forKey: .visualContext)
        objectIntelligence = try container.decodeIfPresent(ObjectIntelligenceCard.self, forKey: .objectIntelligence)
        retrievedFacts = try container.decodeIfPresent(RetrievedObjectFacts.self, forKey: .retrievedFacts)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(objectLabel, forKey: .objectLabel)
        try container.encode(personality, forKey: .personality)
        try container.encode(personalityKind, forKey: .personalityKind)
        try container.encode(voiceProfile, forKey: .voiceProfile)
        try container.encode(voiceGender, forKey: .voiceGender)
        try container.encode(voiceFamily, forKey: .voiceFamily)
        try container.encode(emotionStyle, forKey: .emotionStyle)
        try container.encode(greeting, forKey: .greeting)
        try container.encode(kidFriendlyFacts, forKey: .kidFriendlyFacts)
        try container.encodeIfPresent(visualContext, forKey: .visualContext)
        try container.encodeIfPresent(objectIntelligence, forKey: .objectIntelligence)
        try container.encodeIfPresent(retrievedFacts, forKey: .retrievedFacts)
    }
}

