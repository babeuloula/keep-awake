import KeepAwakeCore
import KeepAwakePresentation
import SwiftUI

/// Fenêtre de réglages (spec §4) : un seul onglet, `Form` groupé natif.
struct SettingsView: View {
    @Bindable var model: SettingsModel
    /// Affiche la fenêtre de bienvenue.
    let showWelcome: () -> Void

    private static let repositoryURL = URL(string: "https://github.com/babeuloula/keep-awake")
    private static let donationURL = URL(string: "https://www.paypal.com/paypalme/jeremyreynaud")

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section {
                Toggle(
                    "Hide the menu bar icon when KeepAwake is off",
                    isOn: Binding(
                        get: { model.settings.hideMenuBarIconWhenInactive },
                        set: { model.setHideMenuBarIconWhenInactive($0) }
                    )
                )
                Text("Open KeepAwake again (Finder, Spotlight) to show these settings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle(
                    "Launch at login", isOn: Binding(get: { model.launchAtLogin }, set: { model.setLaunchAtLogin($0) }))
                if model.loginItemStatus == .requiresApproval {
                    Text("Allow KeepAwake in System Settings → General → Login Items.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if model.loginItemChangeFailed {
                    Text("macOS refused to change this setting.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section("Safeguards") {
                Toggle(
                    "Stop when the battery is low",
                    isOn: Binding(
                        get: { model.settings.lowBatteryGuardEnabled },
                        set: { newValue in Task { await model.setLowBatteryGuardEnabled(newValue) } }
                    )
                )
                .disabled(!model.isLowBatteryGuardAvailable)
                if model.isLowBatteryGuardAvailable {
                    Stepper(
                        value: Binding(
                            get: { model.settings.lowBatteryThreshold },
                            set: { newValue in Task { await model.setLowBatteryThreshold(newValue) } }
                        ),
                        in: UserSettings.lowBatteryThresholdRange,
                        step: 5
                    ) {
                        Text("Threshold: \(model.settings.lowBatteryThreshold) %")
                    }
                    .disabled(!model.settings.lowBatteryGuardEnabled)
                } else {
                    Text("Unavailable on a Mac without a battery.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Toggle(
                    "Stop when the session is locked",
                    isOn: Binding(
                        get: { model.settings.lockGuardEnabled },
                        set: { newValue in Task { await model.setLockGuardEnabled(newValue) } }
                    )
                )
            }

            Section {
                Toggle(
                    "Notify when a session stops on its own",
                    isOn: Binding(
                        get: { model.settings.notificationsEnabled },
                        set: { model.setNotificationsEnabled($0) }
                    )
                )
            }

            Section("About") {
                LabeledContent("Version", value: version)
                if let url = Self.repositoryURL {
                    Link("GitHub repository", destination: url)
                }
                // Simple lien ouvert dans le navigateur : l'app elle-même n'accède jamais au réseau.
                if let url = Self.donationURL {
                    Link("Make a donation (PayPal)", destination: url)
                }
                Button("Show Welcome Window…", action: showWelcome)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .onAppear(perform: model.refresh)
    }
}
