import Testing
@testable import Kida


@Suite("Conversation coordination")
struct ConversationCoordinatorTests {
    @MainActor
    @Test("Empty input is rejected and history is not changed")
    func emptyInput() async {
        let generator = FakePersonaGenerator()
        let coordinator = ConversationCoordinator(personaGenerator: generator)
        #expect(await coordinator.respond(to: "   ", persona: TestValues.persona) == nil)
        #expect(coordinator.historyCount == 0)
        #expect(generator.responseMessages.isEmpty)
    }

    @MainActor
    @Test("History is passed in stable child/object order across replies")
    func historyOrder() async throws {
        let generator = FakePersonaGenerator()
        let coordinator = ConversationCoordinator(personaGenerator: generator)

        _ = await coordinator.respond(to: "First", persona: TestValues.persona)
        _ = await coordinator.respond(to: "Second", persona: TestValues.persona)

        #expect(generator.responseMessages == ["First", "Second"])
        let secondHistory = try #require(generator.responseHistories.last)
        #expect(secondHistory.map(\.role) == [.child, .object])
        #expect(secondHistory.map(\.text) == ["First", "Fixture reply"])
        #expect(coordinator.historyCount == 4)
        coordinator.reset()
        #expect(coordinator.historyCount == 0)
    }

    @MainActor
    @Test("Duplicate send is rejected while one response is in flight")
    func duplicateSend() async {
        let generator = SuspendedResponseGenerator()
        let coordinator = ConversationCoordinator(personaGenerator: generator)
        let first = Task { await coordinator.respond(to: "First", persona: TestValues.persona) }
        while generator.callCount == 0 { await Task.yield() }

        let duplicate = await coordinator.respond(to: "Second", persona: TestValues.persona)
        #expect(duplicate == nil)
        generator.resume()
        _ = await first.value
        #expect(coordinator.historyCount == 2)
    }

    @MainActor
    @Test("Cancelled response is stale and does not append an object reply")
    func cancellation() async {
        let generator = SuspendedResponseGenerator()
        let coordinator = ConversationCoordinator(personaGenerator: generator)
        let task = Task { await coordinator.respond(to: "First", persona: TestValues.persona) }
        while generator.callCount == 0 { await Task.yield() }
        task.cancel()
        generator.resume()

        #expect(await task.value == nil)
        #expect(coordinator.historyCount == 1)
        #expect(coordinator.isResponding == false)
    }
}

@MainActor
private final class SuspendedResponseGenerator: PersonaGenerating {
    var callCount = 0
    private var continuation: CheckedContinuation<ChatResponse, Never>?

    func makePersona(for detectedObject: DetectedObject) async -> ObjectPersona {
        TestValues.persona
    }

    func makeResponse(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) async -> ChatResponse {
        callCount += 1
        return await withCheckedContinuation { continuation = $0 }
    }

    func resume() {
        continuation?.resume(returning: ChatResponse(
            text: "Done",
            emotion: .happy,
            mouthAnimationMode: .talkingLoop
        ))
        continuation = nil
    }
}
