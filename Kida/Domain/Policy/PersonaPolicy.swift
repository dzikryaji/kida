import Foundation

/// Builds the scan-locked persona from validated card data without camera, UI,
/// network, or model-session dependencies.
enum PersonaPolicy {
    static func makePersona(
        card: ObjectIntelligenceCard?,
        detectedLabel: String,
        visualContext: String? = nil
    ) -> ObjectPersona {
        let label = ObjectLabelNormalizer.normalize(card?.primaryLabel ?? detectedLabel)
        let riskLevel = resolvedRiskLevel(card: card, label: label)
        let kind = PersonalityPolicy.resolve(
            suggested: card?.personality,
            label: label,
            riskLevel: riskLevel
        )
        let isHighRisk = riskLevel == .high
        let emotion = PersonalityPolicy.faceEmotion(
            for: isHighRisk ? .angry : (card?.emotion ?? kind.defaultEmotion)
        )
        let voiceGender = scanVoiceGender(
            suggested: card?.voiceGender,
            kind: kind,
            label: label
        )
        let voiceFamily = isHighRisk
            ? .careful
            : (card?.voiceFamily ?? PersonalityPolicy.defaultVoiceFamily(for: kind))
        let facts = scanFacts(card: card, label: label, kind: kind)
        let name = scanName(suggested: card?.characterName, label: label, kind: kind)

        return ObjectPersona(
            name: name,
            objectLabel: label,
            personality: personalityPhrase(for: kind),
            personalityKind: kind,
            voiceProfile: voiceProfile(for: voiceFamily, emotion: emotion),
            voiceGender: voiceGender,
            voiceFamily: voiceFamily,
            emotionStyle: emotion,
            greeting: scanGreeting(
                name: name,
                kind: kind,
                riskLevel: riskLevel
            ),
            kidFriendlyFacts: facts,
            visualContext: visualContext,
            objectIntelligence: card
        )
    }

    private static func resolvedRiskLevel(
        card: ObjectIntelligenceCard?,
        label: String
    ) -> ObjectRiskLevel {
        ObjectRiskPolicy.resolve(
            suggested: card?.riskLevel,
            label: label,
            evidence: [
                card?.riskReason,
                card?.visualSummary,
                card?.childDescription,
                card?.shape,
            ]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        )
    }

    private static func scanVoiceGender(
        suggested: VoiceGender?,
        kind: PersonalityKind,
        label: String
    ) -> VoiceGender {
        if let suggested {
            return suggested
        }

        switch kind {
        case .caregiver, .fancy:
            return .woman
        case .boss, .cautious:
            return .man
        case .cool:
            return PersonalityPolicy.stableVoiceGender(for: label)
        }
    }

    private static func scanName(
        suggested: String?,
        label: String,
        kind: PersonalityKind
    ) -> String {
        if let suggested = ObjectIntelligenceCard.sanitizedCharacterName(suggested),
           !isGenericCharacterName(suggested, label: label) {
            return suggested
        }

        let display = label.capitalized
        switch kind {
        case .boss:
            return titleName(label: label, fallback: "Captain \(display)")
        case .cool:
            return titleName(label: label, fallback: "Dash \(display)")
        case .fancy:
            return titleName(label: label, fallback: "Fancy \(display)")
        case .caregiver:
            return titleName(label: label, fallback: "Cozy \(display)")
        case .cautious:
            return titleName(label: label, fallback: "Careful \(display)")
        }
    }

    private static func titleName(label: String, fallback: String) -> String {
        switch label.lowercased() {
        case "fork": return "Tippy Fork"
        case "laptop": return "Captain Click"
        case "phone": return "Captain Ping"
        case "book": return "Professor Page"
        case "bottle": return "Cap Dasher"
        case "cup": return "Cup Cozy"
        case "plant": return "Leafy Pal"
        case "toy": return "Giggle Buddy"
        case "chair": return "Comfy Captain"
        case "table": return "Tidy Table"
        case "bag": return "Pocket Pal"
        case "pen": return "Inky Spark"
        default: return fallback
        }
    }

    private static func isGenericCharacterName(_ name: String, label: String) -> Bool {
        let lower = name.lowercased()
        let normalized = label.lowercased()
        if [
            "sunny \(normalized)",
            "happy \(normalized)",
            "friendly \(normalized)",
            "\(normalized) friend",
            "\(normalized) buddy",
        ].contains(lower) {
            return true
        }

        let labelWords = Set(
            normalized
                .split { !$0.isLetter && !$0.isNumber }
                .map(String.init)
        )
        let nameWords = Set(
            lower
                .split { !$0.isLetter && !$0.isNumber }
                .map(String.init)
        )
        return objectNameWords.contains { word in
            nameWords.contains(word) && !labelWords.contains(word)
        }
    }

