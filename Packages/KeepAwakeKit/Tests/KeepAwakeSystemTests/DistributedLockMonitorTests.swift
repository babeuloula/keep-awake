import AppKit
import Testing

@testable import KeepAwakeSystem

@Suite("DistributedLockMonitor")
struct DistributedLockMonitorTests {
    @Test("Le changement rapide d'utilisateur compte comme un verrouillage")
    func fastUserSwitching() async {
        let workspaceCenter = NotificationCenter()
        let monitor = DistributedLockMonitor(
            lockNotification: Notification.Name("fr.babeuloula.keepawake.tests.\(UUID().uuidString)"),
            workspaceCenter: workspaceCenter
        )
        var events = monitor.lockEvents().makeAsyncIterator()
        workspaceCenter.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        #expect(await events.next() != nil)
    }

    @Test("La notification de verrouillage est relayée aux abonnés")
    func screenLocked() async {
        let name = Notification.Name("fr.babeuloula.keepawake.tests.\(UUID().uuidString)")
        let monitor = DistributedLockMonitor(lockNotification: name, workspaceCenter: NotificationCenter())
        var events = monitor.lockEvents().makeAsyncIterator()
        DistributedNotificationCenter.default().postNotificationName(
            name, object: nil, userInfo: nil, deliverImmediately: true
        )
        #expect(await events.next() != nil)
    }
}
