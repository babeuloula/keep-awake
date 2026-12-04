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
