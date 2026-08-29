import Foundation
import CoreGraphics


/// HTTP adapter for the Mac object-understanding endpoint.
struct MacVLMClient: VisualUnderstandingProviding {
    var isAvailable: Bool {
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

    func makeObjectUnderstanding(for detectedObject: DetectedObject) async throws -> ObjectUnderstandingResult {
        guard let configuration else {
            throw MacVLMVisualUnderstandingError.missingConfiguration
        }

        guard let imageData = ObjectFrameJPEGData.make(from: detectedObject) else {
            throw MacVLMVisualUnderstandingError.missingImage
        }

        let url = configuration.baseURL.appendingPathComponent("object/understand")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = configuration.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("true", forHTTPHeaderField: "ngrok-skip-browser-warning")

        if let token = configuration.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        request.httpBody = try JSONEncoder().encode(
            MacVLMObjectUnderstandingRequest(
                image: MacVLMImagePayload(
                    mimeType: "image/jpeg",
                    data: imageData.base64EncodedString()
                ),
                detector: MacVLMDetectorHint(
                    label: detectedObject.label,
                    confidence: detectedObject.confidence,
                    alternatives: detectedObject.alternatives,
                    visualContext: detectedObject.visualContext,
                    focusRegion: VLMFocusRegion.make(from: detectedObject)
                )
            )
        )

        let data = try await transport.validatedData(for: request)
        let serverResponse = try JSONDecoder().decode(MacVLMObjectUnderstandingResponse.self, from: data)
        return ObjectUnderstandingResult(
            objectIntelligence: serverResponse.objectIntelligence,
            retrievedFacts: serverResponse.retrievedFacts,
            suggestedQuestions: serverResponse.suggestedQuestions ?? [],
            source: serverResponse.source
        )
    }
}

private struct MacVLMObjectUnderstandingRequest: Encodable {
    var image: MacVLMImagePayload
    var detector: MacVLMDetectorHint
}

private struct MacVLMImagePayload: Encodable {
    var mimeType: String
    var data: String
}

private struct MacVLMDetectorHint: Encodable {
    var label: String
    var confidence: Float
    var alternatives: [String]
    var visualContext: String?
    var focusRegion: VLMFocusRegion
}

struct VLMFocusRegion: Encodable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var description: String

    var promptDescription: String {
        "\(description): normalized guide box x=\(Self.format(x)), y=\(Self.format(y)), width=\(Self.format(width)), height=\(Self.format(height)); origin is bottom-left."
    }

    static func make(from _: DetectedObject) -> VLMFocusRegion {
        let box = CGRect(x: 0.32, y: 0.32, width: 0.36, height: 0.36)
        return VLMFocusRegion(
            x: Double(box.minX),
            y: Double(box.minY),
            width: Double(box.width),
            height: Double(box.height),
            description: "the fixed center guide where the child framed the object"
        )
    }

    private static func format(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}

private struct MacVLMObjectUnderstandingResponse: Decodable {
    var objectIntelligence: ObjectIntelligenceCard
    var retrievedFacts: RetrievedObjectFacts?
    var suggestedQuestions: [String]?
    var source: String?
}
