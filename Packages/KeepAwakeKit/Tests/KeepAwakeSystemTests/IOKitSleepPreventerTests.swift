import Foundation
import KeepAwakeCore
import Testing

@testable import KeepAwakeSystem

/// Tests d'intégration contre le vrai gestionnaire d'énergie : ils posent de vraies assertions,
/// relâchées à la fin de chaque test.
@Suite("IOKitSleepPreventer", .serialized)
struct IOKitSleepPreventerTests {
    private let inspector = IOKitAssertionInspector()

    private func uniqueName() -> String {
        "KeepAwakeTests-\(UUID().uuidString)"
    }

    @Test("Activer pose les deux assertions, relâcher les retire")
    func activateThenRelease() throws {
        let name = uniqueName()
        let preventer = IOKitSleepPreventer(name: name)

        try preventer.activate()
        #expect(preventer.isActive)
        for type in IOKitSleepPreventer.assertionTypes {
            #expect(inspector.hasAssertion(named: name, ofAnyType: [type]) == true)
        }

        preventer.release()
        #expect(!preventer.isActive)
        #expect(inspector.hasAssertion(named: name) == false)
    }

    @Test("Les assertions portent la raison donnée, localisée par défaut")
    func reason() throws {
        let name = uniqueName()
        let preventer = IOKitSleepPreventer(name: name, reason: "Test reason")
        defer { preventer.release() }
        try preventer.activate()
        #expect(inspector.humanReadableReason(ofAssertionNamed: name) == "Test reason")
        #expect(!IOKitSleepPreventer.defaultReason.isEmpty)
    }

    @Test("Activer deux fois ne pose qu'une paire d'assertions")
    func activateIsIdempotent() throws {
        let name = uniqueName()
        let preventer = IOKitSleepPreventer(name: name)
        defer { preventer.release() }

        try preventer.activate()
        try preventer.activate()

        #expect(assertionCount(named: name) == IOKitSleepPreventer.assertionTypes.count)
    }

    @Test("Relâcher sans avoir activé est sans effet")
    func releaseWithoutActivate() {
        let preventer = IOKitSleepPreventer(name: uniqueName())
        preventer.release()
        #expect(!preventer.isActive)
    }

    @Test("Les assertions disparaissent quand le bloqueur est libéré")
    func releasedOnDeinit() throws {
        let name = uniqueName()
        do {
            let preventer = IOKitSleepPreventer(name: name)
            try preventer.activate()
            #expect(inspector.hasAssertion(named: name) == true)
        }
        #expect(inspector.hasAssertion(named: name) == false)
    }

    @Test("Seules les assertions des processus donnés comptent (KA-46)")
    func onlyGivenProcesses() throws {
        let name = uniqueName()
        let preventer = IOKitSleepPreventer(name: name)
        defer { preventer.release() }
        try preventer.activate()

        #expect(inspector.hasAssertion(named: name, inProcesses: [getpid()]) == true)
        #expect(inspector.hasAssertion(named: name, inProcesses: [1]) == false)
        #expect(inspector.hasAssertion(named: name, inProcesses: []) == false)
    }

    private func assertionCount(named name: String) -> Int {
        IOKitSleepPreventer.assertionTypes.filter { inspector.hasAssertion(named: name, ofAnyType: [$0]) == true }.count
    }
}
