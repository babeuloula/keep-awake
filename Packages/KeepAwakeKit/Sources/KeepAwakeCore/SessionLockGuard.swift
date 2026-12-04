import Foundation

/// Coupe la session au verrouillage (ou au changement rapide d'utilisateur), si le réglage est activé.
/// Le déverrouillage ne relance jamais la session (spec §3.3). Désactivé par défaut (spec §16).
public struct SessionLockGuard: SessionGuard {
    private let monitor: any SessionLockMonitor
    private let settingsStore: any SettingsStore

    /// Crée le garde-fou ; le réglage est relu à chaque verrouillage.
    public init(monitor: any SessionLockMonitor, settingsStore: any SettingsStore) {
        self.monitor = monitor
        self.settingsStore = settingsStore
    }

    /// Émet ``StopReason/sessionLocked`` à chaque verrouillage, si le garde-fou est activé.
    public func stopReasons() -> AsyncStream<StopReason> {
        let locks = monitor.lockEvents()
        let (stream, continuation) = AsyncStream<StopReason>.makeStream()
        let task = Task { [settingsStore] in
            for await _ in locks where settingsStore.load().lockGuardEnabled {
                continuation.yield(.sessionLocked)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }

    /// On ne peut pas démarrer une session depuis un écran verrouillé : rien à vérifier au démarrage.
    public func stopReasonAtSessionStart() -> StopReason? {
        nil
    }
}
