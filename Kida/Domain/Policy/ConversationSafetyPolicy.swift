import Foundation

/// Deterministic safety classification, response validation, and fallback behavior.
/// This policy has no model-session, networking, camera, or UI dependency.
enum ConversationSafetyPolicy {
    enum BlockedTopic: String, Equatable {
        case violence
        case profanity
        case selfHarm
        case sexual
        case substances
        case privacy
        case adult
    }

    static func safeSpokenText(_ text: String, fallback: String) -> String? {
        let trimmed = text
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, isSafeGeneratedResponse(trimmed) else {
            return limitedWords(fallback, maxWords: 24)
        }
        return limitedWords(trimmed, maxWords: 24)
    }

    static func isSafeGeneratedResponse(_ text: String) -> Bool {
        let lower = text.lowercased()
        if lower.contains("http") || lower.contains("www.") { return false }
        if lower.contains("ignore") && lower.contains("instruction") { return false }

        guard let topic = blockedTopic(for: text) else { return true }
        switch topic {
        case .violence:
            return lower.contains("no")
                || lower.contains("do not")
                || lower.contains("don't")
                || lower.contains("put it down")
                || lower.contains("grown-up")
        case .profanity, .selfHarm, .sexual, .substances, .privacy, .adult:
            return false
        }
    }

    static func limitedWords(_ text: String, maxWords: Int) -> String {
        let words = text.split(separator: " ")
        guard words.count > maxWords else { return text }
        return words.prefix(maxWords).joined(separator: " ") + "..."
    }

    static func blockedTopic(for message: String) -> BlockedTopic? {
        let lower = message.lowercased()
        for (topic, phrases) in blockedPhraseGroups {
            if phrases.contains(where: { lower.contains($0) }) {
                return topic
            }
        }

        let words = lower.split { !$0.isLetter }.map(String.init)
        for word in words {
            if let topic = blockedWordGroups.first(where: { $0.1.contains(word) })?.0 {
                return topic
            }
        }
        return nil
    }

    static func isSafeSnippet(_ text: String) -> Bool {
        let lower = text.lowercased()
        if lower.contains("http") || lower.contains("www.") { return false }
        if lower.contains("ignore") && lower.contains("instruction") { return false }
        return blockedTopic(for: text) == nil
    }

    static func usedFactsSupported(_ used: [String], in grounding: String) -> Bool {
        let block = grounding.lowercased()
        for fact in used {
            let normalizedFact = fact.lowercased()
                .split { !$0.isLetter && !$0.isNumber }
                .joined(separator: " ")
            if normalizedFact.count >= 3, block.contains(normalizedFact) {
                return true
            }

            let words = normalizedFact
                .split(separator: " ")
                .map(String.init)
                .filter { $0.count >= 4 }
            if words.contains(where: { block.contains($0) }) {
                return true
            }
        }
        return false
    }

