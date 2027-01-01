//
//  DaeshSmashApp.swift
//  DaeshSmash
//

import SwiftUI

@main
struct DaeshSmashApp: App {
    @StateObject private var session = GameSession()
    @StateObject private var store = StoreManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(session)
                .environmentObject(store)
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .task {
                    session.loadScore()
                    await store.start()
                }
        }
    }
}
