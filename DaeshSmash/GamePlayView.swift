//
//  GamePlayView.swift
//  DaeshSmash
//

import SpriteKit
import SwiftUI

struct GamePlayView: View {
    @EnvironmentObject private var session: GameSession

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.white
                if let scene = session.gameScene {
                    SpriteView(
                        scene: scene,
                        transition: nil,
                        isPaused: false,
                        preferredFramesPerSecond: 60,
                        options: [.ignoresSiblingOrder],
                        shouldRender: { _ in true }
                    )
                }
            }
            .onAppear {
                if session.gameScene == nil {
                    session.startGame(size: geo.size)
                }
            }
            .onChange(of: geo.size) { _, size in
                if session.gameScene == nil {
                    session.startGame(size: size)
                }
            }
        }
        .ignoresSafeArea()
    }
}
