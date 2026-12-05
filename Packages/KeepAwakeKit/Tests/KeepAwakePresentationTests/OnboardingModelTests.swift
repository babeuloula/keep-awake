import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakePresentation

@MainActor
@Suite("OnboardingModel")
struct OnboardingModelTests {
    struct Refused: Error {}

    private let store = InMemorySettingsStore()
    private let loginItems = FakeLoginItemManager()

    @Test("Affichée au premier lancement, plus ensuite")
    func shownOnce() {
        let model = OnboardingModel(store: store, loginItems: loginItems)
        #expect(model.shouldShowAtLaunch)
        model.finish()
        #expect(!model.shouldShowAtLaunch)
        #expect(!OnboardingModel(store: store, loginItems: loginItems).shouldShowAtLaunch)
    }

    @Test("Le lancement à la connexion est proposé activé et appliqué")
    func enablesLoginItem() {
        let model = OnboardingModel(store: store, loginItems: loginItems)
        #expect(model.launchAtLogin)
        model.finish()
        #expect(loginItems.status == .enabled)
        #expect(store.load().launchAtLogin)
    }

    @Test("Refuser le lancement à la connexion le laisse désactivé")
    func declinesLoginItem() {
        let model = OnboardingModel(store: store, loginItems: loginItems)
        model.launchAtLogin = false
        model.finish()
        #expect(loginItems.status == .disabled)
        #expect(!store.load().launchAtLogin)
        #expect(store.load().onboardingDone)
    }

    @Test("Un refus du système n'empêche pas de terminer")
    func refusalDoesNotBlock() {
        let model = OnboardingModel(store: store, loginItems: FakeLoginItemManager(error: Refused()))
        model.finish()
        #expect(store.load().onboardingDone)
        #expect(!store.load().launchAtLogin)
    }

    @Test("Les réglages modifiés ailleurs sont conservés")
    func keepsOtherSettings() {
        store.save(UserSettings(lowBatteryThreshold: 35, lockGuardEnabled: true))
        OnboardingModel(store: store, loginItems: loginItems).finish()
        #expect(store.load().lowBatteryThreshold == 35)
        #expect(store.load().lockGuardEnabled)
    }
}
