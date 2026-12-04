import KeepAwakeCore
import KeepAwakePresentation
import KeepAwakeSystem
import OSLog
import WidgetKit

/// Composition des dépendances de l'app : seul endroit où les adaptateurs système sont branchés au cœur.
@MainActor
final class AppEnvironment {
    let model: AppModel
    /// Vrai une fois `start()` appelé : une instance en double quitte sans jamais démarrer.
    private(set) var isStarted = false
    private let session: KeepAwakeSession
    private let wakeMonitor = WorkspaceWakeMonitor()
    private var requestObservers: [DarwinNotificationObserver] = []
    private let logger = Logger(subsystem: AppIdentifiers.appBundle, category: "AppEnvironment")

    init() {
        let clock = SystemWallClock()
        session = KeepAwakeSession(sleepPreventer: IOKitSleepPreventer(), clock: clock)
        model = AppModel(session: session, clock: clock) { _ in
            // La commande du Centre de contrôle relit l'état réel (assertions) à chaque changement.
            ControlCenter.shared.reloadControls(ofKind: AppIdentifiers.controlKind)
        }
    }

    /// Démarre le suivi de la session, du réveil et des demandes de la commande.
    func start() async {
        isStarted = true
        await model.start()
        await session.observeWakes(from: wakeMonitor)
        observeControlRequests()
    }

    /// Écoute les demandes envoyées par la commande du Centre de contrôle (notifications Darwin, ADR 0002).
    private func observeControlRequests() {
        requestObservers = ControlRequest.allCases.compactMap { request in
            DarwinNotificationObserver(name: request.notificationName) { [weak self] in
                Task { @MainActor in
                    self?.logger.info("Demande reçue de la commande : \(request.rawValue, privacy: .public)")
                    await self?.model.handle(request)
                }
            }
        }
    }
}
