import Foundation
import KeepAwakeCore
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakePresentation

@MainActor
@Suite("AppModel")
struct AppModelTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock(now: Date(timeIntervalSinceReferenceDate: 10_000))
    private let session: KeepAwakeSession
    private let model: AppModel
    private let reloader = FakeControlReloader()

    init() {
        session = KeepAwakeSession(sleepPreventer: preventer, clock: clock)
        model = AppModel(session: session, clock: clock, controlReloader: reloader)
    }

    /// Attend que le modèle ait reçu l'état courant de la session.
    private func settle() async {
        let expected = await session.state
        while model.state != expected {
            await Task.yield()
        }
    }

    @Test("Veille normale : tasse vide et libellé « Veille normale »")
    func initialPresentation() async {
        await model.start()
        #expect(model.status == .normalSleep)
        #expect(model.icon == .inactive)
        #expect(model.icon.systemImageName == "cup.and.saucer")
        #expect(!model.isActive)
    }

    @Test("Activer démarre une session illimitée : tasse pleine, « Éveillé — illimité »")
    func turnOn() async {
        await model.start()
        await model.turnOn()
        await settle()
        #expect(await session.state.activeSession?.mode == .indefinite)
        #expect(model.status == .awakeIndefinitely)
        #expect(model.icon == .active)
        #expect(model.icon.systemImageName == "cup.and.saucer.fill")
    }

    @Test("Désactiver arrête la session avec la raison user")
    func turnOff() async {
        await model.start()
        await model.turnOn()
        await model.turnOff()
        await settle()
        #expect(await session.state == .inactive(lastStopReason: .user))
        #expect(model.status == .normalSleep)
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Activer pendant 30 min affiche le temps restant, arrondi à la minute")
    func timedPreset() async {
        await model.start()
        await model.turnOn(for: .thirtyMinutes)
        await settle()
        #expect(model.status == .awakeRemaining(minutes: 30))
        #expect(MenuStatus(state: model.state, now: clock.now().addingTimeInterval(61)) == .awakeRemaining(minutes: 29))
    }

    @Test("L'heure affichée est rafraîchie périodiquement")
    func refresh() async {
        await model.start()
        await model.turnOn(for: .fifteenMinutes)
        await settle()
        await clock.waitForSleepers(count: 2)  // rafraîchissement + minuteur de session

        clock.advance(by: .seconds(5 * 60))
        while model.status != .awakeRemaining(minutes: 10) {
            await Task.yield()
        }
        #expect(model.status == .awakeRemaining(minutes: 10))
    }

    @Test("Choisir un preset pendant une session la remplace")
    func replacePreset() async {
        await model.start()
        await model.turnOn()
        await model.turnOn(for: .oneHour)
        await settle()
        #expect(await session.state.activeSession?.mode == TimerPreset.oneHour.mode)
        #expect(model.status == .awakeRemaining(minutes: 60))
        #expect(preventer.calls == [.activate])
    }

    @Test("Les presets proposés sont ceux de la spec")
    func presets() {
        #expect(model.timerPresets == TimerPreset.allCases)
    }

    @Test("Quitter arrête la session avec la raison appTerminating")
    func quit() async {
        await model.start()
        await model.turnOn()
        await model.prepareForTermination()
        #expect(await session.state == .inactive(lastStopReason: .appTerminating))
        #expect(model.state == .inactive(lastStopReason: .appTerminating))
        #expect(!preventer.isActive)
    }

    @Test("Une demande reçue pendant la fermeture est ignorée (KA-48)")
    func requestsIgnoredWhileTerminating() async {
        await model.start()
        await model.turnOn()
        await model.prepareForTermination()
        await model.handle(.activate(.indefinite))
        await model.turnOn(for: .oneHour)
        #expect(await session.state == .inactive(lastStopReason: .appTerminating))
        #expect(!preventer.isActive)
    }

    @Test("Une session relancée pendant la fermeture ne la bloque pas (KA-48)", .timeLimit(.minutes(1)))
    func terminationNeverHangs() async {
        await model.start()
        await model.turnOn()
        await settle()
        // Relance la session dès son arrêt, sans passer par le modèle : l'état attendu n'est jamais stable.
        let states = await session.stateUpdates()
        let restarter = Task { [session] in
            for await state in states where !state.isActive {
                try? await session.start(.indefinite)
            }
        }
        await model.prepareForTermination()
        restarter.cancel()
    }

    @Test("Un refus d'IOKit est signalé et laisse la veille normale")
    func activationFailure() async {
        struct Refused: Error {}
        await model.start()
        preventer.failNextActivation(with: Refused())
        await model.turnOn()
        #expect(model.activationFailed)
        #expect(model.status == .normalSleep)
        await model.turnOn()
        #expect(!model.activationFailed)
    }

    @Test("Échec depuis la commande : icône visible, masquée à nouveau après une activation réussie puis un arrêt")
    func iconVisibilityAroundFailure() async {
        struct Refused: Error {}
        await model.start()
        #expect(!model.isMenuBarIconVisible(hideWhenInactive: true))

        preventer.failNextActivation(with: Refused())
        await model.handle(.activate(.indefinite))
        #expect(model.isMenuBarIconVisible(hideWhenInactive: true))

        await model.handle(.activate(.indefinite))
        await settle()
        await model.turnOff()
        await settle()
        #expect(!model.isMenuBarIconVisible(hideWhenInactive: true))
    }

    @Test("Chaque changement d'état recharge la commande")
    func reloadOnStateChange() async {
        await model.start()
        await model.turnOn()
        await settle()
        #expect(reloader.reloadCount == 1)
        await model.turnOff()
        await settle()
        #expect(reloader.reloadCount == 2)
    }

    @Test("Demande d'une commande configurée sur 1 h : session minutée d'une heure")
    func controlRequestWithDuration() async {
        await model.start()
        await model.handle(.activate(.oneHour))
        #expect(await session.state.activeSession?.mode == TimerPreset.oneHour.mode)
    }

    @Test("Demandes de la commande : activer = illimité, sans remplacer une session minutée")
    func controlRequests() async {
        await model.start()
        await model.handle(.activate(.indefinite))
        #expect(await session.state.activeSession?.mode == .indefinite)

        await model.turnOn(for: .twoHours)
        await model.handle(.activate(.indefinite))
        #expect(await session.state.activeSession?.mode == TimerPreset.twoHours.mode)

        await model.handle(.deactivate)
        #expect(await session.state == .inactive(lastStopReason: .user))
    }

    // MARK: - Rafraîchissement de l'heure affichée (KA-44)

    /// Laisse aux tâches de fond le temps de se mettre en attente sur l'horloge.
    private func letBackgroundTasksRun() async {
        for _ in 0..<200 { await Task.yield() }
    }

    @Test("Au repos, aucune tâche n'attend sur l'horloge")
    func noRefreshWhenIdle() async {
        await model.start()
        await letBackgroundTasksRun()
        #expect(clock.pendingSleepersCount == 0)
    }

    @Test("Session illimitée : aucune tâche n'attend sur l'horloge")
    func noRefreshWhenIndefinite() async {
        await model.start()
        await model.turnOn()
        await settle()
        await letBackgroundTasksRun()
        #expect(clock.pendingSleepersCount == 0)
    }

    @Test("Le rafraîchissement s'arrête avec la session minutée")
    func refreshStopsWithTimedSession() async {
        await model.start()
        await model.turnOn(for: .fifteenMinutes)
        await clock.waitForSleepers(count: 2)  // rafraîchissement + minuteur de session
        await model.turnOff()
        await settle()
        await letBackgroundTasksRun()
        #expect(clock.pendingSleepersCount == 0)
    }

    @Test("Remplacer un minuteur par un autre ne cumule pas les rafraîchissements")
    func singleRefreshAfterReplacement() async {
        await model.start()
        await model.turnOn(for: .fifteenMinutes)
        await clock.waitForSleepers(count: 2)
        await model.turnOn(for: .oneHour)
        await settle()
        await letBackgroundTasksRun()
        #expect(clock.pendingSleepersCount == 2)
        clock.advance(by: .seconds(20 * 60))
        while model.status != .awakeRemaining(minutes: 40) {
            await Task.yield()
        }
    }
}
