import Foundation
import Testing

@testable import KeepAwakeSystem

@Suite("SystemWallClock")
struct SystemWallClockTests {
    private let clock = SystemWallClock()

    @Test("Attendre une échéance proche rend la main après celle-ci")
    func sleepUntilDeadline() async throws {
        let deadline = clock.now().addingTimeInterval(0.05)
        try await clock.sleep(until: deadline)
        #expect(clock.now() >= deadline)
    }

    @Test("Une échéance passée rend la main tout de suite")
    func pastDeadline() async throws {
        try await clock.sleep(until: clock.now().addingTimeInterval(-10))
    }

    @Test("L'attente respecte l'annulation")
    func cancellation() async {
        let task = Task { try await clock.sleep(until: clock.now().addingTimeInterval(60)) }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }
}
