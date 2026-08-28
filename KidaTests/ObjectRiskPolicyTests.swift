import Testing
@testable import Kida

@Suite("Object risk policy")
struct ObjectRiskPolicyTests {
    @Test("Given shared risk evidence, when resolved, then safety tiers match the deterministic contract")
    func sharedMatrix() {
        let cases: [(ObjectRiskLevel?, String, [String], ObjectRiskLevel)] = [
            (nil, "cup", [], .none),
            (nil, "medicine bottle", [], .high),
            (nil, "broken glass", [], .high),
            (nil, "fork", [], .contextual),
            (nil, "charging cables", [], .contextual),
            (.high, "candle", ["A visible flame is burning."], .high),
            (.high, "candle", ["Candles can burn things."], .contextual),
            (.high, "wire", ["The exposed wiring is sparking."], .high),
            (.high, "toy gun", [], .contextual),
            (nil, "safety scissors", [], .contextual),
            (nil, "butter knife", [], .contextual),
            (.high, "ordinary cup", ["Ask a grown-up before using it."], .contextual),
        ]

        for (suggested, label, evidence, expected) in cases {
            #expect(ObjectRiskPolicy.resolve(suggested: suggested, label: label, evidence: evidence) == expected)
        }
    }

    @Test("Given plural and phrase terms, when matched, then token boundaries avoid accidental substrings")
    func matchingBoundaries() {
        #expect(ObjectRiskPolicy.resolve(suggested: nil, label: "knives") == .high)
        #expect(ObjectRiskPolicy.resolve(suggested: nil, label: "socket cover") == .high)
        #expect(ObjectRiskPolicy.resolve(suggested: nil, label: "cable organizer") == .contextual)
        #expect(ObjectRiskPolicy.resolve(suggested: nil, label: "cupboard") == .none)
    }
}
