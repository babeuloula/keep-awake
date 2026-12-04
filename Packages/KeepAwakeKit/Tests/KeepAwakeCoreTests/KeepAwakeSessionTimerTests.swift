import Foundation
import KeepAwakeTestSupport
import Testing

@testable import KeepAwakeCore

@Suite("KeepAwakeSession — minuteur")
struct KeepAwakeSessionTimerTests {
    private let preventer = FakeSleepPreventer()
    private let clock = TestClock(now: Date(timeIntervalSinceReferenceDate: 1_000))

    private func makeSession() -> KeepAwakeSession {
        KeepAwakeSession(sleepPreventer: preventer, clock: clock)
    }

    @Test("L'échéance est calculée avec l'horloge injectée")
    func endsAtUsesClock() async throws {
        let session = makeSession()
        try await session.start(TimerPreset.fifteenMinutes.mode)
        #expect(await session.state.activeSession?.endsAt == clock.now().addingTimeInterval(900))
    }

    @Test("La session s'arrête exactement à l'échéance avec la raison timerExpired")
    func expiresExactly() async throws {
        let session = makeSession()
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()

        try await session.start(.timed(.seconds(1800)))
        _ = await updates.next()
        await clock.waitForSleepers()

        clock.advance(by: .seconds(1799))
        #expect(await session.state.isActive)
        #expect(await session.state.activeSession?.remainingMinutes(at: clock.now()) == 1)

        clock.advance(by: .seconds(1))
        #expect(await updates.next() == .inactive(lastStopReason: .timerExpired))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Arrêter la session annule le minuteur")
    func stopCancelsTimer() async throws {
        let session = makeSession()
        try await session.start(.timed(.seconds(60)))
        await clock.waitForSleepers()

        await session.stop(.user)
        await waitUntil { clock.pendingSleepersCount == 0 }

        clock.advance(by: .seconds(120))
        #expect(await session.state == .inactive(lastStopReason: .user))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Remplacer par un autre preset annule l'ancien minuteur")
    func replaceWithOtherPreset() async throws {
        let session = makeSession()
        var updates = await session.stateUpdates().makeAsyncIterator()
        _ = await updates.next()

        try await session.start(TimerPreset.fifteenMinutes.mode)
        _ = await updates.next()
        await clock.waitForSleepers()

        try await session.start(TimerPreset.thirtyMinutes.mode)
        _ = await updates.next()
        await waitUntil { clock.pendingSleepersCount == 1 }

        clock.advance(by: .seconds(900))
        #expect(await session.state.activeSession?.mode == TimerPreset.thirtyMinutes.mode)

        clock.advance(by: .seconds(900))
        #expect(await updates.next() == .inactive(lastStopReason: .timerExpired))
        #expect(preventer.calls == [.activate, .release])
    }

    @Test("Passer en illimité annule le minuteur")
    func replaceWithIndefinite() async throws {
        let session = makeSession()
        try await session.start(.timed(.seconds(60)))
        await clock.waitForSleepers()

        try await session.start(.indefinite)
        await waitUntil { clock.pendingSleepersCount == 0 }

        clock.advance(by: .seconds(3600))
        #expect(await session.state.activeSession?.mode == .indefinite)
    }

    /// Attend une condition rendue vraie par une tâche de fond (annulation du minuteur).
    private func waitUntil(_ condition: () -> Bool) async {
        while !condition() {
            await Task.yield()
        }
    }
}
