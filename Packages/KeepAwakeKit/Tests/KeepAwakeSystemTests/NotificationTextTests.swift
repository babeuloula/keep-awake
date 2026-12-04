import KeepAwakeCore
import Testing

@testable import KeepAwakeSystem

@Suite("NotificationText")
struct NotificationTextTests {
    @Test("Un texte pour chaque arrêt notifié, aucun pour les autres", arguments: StopReason.allCases)
    func bodyMatchesNotifiability(reason: StopReason) {
        #expect((NotificationText.body(for: reason) != nil) == reason.isNotifiable)
    }

    @Test("Les textes sont distincts")
    func distinctBodies() {
        let bodies = StopReason.allCases.compactMap(NotificationText.body(for:))
        #expect(Set(bodies).count == bodies.count)
        #expect(!NotificationText.title.isEmpty)
    }
}
