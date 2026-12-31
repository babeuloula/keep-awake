import Foundation
import KeepAwakeCore
import KeepAwakePresentation
import KeepAwakeSystem
import OSLog

/// Composition des dépendances de l'app : seul endroit où les adaptateurs système sont branchés au cœur.
@MainActor
final class AppEnvironment {
    let model: AppModel
    let settingsModel: SettingsModel
    let onboardingModel: OnboardingModel
    /// Vrai une fois `start()` appelé : une instance en double quitte sans jamais démarrer.
    private(set) var isStarted = false
    private let session: KeepAwakeSession
    private let wakeMonitor = WorkspaceWakeMonitor()
    private let guardian: SessionGuardian
    private let stopNotifier: SessionStopNotifier
    let settingsStore: any SettingsStore = UserDefaultsSettingsStore()
    private var requestObservers: [DarwinNotificationObserver] = []
    private let logger = Logger(subsystem: AppIdentifiers.appBundle, category: "AppEnvironment")

    init() {
        let clock = SystemWallClock()
        let powerMonitor = IOKitPowerSourceMonitor()
        let notifier = UserNotificationNotifier()
        session = KeepAwakeSession(sleepPreventer: IOKitSleepPreventer(), clock: clock)
        model = AppModel(session: session, clock: clock, controlReloader: WidgetControlReloader())
        guardian = SessionGuardian(
            session: session,
            guards: [
                LowBatteryGuard(monitor: powerMonitor, settingsStore: settingsStore),
                SessionLockGuard(monitor: DistributedLockMonitor(), settingsStore: settingsStore),
            ]
        )
        let loginItems = SMAppServiceLoginItemManager()
        onboardingModel = OnboardingModel(store: settingsStore, loginItems: loginItems)
        settingsModel = SettingsModel(
            store: settingsStore,
            loginItems: loginItems,
            powerSource: powerMonitor,
            notifier: notifier,
            onLowBatteryGuardChanged: { [guardian] in await guardian.reevaluate() }
        )
        stopNotifier = SessionStopNotifier(
            session: session,
            notifier: notifier,
            settingsStore: settingsStore
        )
    }

    /// Démarre le suivi de la session, du réveil et des demandes de la commande.
    func start() async {
        isStarted = true
        await model.start()
        await session.observeWakes(from: wakeMonitor)
        await guardian.start()
        await stopNotifier.start()
        observeControlRequests()
    }

    /// Applique une demande reçue par URL (`keepawake://activate`), quand la commande a dû lancer l'app.
    func handle(_ url: URL) {
        guard let request = ControlRequest(url: url) else { return }
        logger.info("Demande reçue par URL : \(request.identifier, privacy: .public)")
        Task { await model.handle(request) }
    }

    /// Écoute les demandes envoyées par la commande du Centre de contrôle (notifications Darwin, ADR 0002).
    private func observeControlRequests() {
        requestObservers = ControlRequest.allCases.compactMap { request in
            DarwinNotificationObserver(name: request.notificationName) { [weak self] in
                Task { @MainActor in
                    self?.logger.info("Demande reçue de la commande : \(request.identifier, privacy: .public)")
                    await self?.model.handle(request)
                }
            }
        }
    }
}
