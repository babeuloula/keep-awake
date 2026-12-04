import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("LoginItemManager (fake)")
struct LoginItemTests {
    struct Refused: Error {}

    @Test("Activer puis désactiver ; un retrait système est reflété")
    func toggleAndSystemChange() throws {
        let manager = FakeLoginItemManager()
        try manager.setEnabled(true)
        #expect(manager.status == .enabled)
        manager.simulateSystemChange(to: .disabled)
        #expect(manager.status == .disabled)
    }

    @Test("Un refus du système remonte et ne change pas l'état")
    func refusal() {
        let manager = FakeLoginItemManager(error: Refused())
        #expect(throws: Refused.self) { try manager.setEnabled(true) }
        #expect(manager.status == .disabled)
    }
}
