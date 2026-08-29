import Foundation

enum GeneratedResponseValidationError: Error, Equatable {
    case ungrounded
    case unsafe
    case unsupportedFacts
}

struct GeneratedResponseValidator {
    func validate(
        _ draft: ChatResponse,
        fullGrounding: String,
        fallbackText: String
    ) throws -> ChatResponse {
        guard draft.grounded == true else {
            throw GeneratedResponseValidationError.ungrounded
        }

        guard let safeText = ConversationSafetyPolicy.safeSpokenText(
            draft.text,
            fallback: fallbackText
        ), ConversationSafetyPolicy.isSafeGeneratedResponse(safeText) else {
            throw GeneratedResponseValidationError.unsafe
        }

        var response = draft
        response.text = safeText
        response.emotion = PersonalityPolicy.faceEmotion(for: response.emotion)
        response.mouthAnimationMode = .talkingLoop
        response.usedFacts = response.usedFacts?.filter { ConversationSafetyPolicy.isSafeSnippet($0) } ?? []

        if let usedFacts = response.usedFacts,
           !usedFacts.isEmpty,
           !ConversationSafetyPolicy.usedFactsSupported(usedFacts, in: fullGrounding) {
            throw GeneratedResponseValidationError.unsupportedFacts
        }

        return response
    }
}
