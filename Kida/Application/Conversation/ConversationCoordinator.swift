import Foundation


@MainActor
final class ConversationCoordinator {
    private let personaGenerator: any PersonaGenerating
    private var history: [ChatMessage] = []
    private(set) var isResponding = false
    var historyCount: Int { history.count }

    init(personaGenerator: any PersonaGenerating) {
        self.personaGenerator = personaGenerator
    }

    func respond(to rawMessage: String, persona: ObjectPersona) async -> ChatResponse? {
        let message = rawMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty, !isResponding else { return nil }

        isResponding = true
        defer { isResponding = false }
        let priorHistory = history
        history.append(ChatMessage(role: .child, text: message, emotion: nil))
        AIDebugLogger.trace("Chat history before response", """
        priorMessages=\(priorHistory.count)
        totalAfterChild=\(history.count)
        childMessage=\(message)
        """)

        let response = await personaGenerator.makeResponse(
            for: message,
            persona: persona,
            history: priorHistory
        )
        guard !Task.isCancelled else { return nil }

        history.append(ChatMessage(
            role: .object,
            text: response.text,
            emotion: response.emotion,
            grounded: response.grounded,
            usedFacts: response.usedFacts ?? []
        ))
        AIDebugLogger.trace("Chat history after response", """
        totalMessages=\(history.count)
        objectUsedFacts=\((response.usedFacts ?? []).joined(separator: " | "))
        """)
        return response
    }

    func reset() {
        history = []
        isResponding = false
    }
}
