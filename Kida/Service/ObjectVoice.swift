import Foundation

/// Coordinates synthesis generations and playback while preserving the historical app-facing API.
@MainActor
final class ObjectVoice {
    struct PreparedSpeech {
        fileprivate let data: Data
        fileprivate let generation: Int
    }

    private let synthesizer: any VoiceSynthesizing
    private let playback: any AudioPlaying
    private var speakGeneration = 0

    init(
        synthesizer: (any VoiceSynthesizing)? = nil,
        playback: (any AudioPlaying)? = nil
    ) {
        self.synthesizer = synthesizer ?? ElevenLabsVoiceService()
        self.playback = playback ?? AVAudioPlaybackService()
    }

    func prepareSpeech(_ text: String, emotion _: Emotion, persona: ObjectPersona) async -> PreparedSpeech? {
        await prepareSpeech(
            text,
            voiceIdentityEmotion: persona.emotionStyle,
            voiceGender: persona.voiceGender,
            voiceFamily: persona.voiceFamily
        )
    }

    func prepareSpeech(_ text: String, emotion: Emotion, objectLabel: String) async -> PreparedSpeech? {
        await prepareSpeech(
            text,
            voiceIdentityEmotion: emotion,
            voiceGender: VoiceGender.stableDefault(for: objectLabel),
            voiceFamily: .bright
        )
    }

    @discardableResult
    func speak(_ text: String, emotion: Emotion, persona: ObjectPersona) async -> Bool {
        play(await prepareSpeech(text, emotion: emotion, persona: persona))
    }

    @discardableResult
    func speak(_ text: String, emotion: Emotion, objectLabel: String) async -> Bool {
        play(await prepareSpeech(text, emotion: emotion, objectLabel: objectLabel))
    }

    @discardableResult
    func play(_ preparedSpeech: PreparedSpeech?) -> Bool {
        guard let preparedSpeech else {
            AIDebugLogger.trace("TTS playback", "No prepared speech to play")
            return false
        }
        guard preparedSpeech.generation == speakGeneration else {
            AIDebugLogger.trace("TTS playback", "Prepared speech is stale")
            return false
        }
        return playback.play(preparedSpeech.data)
    }

    private func prepareSpeech(
        _ text: String,
        voiceIdentityEmotion: Emotion,
        voiceGender: VoiceGender,
        voiceFamily: VoiceFamily
    ) async -> PreparedSpeech? {
        speakGeneration += 1
        let generation = speakGeneration
        playback.stop()

        guard synthesizer.isAvailable else {
            AIDebugLogger.trace("TTS skipped", "Voice synthesizer is unavailable")
            return nil
        }

        do {
            let data = try await synthesizer.synthesize(
                text: text,
                voiceIdentityEmotion: voiceIdentityEmotion,
                voiceGender: voiceGender,
                voiceFamily: voiceFamily
            )
            guard generation == speakGeneration else {
                AIDebugLogger.trace("TTS skipped", "Stale synthesis response ignored")
                return nil
            }
            return PreparedSpeech(data: data, generation: generation)
        } catch {
            AIDebugLogger.trace("TTS error", String(describing: error))
            return nil
        }
    }
}

@MainActor
protocol ObjectVoicing: AnyObject {
    func prepareSpeech(_ text: String, emotion: Emotion, persona: ObjectPersona) async -> ObjectVoice.PreparedSpeech?
    @discardableResult
    func play(_ preparedSpeech: ObjectVoice.PreparedSpeech?) -> Bool
}

extension ObjectVoice: ObjectVoicing {}
