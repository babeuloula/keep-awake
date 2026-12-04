import AppKit
import Testing

@testable import KeepAwakeSystem

@Suite("WorkspaceWakeMonitor")
struct WorkspaceWakeMonitorTests {
    @Test("Le réveil du Mac est relayé aux abonnés")
    func wake() async {
        let center = NotificationCenter()
        let monitor = WorkspaceWakeMonitor(center: center)
        var events = monitor.wakeEvents().makeAsyncIterator()
        center.post(name: NSWorkspace.didWakeNotification, object: nil)
        #expect(await events.next() != nil)
    }
}
