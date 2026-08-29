import Foundation
import Testing
import UIKit
@testable import Kida


@Suite("Mac VLM client contract")
struct MacVLMClientTests {
    @MainActor
    @Test("Given no configuration, when inspected or called, then the client is unavailable and fails before transport")
    func unavailableConfiguration() async throws {
        let transport = FakeHTTPTransport { _ in
            Issue.record("Transport must not be called without configuration")
            throw FixtureError.unexpectedTransport
        }
        let client = MacVLMClient(configuration: nil, transport: transport)

        #expect(!client.isAvailable)
        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected missing configuration")
        } catch let error as MacVLMVisualUnderstandingError {
            #expect(error.errorDescription == "Mac VLM server is not configured.")
        }
        #expect(transport.requests.isEmpty)
    }

    @MainActor
    @Test("Given configuration and an image, when requested, then auth, headers, payload, timeout, and response mapping match the server contract")
    func requestAndResponseContract() async throws {
        let transport = FakeHTTPTransport { request in
            #expect(request.url?.absoluteString == "https://mac.example/base/object/understand")
            #expect(request.httpMethod == "POST")
            #expect(request.timeoutInterval == 12)
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer fixture-token")
            #expect(request.value(forHTTPHeaderField: "ngrok-skip-browser-warning") == "true")

            let body = try #require(request.httpBody)
            let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
            let image = try #require(json["image"] as? [String: Any])
            let detector = try #require(json["detector"] as? [String: Any])
            let focus = try #require(detector["focusRegion"] as? [String: Any])
            #expect(image["mimeType"] as? String == "image/jpeg")
            #expect((image["data"] as? String)?.isEmpty == false)
            #expect(detector["label"] as? String == "coffee mug")
            #expect(detector["alternatives"] as? [String] == ["cup"])
            #expect(detector["visualContext"] as? String == "on a table")
            #expect(focus["description"] as? String == "the fixed center guide where the child framed the object")

            return (Self.successBody, try #require(Self.response(statusCode: 200)))
        }
        let client = MacVLMClient(configuration: configuration, transport: transport)

        let result = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))

        #expect(result.objectIntelligence.primaryLabel == "cup")
        #expect(result.retrievedFacts?.facts == ["A cup can hold a drink."])
        #expect(result.suggestedQuestions == ["Why does it have a handle?"])
        #expect(result.source == "fixture-mac")
        #expect(transport.requests.count == 1)
    }

    @MainActor
    @Test("Given no captured image, when requested, then the client fails before transport")
    func missingImage() async throws {
        let transport = FakeHTTPTransport { _ in throw FixtureError.unexpectedTransport }
        let client = MacVLMClient(configuration: configuration, transport: transport)

        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: false))
            Issue.record("Expected missing image")
        } catch let error as MacVLMVisualUnderstandingError {
            #expect(error.errorDescription == "No object image is available for the Mac VLM server.")
        }
        #expect(transport.requests.isEmpty)
    }

    @MainActor
    @Test("Given malformed success JSON, when decoded, then decoding fails")
    func malformedResponse() async throws {
        let transport = FakeHTTPTransport { _ in
            (Data("not-json".utf8), try #require(Self.response(statusCode: 200)))
        }
        let client = MacVLMClient(configuration: configuration, transport: transport)

        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected decoding failure")
        } catch {
            #expect(error is DecodingError)
        }
    }

    @MainActor
    @Test("Given timeout or server failure, when requested, then typed transport details propagate")
    func transportFailures() async throws {
        let timeout = FakeHTTPTransport { _ in throw URLError(.timedOut) }
        let failingStatus = FakeHTTPTransport { _ in
            (Data("server down".utf8), try #require(Self.response(statusCode: 502)))
        }

        await expectTransportError(.timedOut, from: timeout)
        await expectTransportError(
            .unacceptableStatus(statusCode: 502, body: "server down"),
            from: failingStatus
        )
    }

    @MainActor
    private func expectTransportError(
        _ expected: HTTPTransportError,
        from transport: FakeHTTPTransport
    ) async {
        let client = MacVLMClient(configuration: configuration, transport: transport)
        do {
            _ = try await client.makeObjectUnderstanding(for: makeDetectedObject(includeImage: true))
            Issue.record("Expected HTTPTransportError")
        } catch let error as HTTPTransportError {
            #expect(error == expected)
        } catch {
            Issue.record("Expected HTTPTransportError, received \(error)")
        }
    }

    @MainActor
    private func makeDetectedObject(includeImage: Bool) -> DetectedObject {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.blue.setFill()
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

    private var configuration: MacVLMConfiguration {
        MacVLMConfiguration(
            baseURL: URL(string: "https://mac.example/base")!,
            token: "fixture-token",
            timeout: 12
        )
    }

    private static var successBody: Data {
        Data("""
        {
          "objectIntelligence": {
            "primaryLabel": "cup",
            "confidence": 0.8,
            "visualSummary": "A fixture cup.",
            "riskLevel": "none"
          },
          "retrievedFacts": {
            "label": "cup",
            "facts": ["A cup can hold a drink."],
            "safetyNotes": [],
            "sources": []
          },
          "suggestedQuestions": ["Why does it have a handle?"],
          "source": "fixture-mac"
        }
        """.utf8)
    }

    private static func response(statusCode: Int) -> HTTPURLResponse? {
        guard let url = URL(string: "https://mac.example/base/object/understand") else { return nil }
        return HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
    }

    private enum FixtureError: Error {
        case unexpectedTransport
    }
}
