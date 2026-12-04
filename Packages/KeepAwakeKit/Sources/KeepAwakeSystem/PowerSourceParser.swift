import KeepAwakeCore

/// Traduit les descriptions de sources d'alimentation d'IOKit (`IOPSGetPowerSourceDescription`) en
/// ``PowerSourceState``. Séparé du moniteur pour être testé avec des dictionnaires figés.
enum PowerSourceParser {
    /// Clés et valeurs d'`IOPSKeys.h` (macros `CFSTR`, non importées en Swift).
    enum Key {
        static let type = "Type"
        static let isPresent = "Is Present"
        static let powerSourceState = "Power Source State"
        static let currentCapacity = "Current Capacity"
        static let maxCapacity = "Max Capacity"
    }

    enum Value {
        static let internalBattery = "InternalBattery"
        static let acPower = "AC Power"
        static let batteryPower = "Battery Power"
    }

    /// État de l'alimentation à partir des descriptions de toutes les sources.
    ///
    /// Seule la batterie interne compte : un onduleur (UPS) n'est pas une batterie de Mac portable.
    static func state(from descriptions: [[String: Any]]) -> PowerSourceState {
        guard
            let battery = descriptions.first(where: {
                $0[Key.type] as? String == Value.internalBattery && ($0[Key.isPresent] as? Bool ?? true)
            }),
            let current = battery[Key.currentCapacity] as? Int,
            let maximum = battery[Key.maxCapacity] as? Int,
            maximum > 0
        else {
            return .noBattery
        }
        let level = min(100, max(0, Int((Double(current) * 100 / Double(maximum)).rounded())))
        if battery[Key.powerSourceState] as? String == Value.batteryPower {
            return .battery(level: level)
        }
        return .acPower(batteryLevel: level)
    }
}
