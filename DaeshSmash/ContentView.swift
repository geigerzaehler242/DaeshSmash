//
//  ContentView.swift
//  DaeshSmash
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var session: GameSession

    var body: some View {
        Group {
            switch session.screen {
            case .menu:
                MenuView()
            case .playing:
                GamePlayView()
            case .gameOver(let won):
                GameOverView(won: won)
            }
        }
        .ignoresSafeArea()
    }
}
