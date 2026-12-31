import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakePresentation

@MainActor
@Suite("SettingsModel")
struct SettingsModelTests {
    struct Refused: Error {}

    private let store = InMemorySettingsStore()
    private let loginItems = FakeLoginItemManager()
    private let notifier = FakeNotifier()

    private func makeModel(power: FakePowerSourceMonitor = .onAC()) -> SettingsModel {
        SettingsModel(store: store, loginItems: loginItems, powerSource: power, notifier: notifier)
    }

    @Test("Affiche les réglages enregistrés, valeurs par défaut au départ")
    func initialValues() {
        let model = makeModel()
        #expect(model.settings == .defaults)
        #expect(!model.launchAtLogin)
        #expect(model.isLowBatteryGuardAvailable)
    }

    @Test("Chaque modification est enregistrée")
    func changesArePersisted() async {
        let model = makeModel()
        await model.setLowBatteryGuardEnabled(false)
        await model.setLowBatteryThreshold(25)
        await model.setLockGuardEnabled(true)
        model.setNotificationsEnabled(false)
        #expect(
            store.load()
                == UserSettings(
                    lowBatteryGuardEnabled: false,
                    lowBatteryThreshold: 25,
                    lockGuardEnabled: true,
                    notificationsEnabled: false
                )
        )
    }

    @Test("Le seuil est borné à 5…50 %", arguments: [(1, 5), (50, 50), (80, 50)])
    func thresholdBounds(input: Int, expected: Int) async {
        let model = makeModel()
        await model.setLowBatteryThreshold(input)
        #expect(model.settings.lowBatteryThreshold == expected)
        #expect(store.load().lowBatteryThreshold == expected)
    }

    @Test("Mac sans batterie : garde-fou batterie indisponible")
    func noBattery() {
        #expect(!makeModel(power: .noBattery()).isLowBatteryGuardAvailable)
    }

    @Test("Lancement à la connexion : activé via le système et enregistré")
    func launchAtLogin() {
        let model = makeModel()
        model.setLaunchAtLogin(true)
        #expect(model.launchAtLogin)
        #expect(loginItems.status == .enabled)
        #expect(store.load().launchAtLogin)
    }

    @Test("Retrait fait dans Réglages Système : reflété à la réouverture")
    func systemRemovalIsReflected() {
        let model = makeModel()
        model.setLaunchAtLogin(true)
        loginItems.simulateSystemChange(to: .disabled)
        model.refresh()
        #expect(!model.launchAtLogin)
        #expect(!store.load().launchAtLogin)
    }

    @Test("En attente d'approbation : l'interrupteur reste activé")
    func requiresApproval() {
        loginItems.simulateSystemChange(to: .requiresApproval)
        let model = makeModel()
        #expect(model.launchAtLogin)
    }

    @Test("Refus du système : signalé, l'interrupteur reflète l'état réel")
    func loginItemRefused() {
        let refusing = FakeLoginItemManager(error: Refused())
        let model = SettingsModel(
            store: store, loginItems: refusing, powerSource: FakePowerSourceMonitor.onAC(), notifier: notifier)
        model.setLaunchAtLogin(true)
        #expect(model.loginItemChangeFailed)
        #expect(!model.launchAtLogin)
    }

    @Test("Activer un garde-fou demande l'autorisation de notifier, pas le désactiver")
    func guardEnablingRequestsAuthorization() async {
        let model = makeModel()
        await model.setLockGuardEnabled(false)
        #expect(notifier.authorizationRequestCount == 0)
        await model.setLockGuardEnabled(true)
        #expect(notifier.authorizationRequestCount == 1)

        model.setNotificationsEnabled(false)
        await model.setLowBatteryGuardEnabled(true)
        #expect(notifier.authorizationRequestCount == 1)
    }

    // MARK: - Effet immédiat sur la session en cours (KA-43)

    /// Modèle relié à une vraie session active surveillée par le garde-fou batterie, comme dans l'app.
    private func makeGuardedModel(power: FakePowerSourceMonitor) async throws -> (SettingsModel, KeepAwakeSession) {
        let session = KeepAwakeSession(sleepPreventer: FakeSleepPreventer(), clock: TestClock())
        let guardian = SessionGuardian(
            session: session, guards: [LowBatteryGuard(monitor: power, settingsStore: store)])
        let model = SettingsModel(
            store: store, loginItems: loginItems, powerSource: power, notifier: notifier,
            onLowBatteryGuardChanged: { await guardian.reevaluate() })
        try await session.start(.indefinite)
        return (model, session)
    }

    @Test("Monter le seuil au-dessus du niveau actuel coupe la session tout de suite")
    func raisingThresholdStopsSession() async throws {
        let (model, session) = try await makeGuardedModel(power: .init(.battery(level: 40)))
        await model.setLowBatteryThreshold(40)
        #expect(await session.state.isActive)
        await model.setLowBatteryThreshold(45)
        #expect(await session.state == .inactive(lastStopReason: .lowBattery))
    }

    @Test("Activer le garde-fou sous le seuil coupe la session tout de suite")
    func enablingGuardStopsSession() async throws {
        store.save(UserSettings(lowBatteryGuardEnabled: false))
        let (model, session) = try await makeGuardedModel(power: .init(.battery(level: 5)))
        await model.setLowBatteryThreshold(20)
        #expect(await session.state.isActive)
        await model.setLowBatteryGuardEnabled(true)
        #expect(await session.state == .inactive(lastStopReason: .lowBattery))
    }

    @Test(
        "Sur secteur ou sans batterie, régler le garde-fou ne coupe rien",
        arguments: [PowerSourceState.acPower(batteryLevel: 5), .noBattery]
    )
    func neverStopsOnAC(state: PowerSourceState) async throws {
        let (model, session) = try await makeGuardedModel(power: .init(state))
        await model.setLowBatteryGuardEnabled(true)
        await model.setLowBatteryThreshold(50)
        #expect(await session.state.isActive)
    }
}
