import SkrrtCore
import SwiftUI

struct MenuBarContent: View {
    @EnvironmentObject private var controller: ExtensionController
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var network: NetworkStatus
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(controller.state.title)
        Text(network.vpnIsOn ? "VPN is on" : "VPN is off")
        if let effect = network.killSwitch {
            // The window explains it, because menus have no room for long text.
            Button(action: openMainWindow) {
                Label("Warning: \(Notice.killSwitch(effect).title)", systemImage: "exclamationmark.triangle")
            }
        }
        Divider()
        if !model.recent.isEmpty {
            Section("Recently used apps") {
                ForEach(model.recent.compactMap(model.app)) { app in
                    Picker("\(app.name): \(model.rules[app.id].name)", selection: rule(app.id)) {
                        ForEach(Rule.allCases, id: \.self) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.menu)
                }
            }
            Divider()
        }
        Button("Turn everything off") { Task { await controller.turnEverythingOff() } }
        Button("Open Skrrt", action: openMainWindow)
        Divider()
        Button("Quit Skrrt") { NSApplication.shared.terminate(nil) }
    }

    private func openMainWindow() {
        openWindow(id: SkrrtApp.mainWindow)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }

    private func rule(_ id: AppIdentity) -> Binding<Rule> {
        Binding { model.rules[id] } set: {
            model.set($0, for: [id], protectionIsOn: controller.state == .on)
        }
    }
}
