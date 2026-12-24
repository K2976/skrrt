//
//  SkrrtApp.swift
//  Skrrt
//
//  Created by Kartik on 25-12-2026.
//

import SwiftUI

@main
struct SkrrtApp: App {
    @StateObject private var controller = ExtensionController()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(controller)
        }
    }
}
