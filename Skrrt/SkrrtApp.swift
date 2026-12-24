//
//  SkrrtApp.swift
//  Skrrt
//
//  Created by Kartik on 25-12-2026.
//

import SwiftUI

@main
struct SkrrtApp: App {
    static let mainWindow = "main"

    @StateObject private var controller = ExtensionController()
    @StateObject private var model = AppModel()
    @StateObject private var network: NetworkStatus
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    init() {
        let network = NetworkStatus()
        network.startWatching()
        _network = StateObject(wrappedValue: network)
    }

    var body: some Scene {
        Window("Skrrt", id: Self.mainWindow) {
            NavigationStack { ContentView() }
                .sheet(isPresented: Binding { !hasSeenWelcome } set: { hasSeenWelcome = !$0 }) {
                    WelcomeView { hasSeenWelcome = true }
                }
                .task {
                    controller.refresh()
                    network.refreshAddresses()
                    await model.loadApps()
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    controller.refresh()
                }
                .environmentObject(controller)
                .environmentObject(model)
                .environmentObject(network)
        }
        .defaultSize(width: 720, height: 860)

        MenuBarExtra {
            MenuBarContent()
                .environmentObject(controller)
                .environmentObject(model)
                .environmentObject(network)
        } label: {
            if network.killSwitch == nil {
                Label("Skrrt", systemImage: "arrow.triangle.branch")
            } else {
                Label("Skrrt has a warning", systemImage: "exclamationmark.triangle")
            }
        }

        Settings {
            SettingsView()
                .environmentObject(controller)
                .environmentObject(model)
        }
    }
}
