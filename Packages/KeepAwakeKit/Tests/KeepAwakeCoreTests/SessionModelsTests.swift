import Foundation
import Testing

@testable import KeepAwakeCore

@Suite("Modèles de session")
struct SessionModelsTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test("Les presets valent 15 min, 30 min, 1 h, 2 h et 4 h, dans cet ordre")
    func presetDurations() {
        #expect(
            TimerPreset.allCases.map(\.duration) == [
                .seconds(900), .seconds(1800), .seconds(3600), .seconds(7200), .seconds(14400),
            ])
        #expect(TimerPreset.oneHour.mode == .timed(.seconds(3600)))
    }

    @Test("Une session illimitée n'a ni échéance ni temps restant")
    func indefiniteSession() {
        let session = ActiveSession(mode: .indefinite, startedAt: start)
        #expect(SessionMode.indefinite.duration == nil)
        #expect(session.endsAt == nil)
        #expect(session.remaining(at: start) == nil)
        #expect(session.remainingMinutes(at: start) == nil)
    }

    @Test("L'échéance d'une session minutée est déduite du mode")
    func timedSessionEnd() {
        let session = ActiveSession(mode: .timed(.seconds(1800)), startedAt: start)
        #expect(session.endsAt == start.addingTimeInterval(1800))
        #expect(session.remaining(at: start.addingTimeInterval(600)) == .seconds(1200))
    }

    @Test(
        "Le temps restant affiché est arrondi à la minute supérieure",
        arguments: [(0.0, 30), (1.0, 30), (59.0, 30), (60.0, 29), (1799.0, 1), (1800.0, 0), (5000.0, 0)]
    )
    func remainingMinutes(elapsed: TimeInterval, expected: Int) {
        let session = ActiveSession(mode: .timed(.seconds(1800)), startedAt: start)
        #expect(session.remainingMinutes(at: start.addingTimeInterval(elapsed)) == expected)
    }

    @Test("Seuls les arrêts non déclenchés par l'utilisateur sont notifiés")
    func notifiableReasons() {
        #expect(StopReason.allCases.filter(\.isNotifiable) == [.timerExpired, .lowBattery, .sessionLocked])
    }

    @Test("L'état expose la session active")
    func stateAccessors() {
        let session = ActiveSession(mode: .indefinite, startedAt: start)
        #expect(SessionState.initial == .inactive(lastStopReason: nil))
        #expect(!SessionState.initial.isActive)
        #expect(SessionState.initial.activeSession == nil)
        #expect(SessionState.active(session).isActive)
        #expect(SessionState.active(session).activeSession == session)
    }

    @Test("Durée convertie en secondes Foundation")
    func durationTimeInterval() {
        #expect(Duration.milliseconds(1500).timeInterval == 1.5)
    }
}

@Suite("UserSettings")
struct UserSettingsTests {
    @Test("Valeurs par défaut de la spec §6 et des décisions §16")
    func defaults() {
        let settings = UserSettings.defaults
        #expect(settings.launchAtLogin == false)
        #expect(settings.lowBatteryGuardEnabled == true)
        #expect(settings.lowBatteryThreshold == 10)
        #expect(settings.lockGuardEnabled == false)
        #expect(settings.notificationsEnabled == true)
        #expect(settings.onboardingDone == false)
        #expect(settings.hideMenuBarIconWhenInactive == true)
    }

    @Test("Le seuil batterie est borné entre 5 et 50 %", arguments: [(0, 5), (5, 5), (27, 27), (50, 50), (90, 50)])
    func thresholdIsClamped(input: Int, expected: Int) {
        #expect(UserSettings(lowBatteryThreshold: input).lowBatteryThreshold == expected)
        var settings = UserSettings.defaults
        settings.lowBatteryThreshold = input
        #expect(settings.lowBatteryThreshold == expected)
    }
}
