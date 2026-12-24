import ServiceManagement
import SkrrtCore
import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var controller: ExtensionController
    @EnvironmentObject private var model: AppModel

    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var loginProblem: String?
    @State private var confirmsReset = false
    @State private var confirmsUninstall = false

    var body: some View {
        Form {
            Section {
                Toggle("Open Skrrt at login", isOn: Binding { opensAtLogin } set: { setLogin($0) })
                if let loginProblem { Text(loginProblem).foregroundStyle(.secondary) }
            }
            Section {
                LabeledContent("Set every app back to Normal") {
                    Button("Reset all rules") { confirmsReset = true }
                        .disabled(model.rules.rules.isEmpty)
                }
                LabeledContent("Remove Skrrt's extension from this Mac") {
                    Button("Uninstall extension") { confirmsUninstall = true }
                        .disabled(controller.state == .notInstalled)
                }
            }
            Section("Known limits") {
                ForEach(KnownLimits.all, id: \.self) { Text($0).fixedSize(horizontal: false, vertical: true) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 500)
        .confirmationDialog("Reset all rules?", isPresented: $confirmsReset) {
            Button("Reset all rules", role: .destructive) { model.resetAllRules() }
        } message: {
            Text("Every app goes back to Normal. This cannot be undone.")
        }
        .confirmationDialog("Uninstall the extension?", isPresented: $confirmsUninstall) {
            Button("Uninstall extension", role: .destructive) { Task { await controller.uninstall() } }
        } message: {
            Text("Skrrt stops working until you install it again. Your rules are kept.")
        }
    }

    private func setLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginProblem = nil
        } catch {
            loginProblem = "macOS did not accept the change. \(error.localizedDescription)"
        }
        // Show what macOS says, not what was asked for.
        opensAtLogin = SMAppService.mainApp.status == .enabled
    }
}
