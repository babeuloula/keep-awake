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
    let settingsOpener: SettingsOpener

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

        #if DEBUG
            DeveloperMenu(model: model)
        #endif

        Divider()

        // Pas de `SettingsLink` : il ouvre la fenêtre sans activer l'app, qui reste alors derrière (KA-37).
        Button("Settings…") { settingsOpener.requestOpen() }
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

#if DEBUG
    /// Sous-menu « Développeur » : présent uniquement dans les builds debug (vérifié en CI sur la release).
    struct DeveloperMenu: View {
        let model: AppModel

        var body: some View {
            Menu("Developer") {
                Button("Start a 10-Second Timer") { Task { await model.debugStartShortTimer() } }
                Button("Simulate Low Battery") { Task { await model.debugSimulateStop(.lowBattery) } }
                Button("Simulate Session Lock") { Task { await model.debugSimulateStop(.sessionLocked) } }
            }
        }
    }
#endif
