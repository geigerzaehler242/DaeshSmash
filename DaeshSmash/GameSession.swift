//
//  GameSession.swift
//  DaeshSmash
//

import Combine
import SpriteKit

@MainActor
final class GameSession: ObservableObject {
    enum Screen: Equatable {
        case menu
        case playing
        case gameOver(won: Bool)
    }

    @Published var screen: Screen = .menu
    @Published var playerScore: Int = 0
    @Published private(set) var gameScene: GameScene?

    private var gameOverReturnTask: Task<Void, Never>?

    func loadScore() {
        playerScore = ScoreStore.shared.userTotalScore
    }

    func resetScore() {
        ScoreStore.shared.reset()
        playerScore = 0
    }

    func startGame(size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        gameOverReturnTask?.cancel()

        GameAudio.shared.prepareForGameplay()

        let scene = GameScene(size: size)
        scene.scaleMode = .resizeFill
        scene.session = self
        gameScene = scene
        screen = .playing
    }

    func gameDidFinish(won: Bool) {
        playerScore = ScoreStore.shared.userTotalScore
        gameScene = nil
        screen = .gameOver(won: won)

        gameOverReturnTask?.cancel()
        gameOverReturnTask = Task { [weak self] in
            // Original GameOverScene waited 1.0s, then flipped back over 0.5s.
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            self?.returnToMenu()
        }
    }

    func returnToMenu() {
        gameOverReturnTask?.cancel()
        gameScene = nil
        loadScore()
        screen = .menu
    }
}

extension GameScene {
    func presentGameOver(won: Bool) {
        guard !gameHasEnded else { return }
        gameHasEnded = true
        motionManager.stopAccelerometerUpdates()
        let session = self.session
        Task { @MainActor in
            session?.gameDidFinish(won: won)
        }
    }
}
