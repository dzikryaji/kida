import Foundation
import Testing
@testable import Kida


@Suite("Visual infrastructure configuration and DTO contracts")
struct VisualInfrastructureContractTests {
    @Test("Given Mac configuration values, when parsed, then whitespace, token, timeout, and defaults are deterministic")
    func macConfigurationParsing() throws {
        let configured = try #require(MacVLMConfiguration(info: [
            "VLMServerURL": " https://mac.example/base ",
            "VLMServerToken": " fixture-token ",
            "VLMServerTimeout": "12"
        ]))
        let defaults = try #require(MacVLMConfiguration(info: [
            "VLMServerURL": "https://mac.example/base",
            "VLMServerToken": "$(VLM_SERVER_TOKEN)",
            "VLMServerTimeout": "invalid"
        ]))

        #expect(configured.baseURL.absoluteString == "https://mac.example/base")
        #expect(configured.token == "fixture-token")
        #expect(configured.timeout == 12)
        #expect(defaults.token == nil)
        #expect(defaults.timeout == 15)
    }

    @Test("Given missing, hostless, or placeholder Mac URLs, when parsed, then configuration is unavailable")
    func rejectsInvalidMacConfiguration() {
        #expect(MacVLMConfiguration(info: [:]) == nil)
        #expect(MacVLMConfiguration(info: ["VLMServerURL": "relative/path"]) == nil)
        #expect(MacVLMConfiguration(info: ["VLMServerURL": "$(VLM_SERVER_URL)"]) == nil)
    }

    @Test("Given Gemini values, when parsed, then key/model trimming and pinned model fallback are deterministic")
    func geminiConfigurationParsing() throws {
        let configured = try #require(GeminiConfiguration(info: [
            "GeminiAPIKey": " fixture-key ",
            "GeminiModelID": " gemini-fixture "
        ]))
        let defaults = try #require(GeminiConfiguration(info: [
            "GeminiAPIKey": "fixture-key",
            "GeminiModelID": "$(GEMINI_MODEL_ID)"
        ]))

        #expect(configured.apiKey == "fixture-key")
        #expect(configured.modelID == "gemini-fixture")
        #expect(defaults.modelID == "gemini-2.5-flash")
        #expect(GeminiConfiguration(info: [:]) == nil)
        #expect(GeminiConfiguration(info: ["GeminiAPIKey": "$(GEMINI_API_KEY)"]) == nil)
    }

    @Test("Given retrieved facts with sources, when encoded and decoded, then shape and prompt context are stable")
    func retrievedFactsRoundTrip() throws {
        let facts = RetrievedObjectFacts(
            label: "cup",
            facts: ["A cup holds a drink."],
            safetyNotes: ["Ask an adult about hot drinks."],
            source: "fixture",
            sources: [RetrievedFactSource(title: "Fixture", url: "https://example.test/fact")]
        )

        let decoded = try JSONDecoder().decode(
            RetrievedObjectFacts.self,
            from: JSONEncoder().encode(facts)
        )

        #expect(decoded == facts)
        #expect(decoded.promptContext == """
        fixture object facts for cup:
        - A cup holds a drink.
        Safety notes:
        - Ask an adult about hot drinks.
        """)
    }
}