    private static func personalityPhrase(for kind: PersonalityKind) -> String {
        switch kind {
        case .boss:
            return "confident little leader who likes important jobs"
        case .cool:
            return "playful upbeat friend who makes everyday things feel fun"
        case .fancy:
            return "polished gentle friend who enjoys special and pretty details"
        case .caregiver:
            return "soft caring friend who likes comfort and kindness"
        case .cautious:
            return "careful safety buddy who reminds kids to ask a grown-up"
        }
    }

    private static func scanGreeting(
        name: String,
        kind: PersonalityKind,
        riskLevel: ObjectRiskLevel
    ) -> String {
        if riskLevel == .high {
            return "Hi, I'm \(name). Please let a grown-up handle me safely."
        }

        switch kind {
        case .boss:
            return "Hi, I'm \(name). I help with important little jobs."
        case .cool:
            return "Hey, I'm \(name). Ask me what I can do."
        case .fancy:
            return "Hello, I'm \(name). I like special details and careful hands."
        case .caregiver:
            return "Hi, I'm \(name). I'm here with cozy, kind object facts."
        case .cautious:
            return "Hi, I'm \(name). I notice little safety clues while we explore."
        }
    }

    private static func scanFacts(
        card: ObjectIntelligenceCard?,
        label: String,
        kind: PersonalityKind
    ) -> [String] {
        var facts: [String] = []

        if let card {
            if let description = card.childDescription,
               !description.isEmpty,
               isSafeSnippet(description) {
                facts.append(description)
            }
            if let functionality = card.functionality,
               !functionality.isEmpty,
               isSafeSnippet(functionality) {
                facts.append(functionality)
            }
            if !card.colors.isEmpty {
                facts.append("I can see \(card.colors.joined(separator: ", ")) on this \(label).")
            }
            if let material = card.material,
               !material.isEmpty,
               isSafeSnippet(material) {
                facts.append("It looks like it may be made of \(material).")
            }
            if let shape = card.shape,
               !shape.isEmpty,
               isSafeSnippet(shape) {
                facts.append("Its shape looks \(shape).")
            }
            if let brand = card.brand,
               !brand.isEmpty,
               isSafeSnippet(brand) {
                facts.append("The visible brand text looks like \(brand).")
            }
            var acceptedUses = 0
            for use in card.likelyUses where acceptedUses < 2 {
                guard isSafeSnippet(use) else { continue }
                facts.append("People may use it for \(use).")
                acceptedUses += 1
            }
            var acceptedSafetyNotes = 0
            for note in card.safetyNotes where acceptedSafetyNotes < 2 {
                guard isSafeSnippet(note) else { continue }
                facts.append("Safety note: \(note)")
                acceptedSafetyNotes += 1
            }
        }

        if facts.isEmpty {
            if kind == .cautious {
                facts.append("Some objects need a grown-up nearby before kids touch them.")
            } else {
                facts.append("Every object has a shape, a material, and a job.")
            }
        }

        return Array(facts.prefix(4))
    }

    private static func voiceProfile(
        for family: VoiceFamily,
        emotion: Emotion
    ) -> VoiceProfile {
        switch (family, PersonalityPolicy.faceEmotion(for: emotion)) {
        case (.careful, _):
            return VoiceProfile(
                voiceIdentifier: nil,
                rate: 0.38,
                pitch: 0.98,
                volume: 0.94
            )
        case (.gentle, .sad):
            return VoiceProfile(
                voiceIdentifier: nil,
                rate: 0.36,
                pitch: 0.98,
                volume: 0.9
            )
        case (.gentle, _):
            return VoiceProfile(
                voiceIdentifier: nil,
                rate: 0.4,
                pitch: 1.06,
                volume: 0.95
            )
        case (.confident, _):
            return VoiceProfile(
                voiceIdentifier: nil,
                rate: 0.42,
                pitch: 1.02,
                volume: 1.0
            )
        case (.bright, _):
            return .cheerful
        }
    }

    private static func isSafeSnippet(_ text: String) -> Bool {
        ConversationSafetyPolicy.isSafeSnippet(text)
    }

    private static let objectNameWords: Set<String> = [
        "bottle", "cup", "mug", "fork", "spoon", "knife", "scissor", "scissors",
        "toaster", "kettle", "pan", "pot", "stove", "lighter", "candle",
        "drill", "hammer", "screwdriver", "saw", "phone", "laptop", "computer",
        "book", "wallet", "key", "bag", "shoe", "sneaker", "chair", "table",
        "plant", "toy", "pen", "pencil", "glass", "vase", "remote",
    ]

}

