import Testing
@testable import Kida


@Suite("Scan session identity and cancellation")
struct ScanSessionCoordinatorTests {
    @MainActor
    @Test("One active session rejects duplicate starts")
    func duplicateStart() throws {
        let coordinator = ScanSessionCoordinator()
        let first = try #require(coordinator.startSession())

        #expect(coordinator.isCurrent(first))
        #expect(coordinator.startSession() == nil)
        #expect(coordinator.activeSessionID == first)
    }

    @MainActor
    @Test("Cancellation invalidates stale scan and understanding completions")
    func staleWorkAfterCancellation() throws {
        let coordinator = ScanSessionCoordinator()
        let cancelled = try #require(coordinator.startSession())

        coordinator.cancelActiveSession()

        #expect(coordinator.isCurrent(cancelled) == false)
        #expect(coordinator.activeSessionID == nil)

        let replacement = try #require(coordinator.startSession())
        #expect(replacement != cancelled)
        #expect(coordinator.isCurrent(cancelled) == false)
        #expect(coordinator.isCurrent(replacement))
    }

    @MainActor
    @Test("A stale completion cannot finish a replacement session")
    func staleFinish() throws {
        let coordinator = ScanSessionCoordinator()
        let old = try #require(coordinator.startSession())
        coordinator.cancelActiveSession()
        let current = try #require(coordinator.startSession())

        #expect(coordinator.finishSession(old) == false)
        #expect(coordinator.activeSessionID == current)
        #expect(coordinator.finishSession(current))
        #expect(coordinator.activeSessionID == nil)
    }

    @MainActor
    @Test("Only current sessions may launch work")
    func staleLaunchIsRejected() async throws {
        let coordinator = ScanSessionCoordinator()
        let stale = try #require(coordinator.startSession())
        coordinator.cancelActiveSession()
        _ = try #require(coordinator.startSession())
        var didRun = false

        let task = coordinator.launch(for: stale) {
            didRun = true
        }
        await Task.yield()

        #expect(task == nil)
        #expect(didRun == false)
    }

    @MainActor
    @Test("Completed child tasks are released without ending the session")
    func completedTaskRelease() async throws {
        let coordinator = ScanSessionCoordinator()
        let session = try #require(coordinator.startSession())
        let task = try #require(coordinator.launch(for: session) {})

        #expect(coordinator.activeChildTaskCount == 1)
        await task.value
        await Task.yield()

        #expect(coordinator.activeChildTaskCount == 0)
        #expect(coordinator.isCurrent(session))
    }

    @MainActor
    @Test("Cancellation propagates to every registered child task")
    func childTaskCancellation() async throws {
        let coordinator = ScanSessionCoordinator()
        let session = try #require(coordinator.startSession())
        var didStart = false
        var observedCancellation = false
        let task = try #require(coordinator.launch(for: session) {
            didStart = true
            while !Task.isCancelled {
                await Task.yield()
            }
            observedCancellation = true
        })

        for _ in 0..<100 where !didStart {
            await Task.yield()
        }
        #expect(didStart)

        coordinator.cancelActiveSession()
        await task.value

        #expect(observedCancellation)
        #expect(coordinator.activeSessionID == nil)
    }
}
