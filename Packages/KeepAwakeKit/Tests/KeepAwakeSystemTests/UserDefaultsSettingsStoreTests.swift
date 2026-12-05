import Foundation
import KeepAwakeCore
import Testing

@testable import KeepAwakeSystem

@Suite("UserDefaultsSettingsStore")
struct UserDefaultsSettingsStoreTests {
    private func makeStore() throws -> (UserDefaultsSettingsStore, UserDefaults) {
        let suite = "fr.babeuloula.keepawake.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        return (UserDefaultsSettingsStore(defaults: defaults), defaults)
    }

    @Test("Sans réglage enregistré : valeurs par défaut")
    func defaultsWhenEmpty() throws {
        let (store, _) = try makeStore()
        #expect(store.load() == .defaults)
    }

    @Test("Les réglages enregistrés sont relus à l'identique")
    func roundTrip() throws {
        let (store, _) = try makeStore()
        let settings = UserSettings(
            launchAtLogin: true,
            lowBatteryGuardEnabled: false,
            lowBatteryThreshold: 25,
            lockGuardEnabled: true,
            notificationsEnabled: false,
            onboardingDone: true,
            hideMenuBarIconWhenInactive: false
        )
        store.save(settings)
        #expect(store.load() == settings)
    }

    @Test("Un seuil hors bornes enregistré à la main est ramené dans 5…50")
    func clampsStoredThreshold() throws {
        let (store, defaults) = try makeStore()
        defaults.set(99, forKey: "lowBatteryThreshold")
        #expect(store.load().lowBatteryThreshold == 50)
    }
}
