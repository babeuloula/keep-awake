import Foundation

/// Coupe la session quand le Mac est sur batterie et que son niveau passe sous le seuil réglé.
///
/// - Sur secteur : jamais.
/// - Passage secteur → batterie avec un niveau déjà sous le seuil : coupure immédiate.
/// - Mac sans batterie : indisponible (``isAvailable(for:)``).
public struct LowBatteryGuard: SessionGuard {
    private let monitor: any PowerSourceMonitor
    private let settingsStore: any SettingsStore

    /// Crée le garde-fou ; les réglages sont relus à chaque événement (activation et seuil).
    public init(monitor: any PowerSourceMonitor, settingsStore: any SettingsStore) {
        self.monitor = monitor
        self.settingsStore = settingsStore
    }

    /// Indique si le garde-fou peut agir : faux sur un Mac sans batterie.
    public static func isAvailable(for state: PowerSourceState) -> Bool {
        state != .noBattery
    }

    /// Indique si `state` impose de couper la session avec le seuil `threshold` (en %).
    public static func shouldStop(_ state: PowerSourceState, threshold: Int) -> Bool {
        guard case .battery(let level) = state else { return false }
        return level < threshold
    }

    /// Émet ``StopReason/lowBattery`` à chaque changement d'alimentation qui passe sous le seuil.
    public func stopReasons() -> AsyncStream<StopReason> {
        let updates = monitor.stateUpdates()
        let (stream, continuation) = AsyncStream<StopReason>.makeStream()
        let task = Task { [self] in
            for await state in updates where reason(for: state) != nil {
                continuation.yield(.lowBattery)
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in task.cancel() }
        return stream
    }

    /// Une session qui démarre sur batterie déjà sous le seuil est coupée tout de suite.
    public func stopReasonAtSessionStart() -> StopReason? {
        reason(for: monitor.currentState())
    }

    private func reason(for state: PowerSourceState) -> StopReason? {
        let settings = settingsStore.load()
        guard settings.lowBatteryGuardEnabled, Self.shouldStop(state, threshold: settings.lowBatteryThreshold) else {
            return nil
        }
        return .lowBattery
    }
}
