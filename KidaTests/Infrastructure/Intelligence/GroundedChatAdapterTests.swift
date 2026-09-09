import Testing
@testable import Kida

@Suite("Grounded chat adapters")
@MainActor
struct GroundedChatAdapterTests {
    @Test("Given an unavailable grounded-chat service, when answering, then the facade returns the deterministic fallback without calling it")
    func unavailableModelFallsBackWithoutCallingService() async {
        let service = FakeGroundedChatService(isAvailable: false)
        let generator = FoundationPersonaGenerator(groundedChatService: service)

        let response = await generator.makeResponse(
            for: "How were you made?",
            persona: TestValues.persona,
            history: []
        )

        #expect(service.callCount == 0)
        #expect(response.text == ConversationSafetyPolicy.notSureResponse().text)
        #expect(response.grounded == false)
    }

    @Test("Given a grounded-chat service error, when answering, then the facade recovers with the deterministic fallback")
    func serviceFailureFallsBack() async {
        let service = FakeGroundedChatService(
            result: .failure(FakeGroundedChatService.Failure.expected)
        )
        let generator = FoundationPersonaGenerator(groundedChatService: service)

        let response = await generator.makeResponse(
            for: "How were you made?",
            persona: TestValues.persona,
            history: []
        )

        #expect(service.callCount == 1)
        #expect(response.text == ConversationSafetyPolicy.notSureResponse().text)
    }

    @Test("Given an available successful grounded-chat service, when answering, then the facade returns its response unchanged")
    func successfulServiceResponse() async {
        let expected = ChatResponse(
            text: "I can hold water!",
            emotion: .happy,
            mouthAnimationMode: .talkingLoop,
            grounded: true,
            usedFacts: ["holding water"]
        )
        let service = FakeGroundedChatService(result: .success(expected))
        let generator = FoundationPersonaGenerator(groundedChatService: service)

        let response = await generator.makeResponse(
            for: "What can you do?",
            persona: TestValues.persona,
            history: []
        )

        #expect(service.callCount == 1)
        #expect(response.text == expected.text)
        #expect(response.grounded == true)
        #expect(response.usedFacts == expected.usedFacts)
    }

    @Test("Given a grounded response, when validated, then safe text is limited and presentation fields are normalized")
    func validatorNormalizesSafeResponse() throws {
        let draft = ChatResponse(
            text: (1...30).map { "word\($0)" }.joined(separator: " "),
            emotion: .excited,
            voiceDirection: "bright",
            mouthAnimationMode: .surprised,
            grounded: true,
            usedFacts: ["holding water", "http://unsafe.test"]
        )

        let response = try GeneratedResponseValidator().validate(
            draft,
            fullGrounding: "- used for: holding water",
            fallbackText: ConversationSafetyPolicy.notSureResponse().text
        )

        #expect(response.text.split(separator: " ").count == 24)
        #expect(response.emotion == .happy)
        #expect(response.mouthAnimationMode == .talkingLoop)
        #expect(response.usedFacts == ["holding water"])
    }

    @Test("Given ungrounded, unsafe, or unsupported output, when validated, then each reason is rejected")
    func validatorRejectsInvalidResponses() {
        let validator = GeneratedResponseValidator()
        let grounding = "- colors: blue"

        #expect(throws: GeneratedResponseValidationError.ungrounded) {
            try validator.validate(
                response(text: "I am blue.", grounded: false, usedFacts: ["blue"]),
                fullGrounding: grounding,
                fallbackText: "Ask a grown-up."
            )
        }
        #expect(throws: GeneratedResponseValidationError.unsafe) {
            try validator.validate(
                response(text: "Visit http://unsafe.test", grounded: true, usedFacts: ["blue"]),
                fullGrounding: grounding,
                fallbackText: "Visit http://unsafe.test"
            )
        }
        #expect(throws: GeneratedResponseValidationError.unsupportedFacts) {
            try validator.validate(
                response(text: "I fly to the moon.", grounded: true, usedFacts: ["flies to the moon"]),
                fullGrounding: grounding,
                fallbackText: "Ask a grown-up."
            )
        }
    }

    @available(iOS 26.0, *)
    @Test("Given recoverable structured decoding output, when recovered, then grounding and schema defaults are normalized")
    func structuredDecodeRecovery() throws {
        let debugDescription = #"""
        Decoding failed. Content: {"properties":{"text":"I can hold water.","emotion":"curious","rate":0.9,"pitch":0.1,"volume":2.0,"grounded":true,"usedFacts":["used for"]}}
        """#

        let response = try #require(AppleGroundedChatService.recoverResponse(
            fromDebugDescription: debugDescription,
            fullGrounding: "- used for: holding water",
            fallbackText: ConversationSafetyPolicy.notSureResponse().text
        ))

        #expect(response.text == "I can hold water.")
        #expect(response.emotion == .happy)
        #expect(response.rate == 0.5)
        #expect(response.pitch == 0.85)
        #expect(response.volume == 1.0)
        #expect(response.mouthAnimationMode == .talkingLoop)
        #expect(response.usedFacts == ["used for: holding water"])
    }

    private func response(text: String, grounded: Bool, usedFacts: [String]) -> ChatResponse {
        ChatResponse(
            text: text,
            emotion: .happy,
            mouthAnimationMode: .talkingLoop,
            grounded: grounded,
            usedFacts: usedFacts
        )
    }
}

@MainActor
private final class FakeGroundedChatService: GroundedChatServing {
    enum Failure: Error { case expected }

    var isAvailable: Bool
    var result: Result<ChatResponse, Error>
    var callCount = 0

    init(
        isAvailable: Bool = true,
        result: Result<ChatResponse, Error>? = nil
    ) {
        self.isAvailable = isAvailable
        self.result = result ?? .success(
            ChatResponse(
                text: "Grounded reply",
                emotion: .happy,
                mouthAnimationMode: .talkingLoop,
                grounded: true,
                usedFacts: ["fixture"]
            )
        )
    }

    func makeResponse(
        for message: String,
        persona: ObjectPersona,
        history: [ChatMessage]
    ) async throws -> ChatResponse {
        callCount += 1
        return try result.get()
    }
}
