import Foundation
import Testing
@testable import Kida

@Suite("Audio playback service")
@MainActor
struct AudioPlaybackServiceTests {
    @Test("Given audio-session activation failure, when played, then player creation is skipped and false is returned")
    func sessionFailure() {
        var factoryCalls = 0
        let service = AVAudioPlaybackService(
            activateSession: { throw FixtureError.expected },
            makePlayer: { _ in
                factoryCalls += 1
                return FakeAudioPlayer()
            }
        )

        #expect(!service.play(Data([1])))
        #expect(factoryCalls == 0)
    }

    @Test("Given player creation or playback failure, when played, then each failure remains independent")
    func playerFailures() {
        let creationFailure = AVAudioPlaybackService(
            activateSession: {},
            makePlayer: { _ in throw FixtureError.expected }
        )
        #expect(!creationFailure.play(Data([1])))

        let player = FakeAudioPlayer(playResult: false)
        let playbackFailure = AVAudioPlaybackService(
            activateSession: {},
            makePlayer: { _ in player }
        )
        #expect(!playbackFailure.play(Data([2])))
        #expect(player.prepareCallCount == 1)
        #expect(player.playCallCount == 1)
        #expect(player.volume == 1.0)
    }

    @Test("Given a current player, when stopped or replaced, then ownership remains inside playback")
    func stopAndReplace() {
        let first = FakeAudioPlayer()
        let second = FakeAudioPlayer()
        var players: [FakeAudioPlayer] = [first, second]
        let service = AVAudioPlaybackService(
            activateSession: {},
            makePlayer: { _ in players.removeFirst() }
        )

        #expect(service.play(Data([1])))
        #expect(service.play(Data([2])))
        #expect(first.stopCallCount == 1)
        service.stop()
        #expect(second.stopCallCount == 1)
    }

    private enum FixtureError: Error { case expected }
}

@MainActor
private final class FakeAudioPlayer: AudioPlayerControlling {
    var volume: Float = 0
    let duration: TimeInterval = 1.25
    var prepareCallCount = 0
    var playCallCount = 0
    var stopCallCount = 0
    var playResult: Bool

    init(playResult: Bool = true) {
        self.playResult = playResult
    }

    func prepareToPlay() -> Bool {
        prepareCallCount += 1
        return true
    }

    func play() -> Bool {
        playCallCount += 1
        return playResult
    }

    func stop() {
        stopCallCount += 1
    }
}
