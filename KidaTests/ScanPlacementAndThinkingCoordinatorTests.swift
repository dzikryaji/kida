import CoreGraphics
import Foundation
import RealityKit
import Testing
@testable import Kida


@Suite("Scan placement and thinking coordination")
struct ScanPlacementAndThinkingCoordinatorTests {
    @MainActor
    @Test("Placement resolves the requested point and places only a valid transform")
    func placementSuccessAndFailure() {
        let service = FakePlacementService()
        let coordinator = ScanPlacementCoordinator(service: service)
        let arView = ARView(frame: .zero)
        let point = CGPoint(x: 12, y: 34)

        #expect(coordinator.place(at: point, in: arView) == nil)
        service.resolveResult = matrix_identity_float4x4
        let anchor = coordinator.place(at: point, in: arView)

        #expect(anchor != nil)
        #expect(service.resolvedPoints == [point, point])
        #expect(service.placedTransforms.count == 1)
    }

    @MainActor
    @Test("Thinking streams the selected phrase in word and ellipsis order")
    func thinkingOrderAndTiming() async {
        let clock = RecordingScanClock()
        let coordinator = ThinkingMessageCoordinator(
            clock: clock,
            phraseChooser: FirstScanPhraseChooser()
        )
        var frames: [String] = []
        var activeChecks = 0

        await coordinator.run(
            flows: [["Tiny idea..."]],
            initialDelay: 0.2,
            frameDelay: 0.3,
            holdDelay: 0.4,
            isActive: {
                activeChecks += 1
                return activeChecks < 8
            },
            emit: { frames.append($0) }
        )

        #expect(frames == ["Tiny", "Tiny idea", "Tiny idea.", "Tiny idea..", "Tiny idea..."])
        #expect(clock.sleeps.first == 0.2)
        #expect(clock.sleeps.filter { $0 == 0.3 }.count == 5)
        #expect(clock.sleeps.contains(0.4))
    }

    @MainActor
    @Test("Inactive or cancelled thinking emits no later frames")
    func thinkingStops() async {
        let coordinator = ThinkingMessageCoordinator(
            clock: ImmediateScanClock(),
            phraseChooser: FirstScanPhraseChooser()
        )
        var frames: [String] = []
        await coordinator.run(
            flows: [["Not shown"]],
            initialDelay: 0,
            frameDelay: 0,
            holdDelay: 0,
            isActive: { false },
            emit: { frames.append($0) }
        )
        #expect(frames.isEmpty)
    }
}

@MainActor
private final class RecordingScanClock: ScanClock, @unchecked Sendable {
    var sleeps: [TimeInterval] = []
    func sleep(for seconds: TimeInterval) async { sleeps.append(seconds) }
}
