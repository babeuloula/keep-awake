import AppIntents
import KeepAwakeCore
import SwiftUI
import WidgetKit

/// Commande « Rester éveillé » du Centre de contrôle.
///
/// Squelette : la valeur et l'intent seront branchés sur l'app agent par le ticket de faisabilité.
struct KeepAwakeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: AppIdentifiers.controlKind) {
            ControlWidgetToggle(isOn: false, action: SetKeepAwakeIntent()) {
                Label("Stay Awake", systemImage: "cup.and.saucer")
            } valueLabel: { isOn in
                Label(isOn ? "On" : "Off", systemImage: isOn ? "cup.and.saucer.fill" : "cup.and.saucer")
            }
        }
        .displayName("Stay Awake")
        .description("Prevents your Mac and display from sleeping.")
    }
}

/// Demande d'activation ou de désactivation venant de la commande.
struct SetKeepAwakeIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Stay Awake"

    @Parameter(title: "Enabled")
    var value: Bool

    func perform() async throws -> some IntentResult {
        .result()
    }
}
