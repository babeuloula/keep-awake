import Foundation
import KeepAwakeCore
import OSLog
import Observation

/// État de l'app exposé à l'interface. Ne connaît que le cœur : la session et l'horloge sont injectées.
@MainActor
@Observable
public final class AppModel {
    /// Intervalle de rafraîchissement de l'heure affichée (temps restant, arrondi à la minute).
    public static let refreshInterval: Duration = .seconds(15)

    /// Dernier état publié par la session.
    public private(set) var state: SessionState = .initial
    /// Heure utilisée pour l'affichage, rafraîchie toutes les ``refreshInterval`` pendant une session minutée.
    public private(set) var now: Date
    /// Vrai si la dernière tentative d'activation a échoué (IOKit a refusé le blocage).
    public private(set) var activationFailed = false

    /// Vrai dès que l'app se ferme : plus aucune session ne démarre et le flux d'états n'est plus suivi.
    @ObservationIgnored private var isTerminating = false
    @ObservationIgnored private let session: KeepAwakeSession
    @ObservationIgnored private let clock: any WallClock
    @ObservationIgnored private let controlReloader: any ControlReloader
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    @ObservationIgnored private let logger = Logger(subsystem: AppIdentifiers.appBundle, category: "AppModel")

    /// Crée le modèle. La commande du Centre de contrôle est rechargée à chaque changement d'état, quelle
    /// qu'en soit l'origine (menu, commande, minuteur, garde-fou, fermeture).
    public init(session: KeepAwakeSession, clock: any WallClock, controlReloader: any ControlReloader) {
        self.session = session
        self.clock = clock
        self.controlReloader = controlReloader
        self.now = clock.now()
    }

    /// Commence à suivre la session.
    public func start() async {
        guard tasks.isEmpty else { return }
        let updates = await session.stateUpdates()
        tasks.append(
            Task { [weak self] in
                for await state in updates {
                    guard let self, !self.isTerminating else { return }
                    self.apply(state)
                }
            })
    }

    /// Arrête le suivi de la session.
    public func stopObserving() {
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        refreshTask?.cancel()
        refreshTask = nil
    }

    // MARK: - Présentation

    /// Indique si le Mac est maintenu éveillé.
    public var isActive: Bool { state.isActive }

    /// Ligne d'état du menu.
    public var status: MenuStatus { MenuStatus(state: state, now: now) }

    /// Icône de la barre des menus.
    public var icon: MenuBarIcon { MenuBarIcon(state: state) }

    /// Indique si l'icône est affichée, selon le réglage « masquer quand désactivé ».
    public func isMenuBarIconVisible(hideWhenInactive: Bool) -> Bool {
        MenuBarVisibility.isIconVisible(
            state: state, hideWhenInactive: hideWhenInactive, activationFailed: activationFailed)
    }

    /// Minuteurs proposés dans « Activer pendant ».
    public var timerPresets: [TimerPreset] { TimerPreset.allCases }

    // MARK: - Actions

    /// « Activer » : session illimitée.
    public func turnOn() async {
        await start(.indefinite)
    }

    /// « Activer pendant » : session minutée, qui remplace la session en cours.
    public func turnOn(for preset: TimerPreset) async {
        await start(preset.mode)
    }

    /// « Désactiver ».
    public func turnOff() async {
        await session.stop(.user)
    }

    /// Applique une demande de la commande du Centre de contrôle : activer = session de la durée configurée dans
    /// la commande (illimitée par défaut), sauf si une session tourne déjà (la commande l'affichait alors activée).
    public func handle(_ request: ControlRequest) async {
        switch request {
        case .activate(let duration):
            if await !session.state.isActive {
                await start(duration.mode)
            }
        case .deactivate:
            await turnOff()
        }
    }

    /// À appeler avant de quitter : arrête la session avec ``StopReason/appTerminating``.
    ///
    /// L'état final est lu directement et appliqué ici, pour que la commande soit rechargée avant la fin du
    /// processus. On n'attend pas le flux d'états : une demande reçue au même moment pourrait faire durer cette attente
    /// sans fin et retarder la fermeture de session du Mac (KA-48).
    public func prepareForTermination() async {
        isTerminating = true
        stopObserving()
        await session.stop(.appTerminating)
        apply(await session.state)
    }

    #if DEBUG
        // MARK: - Menu développeur (jamais compilé en release, KA-28)

        /// Démarre une session de 10 secondes pour tester la fin de minuteur sans attendre.
        public func debugStartShortTimer() async {
            await start(.timed(.seconds(10)))
        }

        /// Arrête la session comme le ferait un garde-fou (batterie faible, verrouillage…), notifications comprises.
        public func debugSimulateStop(_ reason: StopReason) async {
            await session.stop(reason)
        }
    #endif

    private func start(_ mode: SessionMode) async {
        guard !isTerminating else { return }
        do {
            try await session.start(mode)
            activationFailed = false
        } catch {
            logger.error("Activation impossible : \(String(describing: error), privacy: .public)")
            activationFailed = true
        }
    }

    private func apply(_ newState: SessionState) {
        now = clock.now()
        guard newState != state else { return }
        state = newState
        controlReloader.reloadControl()
        updateRefresh()
    }

    /// Rafraîchit l'heure affichée seulement pendant une session minutée : elle ne sert qu'au temps restant, et une
    /// app au repos ne doit pas réveiller le processeur pour rien (KA-44).
    private func updateRefresh() {
        refreshTask?.cancel()
        refreshTask = nil
        guard state.activeSession?.endsAt != nil else { return }
        refreshTask = Task { [weak self, clock] in
            while !Task.isCancelled {
                let next = clock.now().addingTimeInterval(Self.refreshInterval.timeInterval)
                do { try await clock.sleep(until: next) } catch { return }
                self?.now = clock.now()
            }
        }
    }
}
