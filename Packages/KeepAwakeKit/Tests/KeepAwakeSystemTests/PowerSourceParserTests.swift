import KeepAwakeCore
import Testing

@testable import KeepAwakeSystem

@Suite("PowerSourceParser")
struct PowerSourceParserTests {
    private func battery(state: String, current: Int, max: Int = 100, present: Bool = true) -> [String: Any] {
        [
            "Type": "InternalBattery",
            "Is Present": present,
            "Power Source State": state,
            "Current Capacity": current,
            "Max Capacity": max,
            "Name": "InternalBattery-0",
        ]
    }

    private let ups: [String: Any] = [
        "Type": "UPS", "Power Source State": "Battery Power", "Current Capacity": 5, "Max Capacity": 100,
    ]

    @Test("MacBook sur secteur")
    func acPower() {
        #expect(PowerSourceParser.state(from: [battery(state: "AC Power", current: 80)]) == .acPower(batteryLevel: 80))
    }

    @Test("MacBook sur batterie")
    func onBattery() {
        #expect(PowerSourceParser.state(from: [battery(state: "Battery Power", current: 42)]) == .battery(level: 42))
    }

    @Test("Le niveau est un pourcentage de la capacité maximale, borné à 0…100")
    func levelIsPercentage() {
        #expect(
            PowerSourceParser.state(from: [battery(state: "Battery Power", current: 2500, max: 5000)])
                == .battery(level: 50))
        #expect(
            PowerSourceParser.state(from: [battery(state: "AC Power", current: 120)]) == .acPower(batteryLevel: 100))
    }

    @Test("Mac sans batterie : aucune source, ou seulement un onduleur")
    func noBattery() {
        #expect(PowerSourceParser.state(from: []) == .noBattery)
        #expect(PowerSourceParser.state(from: [ups]) == .noBattery)
    }

    @Test("Batterie absente ou capacité invalide : traité comme sans batterie")
    func invalidBattery() {
        #expect(PowerSourceParser.state(from: [battery(state: "AC Power", current: 50, present: false)]) == .noBattery)
        #expect(PowerSourceParser.state(from: [battery(state: "AC Power", current: 50, max: 0)]) == .noBattery)
    }

    @Test("Un onduleur ne masque pas la batterie interne")
    func upsAndBattery() {
        #expect(
            PowerSourceParser.state(from: [ups, battery(state: "Battery Power", current: 30)]) == .battery(level: 30))
    }

    @Test("Le moniteur réel lit un état sans planter")
    func realMonitorSmokeTest() {
        let monitor = IOKitPowerSourceMonitor()
        _ = monitor.currentState()
        _ = monitor.stateUpdates()
    }
}
