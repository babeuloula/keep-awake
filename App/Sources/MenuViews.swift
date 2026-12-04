import KeepAwakeCore
import KeepAwakePresentation
import SwiftUI

/// Icône de la barre des menus : tasse vide ou pleine, avec un libellé VoiceOver.
struct MenuBarLabel: View {
    let model: AppModel

    var body: some View {
        Image(systemName: model.icon.systemImageName)
            .accessibilityLabel(model.isActive ? Text("KeepAwake: awake") : Text("KeepAwake: normal sleep"))
    }
}

/// Contenu du menu (spec §4).
struct MenuContent: View {
    let model: AppModel

    var body: some View {
        StatusText(status: model.status)

        if model.activationFailed {
            Text("Couldn't keep your Mac awake.")
        }

        Divider()

        if model.isActive {
            Button("Turn Off") { Task { await model.turnOff() } }
        } else {
            Button("Turn On") { Task { await model.turnOn() } }
        }

        Menu("Turn On For") {
            ForEach(model.timerPresets) { preset in
                Button(preset.duration.formatted(.units(allowed: [.hours, .minutes], width: .wide))) {
                    Task { await model.turnOn(for: preset) }
                }
            }
        }

        Divider()

        SettingsLink {
            Text("Settings…")
        }
        .keyboardShortcut(",")

        Button("Quit KeepAwake") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}

/// Ligne d'état traduite (pluriels gérés par le catalogue).
struct StatusText: View {
    let status: MenuStatus

    var body: some View {
        switch status {
        case .normalSleep:
            Text("Normal sleep")
        case .awakeIndefinitely:
            Text("Awake — indefinitely")
        case .awakeRemaining(let minutes):
            Text("Awake — \(minutes) minutes left")
        }
    }
}
