import Foundation
import Testing
@testable import Kida

@Suite("Object fact search service")
@MainActor
struct ObjectFactSearchServiceTests {
    @Test("Given blank or duplicate model questions, when searched, then the request is cleaned and the normalized result is cached")
    func cleansAndCachesQuestions() async throws {
        let remote = FakeObjectFactRetriever(result: .success(facts(source: "Remote")))
        let local = FakeObjectFactRetriever(result: .success(facts(source: "Local")))
        let service = ObjectFactSearchService(remoteRetriever: remote, localRetriever: local)
        var persona = TestValues.persona
        persona.objectIntelligence = nil

        let first = try await service.search(
            searchQuestion: " \n ",
            childQuestion: "Why are you useful?",
            persona: persona
        )
        let second = try await service.search(
            searchQuestion: "Kid-safe facts about a cup's material, parts, safe uses, and appearance.",
            childQuestion: "Why are you useful?",
            persona: persona
        )

        #expect(remote.callCount == 1)
        #expect(remote.searchQuestions == ["Kid-safe facts about a cup's material, parts, safe uses, and appearance."])
        #expect(first == second)
        #expect(first.contains("Remote facts for cup:"))
        #expect(local.callCount == 0)
    }

    @Test("Given a remote retrieval failure, when searched, then local facts provide a cacheable fallback")
    func remoteFailureUsesLocalFallback() async throws {
        let remote = FakeObjectFactRetriever(result: .failure(FakeObjectFactRetriever.Failure.expected))
        let local = FakeObjectFactRetriever(result: .success(facts(source: "Local")))
        let service = ObjectFactSearchService(remoteRetriever: remote, localRetriever: local)

        let first = try await service.search(
            searchQuestion: "How does a cup hold water?",
            childQuestion: "How does it work?",
            persona: TestValues.persona
        )
        let second = try await service.search(
            searchQuestion: "How does a cup hold water?",
            childQuestion: "How does it work?",
            persona: TestValues.persona
        )

        #expect(remote.callCount == 1)
        #expect(local.callCount == 1)
        #expect(first == second)
        #expect(first.contains("Local facts for cup:"))
    }

    @Test("Given an answer already present on the object card, when searched, then no retriever is called")
    func cardAnswerShortCircuitsRetrievers() async throws {
        var card = TestValues.card
        card.colors = ["blue", "white"]
        var persona = TestValues.persona
        persona.objectIntelligence = card
        let remote = FakeObjectFactRetriever(result: .failure(FakeObjectFactRetriever.Failure.expected))
        let local = FakeObjectFactRetriever(result: .failure(FakeObjectFactRetriever.Failure.expected))
        let service = ObjectFactSearchService(remoteRetriever: remote, localRetriever: local)

        let context = try await service.search(
            searchQuestion: "What color are you?",
            childQuestion: "What color are you?",
            persona: persona
        )

        #expect(remote.callCount == 0)
        #expect(local.callCount == 0)
        #expect(context.contains("colors: blue, white"))
    }

    @Test("Given remote cancellation, when searched, then cancellation propagates and local fallback does not start")
    func cancellationStopsFallback() async {
        let remote = FakeObjectFactRetriever(result: .failure(CancellationError()))
        let local = FakeObjectFactRetriever(result: .success(facts(source: "Local")))
        let service = ObjectFactSearchService(remoteRetriever: remote, localRetriever: local)

        await #expect(throws: CancellationError.self) {
            try await service.search(
                searchQuestion: "How does a cup work?",
                childQuestion: "How does it work?",
                persona: TestValues.persona
            )
        }
        #expect(remote.callCount == 1)
        #expect(local.callCount == 0)
    }

    private func facts(source: String) -> RetrievedObjectFacts {
        RetrievedObjectFacts(
            label: "cup",
            facts: ["Cups can hold water."],
            safetyNotes: ["Use careful hands."],
            source: source
        )
    }
}

@MainActor
private final class FakeObjectFactRetriever: ObjectFactRetrieving, @unchecked Sendable {
    enum Failure: Error { case expected }

    let isAvailable = true
    var result: Result<RetrievedObjectFacts, Error>
    var callCount = 0
    var searchQuestions: [String] = []

    init(result: Result<RetrievedObjectFacts, Error>) {
        self.result = result
    }

    func retrieveFacts(
        searchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) async throws -> RetrievedObjectFacts {
        callCount += 1
        searchQuestions.append(searchQuestion)
        return try result.get()
    }
}
