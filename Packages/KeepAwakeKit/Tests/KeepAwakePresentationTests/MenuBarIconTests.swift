import Foundation
import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakePresentation

@Suite("Icône de la barre des menus")
struct MenuBarIconTests {
    private let session = ActiveSession(mode: .indefinite, startedAt: Date(timeIntervalSinceReferenceDate: 0))

    @Test(
        "Visible pendant une session, masquée sinon si le réglage le demande",
        arguments: [(true, true, true), (true, false, true), (false, true, false), (false, false, true)]
    )
    func visibility(active: Bool, hideWhenInactive: Bool, expected: Bool) {
        let state: SessionState = active ? .active(session) : .initial
        #expect(
            MenuBarVisibility.isIconVisible(state: state, hideWhenInactive: hideWhenInactive, activationFailed: false)
                == expected)
    }

    @Test("Après un échec d'activation, l'icône reste visible pour montrer le message (KA-47)")
    func visibleAfterFailure() {
        #expect(MenuBarVisibility.isIconVisible(state: .initial, hideWhenInactive: true, activationFailed: true))
    }

    @Test("Temps restant à côté de l'icône seulement pendant une session minutée")
    func remainingNextToIcon() {
        #expect(MenuStatus.awakeRemaining(minutes: 42).menuBarRemaining == .seconds(42 * 60))
        #expect(MenuStatus.awakeRemaining(minutes: 65).menuBarRemaining == .seconds(65 * 60))
        #expect(MenuStatus.awakeIndefinitely.menuBarRemaining == nil)
        #expect(MenuStatus.normalSleep.menuBarRemaining == nil)
    }

    @MainActor
    @Test("Le réglage est enregistré et activé par défaut")
    func setting() {
        let store = InMemorySettingsStore()
        let model = SettingsModel(
            store: store,
            loginItems: FakeLoginItemManager(),
            powerSource: FakePowerSourceMonitor.onAC(),
            notifier: FakeNotifier()
        )
        #expect(model.settings.hideMenuBarIconWhenInactive)
        model.setHideMenuBarIconWhenInactive(false)
        #expect(!store.load().hideMenuBarIconWhenInactive)
    }
}
