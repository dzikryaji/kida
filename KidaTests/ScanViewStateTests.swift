import Testing
@testable import Kida


@Suite("Typed scan presentation state")
struct ScanViewStateTests {
    @Test("Initial state derives ready presentation capabilities")
    func initialState() {
        let state = ScanViewState()

        #expect(state.phase == .ready)
        #expect(state.canStartScan)
        #expect(state.canSendMessage == false)
        #expect(state.isFullScreen == false)
        #expect(state.hasPlacedObject == false)
        #expect(state.isScanning == false)
        #expect(state.isUnderstanding == false)
        #expect(state.isReplying == false)
        #expect(state.isSaving == false)
    }

    @Test("The existing happy path accepts transitions in order")
    func legalWorkflow() {
        var state = ScanViewState()

        #expect(apply(.startScan, to: &state))
        #expect(state.phase == .scanning)
        #expect(apply(.placementSucceeded, to: &state))
        #expect(state.phase == .understanding)
        #expect(apply(.understandingFinished, to: &state))
        #expect(state.phase == .placed)
        #expect(apply(.startReply, to: &state))
        #expect(state.phase == .replying)
        #expect(apply(.finishReply, to: &state))
        #expect(state.phase == .placed)
        #expect(apply(.startSave, to: &state))
        #expect(state.phase == .saving)
        #expect(apply(.saveFailed, to: &state))
        #expect(state.phase == .placed)
        #expect(apply(.startSave, to: &state))
        #expect(apply(.saveSucceeded, to: &state))
        #expect(state.phase == .ready)
    }

    @Test("Invalid and duplicate events are rejected without mutation")
    func rejectedTransitions() {
        var state = ScanViewState()

        #expect(apply(.startReply, to: &state) == false)
        #expect(apply(.placementSucceeded, to: &state) == false)
        #expect(state.phase == .ready)
        #expect(apply(.startScan, to: &state))
        #expect(apply(.startScan, to: &state) == false)
        #expect(apply(.finishReply, to: &state) == false)
        #expect(state.phase == .scanning)
    }

    @Test("Cancellation and placement failure recover scanning to ready")
    func scanRecovery() {
        var cancelled = ScanViewState()
        #expect(apply(.startScan, to: &cancelled))
        #expect(apply(.cancelScan, to: &cancelled))
        #expect(cancelled.phase == .ready)
        #expect(apply(.placementSucceeded, to: &cancelled) == false)

        var failed = ScanViewState()
        #expect(apply(.startScan, to: &failed))
        #expect(apply(.placementFailed, to: &failed))
        #expect(failed.phase == .ready)
    }

    @Test("Reset recovers every active workflow phase", arguments: [
        ScanPhase.scanning,
        .understanding,
        .placed,
        .replying,
        .saving
    ])
    func reset(activePhase: ScanPhase) {
        var state = ScanViewState(phase: activePhase)

        #expect(apply(.reset, to: &state))
        #expect(state.phase == .ready)
        #expect(apply(.understandingFinished, to: &state) == false)
        #expect(apply(.finishReply, to: &state) == false)
    }
}


private func apply(_ event: ScanEvent, to state: inout ScanViewState) -> Bool {
    state.transition(event)
}
