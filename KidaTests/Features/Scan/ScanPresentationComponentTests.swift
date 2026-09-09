import Testing
@testable import Kida

@Suite("Scan presentation components")
struct ScanPresentationComponentTests {
    @Test("Sent message trail retains only three newest messages")
    func sentMessageTrailCap() {
        var trail = ScanMessageTrailState()
        trail.append("One")
        trail.append("Two")
        trail.append("Three")
        trail.append("Four")

        #expect(trail.messages.map(\.text) == ["Two", "Three", "Four"])
        #expect(trail.opacity(at: 0) == 0.48)
        #expect(trail.opacity(at: 2) == 1)
        #expect(trail.maxWidthFraction(at: 2) == 0.7)
    }

    @Test("Clearing sent message trail removes all presentation history")
    func sentMessageTrailClear() {
        var trail = ScanMessageTrailState()
        trail.append("Hello")
        trail.clear()
        #expect(trail.messages.isEmpty)
    }
}
