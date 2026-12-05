import Foundation
import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakePresentation

/// La commande du Centre de contrôle doit être rechargée à chaque transition de la session, quelle qu'en soit
/// l'origine, pour refléter l'état réel (KA-21).
@MainActor
@Suite("Rechargement de la commande")
struct ControlReloadTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock(now: Date(timeIntervalSinceReferenceDate: 50_000))
    private let reloader = FakeControlReloader()
    private let session: KeepAwakeSession
    private let model: AppModel

    init() {
        session = KeepAwakeSession(sleepPreventer: preventer, clock: clock)
        model = AppModel(session: session, clock: clock, controlReloader: reloader)
    }

    private func waitForReloads(_ count: Int) async {
        while reloader.reloadCount < count {
            await Task.yield()
        }
    }

    @Test("Session minutée lancée depuis le menu : la commande est rechargée (elle lit « on »)")
    func timedSessionFromMenu() async {
        await model.start()
        await model.turnOn(for: .fifteenMinutes)
        await waitForReloads(1)
        #expect(reloader.reloadCount == 1)
        #expect(preventer.isActive)
    }

    @Test("Échéance du minuteur : rechargée à l'arrêt")
    func timerExpiry() async {
        await model.start()
        await model.turnOn(for: .fifteenMinutes)
        await waitForReloads(1)
        await clock.waitForSleepers(count: 2)
        clock.advance(by: .seconds(15 * 60))
        await waitForReloads(2)
        #expect(model.state == .inactive(lastStopReason: .timerExpired))
    }

    @Test("Arrêt par un garde-fou : rechargée", arguments: [StopReason.lowBattery, .sessionLocked])
    func guardStop(reason: StopReason) async throws {
        await model.start()
        try await session.start(.indefinite)
        await waitForReloads(1)
        await session.stop(reason)
        await waitForReloads(2)
        #expect(model.state == .inactive(lastStopReason: reason))
    }

    @Test("Remplacer la session (illimité → minuté) recharge aussi")
    func replacement() async {
        await model.start()
        await model.turnOn()
        await waitForReloads(1)
        await model.turnOn(for: .oneHour)
        await waitForReloads(2)
        #expect(reloader.reloadCount == 2)
    }

    @Test("Fermeture de l'app : rechargée pour repasser à « off »")
    func termination() async {
        await model.start()
        await model.turnOn()
        await waitForReloads(1)
        await model.prepareForTermination()
        #expect(reloader.reloadCount == 2)
        #expect(!preventer.isActive)
    }

    @Test("Activation simultanée depuis le menu et la commande : une seule session, un seul blocage")
    func simultaneousActivation() async {
        await model.start()
        async let fromMenu: Void = model.turnOn()
        async let fromControl: Void = model.handle(.activate(.indefinite))
        _ = await (fromMenu, fromControl)
        #expect(await session.state.activeSession?.mode == .indefinite)
        #expect(preventer.calls == [.activate])
    }
}
