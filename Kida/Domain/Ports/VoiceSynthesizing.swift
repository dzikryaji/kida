import Foundation

@MainActor
protocol VoiceSynthesizing: AnyObject {
    var isAvailable: Bool { get }

    func synthesize(
        text: String,
        voiceIdentityEmotion: Emotion,
        voiceGender: VoiceGender,
        voiceFamily: VoiceFamily
    ) async throws -> Data
}
