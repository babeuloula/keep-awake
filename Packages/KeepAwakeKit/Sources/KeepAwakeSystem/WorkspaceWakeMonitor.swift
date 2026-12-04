import AppKit
import KeepAwakeCore

/// Signale le réveil du Mac (`NSWorkspace.didWakeNotification`).
public final class WorkspaceWakeMonitor: WakeMonitor {
    private let broadcaster = StreamBroadcaster<Void>()
    private let center: NotificationCenter
    /// Écrit une seule fois dans `init`, lu dans `deinit` : aucun accès concurrent possible.
    nonisolated(unsafe) private var token: (any NSObjectProtocol)?

    /// Crée le moniteur ; le centre de notifications est injectable pour les tests.
    public init(center: NotificationCenter = NSWorkspace.shared.notificationCenter) {
        self.center = center
        let relayWake: @Sendable (Notification) -> Void = { [broadcaster] _ in broadcaster.send(()) }
        token = center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: nil, using: relayWake)
    }

    deinit {
        token.map(center.removeObserver)
    }

    /// Flux émis à chaque réveil.
    public func wakeEvents() -> AsyncStream<Void> {
        broadcaster.stream()
    }
}
