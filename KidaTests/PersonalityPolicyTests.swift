import Testing
@testable import Kida


@Suite("Current risk and personality policy")
struct PersonalityPolicyTests {
    @Test("Given the current risk matrix, when resolved, then safety tiers remain stable")
    func riskMatrix() {
        let cases: [(ObjectRiskLevel?, String, [String], ObjectRiskLevel)] = [
            (nil, "cup", [], .none),
            (nil, "fork", [], .contextual),
            (ObjectRiskLevel.none, "kitchen knife", [], .high),
            (.high, "candle", ["A visible flame is burning."], .high),
            (.high, "candle", ["Candles can burn things."], .contextual),
            (.high, "toy gun", [], .contextual),
            (nil, "safety scissors", [], .contextual),
        ]

        for (suggested, label, evidence, expected) in cases {
            #expect(PersonalityMapper.resolvedRiskLevel(
                suggested: suggested,
                label: label,
                evidence: evidence
            ) == expected)
        }
    }

    @Test("Given risk and taxonomy, when personality resolves, then high risk and strong labels take precedence")
    func personalityMatrix() {
        #expect(PersonalityMapper.resolve(suggested: .boss, label: "knife", riskLevel: .high) == .cautious)
        #expect(PersonalityMapper.resolve(suggested: .cool, label: "laptop", riskLevel: .none) == .boss)
        #expect(PersonalityMapper.resolve(suggested: .fancy, label: "fork", riskLevel: .contextual) == .fancy)
        #expect(PersonalityMapper.resolve(suggested: .boss, label: "banana", riskLevel: .none) == .boss)
        #expect(PersonalityMapper.mapFromLabel("teddy bear") == .caregiver)
    }
}
