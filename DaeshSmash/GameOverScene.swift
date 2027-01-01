//
//  GameOverScene.swift
//  DaeshSmash
//
//

import Foundation
import SpriteKit

class GameOverScene: SKScene {
  
    func appdelegate() -> AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }

    
    init(size: CGSize, won:Bool) {
    
        super.init(size: size)
        
        // 1
        backgroundColor = won ? SKColor.green : SKColor.red
        
        // 2
        let message = won ? "You Beat the Daesh!" : "The Daesh beat you..."
        
        // 3
        let label = SKLabelNode(fontNamed: "Chalkduster")
        label.text = message
        label.fontSize = 40
        label.fontColor = SKColor.black
        label.position = CGPoint(x: size.width/2, y: size.height/2)
        addChild(label)
        
        // 4
        run(SKAction.sequence([
          SKAction.wait(forDuration: 1.0),
          SKAction.run() {
            // 5
            let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
            let scene = GameStartScene(size: size)
            scene.delegateM = self.appdelegate().gameViewController  //delegate for use when user purchases game in start scene
            self.view?.presentScene(scene, transition:reveal)
          }
        ]))
    
  }

  // 6
  required init(coder aDecoder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }
}
