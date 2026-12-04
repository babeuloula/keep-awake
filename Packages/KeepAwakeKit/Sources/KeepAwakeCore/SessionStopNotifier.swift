import Foundation

/// Prévient l'utilisateur quand une session s'arrête sans action de sa part (spec §3.4).
///
/// - Notifie ``StopReason/timerExpired``, ``StopReason/lowBattery`` et ``StopReason/sessionLocked``, jamais un
///   arrêt manuel ou la fermeture de l'app.
/// - Demande l'autorisation au premier besoin : au démarrage d'une session qui pourra notifier (minutée, ou avec
///   un garde-fou activé), jamais au lancement de l'app.
/// - Rien n'est envoyé ni demandé si les notifications sont désactivées dans les réglages.
public actor SessionStopNotifier {
    private let session: KeepAwakeSession
    private let notifier: any Notifier
    private let settingsStore: any SettingsStore
    private var task: Task<Void, Never>?

    /// Crée le notificateur de fin de session.
    public init(session: KeepAwakeSession, notifier: any Notifier, settingsStore: any SettingsStore) {
        self.session = session
        self.notifier = notifier
        self.settingsStore = settingsStore
    }

    /// Commence à suivre les états de la session.
    public func start() async {
        guard task == nil else { return }
        let states = await session.stateUpdates()
        task = Task { [notifier, settingsStore] in
            var previous: SessionState?
            for await state in states {
                defer { previous = state }
                let settings = settingsStore.load()
                guard settings.notificationsEnabled else { continue }
                switch state {
                case .active(let active) where Self.mayNotify(mode: active.mode, settings: settings):
                    await notifier.requestAuthorizationIfNeeded()
                case .inactive(let reason?) where previous?.isActive == true && reason.isNotifiable:
                    await notifier.notifySessionStopped(reason: reason)
                default:
                    break
                }
            }
        }
    }

    /// Indique si une session dans `mode` pourra s'arrêter seule, donc donner lieu à une notification.
    static func mayNotify(mode: SessionMode, settings: UserSettings) -> Bool {
        mode.duration != nil || settings.lowBatteryGuardEnabled || settings.lockGuardEnabled
    }
}
