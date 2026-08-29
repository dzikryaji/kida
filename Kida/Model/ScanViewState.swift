enum ScanPhase: Equatable, Sendable {
    case ready
    case scanning
    case understanding
    case placed
    case replying
    case saving
}


enum ScanEvent: Equatable, Sendable {
    case startScan
    case cancelScan
    case placementFailed
    case placementSucceeded
    case understandingFinished
    case startReply
    case finishReply
    case startSave
    case saveFailed
    case saveSucceeded
    case reset
}


struct ScanViewState: Equatable, Sendable {
    private(set) var phase: ScanPhase

    init(phase: ScanPhase = .ready) {
        self.phase = phase
    }

    var canStartScan: Bool { phase == .ready }
    var canSendMessage: Bool { phase == .placed }
    var isScanning: Bool { phase == .scanning }
    var isUnderstanding: Bool { phase == .understanding }
    var isReplying: Bool { phase == .replying }
    var isSaving: Bool { phase == .saving }

    var hasPlacedObject: Bool {
        switch phase {
        case .understanding, .placed, .replying, .saving:
            true
        case .ready, .scanning:
            false
        }
    }

    var isFullScreen: Bool {
        isScanning || hasPlacedObject
    }

    @discardableResult
    mutating func transition(_ event: ScanEvent) -> Bool {
        let nextPhase: ScanPhase?

        switch (phase, event) {
        case (.ready, .startScan):
            nextPhase = .scanning
        case (.scanning, .cancelScan),
             (.scanning, .placementFailed):
            nextPhase = .ready
        case (.scanning, .placementSucceeded):
            nextPhase = .understanding
        case (.understanding, .understandingFinished):
            nextPhase = .placed
        case (.placed, .startReply):
            nextPhase = .replying
        case (.replying, .finishReply):
            nextPhase = .placed
        case (.placed, .startSave):
            nextPhase = .saving
        case (.saving, .saveFailed):
            nextPhase = .placed
        case (.saving, .saveSucceeded):
            nextPhase = .ready
        case (.scanning, .reset),
             (.understanding, .reset),
             (.placed, .reset),
             (.replying, .reset),
             (.saving, .reset):
            nextPhase = .ready
        default:
            nextPhase = nil
        }

        guard let nextPhase else { return false }
        phase = nextPhase
        return true
    }
}
