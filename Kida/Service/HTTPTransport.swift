import Foundation


/// Minimal URL loading boundary used by provider tests and later adapter extraction.
protocol HTTPTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPTransport {}
