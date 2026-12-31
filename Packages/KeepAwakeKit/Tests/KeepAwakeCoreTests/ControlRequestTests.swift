import Foundation
import Testing

@testable import KeepAwakeCore

@Suite("ControlRequest")
struct ControlRequestTests {
    @Test("La valeur de la commande donne la bonne demande")
    func initFromToggleValue() {
        #expect(ControlRequest(isOn: true) == .activate(.indefinite))
        #expect(ControlRequest(isOn: true, duration: .oneHour) == .activate(.oneHour))
        #expect(ControlRequest(isOn: false, duration: .oneHour) == .deactivate)
    }

    @Test("Chaque demande a un nom de notification distinct, préfixé par l'identifiant de l'app")
    func notificationNames() {
        let names = ControlRequest.allCases.map { $0.notificationName(userID: 501) }
        #expect(ControlRequest.allCases.count == ControlDuration.allCases.count + 1)
        #expect(Set(names).count == ControlRequest.allCases.count)
        #expect(names.allSatisfy { $0.hasPrefix(AppIdentifiers.appBundle + ".request.") })
        #expect(
            ControlRequest.activate(.indefinite).notificationName(userID: 501)
                == "fr.babeuloula.keepawake.request.501.activate")
        #expect(
            ControlRequest.activate(.twoHours).notificationName(userID: 501)
                == "fr.babeuloula.keepawake.request.501.activate.2h")
    }

    @Test("Deux utilisateurs n'ont aucun nom de notification en commun (KA-46)")
    func notificationNamesPerUser() {
        let alice = Set(ControlRequest.allCases.map { $0.notificationName(userID: 501) })
        let bob = Set(ControlRequest.allCases.map { $0.notificationName(userID: 502) })
        #expect(alice.isDisjoint(with: bob))
    }

    @Test("Chaque durée correspond au minuteur du menu, illimité par défaut")
    func durations() {
        #expect(ControlDuration.indefinite.mode == .indefinite)
        #expect(ControlDuration.allCases.compactMap(\.preset) == TimerPreset.allCases)
        #expect(ControlDuration.thirtyMinutes.mode == TimerPreset.thirtyMinutes.mode)
    }
}

@Suite("ControlRequest — URL")
struct ControlRequestURLTests {
    @Test("Chaque demande fait l'aller-retour par son URL", arguments: ControlRequest.allCases)
    func roundTrip(request: ControlRequest) throws {
        let url = try #require(request.url)
        #expect(ControlRequest(url: url) == request)
    }

    @Test("Forme des URL")
    func urlFormat() {
        #expect(ControlRequest.activate(.indefinite).url?.absoluteString == "keepawake://activate")
        #expect(ControlRequest.activate(.oneHour).url?.absoluteString == "keepawake://activate?duration=1h")
        #expect(ControlRequest.deactivate.url?.absoluteString == "keepawake://deactivate")
    }

    @Test(
        "Une URL d'un autre schéma, inconnue ou avec une durée invalide est ignorée",
        arguments: ["https://activate", "keepawake://reboot", "keepawake:", "keepawake://activate?duration=3h"]
    )
    func invalidURL(string: String) throws {
        let url = try #require(URL(string: string))
        #expect(ControlRequest(url: url) == nil)
    }
}
