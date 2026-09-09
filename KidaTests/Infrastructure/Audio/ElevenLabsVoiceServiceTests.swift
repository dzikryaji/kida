import Foundation
import Testing
@testable import Kida

@Suite("ElevenLabs voice service")
@MainActor
struct ElevenLabsVoiceServiceTests {
    @Test("Given absent or placeholder configuration, when inspected or called, then the service is unavailable and transport is untouched")
    func unavailableConfiguration() async throws {
        let transport = FakeHTTPTransport { _ in
            Issue.record("Transport must not run without configuration")
            throw FixtureError.unexpectedTransport
        }
        let missing = ElevenLabsVoiceService(configuration: nil, transport: transport)
        let placeholder = ElevenLabsConfiguration.parse(["ElevenLabsAPIKey": "$(ELEVENLABS_API_KEY)"])

        #expect(!missing.isAvailable)
        #expect(placeholder == nil)
        await expectError(.unavailable) {
            try await missing.synthesize(
                text: "Hello",
                voiceIdentityEmotion: .happy,
                voiceGender: .woman,
                voiceFamily: .gentle
            )
        }
        #expect(transport.requests.isEmpty)
    }

    @Test("Given a locked woman/happy identity, when synthesized, then auth, voice selection, payload, settings, and audio mapping match the contract")
    func requestAndVoiceSelectionContract() async throws {
        let transport = FakeHTTPTransport { request in
            #expect(request.url?.absoluteString == "https://api.elevenlabs.io/v1/text-to-speech/XfNU2rGpBa01ckF309OY")
            #expect(request.httpMethod == "POST")
            #expect(request.timeoutInterval == 20)
            #expect(request.value(forHTTPHeaderField: "xi-api-key") == "fixture-key")
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
            #expect(request.value(forHTTPHeaderField: "Accept") == "audio/mpeg")

            let body = try #require(request.httpBody)
            let json = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
            let settings = try #require(json["voice_settings"] as? [String: Double])
            #expect(json["text"] as? String == "Hello cup")
            #expect(json["model_id"] as? String == "eleven_multilingual_v2")
            #expect(settings == ["stability": 0.58, "similarity_boost": 0.82])
            return (Data([1, 2, 3]), try #require(Self.response(statusCode: 200)))
        }
        let service = makeService(transport: transport)

        let data = try await service.synthesize(
            text: "  Hello cup  ",
            voiceIdentityEmotion: .happy,
            voiceGender: .woman,
            voiceFamily: .gentle
        )

        #expect(data == Data([1, 2, 3]))
        #expect(transport.requests.count == 1)
    }

    @Test("Given payment rejection for the preferred voice, when synthesized, then the gender fallback voice is tried once")
    func preferredStatusUsesFallbackVoice() async throws {
        let transport = FakeHTTPTransport { request in
            if request.url?.lastPathComponent == "TwDvT7Iy9phe6BzylUWu" {
                return (Data("payment required".utf8), try #require(Self.response(statusCode: 402)))
            }
            #expect(request.url?.lastPathComponent == "ErXwobaYiN019PkySvjV")
            return (Data([9, 8]), try #require(Self.response(statusCode: 200)))
        }
        let service = makeService(transport: transport)

        let data = try await service.synthesize(
            text: "Hello",
            voiceIdentityEmotion: .happy,
            voiceGender: .man,
            voiceFamily: .bright
        )

        #expect(data == Data([9, 8]))
        #expect(transport.requests.map { $0.url?.lastPathComponent } == [
            "TwDvT7Iy9phe6BzylUWu",
            "ErXwobaYiN019PkySvjV",
        ])
    }

    @Test("Given fallback HTTP failure, when synthesized, then final status and body are typed")
    func finalStatusFailureIsTyped() async throws {
        let transport = FakeHTTPTransport { _ in
            (Data("quota".utf8), try #require(Self.response(statusCode: 429)))
        }
        let service = makeService(transport: transport)

        await expectError(.unacceptableStatus(statusCode: 429, body: "quota")) {
            try await service.synthesize(
                text: "Hello",
                voiceIdentityEmotion: .sad,
                voiceGender: .woman,
                voiceFamily: .careful
            )
        }
        #expect(transport.requests.count == 2)
    }

    @Test("Given cancellation or an empty body, when synthesized, then cancellation propagates and validation happens before transport")
    func cancellationAndEmptyText() async throws {
        let cancelledTransport = FakeHTTPTransport { _ in throw CancellationError() }
        let cancelled = makeService(transport: cancelledTransport)
        do {
            _ = try await cancelled.synthesize(
                text: "Hello",
                voiceIdentityEmotion: .happy,
                voiceGender: .woman,
                voiceFamily: .bright
            )
            Issue.record("Expected cancellation")
        } catch {
            #expect(error is CancellationError)
        }
        #expect(cancelledTransport.requests.count == 1)

        let emptyTransport = FakeHTTPTransport { _ in throw FixtureError.unexpectedTransport }
        let empty = makeService(transport: emptyTransport)
        await expectError(.emptyText) {
            try await empty.synthesize(
                text: "  \n ",
                voiceIdentityEmotion: .happy,
                voiceGender: .woman,
                voiceFamily: .bright
            )
        }
        #expect(emptyTransport.requests.isEmpty)
    }

    private func makeService(transport: FakeHTTPTransport) -> ElevenLabsVoiceService {
        ElevenLabsVoiceService(
            configuration: ElevenLabsConfiguration(apiKey: "fixture-key"),
            transport: transport
        )
    }

    private func expectError(
        _ expected: ElevenLabsVoiceError,
        operation: () async throws -> Data
    ) async {
        do {
            _ = try await operation()
            Issue.record("Expected ElevenLabsVoiceError")
        } catch let error as ElevenLabsVoiceError {
            #expect(error == expected)
        } catch {
            Issue.record("Expected ElevenLabsVoiceError, received \(error)")
        }
    }

    private static func response(statusCode: Int) -> HTTPURLResponse? {
        guard let url = URL(string: "https://api.elevenlabs.io") else { return nil }
        return HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
    }

    private enum FixtureError: Error { case unexpectedTransport }
}
