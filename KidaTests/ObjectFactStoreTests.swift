import Testing
@testable import Kida


@Suite("Local object fact ranking")
struct ObjectFactStoreTests {
    @Test("Given a cup and a handle question, when facts are ranked, then the matching fact leads")
    func ranksRelevantFactFirst() {
        let detected = makeDetectedObject(label: "coffee mug", confidence: 0.8)

        let result = ObjectFactStore().retrieve(for: detected, question: "How does the handle help with warm drinks?", limit: 2)

        #expect(result.label == "cup")
        #expect(result.facts.count == 2)
        #expect(result.facts.first == "A handle can protect fingers from warm drinks.")
    }

    @Test("Given an unknown object, when facts are retrieved, then deterministic generic facts are returned")
    func unknownObjectFallback() {
        let detected = makeDetectedObject(label: "fictional gizmo", confidence: 0.4)

        let result = ObjectFactStore().retrieve(for: detected)

        #expect(result.label == "fictional gizmo")
        #expect(result.facts.count == 2)
        #expect(result.safetyNotes.count == 1)
    }

    private func makeDetectedObject(label: String, confidence: Float) -> DetectedObject {
        DetectedObject(
            label: label,
            confidence: confidence,
            capturedImage: nil,
            boundingBox: nil,
            segmentation: nil,
            alternatives: [],
            visualContext: nil
        )
    }
}
