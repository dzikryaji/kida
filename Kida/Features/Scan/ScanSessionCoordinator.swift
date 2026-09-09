@MainActor
final class ScanSessionCoordinator {
    struct SessionID: Equatable, Hashable, Sendable {
        fileprivate let rawValue: UInt64
    }

    private var nextRawID: UInt64 = 0
    private var nextTaskID: UInt64 = 0
    private var childTasks: [UInt64: Task<Void, Never>] = [:]
    var activeChildTaskCount: Int { childTasks.count }
    private(set) var activeSessionID: SessionID?

    func startSession() -> SessionID? {
        guard activeSessionID == nil else { return nil }

        nextRawID &+= 1
        let sessionID = SessionID(rawValue: nextRawID)
        activeSessionID = sessionID
        return sessionID
    }

    func isCurrent(_ sessionID: SessionID) -> Bool {
        activeSessionID == sessionID
    }

    @discardableResult
    func launch(
        for sessionID: SessionID,
        operation: @escaping @MainActor () async -> Void
    ) -> Task<Void, Never>? {
        guard isCurrent(sessionID) else { return nil }

        nextTaskID &+= 1
        let taskID = nextTaskID
        let task = Task { [weak self] in
            defer { self?.childTasks[taskID] = nil }
            guard let self,
                  self.isCurrent(sessionID),
                  !Task.isCancelled
            else { return }

            await operation()
        }
        childTasks[taskID] = task
        return task
    }

    @discardableResult
    func finishSession(_ sessionID: SessionID) -> Bool {
        guard isCurrent(sessionID) else { return false }
        invalidateActiveSession()
        return true
    }

    func cancelActiveSession() {
        invalidateActiveSession()
    }

    private func invalidateActiveSession() {
        activeSessionID = nil
        childTasks.values.forEach { $0.cancel() }
        childTasks.removeAll()
    }
}
