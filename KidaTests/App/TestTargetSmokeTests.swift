import Testing
@testable import Kida


@Suite("Test target smoke")
struct TestTargetSmokeTests {
    @Test("Given the unit target, when the app module is imported, then a public-facing tab value is readable")
    func appModuleIsImportable() {
        #expect(AppTab.scan.title == "Scan")
        #expect(AppTab.collection.title == "Collection")
    }
}