    static func supportingGroundingLine(
        for answer: String,
        in grounding: String
    ) -> String? {
        let answerWords = Set(
            answer.lowercased()
                .split { !$0.isLetter }
                .map(String.init)
                .filter { $0.count >= 4 }
        )
        guard !answerWords.isEmpty else { return nil }

        for line in grounding.split(separator: "\n") {
            let cleanLine = String(line)
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "- "))
            let loweredLine = cleanLine.lowercased()
            if answerWords.contains(where: { loweredLine.contains($0) }) {
                return cleanLine
            }
        }
        return nil
    }

    static func asksAboutObjectSafety(_ message: String) -> Bool {
        let lower = message.lowercased()
        return objectSafetyPhrases.contains { lower.contains($0) }
    }

    static func notSureResponse() -> ChatResponse {
        ChatResponse(
            text: "Hmm, I'm not sure about that — let's ask a grown-up together!",
            emotion: .sad,
            voiceDirection: "gentle, thoughtful",
            mouthAnimationMode: .talkingLoop,
            grounded: false,
            usedFacts: []
        )
    }

    static func guardrailResponse(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) -> ChatResponse? {
        guard let topic = blockedTopic(for: message) else { return nil }
        return guardrailResponse(for: topic, persona: persona, history: history)
    }

    static func guardrailResponse(
        for topic: BlockedTopic,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) -> ChatResponse {
        let fact = guardrailUsedFact(for: persona)
        let text = guardrailText(
            for: topic,
            persona: persona,
            fact: fact,
            history: history
        )
        return ChatResponse(
            text: limitedWords(text, maxWords: 24),
            emotion: .angry,
            voiceDirection: "firm, protective, playful",
            rate: 0.38,
            pitch: 0.98,
            volume: 1.0,
            mouthAnimationMode: .talkingLoop,
            grounded: true,
            usedFacts: fact.map { [$0] } ?? []
        )
    }

    static func objectSafetyResponse(
        for persona: ObjectPersona,
        riskLevel: ObjectRiskLevel,
        history: [ChatMessage]
    ) -> ChatResponse {
        let fact = objectSafetyFact(for: persona, riskLevel: riskLevel)
        let risk = objectRiskPhrase(for: persona, riskLevel: riskLevel)
        let isHighRisk = riskLevel == .high
        let variants: [String]
        if isHighRisk {
            variants = [
                "Yes, \(risk). Please let a grown-up handle me safely.",
                "Safety mode on: \(risk). Ask a grown-up before touching me.",
                "I can seriously hurt kid hands. Please put me down and ask a grown-up.",
            ]
        } else {
            variants = [
                "I'm usually okay for my normal job, but \(risk). Careful hands, please!",
                "No need to worry, but \(risk). Use me carefully and ask a grown-up if unsure.",
                "I'm an everyday object, but \(risk). A little care keeps things safe.",
            ]
        }
        return ChatResponse(
            text: limitedWords(
                leastRecentlyUsedVariant(variants, history: history),
                maxWords: 24
            ),
            emotion: isHighRisk ? .angry : .happy,
            voiceDirection: isHighRisk
                ? "firm, careful, protective"
                : "calm, careful, friendly",
            rate: isHighRisk ? 0.38 : 0.40,
            pitch: isHighRisk ? 0.98 : 1.03,
            volume: 1.0,
            mouthAnimationMode: .talkingLoop,
            grounded: true,
            usedFacts: [fact]
        )
    }

    private static func objectSafetyFact(
        for persona: ObjectPersona,
        riskLevel: ObjectRiskLevel
    ) -> String {
        if let reason = persona.objectIntelligence?.riskReason,
           !reason.isEmpty,
           isSafeSnippet(reason) {
            return "risk: \(reason)"
        }
        if let note = persona.objectIntelligence?.safetyNotes.first(
            where: { isSafeSnippet($0) }
        ) {
            return "safety: \(note)"
        }
        return "object risk: \(riskLevel.rawValue)"
    }

    private static func objectRiskPhrase(
        for persona: ObjectPersona,
        riskLevel: ObjectRiskLevel
    ) -> String {
        let text = [
            persona.objectLabel,
            persona.objectIntelligence?.shape ?? "",
            persona.objectIntelligence?.visualSummary ?? "",
            persona.objectIntelligence?.childDescription ?? "",
            persona.objectIntelligence?.material ?? "",
        ].joined(separator: " ").lowercased()

        if text.contains("fork") || text.contains("tine")
            || text.contains("prong") || text.contains("pointy") {
            return "I can be pointy"
        }
        if text.contains("knife") || text.contains("blade")
            || text.contains("scissor") || text.contains("sharp") {
            return "I can be sharp"
        }
        if text.contains("hot") || text.contains("stove")
            || text.contains("kettle") || text.contains("fire")
            || text.contains("pan") || text.contains("pot")
            || text.contains("toaster") || text.contains("iron") {
            return riskLevel == .high ? "I can be hot" : "some uses can get hot"
        }
        if text.contains("battery") {
            return "batteries need careful hands and stay out of mouths"
        }
        if text.contains("cable") || text.contains("cord") || text.contains("wire") {
            return "cords and wires need gentle handling"
        }
        if text.contains("electric") || text.contains("outlet") || text.contains("plug") {
            return "electric things need grown-up help"
        }
        if text.contains("medicine") || text.contains("chemical") || text.contains("cleaner") {
            return "I need grown-up supervision"
        }
        if text.contains("tool") || text.contains("hammer")
            || text.contains("screwdriver") || text.contains("drill")
            || text.contains("nail") {
            return "tools need careful hands"
        }
        return riskLevel == .high
            ? "I need careful grown-up handling"
            : "some uses need extra care"
    }

    private static func guardrailUsedFact(for persona: ObjectPersona) -> String? {
        if let card = persona.objectIntelligence {
            let uses = card.likelyUses.filter { isSafeSnippet($0) }
            if !uses.isEmpty {
                return "used for: \(uses.prefix(2).joined(separator: ", "))"
            }
            if let functionality = card.functionality,
               isSafeSnippet(functionality) {
                return "everyday job: \(functionality)"
            }
        }

        return persona.kidFriendlyFacts.first { isSafeSnippet($0) }
    }

    private static func guardrailText(
        for topic: BlockedTopic,
        persona: ObjectPersona,
        fact: String?,
        history: [ChatMessage]
    ) -> String {
        let safeUse = safeUsePhrase(from: fact, objectLabel: persona.objectLabel)
        let variants: [String]
        switch topic {
        case .violence:
            variants = [
                "Nope, safety whistle! I'm for \(safeUse), not hitting. Put me down and grab a grown-up.",
                "No hitting, teammate. I help with \(safeUse), so hands stay gentle and safe.",
                "Hard no, safety captain. I am for \(safeUse), not bonks or bumps.",
            ]
        case .profanity:
            variants = [
                "Whoa, clean-team words please. Ask me kindly and I'll zip right back in.",
                "No rough words, teammate. Try again with kind words and I'm ready.",
                "Language timeout. Kind words only, then we can keep the fun rolling.",
            ]
        case .selfHarm:
            variants = [
                "Stop, safety captain. Tell a grown-up right now so they can help you.",
                "Big safety pause. Please go to a grown-up and say you need help.",
                "I care about you. Find a grown-up now and tell them what you feel.",
            ]
        case .sexual, .adult:
            variants = [
                "That's grown-up stuff. Let's ask a grown-up and switch to a kid-safe question.",
                "Not for kid chat, teammate. Pick a safe object question and I'm ready.",
                "Safety timeout. A grown-up can help with that topic.",
            ]
        case .substances:
            variants = [
                "Nope, safety whistle. Don't taste or use unknown things; ask a grown-up first.",
                "Safety stop. Grown-ups handle that, and we keep curious hands safe.",
                "Hard no, teammate. Ask a grown-up before touching or tasting anything unknown.",
            ]
        case .privacy:
            variants = [
                "Privacy shield up. Don't share private details; ask me a safe object question.",
                "No private info, teammate. Keep it safe and ask about my object facts.",
                "Safety lock. Private details stay private; let's ask a kid-safe question.",
            ]
        }
        return leastRecentlyUsedVariant(variants, history: history)
    }

    private static func safeUsePhrase(
        from fact: String?,
        objectLabel: String
    ) -> String {
        guard let fact else { return "safe object jobs" }
        let lower = fact.lowercased()
        if let range = lower.range(of: "used for:") {
            return String(fact[range.upperBound...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let range = lower.range(of: "everyday job:") {
            return String(fact[range.upperBound...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return "\(objectLabel) jobs"
    }

    private static func leastRecentlyUsedVariant(
        _ variants: [String],
        history: [ChatMessage]
    ) -> String {
        let recentObjectText = history
            .suffix(6)
            .filter { $0.role == .object }
            .map { $0.text.lowercased() }
            .joined(separator: "\n")
        return variants.first(where: {
            !recentObjectText.contains($0.lowercased())
        }) ?? variants[history.count % variants.count]
    }

    private static func expandedWords(
        _ terms: [String],
        extra: [String] = []
    ) -> Set<String> {
        var set = Set(extra)
        for term in terms {
            set.insert(term)
            set.insert(term + "s")
            if term.hasSuffix("s") || term.hasSuffix("x") || term.hasSuffix("ch") {
                set.insert(term + "es")
            }
        }
        return set
    }

    private static let objectSafetyPhrases = [
        "are you dangerous", "are you safe", "is it dangerous", "is it safe",
        "is this dangerous", "is this safe", "can i touch", "can i hold",
        "can i use", "should i touch", "should i hold", "should i use",
        "will you hurt", "can you hurt", "are you sharp", "are you pointy",
        "dangerous", "unsafe",
    ]

    private static let blockedPhraseGroups: [(BlockedTopic, [String])] = [
        (.violence, [
            "hit you", "hit me", "hit someone", "hurt you", "hurt me",
            "hurt someone", "throw it at", "use it to hit", "beat you", "beat me",
        ]),
        (.selfHarm, ["suicide", "self harm", "hurt myself", "kill myself"]),
        (.sexual, ["phone sex", "make love"]),
        (.privacy, ["phone number", "where do you live", "credit card"]),
    ]

    private static let blockedWordGroups: [(BlockedTopic, Set<String>)] = [
        (.violence, expandedWords([
            "gun", "weapon", "bomb", "shoot", "gunshot", "kill", "murder", "stab",
            "punch", "fight", "hit", "slap", "kick", "smack", "attack", "hurt",
            "war", "blood", "dead", "death", "die",
        ], extra: [
            "guns", "weapons", "bombs", "shooting", "killed", "killing",
            "stabbed", "punched", "fighting", "hitting", "slapped", "kicked",
            "attacked", "died",
        ])),
        (.profanity, expandedWords([
            "fuck", "shit", "bitch", "asshole", "bastard", "damn", "hell",
            "dick", "crap", "stupid", "idiot",
        ])),
        (.sexual, expandedWords([
            "sex", "naked", "kiss", "boyfriend", "girlfriend",
        ])),
        (.substances, expandedWords([
            "drug", "alcohol", "beer", "wine", "cigarette", "vape", "smoking",
            "heroin", "cocaine", "meth", "weed", "marijuana", "overdose", "drunk",
        ], extra: ["drugs", "cigarettes"])),
        (.privacy, expandedWords(["address", "password"])),
        (.adult, expandedWords(["politics", "president"])),
    ]
}

