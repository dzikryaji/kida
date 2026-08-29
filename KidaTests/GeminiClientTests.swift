import Foundation
import Testing
import UIKit
@testable import Kida


@Suite("Gemini client contract")
struct GeminiClientTests {
    @MainActor
    @Test("Given no configuration, when inspected or called, then the client is unavailable and transport is untouched")
    func unavailableConfiguration() async throws {
        let transport = FakeHTTPTransport { _ in
            Issue.record("Transport must not be called without configuration")
            throw FixtureError.unexpectedTransport
        }
        let client = GeminiClient(configuration: nil, transport: transport)

        #expect(!client.isAvailable)
        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected missing configuration")
        } catch let error as GeminiVisualUnderstandingError {
            #expect(error.errorDescription == "Gemini API key is not configured.")
        }
        #expect(transport.requests.isEmpty)
    }

    @MainActor
    @Test("Given configuration and an image, when requested, then URL, key, prompt, image schema, and card mapping match the contract")
    func requestAndResponseContract() async throws {
        let transport = FakeHTTPTransport { request in
            let requestURL = try #require(request.url)
            let components = try #require(URLComponents(url: requestURL, resolvingAgainstBaseURL: false))
            #expect(components.scheme == "https")
            #expect(components.host == "generativelanguage.googleapis.com")
            #expect(components.path == "/v1beta/models/gemini-fixture:generateContent")
            #expect(components.queryItems == [URLQueryItem(name: "key", value: "fixture-key")])
            #expect(request.httpMethod == "POST")
            #expect(request.timeoutInterval == 30)
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")

            let body = try #require(request.httpBody)
            let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
            let contents = try #require(json["contents"] as? [[String: Any]])
            let parts = try #require(contents.first?["parts"] as? [[String: Any]])
            let prompt = try #require(parts.first?["text"] as? String)
            let inlineData = try #require(parts.last?["inline_data"] as? [String: Any])
            let generation = try #require(json["generationConfig"] as? [String: Any])
            #expect(prompt.contains("label: coffee mug"))
            #expect(prompt.contains("alternatives: cup"))
            #expect(prompt.contains("fixed center guide"))
            #expect(inlineData["mime_type"] as? String == "image/jpeg")
            #expect((inlineData["data"] as? String)?.isEmpty == false)
            #expect(generation["responseMimeType"] as? String == "application/json")

            return (Self.successBody, try #require(Self.response(statusCode: 200)))
        }
        let client = GeminiClient(configuration: configuration, transport: transport)

        let result = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))

        #expect(result.objectIntelligence.primaryLabel == "cup")
        #expect(result.objectIntelligence.visualSummary == " A bright fixture cup. ")
        #expect(result.source == "gemini")
        #expect(transport.requests.count == 1)
    }

    @MainActor
    @Test("Given no image, when requested, then the client fails before transport")
    func missingImage() async throws {
        let transport = FakeHTTPTransport { _ in throw FixtureError.unexpectedTransport }
        let client = GeminiClient(configuration: configuration, transport: transport)

        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: false))
            Issue.record("Expected missing image")
        } catch let error as GeminiVisualUnderstandingError {
            #expect(error.errorDescription == "No object image is available for Gemini.")
        }
        #expect(transport.requests.isEmpty)
    }

    @MainActor
    @Test("Given malformed or empty model output, when decoded, then the client reports the existing failures")
    func malformedAndEmptyResponses() async throws {
        let malformed = FakeHTTPTransport { _ in
            (Data("not-json".utf8), try #require(Self.response(statusCode: 200)))
        }
        let empty = FakeHTTPTransport { _ in
            (Data("{\"candidates\":[]}".utf8), try #require(Self.response(statusCode: 200)))
        }

        do {
            _ = try await GeminiClient(configuration: configuration, transport: malformed)
                .makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected decoding failure")
        } catch {
            #expect(error is DecodingError)
        }

        do {
            _ = try await GeminiClient(configuration: configuration, transport: empty)
                .makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected empty response")
        } catch let error as GeminiVisualUnderstandingError {
            #expect(error.errorDescription == "Gemini returned no object description.")
        }
    }

    @MainActor
    @Test("Given HTTP failure or cancellation, when requested, then typed status details and cancellation propagate")
    func transportFailureAndCancellation() async throws {
        let failingStatus = FakeHTTPTransport { _ in
            (Data("quota".utf8), try #require(Self.response(statusCode: 429)))
        }
        let cancelled = FakeHTTPTransport { _ in throw CancellationError() }

        do {
            _ = try await GeminiClient(configuration: configuration, transport: failingStatus)
                .makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected status failure")
        } catch let error as HTTPTransportError {
            #expect(error == .unacceptableStatus(statusCode: 429, body: "quota"))
        }

        do {
            _ = try await GeminiClient(configuration: configuration, transport: cancelled)
                .makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected cancellation")
        } catch {
            #expect(error is CancellationError)
        }
    }

    @MainActor
    private func makeDetectedObject(includeImage: Bool) -> DetectedObject {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
        return DetectedObject(
            label: "coffee mug",
            confidence: 0.8,
            capturedImage: includeImage ? CapturedImagePayload(image: image) : nil,
            boundingBox: nil,
            segmentation: nil,
            alternatives: ["cup"],
            visualContext: "on a table"
        )
    }

    private var configuration: GeminiConfiguration {
        GeminiConfiguration(apiKey: "fixture-key", modelID: "gemini-fixture")
    }

    private static var successBody: Data {
        let card = """
        ```json
        {
          "primaryLabel": " CUP ",
          "confidence": 0.8,
          "visualSummary": " A bright fixture cup. ",
          "riskLevel": "none"
        }
        ```
        """
        let escaped = card
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return Data("{\"candidates\":[{\"content\":{\"parts\":[{\"text\":\"\(escaped)\"}]}}]}".utf8)
    }

    private static func response(statusCode: Int) -> HTTPURLResponse? {
        guard let url = URL(string: "https://generativelanguage.googleapis.com") else { return nil }
        return HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
    }

    private enum FixtureError: Error {
        case unexpectedTransport
    }
}
