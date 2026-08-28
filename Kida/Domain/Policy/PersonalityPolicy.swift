import Foundation

/// Pure personality and voice-identity decisions derived from validated object policy.
enum PersonalityPolicy {
    static func resolve(suggested: PersonalityKind?, label: String, riskLevel: ObjectRiskLevel) -> PersonalityKind {
        if riskLevel == .high { return .cautious }
        if let mapped = explicitPersonality(for: label) { return mapped }
        return suggested ?? .cool
    }

    static func fallbackPersonality(for label: String) -> PersonalityKind {
        if ObjectRiskPolicy.resolve(suggested: nil, label: label) == .high { return .cautious }
        return explicitPersonality(for: label) ?? .cool
    }

    static func explicitPersonality(for label: String) -> PersonalityKind? {
        let text = label.lowercased()
        if contains(text, bossWords) { return .boss }
        if contains(text, coolWords) { return .cool }
        if contains(text, caregiverWords) { return .caregiver }
        if contains(text, fancyWords) { return .fancy }
        return nil
    }

    static func defaultVoiceFamily(for personality: PersonalityKind) -> VoiceFamily {
        switch personality {
        case .boss: return .confident
        case .cool: return .bright
        case .fancy, .caregiver: return .gentle
        case .cautious: return .careful
        }
    }

    static func stableVoiceGender(for label: String) -> VoiceGender {
        let seed = label.lowercased().unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
        return seed % 2 == 0 ? .woman : .man
    }

    static func faceEmotion(for emotion: Emotion) -> Emotion {
        switch emotion {
        case .angry: return .angry
        case .sad: return .sad
        default: return .happy
        }
    }

    private static func contains(_ text: String, _ terms: [String]) -> Bool {
        let words = Set(text.split { !$0.isLetter && !$0.isNumber }.map(String.init))
        return terms.contains { raw in
            let term = raw.lowercased()
            if term.contains(" ") { return text.contains(term) }
            var variants = [term, "\(term)s"]
            if term.hasSuffix("s") || term.hasSuffix("x") || term.hasSuffix("ch") { variants.append("\(term)es") }
            return variants.contains { words.contains($0) }
        }
    }

    private static let coolWords = [
        "ball", "skateboard", "sneaker", "shoe", "headphone", "earbud", "sunglass", "bicycle",
        "bike", "scooter", "controller", "sport", "guitar", "cap", "game", "toy car", "frisbee",
    ]
    private static let caregiverWords = [
        "pillow", "blanket", "plush", "stuffed", "teddy", "doll", "toy", "teapot", "tissue",
        "tissue box", "cushion", "mug", "flower", "bear", "bunny", "baby", "baby bottle", "soft",
    ]
    private static let fancyWords = [
        "perfume", "wine", "champagne", "vase", "frame", "jewel", "ring", "necklace", "crystal",
        "trophy", "medal", "bow tie", "watch", "photo", "glassware", "tableware", "decorative",
        "fork", "spoon", "plate", "cutlery", "utensil",
    ]
    private static let bossWords = [
        "money", "cash", "wallet", "credit card", "coin", "safe", "piggy", "remote", "key",
        "calculator", "book", "clock", "phone", "laptop", "computer", "tablet", "badge", "card",
    ]
}
