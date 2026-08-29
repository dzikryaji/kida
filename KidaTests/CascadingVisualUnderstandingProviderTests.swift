import Testing
@testable import Kida


@Suite("Visual understanding cascade")
struct CascadingVisualUnderstandingProviderTests {
    @MainActor
    @Test("Given unavailable providers, when cascading, then they are skipped in declared order")
    func skipsUnavailableProviders() async throws {
        var order: [String] = []
        let unavailable = FakeUnderstandingProvider()
        unavailable.isAvailable = false
        unavailable.onCall = { order.append("unavailable") }
        let available = successfulProvider(source: "available")
        available.onCall = { order.append("available") }
        let cascade = CascadingVisualUnderstandingProvider(providers: [unavailable, available])

        let result = try await cascade.makeObjectUnderstanding(for: detectedObject)

        #expect(order == ["available"])
        #expect(result.source == "available")
    }

    @MainActor
    @Test("Given a successful primary, when cascading, then later providers are not called")
    func stopsAfterFirstSuccess() async throws {
        let primary = successfulProvider(source: "primary")
        let fallback = successfulProvider(source: "fallback")
        let cascade = CascadingVisualUnderstandingProvider(providers: [primary, fallback])

        let result = try await cascade.makeObjectUnderstanding(for: detectedObject)

        #expect(result.source == "primary")
        #expect(primary.callCount == 1)
        #expect(fallback.callCount == 0)
    }

    @MainActor
    @Test("Given ordinary provider failures, when cascading, then fallback order is exact")
    func fallsBackInOrder() async throws {
        var order: [String] = []
        let first = FakeUnderstandingProvider(result: .failure(CascadeFixtureError.first))
        first.onCall = { order.append("first") }
        let second = FakeUnderstandingProvider(result: .failure(CascadeFixtureError.second))
        second.onCall = { order.append("second") }
        let third = successfulProvider(source: "third")
        third.onCall = { order.append("third") }
        let cascade = CascadingVisualUnderstandingProvider(providers: [first, second, third])

        let result = try await cascade.makeObjectUnderstanding(for: detectedObject)

        #expect(order == ["first", "second", "third"])
        #expect(result.source == "third")
    }

    @MainActor
    @Test("Given every available provider fails, when cascading, then the last failure is rethrown")
    func rethrowsLastFailure() async throws {
        let first = FakeUnderstandingProvider(result: .failure(CascadeFixtureError.first))
        let last = FakeUnderstandingProvider(result: .failure(CascadeFixtureError.second))
        let cascade = CascadingVisualUnderstandingProvider(providers: [first, last])

        do {
            _ = try await cascade.makeObjectUnderstanding(for: detectedObject)
            Issue.record("Expected the last provider failure")
        } catch let error as CascadeFixtureError {
            #expect(error == .second)
        }
    }

    @MainActor
    @Test("Given no available provider, when cascading, then the typed availability error is thrown")
    func noAvailableProvider() async throws {
        let unavailable = FakeUnderstandingProvider()
        unavailable.isAvailable = false
        let cascade = CascadingVisualUnderstandingProvider(providers: [unavailable])

        do {
            _ = try await cascade.makeObjectUnderstanding(for: detectedObject)
            Issue.record("Expected no-available-provider error")
        } catch let error as VisualUnderstandingProviderError {
            #expect(error.errorDescription == "No visual understanding provider is configured.")
        }
    }

    @MainActor
    @Test("Given cancellation, when cascading, then cancellation propagates and no fallback starts")
    func cancellationStopsCascade() async throws {
        let cancelled = FakeUnderstandingProvider(result: .failure(CancellationError()))
        let fallback = successfulProvider(source: "fallback")
        let cascade = CascadingVisualUnderstandingProvider(providers: [cancelled, fallback])

        do {
            _ = try await cascade.makeObjectUnderstanding(for: detectedObject)
            Issue.record("Expected cancellation")
        } catch {
            #expect(error is CancellationError)
        }
        #expect(cancelled.callCount == 1)
        #expect(fallback.callCount == 0)
    }

    @MainActor
    private func successfulProvider(source: String) -> FakeUnderstandingProvider {
        FakeUnderstandingProvider(result: .success(
            ObjectUnderstandingResult(objectIntelligence: TestValues.card, source: source)
        ))
    }

    private var detectedObject: DetectedObject {
        DetectedObject(
            label: "cup",
            confidence: 0.8,
            capturedImage: nil,
            boundingBox: nil,
            segmentation: nil,
            alternatives: [],
            visualContext: nil
        )
    }

    private enum CascadeFixtureError: Error, Equatable {
        case first
        case second
    }
}
