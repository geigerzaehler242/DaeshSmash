//
//  GameStartScene.swift
//  DaeshSmash
//
//

import Foundation
import SpriteKit


protocol GameStartPurchaseDelegate {
    func didTapPurchaseButton()
    func didTapRestoreButton()
}

class GameStartScene: SKScene {

//    var purchaseButton: SKNode! = nil
    var purchaseButtonText: SKLabelNode! = nil
    
//    var restorePurchaseButton: SKNode! = nil
    var restorePurchaseButtonText: SKLabelNode! = nil
    
    var resetScoreButtonText: SKLabelNode! = nil
    var currentScoreText: SKLabelNode! = nil
    
    let userDefaults = UserDefaults.standard
    var delegateM: GameStartPurchaseDelegate?
    
    override init(size: CGSize) {
        
        super.init(size: size)
        
        // 1
        backgroundColor = SKColor.white
        
        // 3
        let label = SKLabelNode(fontNamed: "Chalkduster")
        label.text = "Stop the Daesh!"
        label.fontSize = 40
        label.fontColor = SKColor.black
        label.position = CGPoint(x: size.width/2, y: size.height/1.25)
        addChild(label)
        
        // 3
        let label2 = SKLabelNode(fontNamed: "Chalkduster")
        label2.text = "tap anywhere to start, tilt to move, tap to shoot!"
        label2.fontSize = 20
        label2.fontColor = SKColor.black
        label2.position = CGPoint(x: size.width/2, y: size.height/1.6)
        addChild(label2)
        
        let monstersDestroyed = self.appdelegate().userTotalScore //current total monster destroyed from each level
        currentScoreText = SKLabelNode(fontNamed: "Chalkduster")
        currentScoreText.text = "current user score: \(monstersDestroyed)"
        currentScoreText.fontSize = 12
        currentScoreText.fontColor = SKColor.black
        currentScoreText.position = CGPoint(x: size.width/8, y: size.height/8)
        addChild(currentScoreText)
        
        resetScoreButtonText = SKLabelNode(fontNamed: "Chalkduster")
        resetScoreButtonText.text = "reset score"
        resetScoreButtonText.fontSize = 24
        resetScoreButtonText.fontColor = SKColor.red
        resetScoreButtonText.position = CGPoint(x: size.width/8, y: size.height/5)
        addChild(resetScoreButtonText)
        
        //println(NSUserDefaults.standardUserDefaults().dictionaryRepresentation());
        
        if userDefaults.bool(forKey: appdelegate().productString) == false //only show if not purchased
        {
            // tap to buy button
            purchaseButtonText = SKLabelNode(fontNamed: "Chalkduster")
            purchaseButtonText.text = "purchase App for no Ads"
            purchaseButtonText.fontSize = 24
            purchaseButtonText.position = CGPoint(x:size.width - purchaseButtonText.frame.width/2 - 10, y:size.height/3)
            purchaseButtonText.fontColor = SKColor.red
            self.addChild(purchaseButtonText)
            
//            // Create a rectangle that's the size of the purchase text
//            purchaseButton = SKSpriteNode(color: SKColor.clearColor(), size: CGSize(width: purchaseButtonText.frame.width, height: purchaseButtonText.frame.height * 2))
//            // Put it in the center of the scene
//            purchaseButton.position = CGPoint(x:purchaseButtonText.position.x, y:purchaseButtonText.position.y)
//            self.addChild(purchaseButton)
            
            
            // tap to restore purchase button
            restorePurchaseButtonText = SKLabelNode(fontNamed: "Chalkduster")
            restorePurchaseButtonText.text = "restore purchase"
            restorePurchaseButtonText.fontSize = 24
            restorePurchaseButtonText.position = CGPoint(x:size.width - restorePurchaseButtonText.frame.width/2 - 10, y:size.height/6 )
            restorePurchaseButtonText.fontColor = SKColor.blue
            self.addChild(restorePurchaseButtonText)
            
//            // Create a rectangle that's the size of the restore text
//            restorePurchaseButton = SKSpriteNode(color: SKColor.clearColor(), size: CGSize(width: restorePurchaseButtonText.frame.width, height: restorePurchaseButtonText.frame.height * 2))
//            // Put it in the center of the scene
//            restorePurchaseButton.position = CGPoint(x:purchaseButton.position.x + purchaseButton.frame.width + 10, y:CGRectGetMidY(self.frame))
//            self.addChild(restorePurchaseButton)
        }
    }
    
    func appdelegate() -> AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }
    
    required init(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func didMove(to view: SKView) {
        
//        let leftMargin = view.bounds.width/4
//        let topMargin = view.bounds.height/4
//        
//        let playAgainButton = UIButton(frame: CGRectMake(leftMargin, topMargin + 30,100,50))
//        playAgainButton.backgroundColor = UIColor.clearColor()
//        playAgainButton.setTitle("Yes", forState: UIControlState.Normal)
//        playAgainButton.setTitleColor(UIColor.greenColor(), forState: UIControlState.Normal)
//        playAgainButton.addTarget(self,action: "buttonAction:", forControlEvents: UIControlEvents.TouchDown)
//        view.addSubview(playAgainButton)
    }
    
//    func buttonAction(sender:UIButton!) {
//        if sender!.currentTitle=="Yes"
//        {
//            
//        }
//    }
    
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        
        
        // Loop over all the touches in this event
        for touch: AnyObject in touches {
            
            // Get the location of the touch in this scene
            let location = touch.location(in: self)
            
            // Check if the location of the touch is within the button's bounds
            if userDefaults.bool(forKey: appdelegate().productString) == false &&
                purchaseButtonText.contains(location)  {
                
                print("buy button tapped!")
                delegateM?.didTapPurchaseButton()
            }
            else if userDefaults.bool(forKey: appdelegate().productString) == false && restorePurchaseButtonText.contains(location)  {
                
                print("restore button tapped!")
                delegateM?.didTapRestoreButton()
            }
            else if resetScoreButtonText.contains(location)  {
                
//                var alert = UIAlertController(title: "Error", message: "Cannot repeat Job names", preferredStyle: UIAlertControllerStyle.Alert)
//                alert.addAction(UIAlertAction(title: "Ok", style: UIAlertActionStyle.Default, handler: nil))
//                self.presentViewController(alert, animated: true, completion: nil)
                
                
                print("reset score button tapped!")
                self.appdelegate().userTotalScore = 0
                let monstersDestroyed = 0 //reset current total monsters destroyed from each level
                userDefaults.set(monstersDestroyed, forKey: "playerscore")
                currentScoreText.text = "current user score: \(monstersDestroyed)"
                
            }
            else
            {
                let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
                let gameScene = GameScene(size: self.size)
                self.view?.presentScene(gameScene, transition: reveal)
                
                break
            }
        }
        
        
    }

    
    
}
