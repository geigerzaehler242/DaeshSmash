//
//  GameOverView.swift
//  DaeshSmash
//

import SwiftUI

struct GameOverView: View {
    let won: Bool
    @EnvironmentObject private var session: GameSession

    var body: some View {
        ZStack {
            (won ? Color.green : Color.red)
            Text(won ? "You Beat the Daesh!" : "The Daesh beat you...")
                .font(.custom("Chalkduster", size: 40))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
                .padding()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            session.returnToMenu()
        }
    }
}
