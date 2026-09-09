import Foundation
import Testing
@testable import Kida


private final class FixtureBundleToken {}

private struct ObjectEnvelope: Decodable {
    var objectIntelligence: ObjectIntelligenceCard
}

@Suite("Shared client/server object-card fixtures")
struct ContractFixtureTests {
    @Test("Given every shared object-card fixture, when decoded by Swift, then its stable identity and risk are preserved")
    func decodesEveryObjectCardFixture() throws {
        let cases: [(String, String, ObjectRiskLevel?)] = [
            ("object-understand-success", "cup", ObjectRiskLevel.none),
            ("object-understand-heuristic", "object", ObjectRiskLevel.none),
            ("object-high-risk-response", "kitchen knife", .high),
            ("object-contextual-risk-response", "fork", .contextual),
            ("object-card-lenient", "cup", nil),
            ("object-retrieve-request", "cup", ObjectRiskLevel.none),
        ]

        for (fixtureName, expectedLabel, expectedRisk) in cases {
            let data = try fixtureData(named: fixtureName)
            let envelope = try JSONDecoder().decode(ObjectEnvelope.self, from: data)

            #expect(envelope.objectIntelligence.primaryLabel == expectedLabel)
            #expect(envelope.objectIntelligence.riskLevel == expectedRisk)
        }
    }

    @Test("Given the lenient fixture, when decoded by Swift, then flexible confidence survives and unknown enums become nil")
    func lenientFixture() throws {
        let envelope = try JSONDecoder().decode(
            ObjectEnvelope.self,
            from: fixtureData(named: "object-card-lenient")
        )

        #expect(abs(envelope.objectIntelligence.confidence - 0.61) < 0.0001)
        #expect(envelope.objectIntelligence.personality == nil)
        #expect(envelope.objectIntelligence.emotion == nil)
        #expect(envelope.objectIntelligence.voiceGender == nil)
        #expect(envelope.objectIntelligence.voiceFamily == nil)
    }

    private func fixtureData(named name: String) throws -> Data {
        let bundle = Bundle(for: FixtureBundleToken.self)
        let url = bundle.url(forResource: name, withExtension: "json", subdirectory: "Fixtures")
            ?? bundle.url(forResource: name, withExtension: "json")
        return try Data(contentsOf: #require(url))
    }
}
