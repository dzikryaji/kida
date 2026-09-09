import Foundation


/// Minimal URL loading boundary used by external-service adapters and their tests.
protocol HTTPTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

enum HTTPTransportError: Error, Equatable, LocalizedError, Sendable {
    case nonHTTPResponse
    case unacceptableStatus(statusCode: Int, body: String)
    case timedOut
    case requestFailed(String)

    var errorDescription: String? {
        switch self {
        case .nonHTTPResponse:
            return "The server returned a malformed HTTP response."
        case let .unacceptableStatus(statusCode, body):
            return "The server returned HTTP \(statusCode): \(body)"
        case .timedOut:
            return "The HTTP request timed out."
        case let .requestFailed(message):
            return "The HTTP request failed: \(message)"
        }
    }
}

extension HTTPTransport {
    func validatedData(for request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw HTTPTransportError.nonHTTPResponse
            }
            guard (200..<300).contains(httpResponse.statusCode) else {
                let body = String(data: data, encoding: .utf8) ?? "No error body."
                throw HTTPTransportError.unacceptableStatus(
                    statusCode: httpResponse.statusCode,
                    body: body
                )
            }
            return data
        } catch is CancellationError {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .cancelled {
            throw CancellationError()
        } catch let urlError as URLError where urlError.code == .timedOut {
            throw HTTPTransportError.timedOut
        } catch let error as HTTPTransportError {
            throw error
        } catch {
            throw HTTPTransportError.requestFailed(String(describing: error))
        }
    }
}

extension URLSession: HTTPTransport {}
