import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("KeepAwakeSession — transitions")
struct KeepAwakeSessionTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock(now: Date(timeIntervalSinceReferenceDate: 1_000))
    private var session: KeepAwakeSession { KeepAwakeSession(sleepPreventer: preventer, clock: clock) }

    struct Refused: Error {}

    @Test("La session démarre inactive, sans appel au bloqueur")
    func initialState() async {
        let session = session
        #expect(await session.state == .initial)
        #expect(preventer.calls.isEmpty)
    }

    @Test("Démarrer active le blocage et enregistre le mode et l'heure de début")
    func start() async throws {
        let session = session
        try await session.start(.indefinite)
        #expect(await session.state == .active(ActiveSession(mode: .indefinite, startedAt: clock.now())))
        #expect(preventer.calls == [.activate])
        #expect(preventer.isActive)
    }

    @Test("Arrêter relâche le blocage et mémorise la raison")
    func stop() async throws {
        let session = session
        try await session.start(.indefinite)
        await session.stop(.user)
        #expect(await session.state == .inactive(lastStopReason: .user))
        #expect(preventer.calls == [.activate, .release])
        #expect(!preventer.isActive)
    }

    @Test("Redémarrer remplace la session sans réactiver le blocage")
    func replace() async throws {
        let session = session
        try await session.start(.indefinite)
        clock.advance(by: .seconds(10))
        try await session.start(.timed(.seconds(900)))
        #expect(await session.state.activeSession == ActiveSession(mode: .timed(.seconds(900)), startedAt: clock.now()))
        #expect(preventer.calls == [.activate])
    }

    @Test("Arrêter une session inactive est sans effet")
    func stopWhenInactive() async throws {
        let session = session
        await session.stop(.user)
        try await session.start(.indefinite)
        await session.stop(.lowBattery)
        await session.stop(.user)
        #expect(await session.state == .inactive(lastStopReason: .lowBattery))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Un cycle complet après un arrêt réactive le blocage")
    func restartAfterStop() async throws {
        let session = session
        try await session.start(.indefinite)
        await session.stop(.user)
        try await session.start(.indefinite)
        #expect(preventer.calls == [.activate, .release, .activate])
    }

    @Test("Si le blocage échoue, la session reste inactive")
    func activationFailure() async {
        let session = session
        preventer.failNextActivation(with: Refused())
        await #expect(throws: Refused.self) { try await session.start(.indefinite) }
        #expect(await session.state == .initial)
    }

    @Test("Le flux émet l'état courant puis chaque changement")
    func stateStream() async throws {
        let session = session
        var updates = await session.stateUpdates().makeAsyncIterator()
        #expect(await updates.next() == .initial)

        try await session.start(.indefinite)
        #expect(await updates.next()?.isActive == true)

        await session.stop(.user)
        #expect(await updates.next() == .inactive(lastStopReason: .user))
    }

    @Test("Plusieurs abonnés reçoivent les mêmes états")
    func multipleSubscribers() async throws {
        let session = session
        var first = await session.stateUpdates().makeAsyncIterator()
        var second = await session.stateUpdates().makeAsyncIterator()
        try await session.start(.indefinite)
        _ = await first.next()
        _ = await second.next()
        #expect(await first.next()?.isActive == true)
        #expect(await second.next()?.isActive == true)
    }
}
