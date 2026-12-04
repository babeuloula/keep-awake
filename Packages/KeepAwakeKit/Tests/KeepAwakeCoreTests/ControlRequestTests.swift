import Foundation
import Testing

@testable import KeepAwakeCore

@Suite("ControlRequest")
struct ControlRequestTests {
    @Test(
        "La valeur de la commande donne la bonne demande",
        arguments: [(true, ControlRequest.activate), (false, .deactivate)])
    func initFromToggleValue(isOn: Bool, expected: ControlRequest) {
        #expect(ControlRequest(isOn: isOn) == expected)
    }

    @Test("Chaque demande a un nom de notification distinct, préfixé par l'identifiant de l'app")
    func notificationNames() {
        let names = ControlRequest.allCases.map(\.notificationName)
        #expect(Set(names).count == ControlRequest.allCases.count)
        #expect(names.allSatisfy { $0.hasPrefix(AppIdentifiers.appBundle + ".request.") })
    }
}

@Suite("ControlRequest — URL")
struct ControlRequestURLTests {
    @Test("Chaque demande fait l'aller-retour par son URL", arguments: ControlRequest.allCases)
    func roundTrip(request: ControlRequest) throws {
        let url = try #require(request.url)
        #expect(url.absoluteString == "keepawake://\(request.rawValue)")
        #expect(ControlRequest(url: url) == request)
    }

    @Test(
        "Une URL d'un autre schéma ou inconnue est ignorée",
        arguments: ["https://activate", "keepawake://reboot", "keepawake:"])
    func invalidURL(string: String) throws {
        let url = try #require(URL(string: string))
        #expect(ControlRequest(url: url) == nil)
    }
}
