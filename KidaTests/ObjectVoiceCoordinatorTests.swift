import Foundation
import Testing
@testable import Kida

@Suite("Object voice coordinator")
@MainActor
struct ObjectVoiceCoordinatorTests {
    @Test("Given persona voice identity and a later spoken emotion, when prepared, then scan-time identity is sent to synthesis")
    func personaLocksVoiceIdentity() async {
        let synthesizer = FakeVoiceSynthesizer()
        let playback = FakeAudioPlayback()
        let voice = ObjectVoice(synthesizer: synthesizer, playback: playback)

        _ = await voice.prepareSpeech("Hello", emotion: .angry, persona: TestValues.persona)

        #expect(synthesizer.requests.count == 1)
        #expect(synthesizer.requests.first?.text == "Hello")
        #expect(synthesizer.requests.first?.identityEmotion == TestValues.persona.emotionStyle)
        #expect(synthesizer.requests.first?.gender == TestValues.persona.voiceGender)
        #expect(synthesizer.requests.first?.family == TestValues.persona.voiceFamily)
        #expect(playback.stopCallCount == 1)
    }

    @Test("Given two prepared generations, when played out of order, then stale audio is rejected and current playback result is returned")
    func stalePreparedSpeechAndPlaybackFailure() async throws {
        let synthesizer = FakeVoiceSynthesizer(results: [.success(Data([1])), .success(Data([2]))])
        let playback = FakeAudioPlayback(playResult: false)
        let voice = ObjectVoice(synthesizer: synthesizer, playback: playback)

        let stale = try #require(await voice.prepareSpeech("First", emotion: .happy, persona: TestValues.persona))
        let current = try #require(await voice.prepareSpeech("Second", emotion: .happy, persona: TestValues.persona))

        #expect(!voice.play(stale))
        #expect(playback.playedData.isEmpty)
        #expect(!voice.play(current))
        #expect(playback.playedData == [Data([2])])
    }

    @Test("Given unavailable synthesis or synthesis failure, when prepared, then no audio is produced")
    func unavailableAndFailureReturnNil() async {
        let unavailable = FakeVoiceSynthesizer(isAvailable: false)
        let unavailableVoice = ObjectVoice(synthesizer: unavailable, playback: FakeAudioPlayback())
        #expect(await unavailableVoice.prepareSpeech("Hello", emotion: .happy, persona: TestValues.persona) == nil)
        #expect(unavailable.requests.isEmpty)

        let failing = FakeVoiceSynthesizer(results: [.failure(FixtureError.expected)])
        let failingVoice = ObjectVoice(synthesizer: failing, playback: FakeAudioPlayback())
        #expect(await failingVoice.prepareSpeech("Hello", emotion: .happy, persona: TestValues.persona) == nil)
    }

    private enum FixtureError: Error { case expected }
}

@MainActor
private final class FakeVoiceSynthesizer: VoiceSynthesizing {
    struct Request {
        var text: String
        var identityEmotion: Emotion
        var gender: VoiceGender
        var family: VoiceFamily
    }

    var isAvailable: Bool
    var requests: [Request] = []
    var results: [Result<Data, Error>]

    init(isAvailable: Bool = true, results: [Result<Data, Error>] = [.success(Data([7]))]) {
        self.isAvailable = isAvailable
        self.results = results
    }

    func synthesize(
        text: String,
        voiceIdentityEmotion: Emotion,
        voiceGender: VoiceGender,
        voiceFamily: VoiceFamily
    ) async throws -> Data {
        requests.append(Request(
            text: text,
            identityEmotion: voiceIdentityEmotion,
            gender: voiceGender,
            family: voiceFamily
        ))
        return try results.removeFirst().get()
    }
}

@MainActor
private final class FakeAudioPlayback: AudioPlaying {
    var playResult: Bool
    var playedData: [Data] = []
    var stopCallCount = 0

    init(playResult: Bool = true) {
        self.playResult = playResult
    }

    func play(_ data: Data) -> Bool {
        playedData.append(data)
        return playResult
    }

    func stop() {
        stopCallCount += 1
    }
}
