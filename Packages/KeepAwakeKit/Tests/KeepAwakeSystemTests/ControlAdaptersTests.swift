import Foundation
import KeepAwakeCore
import Testing

@testable import KeepAwakeSystem

@Suite("Adaptateurs de la commande")
struct ControlAdaptersTests {
    @Test("Une demande envoyée est reçue par l'agent qui écoute sa notification Darwin")
    func darwinSenderReachesObserver() async {
        let queue = DispatchQueue(label: "ControlAdaptersTests")
        let received: Bool = await withCheckedContinuation { continuation in
            let observer = DarwinNotificationObserver(name: ControlRequest.deactivate.notificationName, queue: queue) {
                continuation.resume(returning: true)
            }
            guard observer != nil else { return continuation.resume(returning: false) }
            DarwinControlRequestSender().send(.deactivate)
            queue.asyncAfter(deadline: .now() + 5) { withExtendedLifetime(observer) {} }
        }
        #expect(received)
    }

    @Test("Le rechargement de la commande ne plante pas hors d'une app")
    func reloaderSmokeTest() {
        WidgetControlReloader().reloadControl()
    }
}
