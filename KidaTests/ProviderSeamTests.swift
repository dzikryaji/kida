import Foundation
import Testing
import UIKit
@testable import Kida


@Suite("Provider substitution seams")
struct ProviderSeamTests {
    @MainActor
    @Test("Given a failing primary provider, when cascading, then the next available provider is called in order")
    func cascadeOrder() async throws {
        var order: [String] = []
        let primary = FakeUnderstandingProvider()
        primary.onCall = { order.append("primary") }
        let fallback = FakeUnderstandingProvider(result: .success(
            ObjectUnderstandingResult(objectIntelligence: TestValues.card, source: "fake")
        ))
        fallback.onCall = { order.append("fallback") }
        let provider = CascadingVisualUnderstandingProvider(providers: [primary, fallback])

        let result = try await provider.makeObjectUnderstanding(for: makeDetectedObject())

        #expect(order == ["primary", "fallback"])
        #expect(result.objectIntelligence.primaryLabel == "cup")
    }

    @MainActor
    @Test("Given a fake HTTP transport, when Mac understanding runs, then no real network is used")
    func macProviderUsesInjectedTransport() async throws {
        let responseData = Data("""
        {
          "objectIntelligence": {
            "primaryLabel": "cup",
            "confidence": 0.8,
            "visualSummary": "A fixture cup.",
            "riskLevel": "none"
          },
          "source": "fake-http"
        }
        """.utf8)
        let transport = FakeHTTPTransport { request in
            guard let requestURL = request.url,
                  let response = HTTPURLResponse(
                url: requestURL,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
                  ) else {
                throw ProviderFixtureError.invalidResponse
            }
            return (responseData, response)
        }
        let configuration = MacVLMConfiguration(
            baseURL: try #require(URL(string: "http://127.0.0.1:1")),
            token: "fixture-token",
            timeout: 1
        )
        let provider = MacVLMVisualUnderstandingProvider(configuration: configuration, transport: transport)
        var detected = makeDetectedObject()
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
        detected.capturedImage = CapturedImagePayload(image: image)

        let result = try await provider.makeObjectUnderstanding(for: detected)

        #expect(result.source == "fake-http")
        #expect(transport.requests.count == 1)
        #expect(transport.requests.first?.url?.path == "/object/understand")
        #expect(transport.requests.first?.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-token")
    }

    @MainActor
    @Test("Given persistence, voice, sticker, clock, and phrase fakes, when invoked, then each capability is substitutable")
    func remainingDoublesAreUsable() async throws {
        let store = FakeScannedItemStore()
        _ = try store.add(
            imageData: nil,
            imageSegmentedData: nil,
            itemDescription: "Fixture",
            objectName: "Cup",
            date: Date(timeIntervalSince1970: 0)
        )
        let voice = FakeObjectVoice()
        let sticker = FakeStickerProvider()
        let clock = ImmediateScanClock()
        let chooser = FirstScanPhraseChooser()

        _ = await voice.prepareSpeech("Hello", emotion: .happy, persona: TestValues.persona)
        _ = await sticker.makeSticker(from: UIImage(), targetBox: nil, focusPoint: nil)
        await clock.sleep(for: 10)

        #expect(store.items.count == 1)
        #expect(voice.preparedTexts == ["Hello"])
        #expect(sticker.callCount == 1)
        #expect(chooser.choose(from: [["first"], ["second"]]) == ["first"])
    }

    private func makeDetectedObject() -> DetectedObject {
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

    private enum ProviderFixtureError: Error {
        case invalidResponse
    }
}
