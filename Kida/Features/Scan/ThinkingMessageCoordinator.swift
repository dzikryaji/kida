import Foundation


@MainActor
final class ThinkingMessageCoordinator {
    private let clock: any ScanClock
    private let phraseChooser: any ScanPhraseChoosing

    init(clock: any ScanClock, phraseChooser: any ScanPhraseChoosing) {
        self.clock = clock
        self.phraseChooser = phraseChooser
    }

    func run(
        flows: [[String]],
        initialDelay: TimeInterval,
        frameDelay: TimeInterval,
        holdDelay: TimeInterval,
        isActive: @escaping @MainActor () -> Bool,
        emit: @escaping @MainActor (String) -> Void
    ) async {
        if initialDelay > 0 {
            await clock.sleep(for: initialDelay)
        }

        let phrases = phraseChooser.choose(from: flows)
        guard !phrases.isEmpty, isActive() else { return }
        var index = 0

        while !Task.isCancelled, isActive() {
            let completed = await stream(
                phrases[index],
                frameDelay: frameDelay,
                holdDelay: holdDelay,
                isActive: isActive,
                emit: emit
            )
            guard completed else { return }
            index = (index + 1) % phrases.count
        }
    }

    func stream(
        _ phrase: String,
        frameDelay: TimeInterval,
        holdDelay: TimeInterval,
        isActive: @escaping @MainActor () -> Bool,
        emit: @escaping @MainActor (String) -> Void
    ) async -> Bool {
        for frame in frames(for: phrase) {
            guard !Task.isCancelled, isActive() else { return false }
            emit(frame)
            await clock.sleep(for: frameDelay)
            guard !Task.isCancelled else { return false }
        }

        await clock.sleep(for: holdDelay)
        return !Task.isCancelled && isActive()
    }

    func frames(for phrase: String) -> [String] {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }

        let hasEllipsis = trimmed.hasSuffix("...")
        let base = hasEllipsis ? String(trimmed.dropLast(3)) : trimmed
        let words = base.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return [trimmed] }

        var frames = words.indices.map { index in
            words.prefix(index + 1).joined(separator: " ")
        }
        if hasEllipsis, let last = frames.last {
            frames.append(last + ".")
            frames.append(last + "..")
            frames.append(last + "...")
        }
        return frames
    }
}
