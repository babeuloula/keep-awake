import KeepAwakeCore
import KeepAwakeSystem
import OSLog
import Observation
import WidgetKit

/// État de l'app exposé à l'interface.
///
/// Prototype de faisabilité (KA-1) : active ou relâche directement le blocage. La machine à états
/// de session du cœur (Epic 2) prendra le relais sans changer l'interface.
@MainActor
@Observable
final class AppModel {
    private(set) var isActive = false

    @ObservationIgnored private let sleepPreventer: any SleepPreventer
    @ObservationIgnored private var requestObservers: [DarwinNotificationObserver] = []
    @ObservationIgnored private let logger = Logger(subsystem: AppIdentifiers.appBundle, category: "AppModel")

    init(sleepPreventer: any SleepPreventer = IOKitSleepPreventer()) {
        self.sleepPreventer = sleepPreventer
        observeControlRequests()
    }

    /// Active ou désactive le blocage, puis demande au Centre de contrôle de relire l'état.
    func setActive(_ active: Bool) {
        do {
            if active {
                try sleepPreventer.activate()
            } else {
                sleepPreventer.release()
            }
        } catch {
            logger.error("Échec de l'activation : \(String(describing: error), privacy: .public)")
        }
        isActive = sleepPreventer.isActive
        ControlCenter.shared.reloadControls(ofKind: AppIdentifiers.controlKind)
    }

    /// Écoute les demandes envoyées par la commande du Centre de contrôle (notifications Darwin).
    private func observeControlRequests() {
        requestObservers = ControlRequest.allCases.compactMap { request in
            DarwinNotificationObserver(name: request.notificationName) { [weak self] in
                MainActor.assumeIsolated {
                    self?.logger.info("Demande reçue de la commande : \(request.rawValue, privacy: .public)")
                    self?.setActive(request == .activate)
                }
            }
        }
    }
}
