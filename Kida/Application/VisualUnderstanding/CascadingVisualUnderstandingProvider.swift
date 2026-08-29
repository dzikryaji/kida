import Foundation


protocol VisualUnderstandingProviding: Sendable {
    var isAvailable: Bool { get }

    func makeObjectUnderstanding(for detectedObject: DetectedObject) async throws -> ObjectUnderstandingResult
}

struct ObjectUnderstandingResult: Sendable {
    var objectIntelligence: ObjectIntelligenceCard
    var retrievedFacts: RetrievedObjectFacts?
    var suggestedQuestions: [String]
    var source: String?

    init(
        objectIntelligence: ObjectIntelligenceCard,
        retrievedFacts: RetrievedObjectFacts? = nil,
        suggestedQuestions: [String] = [],
        source: String? = nil
    ) {
        self.objectIntelligence = objectIntelligence
        self.retrievedFacts = retrievedFacts
        self.suggestedQuestions = suggestedQuestions
        self.source = source
    }
}

struct CascadingVisualUnderstandingProvider: VisualUnderstandingProviding {
    private let providers: [any VisualUnderstandingProviding]

    init(providers: [any VisualUnderstandingProviding]) {
        self.providers = providers
    }

    var isAvailable: Bool {
        providers.contains { $0.isAvailable }
    }

    func makeObjectUnderstanding(for detectedObject: DetectedObject) async throws -> ObjectUnderstandingResult {
        var lastError: Error?

        for provider in providers where provider.isAvailable {
            do {
                return try await provider.makeObjectUnderstanding(for: detectedObject)
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                lastError = error
            }
        }

        throw lastError ?? VisualUnderstandingProviderError.noAvailableProvider
    }
}

enum VisualUnderstandingProviderError: LocalizedError {
    case noAvailableProvider

    var errorDescription: String? {
        switch self {
        case .noAvailableProvider:
            return "No visual understanding provider is configured."
        }
    }
}
