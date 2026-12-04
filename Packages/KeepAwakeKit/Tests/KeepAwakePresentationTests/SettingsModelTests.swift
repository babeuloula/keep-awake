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
        model.setLowBatteryThreshold(25)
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
    func thresholdBounds(input: Int, expected: Int) {
        let model = makeModel()
        model.setLowBatteryThreshold(input)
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
}
