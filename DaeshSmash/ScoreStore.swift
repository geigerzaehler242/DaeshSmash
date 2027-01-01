//
//  ScoreStore.swift
//  DaeshSmash
//

import Foundation

/// Shared score used by SpriteKit gameplay and SwiftUI menus.
/// Persistence stays on the original `playerscore` UserDefaults key.
final class ScoreStore {
    static let shared = ScoreStore()

    static let defaultsKey = "playerscore"

    private let userDefaults: UserDefaults

    var userTotalScore: Int {
        didSet {
            userDefaults.set(userTotalScore, forKey: Self.defaultsKey)
        }
    }

    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        if let stored = userDefaults.object(forKey: Self.defaultsKey) as? Int {
            userTotalScore = stored
        } else {
            userTotalScore = 0
            userDefaults.set(0, forKey: Self.defaultsKey)
        }
    }

    func reset() {
        userTotalScore = 0
    }
}
