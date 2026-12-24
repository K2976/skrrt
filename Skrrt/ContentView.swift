//
//  ContentView.swift
//  Skrrt
//
//  Created by Kartik on 25-12-2026.
//

import ServiceManagement
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var controller: ExtensionController

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(title, systemImage: symbol)
                .font(.title2.bold())
            Text(explanation)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
            HStack {
                actions
                Spacer()
                Button("Turn everything off", role: .destructive) {
                    Task { await controller.turnEverythingOff() }
                }
                .help("Stops Skrrt at once. All apps go back to the normal macOS route.")
            }
        }
        .padding(24)
        .frame(width: 480)
        .task { controller.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            controller.refresh()
        }
    }

    @ViewBuilder private var actions: some View {
        switch controller.state {
        case .checking:
            ProgressView().controlSize(.small)
        case .notInstalled:
            Button("Install extension") { controller.install() }
                .keyboardShortcut(.defaultAction)
        case .waitingForApproval:
            Button("Open System Settings") { SMAppService.openSystemSettingsLoginItems() }
                .keyboardShortcut(.defaultAction)
        case .off:
            Button("Turn on") { Task { await controller.turnOn() } }
                .keyboardShortcut(.defaultAction)
        case .on:
            EmptyView()
        case .failed:
            Button("Try again") { controller.install() }
        }
    }

    private var title: String {
        switch controller.state {
        case .checking: "Checking"
        case .notInstalled: "Extension not installed"
        case .waitingForApproval: "Waiting for your approval"
        case .off: "Skrrt is off"
        case .on: "Skrrt is on"
        case .failed: "Something went wrong"
        }
    }

    private var symbol: String {
        switch controller.state {
        case .checking: "hourglass"
        case .notInstalled: "square.and.arrow.down"
        case .waitingForApproval: "hand.raised"
        case .off: "pause.circle"
        case .on: "checkmark.circle"
        case .failed: "exclamationmark.triangle"
        }
    }

    private var explanation: String {
        switch controller.state {
        case .checking:
            "Asking macOS about the extension."
        case .notInstalled:
            """
            Skrrt needs a system extension to see new connections. macOS will say that Skrrt wants \
            to add one. Nothing is changed until you approve it in System Settings.
            """
        case .waitingForApproval:
            "\(approvalPlace) Then come back here."
        case .off:
            """
            All apps use the normal macOS route. The first time you turn Skrrt on, macOS asks if it \
            may add a proxy configuration. Choose Allow.
            """
        case .on:
            "Skrrt sees new connections and leaves all of them alone. Rules are not built yet."
        case .failed(let reason):
            reason
        }
    }

    private var approvalPlace: String {
        if #available(macOS 15, *) {
            "In System Settings, open General > Login Items & Extensions > Network Extensions and turn on Skrrt."
        } else {
            "In System Settings, open Privacy & Security, scroll down to Security and choose Allow."
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(ExtensionController())
}
