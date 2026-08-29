import Foundation

protocol ObjectFactRetrieving: Sendable {
    var isAvailable: Bool { get }

    func retrieveFacts(
        searchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) async throws -> RetrievedObjectFacts
}

struct LocalObjectFactRetriever: ObjectFactRetrieving {
    let isAvailable = true
    private let store: ObjectFactStore

    init(store: ObjectFactStore = ObjectFactStore()) {
        self.store = store
    }

    func retrieveFacts(
        searchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) async throws -> RetrievedObjectFacts {
        store.retrieve(for: persona, question: searchQuestion, limit: 4)
    }
}

actor ObjectFactSearchCache {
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

struct ObjectFactSearchService {
    let remoteRetriever: any ObjectFactRetrieving
    let localRetriever: any ObjectFactRetrieving
    let cache: ObjectFactSearchCache

    init(
        remoteRetriever: any ObjectFactRetrieving,
        localRetriever: any ObjectFactRetrieving = LocalObjectFactRetriever(),
        cache: ObjectFactSearchCache = ObjectFactSearchCache()
    ) {
        self.remoteRetriever = remoteRetriever
        self.localRetriever = localRetriever
        self.cache = cache
    }

    func search(
        searchQuestion rawSearchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) async throws -> String {
        let searchQuestion = Self.cleanQuestion(
            rawSearchQuestion,
            fallback: childQuestion,
            objectLabel: persona.objectLabel
        )
        let cacheKey = Self.cacheKey(
            objectLabel: persona.objectLabel,
            searchQuestion: searchQuestion
        )

        if let cardContext = Self.cardContextIfAnswerKnown(
            searchQuestion: searchQuestion,
            childQuestion: childQuestion,
            persona: persona
        ) {
            await cache.record(cardContext, key: cacheKey)
            return cardContext
        }

        if let cached = await cache.cachedContext(for: cacheKey) {
            return cached
        }

        do {
            let facts = try await remoteRetriever.retrieveFacts(
                searchQuestion: searchQuestion,
                childQuestion: childQuestion,
                persona: persona
            )
            let context = Self.promptContext(for: facts)
            await cache.record(context, key: cacheKey)
            return context
        } catch {
            if error is CancellationError { throw error }

            let facts = try? await localRetriever.retrieveFacts(
                searchQuestion: searchQuestion,
                childQuestion: childQuestion,
                persona: persona
            )
            let context = Self.promptContext(
                for: facts ?? RetrievedObjectFacts(
                    label: persona.objectLabel,
                    facts: [],
                    safetyNotes: [],
                    source: "Local"
                )
            )
            AIDebugLogger.trace("AFM tool local fallback", String(describing: error))
            await cache.record(context, key: cacheKey)
            return context
        }
    }

    static func cleanQuestion(_ value: String, fallback: String, objectLabel: String) -> String {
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

    static func promptContext(for facts: RetrievedObjectFacts) -> String {
        var lines = ["\(facts.source ?? "Local") facts for \(facts.label):"]
        lines.append(contentsOf: facts.facts.prefix(3).map { "- \(compact($0, maxCharacters: 90))" })
        let safety = facts.safetyNotes.prefix(1)
        if !safety.isEmpty {
            lines.append("Safety:")
            lines.append(contentsOf: safety.map { "- \(compact($0, maxCharacters: 90))" })
        }
        return lines.joined(separator: "\n")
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
