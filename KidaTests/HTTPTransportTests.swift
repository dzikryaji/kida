import Foundation
import Testing
@testable import Kida


@Suite("HTTP transport contract")
struct HTTPTransportTests {
    @Test("Given a request and a successful HTTP response, when validated, then the request is unchanged and the body is returned")
    func successfulResponsePassesRequestAndBody() async throws {
        let expectedBody = Data("ok".utf8)
        let transport = FakeHTTPTransport { request in
            #expect(request.url == URL(string: "https://example.test/resource"))
            #expect(request.httpMethod == "POST")
            #expect(request.httpBody == Data("payload".utf8))
            return (expectedBody, try #require(Self.response(statusCode: 204)))
        }
        var request = URLRequest(url: try #require(URL(string: "https://example.test/resource")))
        request.httpMethod = "POST"
        request.httpBody = Data("payload".utf8)

        let body = try await transport.validatedData(for: request)

        #expect(body == expectedBody)
        #expect(transport.requests == [request])
    }

    @Test("Given a non-HTTP response, when validated, then a typed malformed-response failure is thrown")
    func rejectsNonHTTPResponse() async throws {
        let url = try #require(URL(string: "https://example.test/resource"))
        let transport = FakeHTTPTransport { _ in
            (Data(), URLResponse(url: url, mimeType: nil, expectedContentLength: 0, textEncodingName: nil))
        }

        await expectTransportError(.nonHTTPResponse) {
            try await transport.validatedData(for: URLRequest(url: url))
        }
    }

    @Test("Given a failing HTTP status and UTF-8 body, when validated, then status and body are preserved")
    func mapsStatusAndBody() async throws {
        let url = try #require(URL(string: "https://example.test/resource"))
        let transport = FakeHTTPTransport { _ in
            (Data("service unavailable".utf8), try #require(Self.response(statusCode: 503)))
        }

        await expectTransportError(.unacceptableStatus(statusCode: 503, body: "service unavailable")) {
            try await transport.validatedData(for: URLRequest(url: url))
        }
    }

    @Test("Given a timeout, when validated, then a typed timeout failure is thrown")
    func mapsTimeout() async throws {
        let url = try #require(URL(string: "https://example.test/resource"))
        let transport = FakeHTTPTransport { _ in throw URLError(.timedOut) }

        await expectTransportError(.timedOut) {
            try await transport.validatedData(for: URLRequest(url: url))
        }
    }

    @Test("Given task cancellation, when validated, then cancellation remains cancellation")
    func preservesCancellation() async throws {
        let url = try #require(URL(string: "https://example.test/resource"))
        let transport = FakeHTTPTransport { _ in throw CancellationError() }

        do {
            _ = try await transport.validatedData(for: URLRequest(url: url))
            Issue.record("Expected cancellation")
        } catch {
            #expect(error is CancellationError)
        }
    }

    @Test("Given an injected transport failure, when validated, then it becomes a typed transport failure")
    func mapsInjectedFailure() async throws {
        let url = try #require(URL(string: "https://example.test/resource"))
        let transport = FakeHTTPTransport { _ in throw FixtureError.injected }

        await expectTransportError(.requestFailed("injected")) {
            try await transport.validatedData(for: URLRequest(url: url))
        }
    }

    private func expectTransportError(
        _ expected: HTTPTransportError,
        operation: () async throws -> Data
    ) async {
        do {
            _ = try await operation()
            Issue.record("Expected HTTPTransportError")
        } catch let error as HTTPTransportError {
            #expect(error == expected)
        } catch {
            Issue.record("Expected HTTPTransportError, received \(error)")
        }
    }

    private static func response(statusCode: Int) -> HTTPURLResponse? {
        guard let url = URL(string: "https://example.test/resource") else { return nil }
        return HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
    }

    private enum FixtureError: Error {
        case injected
    }
}
