import Foundation

@MainActor
protocol AudioPlaying: AnyObject {
    @discardableResult
    func play(_ data: Data) -> Bool
    func stop()
}
