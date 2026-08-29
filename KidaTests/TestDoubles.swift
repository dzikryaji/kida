import ARKit
import Foundation
import RealityKit
import UIKit
@testable import Kida


@MainActor
final class FakePlacementService: ARPlacementServicing {
    var resolvedPoints: [CGPoint] = []
    var resolveResult: simd_float4x4?
    var placedTransforms: [simd_float4x4] = []

    func resolvePlacementTransform(for point: CGPoint, in arView: ARView) -> simd_float4x4? {
        resolvedPoints.append(point)
        return resolveResult
    }

    func placeAnchor(at transform: simd_float4x4, in arView: ARView) -> AnchorEntity {
        placedTransforms.append(transform)
        return AnchorEntity(world: transform)
    }
}

@MainActor
final class FakeSegmenter: ObjectSegmenting, @unchecked Sendable {
    var result: ObjectSegmentation?
    var segmentCallCount = 0
    var targetPoints: [CGPoint?] = []

    init(result: ObjectSegmentation? = nil) {
        self.result = result
    }

    func segment(
        pixelBuffer: PixelBufferReference,
        targetPoint: CGPoint?,
        includePreview: Bool
    ) async -> ObjectSegmentation? {
        segmentCallCount += 1
        targetPoints.append(targetPoint)
        return result
    }
}

@MainActor
final class ControllableSegmenter: ObjectSegmenting, @unchecked Sendable {
    private var continuation: CheckedContinuation<ObjectSegmentation?, Never>?
    var segmentCallCount = 0

    func segment(
        pixelBuffer: PixelBufferReference,
        targetPoint: CGPoint?,
        includePreview: Bool
    ) async -> ObjectSegmentation? {
        segmentCallCount += 1
        return await withCheckedContinuation { continuation = $0 }
    }

    func resume(returning result: ObjectSegmentation?) {
        continuation?.resume(returning: result)
        continuation = nil
    }
}

@MainActor
final class FakeUnderstandingProvider: VisualUnderstandingProviding, @unchecked Sendable {
    enum Failure: Error { case expected }

    var isAvailable = true
    var result: Result<ObjectUnderstandingResult, Error>
    var callCount = 0
    var onCall: (() -> Void)?

    init(result: Result<ObjectUnderstandingResult, Error> = .failure(Failure.expected)) {
        self.result = result
    }

    func makeObjectUnderstanding(for detectedObject: DetectedObject) async throws -> ObjectUnderstandingResult {
        callCount += 1
        onCall?()
        return try result.get()
    }
}

@MainActor
final class FakePersonaGenerator: PersonaGenerating {
    var persona = TestValues.persona
    var response = ChatResponse(text: "Fixture reply", emotion: .happy, mouthAnimationMode: .talkingLoop)
    var responseMessages: [String] = []
    var responseHistories: [[ChatMessage]] = []

    func makePersona(for detectedObject: DetectedObject) async -> ObjectPersona { persona }

    func makeResponse(for message: String, persona: ObjectPersona, history: [ChatMessage]) async -> ChatResponse {
        responseMessages.append(message)
        responseHistories.append(history)
        return response
    }
}

@MainActor
final class FakeObjectVoice: ObjectVoicing {
    var preparedTexts: [String] = []
    var playCallCount = 0

    func prepareSpeech(_ text: String, emotion: Emotion, persona: ObjectPersona) async -> ObjectVoice.PreparedSpeech? {
        preparedTexts.append(text)
        return nil
    }

    func play(_ preparedSpeech: ObjectVoice.PreparedSpeech?) -> Bool {
        playCallCount += 1
        return false
    }
}

@MainActor
final class FakeStickerProvider: StickerProviding {
    var callCount = 0
    var result: UIImage?

    func makeSticker(from image: UIImage, targetBox: CGRect?, focusPoint: CGPoint?) async -> UIImage? {
        callCount += 1
        return result
    }
}

final class FakeHTTPTransport: HTTPTransport, @unchecked Sendable {
    var requests: [URLRequest] = []
    var responder: (URLRequest) throws -> (Data, URLResponse)

    init(responder: @escaping (URLRequest) throws -> (Data, URLResponse)) {
        self.responder = responder
    }

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        requests.append(request)
        return try responder(request)
    }
}

@MainActor
final class FakeScannedItemStore: ScannedItemStoring {
    enum Failure: Error { case expected }
    var items: [ScannedItem] = []
    var addError: Error?
    var addedImageData: Data?
    var addedSegmentedData: Data?

    func fetchAll(sortByDateDescending: Bool) throws -> [ScannedItem] { items }
    func fetch(matching query: String) throws -> [ScannedItem] { items }
    func imageData(for item: ScannedItem) -> Data? { nil }
    func segmentedImageData(for item: ScannedItem) -> Data? { nil }

    func add(
        imageData: Data?,
        imageSegmentedData: Data?,
        itemDescription: String,
        objectName: String,
        date: Date
    ) throws -> ScannedItem {
        if let addError { throw addError }
        addedImageData = imageData
        addedSegmentedData = imageSegmentedData
        let item = ScannedItem(itemDescription: itemDescription, objectName: objectName, date: date)
        items.append(item)
        return item
    }

    func update(
        _ item: ScannedItem,
        newImageData: Data?,
        newImageSegmentedData: Data?,
        itemDescription: String?,
        objectName: String?,
        date: Date?
    ) throws {}

    func delete(_ item: ScannedItem) throws { items.removeAll { $0.id == item.id } }
    func delete(_ items: [ScannedItem]) throws {
        let ids = Set(items.map(\.id))
        self.items.removeAll { ids.contains($0.id) }
    }
}

struct ImmediateScanClock: ScanClock {
    func sleep(for seconds: TimeInterval) async {}
}

struct FirstScanPhraseChooser: ScanPhraseChoosing {
    func choose(from flows: [[String]]) -> [String] { flows.first ?? [] }
}

enum TestValues {
    static let card = ObjectIntelligenceCard(
        primaryLabel: "cup",
        confidence: 0.8,
        visualSummary: "A fixture cup.",
        riskLevel: ObjectRiskLevel.none,
        personality: .caregiver,
        emotion: .happy,
        voiceGender: .woman,
        voiceFamily: .gentle
    )

    static let persona = ObjectPersona(
        name: "Cuppy",
        objectLabel: "cup",
        personality: "warm",
        personalityKind: .caregiver,
        voiceProfile: .cheerful,
        voiceGender: .woman,
        voiceFamily: .gentle,
        emotionStyle: .happy,
        greeting: "Hello",
        kidFriendlyFacts: ["Cups hold drinks."],
        objectIntelligence: card
    )
}
