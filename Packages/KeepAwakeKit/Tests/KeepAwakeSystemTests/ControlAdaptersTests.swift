import Foundation
import KeepAwakeCore
import Synchronization
import Testing

@testable import KeepAwakeSystem

@Suite("Adaptateurs de la commande")
struct ControlAdaptersTests {
    /// Utilisateurs fictifs : un test ne doit jamais envoyer une demande à l'app installée sur le Mac, ni à un autre
    /// test exécuté en parallèle.
    private let alice: uid_t = 4_000_000_001
    private let bob: uid_t = 4_000_000_002
    private let carol: uid_t = 4_000_000_003

    @Test("Une demande envoyée est reçue par l'agent qui écoute sa notification Darwin")
    func darwinSenderReachesObserver() async {
        let queue = DispatchQueue(label: "ControlAdaptersTests")
        let received: Bool = await withCheckedContinuation { continuation in
            let observer = DarwinNotificationObserver(request: .deactivate, userID: carol, queue: queue) {
                continuation.resume(returning: true)
            }
            guard observer != nil else { return continuation.resume(returning: false) }
            DarwinControlRequestSender(userID: carol).send(.deactivate)
            queue.asyncAfter(deadline: .now() + 5) { withExtendedLifetime(observer) {} }
        }
        #expect(received)
    }

    @Test("La demande d'un utilisateur n'atteint pas l'agent d'un autre (KA-46)")
    func requestStaysWithinUser() async throws {
        let queue = DispatchQueue(label: "ControlAdaptersTests.users")
        let receivers = Mutex<[String]>([])
        await withCheckedContinuation { continuation in
            let bobObserver = DarwinNotificationObserver(request: .deactivate, userID: bob, queue: queue) {
                receivers.withLock { $0.append("bob") }
            }
            let aliceObserver = DarwinNotificationObserver(request: .deactivate, userID: alice, queue: queue) {
                receivers.withLock { $0.append("alice") }
            }
            DarwinControlRequestSender(userID: alice).send(.deactivate)
            queue.asyncAfter(deadline: .now() + 0.5) {
                withExtendedLifetime((bobObserver, aliceObserver)) { continuation.resume() }
            }
        }
        #expect(receivers.withLock { $0 } == ["alice"])
    }

    @Test("Le rechargement de la commande ne plante pas hors d'une app")
    func reloaderSmokeTest() {
        WidgetControlReloader().reloadControl()
    }
}
