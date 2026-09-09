@MainActor
protocol GroundedChatServing: AnyObject {
    var isAvailable: Bool { get }

    func makeResponse(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) async throws -> ChatResponse
}
