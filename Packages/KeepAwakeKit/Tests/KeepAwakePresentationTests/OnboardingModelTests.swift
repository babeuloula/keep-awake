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

    @Test("Rouverte après avoir désactivé le lancement à la connexion : la case est décochée et le reste")
    func reopenedKeepsDisabled() {
        store.save(UserSettings(onboardingDone: true))
        let model = OnboardingModel(store: store, loginItems: loginItems)
        #expect(!model.launchAtLogin)
        model.finish()
        #expect(loginItems.status == .disabled)
    }

    @Test("Rouverte, décocher la case désactive le lancement à la connexion")
    func reopenedDisables() {
        store.save(UserSettings(launchAtLogin: true, onboardingDone: true))
        loginItems.simulateSystemChange(to: .enabled)
        let model = OnboardingModel(store: store, loginItems: loginItems)
        #expect(model.launchAtLogin)
        model.launchAtLogin = false
        model.finish()
        #expect(loginItems.status == .disabled)
        #expect(!store.load().launchAtLogin)
    }

    @Test("Choix inchangé : le système n'est pas sollicité (une approbation en attente le reste)")
    func unchangedChoiceDoesNothing() {
        store.save(UserSettings(onboardingDone: true))
        loginItems.simulateSystemChange(to: .requiresApproval)
        let model = OnboardingModel(store: store, loginItems: loginItems)
        #expect(model.launchAtLogin)
        model.finish()
        #expect(loginItems.status == .requiresApproval)
    }

    @Test("Le même modèle reprend l'état du système à chaque affichage")
    func prepareReflectsSystem() {
        let model = OnboardingModel(store: store, loginItems: loginItems)
        model.finish()
        loginItems.simulateSystemChange(to: .disabled)
        model.prepare()
        #expect(!model.launchAtLogin)
        loginItems.simulateSystemChange(to: .enabled)
        model.prepare()
        #expect(model.launchAtLogin)
    }
}
