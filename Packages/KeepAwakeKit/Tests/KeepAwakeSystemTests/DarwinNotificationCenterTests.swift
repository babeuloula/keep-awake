import Foundation
import Testing

@testable import KeepAwakeSystem

@Suite("DarwinNotificationCenter")
struct DarwinNotificationCenterTests {
    @Test("Une notification publiée est reçue par l'abonné")
    func postIsReceived() async throws {
        let name = "fr.babeuloula.keepawake.tests.\(UUID().uuidString)"
        let queue = DispatchQueue(label: "DarwinNotificationCenterTests")

        let received: Void? = await withCheckedContinuation { continuation in
            let observer = DarwinNotificationObserver(name: name, queue: queue) {
                continuation.resume(returning: ())
            }
            guard observer != nil else {
                continuation.resume(returning: nil)
                return
            }
            DarwinNotificationCenter.post(name)
            // Garde l'abonnement en vie jusqu'à la réception.
            queue.asyncAfter(deadline: .now() + 5) { withExtendedLifetime(observer) {} }
        }

        #expect(received != nil)
    }
}
