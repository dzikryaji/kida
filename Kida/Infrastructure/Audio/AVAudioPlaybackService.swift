import AVFoundation
import Foundation

@MainActor
protocol AudioPlayerControlling: AnyObject {
    var volume: Float { get set }
    var duration: TimeInterval { get }

    func prepareToPlay() -> Bool
    func play() -> Bool
    func stop()
}

extension AVAudioPlayer: AudioPlayerControlling {}

@MainActor
final class AVAudioPlaybackService: AudioPlaying {
    typealias SessionActivator = () throws -> Void
    typealias PlayerFactory = (Data) throws -> any AudioPlayerControlling

    private let activateSession: SessionActivator
    private let makePlayer: PlayerFactory
    private var player: (any AudioPlayerControlling)?

    init(
        activateSession: SessionActivator? = nil,
        makePlayer: PlayerFactory? = nil
    ) {
        self.activateSession = activateSession ?? {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        }
        self.makePlayer = makePlayer ?? { try AVAudioPlayer(data: $0) }
    }

    @discardableResult
    func play(_ data: Data) -> Bool {
        player?.stop()
        player = nil

        do {
            try activateSession()
            let nextPlayer = try makePlayer(data)
            nextPlayer.volume = 1.0
            let didPrepare = nextPlayer.prepareToPlay()
            player = nextPlayer
            let didPlay = nextPlayer.play()
            AIDebugLogger.trace("TTS playback", """
            bytes=\(data.count)
            prepared=\(didPrepare)
            didPlay=\(didPlay)
            duration=\(String(format: "%.2f", nextPlayer.duration))
            """)
            return didPlay
        } catch {
            AIDebugLogger.trace("TTS playback error", String(describing: error))
            return false
        }
    }

    func stop() {
        player?.stop()
        player = nil
    }
}
