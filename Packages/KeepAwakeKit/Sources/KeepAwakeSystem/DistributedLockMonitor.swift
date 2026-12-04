import AppKit
import KeepAwakeCore

/// Détecte le verrouillage de la session utilisateur.
///
/// - `com.apple.screenIsLocked` : notification distribuée **non documentée** mais stable et très utilisée,
///   isolée ici derrière le port ``SessionLockMonitor`` (ADR 0005).
/// - `NSWorkspace.sessionDidResignActiveNotification` : changement rapide d'utilisateur, traité comme un
///   verrouillage (spec §14).
public final class DistributedLockMonitor: SessionLockMonitor {
    /// Nom de la notification distribuée émise au verrouillage de l'écran.
    public static let screenLockedNotification = Notification.Name("com.apple.screenIsLocked")

    private let broadcaster = StreamBroadcaster<Void>()
    private let distributedCenter: DistributedNotificationCenter
    private let workspaceCenter: NotificationCenter
    /// Écrits une seule fois dans `init`, lus dans `deinit` : aucun accès concurrent possible.
    nonisolated(unsafe) private var distributedToken: (any NSObjectProtocol)?
    nonisolated(unsafe) private var workspaceToken: (any NSObjectProtocol)?

    /// Crée le moniteur. Les centres et le nom de notification sont injectables pour les tests, afin de ne
    /// jamais simuler un verrouillage visible par les autres apps.
    public init(
        lockNotification: Notification.Name = DistributedLockMonitor.screenLockedNotification,
        distributedCenter: DistributedNotificationCenter = .default(),
        workspaceCenter: NotificationCenter = NSWorkspace.shared.notificationCenter
    ) {
        self.distributedCenter = distributedCenter
        self.workspaceCenter = workspaceCenter
        let relayLock: @Sendable (Notification) -> Void = { [broadcaster] _ in broadcaster.send(()) }
        distributedToken = distributedCenter.addObserver(
            forName: lockNotification,
            object: nil,
            queue: nil,
            using: relayLock
        )
        workspaceToken = workspaceCenter.addObserver(
            forName: NSWorkspace.sessionDidResignActiveNotification,
            object: nil,
            queue: nil,
            using: relayLock
        )
    }

    deinit {
        distributedToken.map(distributedCenter.removeObserver)
        workspaceToken.map(workspaceCenter.removeObserver)
    }

    /// Flux émis à chaque verrouillage ou changement d'utilisateur.
    public func lockEvents() -> AsyncStream<Void> {
        broadcaster.stream()
    }
}
