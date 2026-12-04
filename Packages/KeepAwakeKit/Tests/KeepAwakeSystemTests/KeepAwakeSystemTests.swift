import Testing

@testable import KeepAwakeSystem

@Suite("KeepAwakeSystem")
struct KeepAwakeSystemTests {
    @Test("Le nom d'assertion est celui attendu par pmset")
    func assertionName() {
        #expect(KeepAwakeSystem.assertionName == "KeepAwake")
    }
}
