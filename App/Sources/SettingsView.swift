import KeepAwakeCore
import KeepAwakePresentation
import SwiftUI

/// Fenêtre de réglages (spec §4) : un seul onglet, `Form` groupé natif.
struct SettingsView: View {
    @Bindable var model: SettingsModel
    @Environment(\.openWindow) private var openWindow

    private static let repositoryURL = URL(string: "https://github.com/babeuloula/keep-awake")

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    var body: some View {
        Form {
            Section {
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
                            set: { model.setLowBatteryThreshold($0) }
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
                Button("Show Welcome Window…") {
                    openWindow(id: WelcomeWindow.id)
                    WindowPresenter.bringToFront()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize()
        .onAppear(perform: model.refresh)
    }
}
