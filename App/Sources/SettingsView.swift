import KeepAwakeCore
import KeepAwakePresentation
import SwiftUI

/// Fenêtre de réglages (spec §4) : un seul onglet, `Form` groupé natif.
struct SettingsView: View {
    @Bindable var model: SettingsModel
    /// Affiche à nouveau la fenêtre de bienvenue (KA-27).
    var showWelcome: () -> Void = {}

    private static let repositoryURL = URL(string: "https://github.com/babeuloula/keep-awake")

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section {
                Toggle("Launch at login", isOn: binding(model.launchAtLogin, model.setLaunchAtLogin))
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
                    isOn: asyncBinding(model.settings.lowBatteryGuardEnabled, model.setLowBatteryGuardEnabled)
                )
                .disabled(!model.isLowBatteryGuardAvailable)
                if model.isLowBatteryGuardAvailable {
                    Stepper(
                        value: binding(model.settings.lowBatteryThreshold, model.setLowBatteryThreshold),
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
                    isOn: asyncBinding(model.settings.lockGuardEnabled, model.setLockGuardEnabled)
                )
            }

            Section {
                Toggle(
                    "Notify when a session stops on its own",
                    isOn: binding(model.settings.notificationsEnabled, model.setNotificationsEnabled)
                )
            }

            Section("About") {
                LabeledContent("Version", value: version)
                if let url = Self.repositoryURL {
                    Link("GitHub repository", destination: url)
                }
                Button("Show Welcome Window…", action: showWelcome)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .onAppear(perform: model.refresh)
    }

    private func binding<Value>(_ value: Value, _ set: @escaping (Value) -> Void) -> Binding<Value> {
        Binding(get: { value }, set: set)
    }

    private func asyncBinding(_ value: Bool, _ set: @escaping (Bool) async -> Void) -> Binding<Bool> {
        Binding(get: { value }, set: { newValue in Task { await set(newValue) } })
    }
}
