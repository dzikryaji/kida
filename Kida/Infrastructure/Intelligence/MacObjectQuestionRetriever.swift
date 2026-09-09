import Foundation


struct MacObjectQuestionRetrievalProvider: ObjectFactRetrieving, Sendable {
    nonisolated var isAvailable: Bool {
        configuration != nil
    }

    private let configuration: MacVLMConfiguration?
    private let transport: any HTTPTransport

    init(
        configuration: MacVLMConfiguration? = MacVLMConfiguration.load(),
        transport: any HTTPTransport = URLSession.shared
    ) {
        self.configuration = configuration
        self.transport = transport
    }

    func retrieveFacts(
        searchQuestion: String,
        childQuestion: String,
        persona: ObjectPersona
    ) async throws -> RetrievedObjectFacts {
        guard let configuration else {
            throw MacVLMVisualUnderstandingError.missingConfiguration
        }

        let url = configuration.baseURL.appendingPathComponent("object/retrieve")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = min(max(configuration.timeout, 8), 30)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "ngrok-skip-browser-warning")

        if let token = configuration.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONEncoder().encode(
            MacVLMQuestionRetrievalRequest(
                searchQuestion: searchQuestion,
                childQuestion: childQuestion,
                objectLabel: persona.objectLabel,
                objectIntelligence: persona.objectIntelligence
            )
        )

        let data = try await transport.validatedData(for: request)

        let serverResponse = try JSONDecoder().decode(MacVLMQuestionRetrievalResponse.self, from: data)
        AIDebugLogger.trace("AFM tool retrieval response", """
        source=\(serverResponse.source ?? "unknown")
        tavilyConfigured=\(serverResponse.tavilyConfigured ?? false)
        searchQuestion=\(serverResponse.searchQuestion ?? searchQuestion)
        \(serverResponse.retrievedFacts.promptContext)
        """)
        return serverResponse.retrievedFacts
    }
}


private struct MacVLMQuestionRetrievalRequest: Encodable {
    var searchQuestion: String
    var childQuestion: String
    var objectLabel: String
    var objectIntelligence: ObjectIntelligenceCard?
}


private struct MacVLMQuestionRetrievalResponse: Decodable {
    var retrievedFacts: RetrievedObjectFacts
    var source: String?
    var searchQuestion: String?
    var tavilyConfigured: Bool?
}
