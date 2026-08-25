import Foundation


protocol ScanClock: Sendable {
    func sleep(for seconds: TimeInterval) async
}

struct SystemScanClock: ScanClock {
    func sleep(for seconds: TimeInterval) async {
        guard seconds > 0 else { return }
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}

protocol ScanPhraseChoosing: Sendable {
    func choose(from flows: [[String]]) -> [String]
}

struct RandomScanPhraseChooser: ScanPhraseChoosing {
    func choose(from flows: [[String]]) -> [String] {
        flows.randomElement() ?? flows.first ?? []
    }
}
