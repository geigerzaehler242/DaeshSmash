//
//  GameScene.swift
//  DaeshSmash
//
//

import AVFoundation
import CoreMotion

var backgroundMusicPlayer: AVAudioPlayer!

var bodyCount: Int = 0  //indicates how many kills required per level to advance

//let motionManager: CMMotionManager = CMMotionManager()
var motionManager: CMMotionManager = {
    // [unowned self] in
    let motion = CMMotionManager()
    motion.accelerometerUpdateInterval = 1.0/10.0 // means update every 1 / 10 second
    return motion
    }()

func playBackgroundMusic(_ filename: String) {
    
    let url = Bundle.main.url(forResource: filename, withExtension: nil)
    
    if (url == nil) {
        print("Could not find file: \(filename)")
        return
    }
    
    var error: NSError? = nil
    do {
        backgroundMusicPlayer = try AVAudioPlayer(contentsOf: url!)
    } catch let error1 as NSError {
        error = error1
        backgroundMusicPlayer = nil
    }
    
    if backgroundMusicPlayer == nil {
        print("Could not create audio player: \(error!)")
        return
    }
    
    backgroundMusicPlayer.numberOfLoops = -1
    backgroundMusicPlayer.prepareToPlay()
    backgroundMusicPlayer.play()
}

import SpriteKit

func + (left: CGPoint, right: CGPoint) -> CGPoint {
    return CGPoint(x: left.x + right.x, y: left.y + right.y)
}

func - (left: CGPoint, right: CGPoint) -> CGPoint {
    return CGPoint(x: left.x - right.x, y: left.y - right.y)
}

func * (point: CGPoint, scalar: CGFloat) -> CGPoint {
    return CGPoint(x: point.x * scalar, y: point.y * scalar)
}

func / (point: CGPoint, scalar: CGFloat) -> CGPoint {
    return CGPoint(x: point.x / scalar, y: point.y / scalar)
}

#if !(arch(x86_64) || arch(arm64))
    func sqrt(a: CGFloat) -> CGFloat {
    return CGFloat(sqrtf(Float(a)))
    }
#endif

extension CGPoint {
    func length() -> CGFloat {
        return sqrt(x*x + y*y)
    }
    
    func normalized() -> CGPoint {
        return self / length()
    }
}

struct PhysicsCategory {
    
    static let None         : UInt32 = 0
    static let All          : UInt32 = UInt32.max
    static let Monster      : UInt32 = 0b1          // 1
    static let Truck        : UInt32 = 0b10         // 2
    static let Tank         : UInt32 = 0b100        // 4
    static let Player       : UInt32 = 0b10000       // 8
    static let Projectile   : UInt32 = 0b1000      // 16
    static let TankProjectile   : UInt32 = 0b100000 // 32
    
}

class GameScene: SKScene, SKPhysicsContactDelegate {
    
    var destX: CGFloat  = 0.0 //destination of player set with core motion
    var destY: CGFloat  = 0.0
    var destination: CGPoint = CGPoint()
    var sceneStarted = false
    
    let player = SKSpriteNode(imageNamed: "player")
    
    var monstersDestroyed = 0
    
    var message = "Daesh killed: "
    let scoreLabel = SKLabelNode(fontNamed: "Chalkduster")
    
    
    var ammo = 100  //initial ammunition total
    var ammomessage = "ammo "
    let ammoLabel = SKLabelNode(fontNamed: "Chalkduster")
   
    
    var daeshGotten = 0
    
    let daeshLabel = SKLabelNode(fontNamed: "Chalkduster")
    var daeshToGetMessage = "Daesh to get: "
    
    let userDefaults = UserDefaults.standard
    
    
    
    
    func appdelegate() -> AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }
    
    func random() -> CGFloat {
        //return CGFloat(Float(arc4random()) / 0xFFFFFFFF)
        
        return CGFloat(Float(arc4random()) /  Float(UInt32.max) )
        
    }
    
    func random(min: CGFloat, max: CGFloat) -> CGFloat {
        return random() * (max - min) + min
    }
    
    //    func processUserMotionForUpdate(currentTime: CFTimeInterval) {
    //
    //        var currentX = self.player.position.x
    //        var currentY = self.player.position.y
    //
    //
    //        if let data = motionManager.accelerometerData {
    //
    //
    //            if (fabs(data.acceleration.x) > 0.3) {
    //               // player.physicsBody!.applyForce(CGVectorMake(0, -10.0 * CGFloat(data.acceleration.y)))
    //                currentY += CGFloat(data.acceleration.x * 500)
    //            }
    //
    //            if (fabs(data.acceleration.y) > 0.3) {
    //            //    player.physicsBody!.applyForce(CGVectorMake(-5.0 * CGFloat(data.acceleration.y), 0))
    //                currentX -= CGFloat(data.acceleration.y * 500)
    //            }
    //             var action = SKAction.moveTo(destination, duration: 0.1) //update player position based on tilt
    //            self.player.runAction(action)
    //
    //        }
    //    }
    
    override func update(_ currentTime: TimeInterval) {
        /* Called before each frame is rendered */
        if sceneStarted {
            let action = SKAction.move(to: destination, duration: 1) //update player position based on tilt
            self.player.run(action)
            
            //    processUserMotionForUpdate(currentTime)
        }
    }
    

    
    override func didMove(to view: SKView) {
        
        //setting screens bounds
        var rightBound = CGFloat()
        var leftBound = CGFloat()
        var upperBound = CGFloat()
        var bottomBound = CGFloat()
        rightBound = view.frame.width - (player.size.width / 2)
        leftBound = view.frame.minX + (player.size.width / 2)
        upperBound = view.frame.height - (player.size.height / 2)
        bottomBound = self.frame.minY + (player.size.height / 2)
        
        //    playBackgroundMusic("background-music-aac.caf")
        
        physicsWorld.gravity = CGVector(dx: 0, dy: 0)
        physicsWorld.contactDelegate = self
        
        backgroundColor = SKColor.white
        addPlayer()
        
        if motionManager.isAccelerometerAvailable == true {
            
            motionManager.startAccelerometerUpdates(to: OperationQueue.current!, withHandler:{ data, error in
                
                var currentX = self.player.position.x
                var currentY = self.player.position.y
                
                if fabs(data!.acceleration.x) > 0.3 || fabs(data!.acceleration.y) > 0.3 {
                    //println("\(data.acceleration.x) \(data.acceleration.y) \(data.acceleration.z)" )
                    //println("\(currentX) \(currentY)" )
                }
                
                if data!.acceleration.x < -0.5 {
                    currentY += CGFloat(data!.acceleration.x * 500)
                }
                else if data!.acceleration.x > 0.15 {
                    currentY += CGFloat(data!.acceleration.x * 500)
                }
                
                if data!.acceleration.y < -0.15 {
                    currentX -= CGFloat(data!.acceleration.y * 500)
                }
                else if data!.acceleration.y > 0.15 {
                    currentX -= CGFloat(data!.acceleration.y * 500)
                }
                
                //don't let player leave screen area
                if currentX >= rightBound{
                    currentX = rightBound
                }
                if currentX <= leftBound{
                    currentX = leftBound
                }
                if currentY >= upperBound{
                    currentY = upperBound
                }
                if currentY <= bottomBound{
                    currentY = bottomBound
                }
                
                //update function will use this value in move player action
                self.destination = CGPoint(x: currentX, y: currentY)
                self.sceneStarted = true
            })
        }
        
        switch self.appdelegate().userTotalScore {
            
        case 0: //level 1
            bodyCount = 100 //number of kills to exit level
            ammo = 120  //initial ammunition total
            monsterAction(0.8,targetPlayer: false, arcMonster: false)
            
        case 100...199: //level 2
            bodyCount = 100 //number of kills to exit level
            ammo = 140  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            tankAction(10.0,targetPlayer: false)
            
        case 200...299: //level 3
            bodyCount = 100 //number of kills to exit level
            ammo = 110 //initial ammunition total
            monsterAction(0.75,targetPlayer: false, arcMonster: false)
            
        case 300...399: //level 4
            bodyCount = 100 //number of kills to exit level
            ammo = 160  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            truckAction(20.0)
            
        case 400...499: //level 5
            bodyCount = 100 //number of kills to exit level
            ammo = 160  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            tankAction(10.0,targetPlayer: true)
            
        case 500...599: //level 6
            bodyCount = 100 //number of kills to exit level
            ammo = 400  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            truckAction(20.0)
            tankAction(10.0,targetPlayer: false)
            
        case 600...699: //level 7
            bodyCount = 100 //number of kills to exit level
            ammo = 400  //initial ammunition total
            monsterAction(0.5,targetPlayer: false, arcMonster: false)
            
        case 700...799: //level 8
            bodyCount = 100 //number of kills to exit level
            ammo = 400  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            truckAction(20.0)
            tankAction(10.0,targetPlayer: true)
            
        case 800...899: //level 9
            bodyCount = 100 //number of kills to exit level
            ammo = 400  //initial ammunition total
            monsterAction(1.0,targetPlayer: true, arcMonster: false)
            truckAction(20.0)
            tankAction(10.0,targetPlayer: true)
            
        case 900...999: //level 10
            bodyCount = 100 //number of kills to exit level
            ammo = 500  //initial ammunition total
            monsterAction(0.25,targetPlayer: false, arcMonster: false)
            
        case 1000...1099: //level 11
            bodyCount = 100 //number of kills to exit level
            ammo = 600  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            truckAction(20.0)
            tankAction(5.0,targetPlayer: true)
            
        case 1100...1199: //level 12
            bodyCount = 100 //number of kills to exit level
            ammo = 1000  //initial ammunition total
            monsterAction(1.0,targetPlayer: false, arcMonster: false)
            truckAction(10.0)
            tankAction(5.0,targetPlayer: true)
        
        case 1200...1299: //level 13
            bodyCount = 100 //number of kills to exit level
            ammo = 300  //initial ammunition total
            bodyCount = 100 //number of kills to exit level
            monsterAction(0.125,targetPlayer: true, arcMonster: false)
            
        case 1300...1399: //level 14
            bodyCount = 100 //number of kills to exit level
            ammo = 150  //initial ammunition total
            monsterAction(1.5,targetPlayer: true, arcMonster: false)
            monsterAction(1.5,targetPlayer: false, arcMonster: false)
        
        case 1400...1499: //level 15
            
            backgroundColor = SKColor.black
            bodyCount = 100 //number of kills to exit level
            ammo = 300  //initial ammunition total
            monsterAction(0.85,targetPlayer: true, arcMonster: false)
            monsterAction(0.85,targetPlayer: false, arcMonster: false)
            
        case 1500...1599: //level 16
            
            bodyCount = 100 //number of kills to exit level
            ammo = 200  //initial ammunition total
            monsterAction(0.85,targetPlayer: false, arcMonster: true)
        
        case 1600...1699: //level 17
            
            bodyCount = 100 //number of kills to exit level
            ammo = 250  //initial ammunition total
            monsterAction(0.85,targetPlayer: false, arcMonster: true)
            monsterAction(0.85,targetPlayer: true, arcMonster: true)
        
        case 1700...1799: //level 18
            
            bodyCount = 100 //number of kills to exit level
            ammo = 200  //initial ammunition total
            monsterAction(0.75,targetPlayer: false, arcMonster: true)
            
        case 1800...1899: //level 19
            
            bodyCount = 100 //number of kills to exit level
            ammo = 150  //initial ammunition total
            monsterMatrixAction(2.0)
        
        case 1900...1999: //level 20
            
            bodyCount = 100 //number of kills to exit level
            ammo = 130  //initial ammunition total
            monsterMatrixAction(1.8)
            monsterAction(0.85,targetPlayer: false, arcMonster: true)
            
        default:
            
            var i = Int(arc4random_uniform(10))
            if i % 2 == 0 {
                backgroundColor = SKColor.black
            }
            
            i = Int(arc4random_uniform(10))
            if i % 2 == 0 {
                
                bodyCount = 100 //number of kills to exit level
                ammo = 1000  //initial ammunition total
                
                truckAction(7.0)
                tankAction(4.0,targetPlayer: true)
                
                i = Int(arc4random_uniform(10))
                if i % 2 == 0 {
                    
                    monsterAction(0.75,targetPlayer: false, arcMonster: false)
                }
                else
                {
                    monsterAction(0.75,targetPlayer: true, arcMonster: true)
                }
                
            }
            else {
                
                i = Int(arc4random_uniform(10))
                if i % 2 == 0 {
                
                    i = Int(arc4random_uniform(10))
                    if i % 2 == 0 {
                    
                        ammo = 200  //initial ammunition total
                        bodyCount = 100 //number of kills to exit level
                        
                        i = Int(arc4random_uniform(10))
                        if i % 2 == 0 {
                            
                            monsterAction(0.75,targetPlayer: false, arcMonster: false)
                        }
                        else {
                            monsterAction(0.75,targetPlayer: false, arcMonster: true)
                        }
                    }
                    else
                    {
                        ammo = 300  //initial ammunition total
                        bodyCount = 100 //number of kills to exit level
                        
                        monsterAction(0.85,targetPlayer: true, arcMonster: false)
                        monsterAction(0.85,targetPlayer: false, arcMonster: false)
                    }
                }
                else
                {
                    ammo = 300  //initial ammunition total
                    bodyCount = 100 //number of kills to exit level
                    
                    i = Int(arc4random_uniform(10))
                    if i % 2 == 0 {
                        
                        bodyCount = 100 //number of kills to exit level
                        ammo = 130  //initial ammunition total
                        monsterMatrixAction(1.8)
                        monsterAction(0.85,targetPlayer: false, arcMonster: true)
                    }
                    else {
                        monsterAction(0.75,targetPlayer: true, arcMonster: true)
                    }
                }
            }
        }
        
        monstersDestroyed = self.appdelegate().userTotalScore //current total monster destroyed from each level
        
        scoreLabel.text = message + "\(monstersDestroyed)"
        scoreLabel.fontSize = 12
        scoreLabel.fontColor = SKColor.black
        scoreLabel.position = CGPoint(x: size.width * 0 + scoreLabel.frame.size.width/2, y: size.height - scoreLabel.frame.size.height)
        addChild(scoreLabel)
        
        ammoLabel.text = ammomessage + "\(ammo)"
        ammoLabel.fontSize = 12
        ammoLabel.fontColor = SKColor.black
        ammoLabel.position = CGPoint(x: size.width * 0 + view.bounds.width - ammoLabel.frame.size.width/2, y: size.height - ammoLabel.frame.size.height)
        addChild(ammoLabel)
        
        daeshLabel.text = daeshToGetMessage + "\(bodyCount - daeshGotten)"
        daeshLabel.fontSize = 12
        daeshLabel.fontColor = SKColor.black
        daeshLabel.position = CGPoint(x: size.width * 0 + view.bounds.width/2 - daeshLabel.frame.size.width/2, y: size.height - daeshLabel.frame.size.height)
        addChild(daeshLabel)

        
        daeshLabel.fontColor = SKColor.red
        ammoLabel.fontColor = SKColor.red
        scoreLabel.fontColor = SKColor.red
    }
    
    func monsterMatrixAction(_ monsterSpeed: TimeInterval) {
        
        run(SKAction.repeatForever(
            SKAction.sequence([
                SKAction.run({self.addMonsterMatrix()}),
                SKAction.wait(forDuration: monsterSpeed)
                ])
            ))
    }
    
    func monsterAction(_ monsterSpeed: TimeInterval, targetPlayer target: Bool, arcMonster targetArc: Bool) {
        
        run(SKAction.repeatForever(
            SKAction.sequence([
                SKAction.run({self.addMonster(target, targetArc: targetArc)}),
                SKAction.wait(forDuration: monsterSpeed)
                ])
            ))
    }
    
    func truckAction(_ truckSpeed: TimeInterval) {
        
        run(SKAction.repeatForever(
            SKAction.sequence([
                SKAction.run(addTruck),
                SKAction.wait(forDuration: truckSpeed)
                ])
            ))
    }
    
    func tankAction(_ tankSpeed: TimeInterval, targetPlayer target: Bool) {
        
        run(SKAction.repeatForever(
            SKAction.sequence([
                SKAction.run({self.addTank(target)}),
                SKAction.wait(forDuration: tankSpeed)
                ])
            ))
    }
    
    
    func addPlayer() {
        
        player.position = CGPoint(x: size.width * 0.1, y: size.height * 0.5)
        
        player.physicsBody = SKPhysicsBody(rectangleOf: player.size)
        player.physicsBody?.isDynamic = true
        player.physicsBody?.categoryBitMask = PhysicsCategory.Player
        player.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
        player.physicsBody?.collisionBitMask = PhysicsCategory.None
        
        player.physicsBody!.affectedByGravity = false
        player.physicsBody!.mass = 0.02
        player.physicsBody!.friction = 0.95
        
        addChild(player)
    }
    
    func addMonsterMatrix() {
        
        let monsterJunk = SKSpriteNode(imageNamed: "monster")
        
        let maxMonstersInColumn = Int(size.height / monsterJunk.size.height)
        
        // Determine speed of the monster
        let actualDuration = random(min: CGFloat(6.0), max: CGFloat(8.0))
        
        for index in 1..<maxMonstersInColumn {
        
            // Create sprite
            let monster = SKSpriteNode(imageNamed: "monster")
            monster.physicsBody = SKPhysicsBody(rectangleOf: monster.size)
            monster.physicsBody?.isDynamic = true
            monster.physicsBody?.categoryBitMask = PhysicsCategory.Monster
            monster.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
            monster.physicsBody?.collisionBitMask = PhysicsCategory.None
            
            // Determine where to spawn the monster along the Y axis
            let actualY = size.height - monster.size.height * CGFloat(index) - monster.size.height/2
            
            // Position the monster slightly off-screen along the right edge,
            // and along a random position along the Y axis as calculated above
            monster.position = CGPoint(x: size.width + monster.size.width/2, y: actualY)
            
            // Add the monster to the scene
            addChild(monster)
            
            
            
            var actionMove: SKAction
            
//            var offset: CGPoint?
                
//            offset = CGPoint(x: -monster.size.width/2, y: actualY) //- monster.position
                    
            actionMove = SKAction.move(to: CGPoint(x: -monster.size.width/2, y: actualY), duration: TimeInterval(actualDuration))
                    
            
            let actionMoveDone = SKAction.removeFromParent()
            
            let loseAction = SKAction.run() {
                let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
                let gameOverScene = GameOverScene(size: self.size, won: false)
                self.view?.presentScene(gameOverScene, transition: reveal)
            }
            monster.run(SKAction.sequence([actionMove, loseAction, actionMoveDone]))
            
        }
    }

    
    
    func addMonster(_ targetPlayer: Bool, targetArc: Bool) {
        
        // Create sprite
        let monster = SKSpriteNode(imageNamed: "monster")
        monster.physicsBody = SKPhysicsBody(rectangleOf: monster.size)
        monster.physicsBody?.isDynamic = true
        monster.physicsBody?.categoryBitMask = PhysicsCategory.Monster
        monster.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
        monster.physicsBody?.collisionBitMask = PhysicsCategory.None
        
        // Determine where to spawn the monster along the Y axis
        let actualY = random(min: monster.size.height/2, max: size.height - monster.size.height/2)
        
        // Position the monster slightly off-screen along the right edge,
        // and along a random position along the Y axis as calculated above
        monster.position = CGPoint(x: size.width + monster.size.width/2, y: actualY)
        
        // Add the monster to the scene
        addChild(monster)
        
        // Determine speed of the monster
        let actualDuration = random(min: CGFloat(2.0), max: CGFloat(4.0))
        
        var actionMove: SKAction
        
        var offset: CGPoint?
        if targetPlayer == true {
            
            offset = player.position - monster.position
            
            let direction = offset!.normalized()
            
            // 7 - Make it move far enough to be guaranteed off screen
            let moveAmount = direction * 1000
            
            // 8 - Add the shoot amount to the current position
            let realDest = moveAmount + monster.position
            
            // 9 - Create the actions
            actionMove = SKAction.move(to: realDest, duration: TimeInterval(actualDuration))
        }
        else {
            
            offset = CGPoint(x: -monster.size.width/2, y: actualY) //- monster.position
            
            if !targetArc {
                
                actionMove = SKAction.move(to: CGPoint(x: -monster.size.width/2, y: actualY), duration: TimeInterval(actualDuration))
            }
            else
            {
//                var a = CGFloat(arc4random_uniform(2))
                let b = CGFloat(arc4random_uniform(3))
                let c = CGFloat(arc4random_uniform(4))
                let d = CGFloat(arc4random_uniform(5))
                let e = CGFloat(arc4random_uniform(6))
                
                let path = UIBezierPath()
                let cp1 = CGPoint(x: size.width * d/8, y: size.height * c/4)
                let cp2 = CGPoint(x: size.width * b/4, y: size.height * e/6)
                path.move(to: monster.position)
                path.addCurve(to: offset!, controlPoint1: cp1, controlPoint2: cp2)
                
                actionMove = SKAction.follow( path.cgPath, asOffset: false, orientToPath: false, duration: TimeInterval(actualDuration))
            }
        }
        
        let actionMoveDone = SKAction.removeFromParent()
        
        let loseAction = SKAction.run() {
            let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
            let gameOverScene = GameOverScene(size: self.size, won: false)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        monster.run(SKAction.sequence([actionMove, loseAction, actionMoveDone]))
    }
    
    
    func addTruck() {
        
        // Create sprite
        let truck = SKSpriteNode(imageNamed: "truck")
        truck.physicsBody = SKPhysicsBody(rectangleOf: truck.size)
        truck.physicsBody?.isDynamic = true
        truck.physicsBody?.categoryBitMask = PhysicsCategory.Truck
        truck.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
        truck.physicsBody?.collisionBitMask = PhysicsCategory.None
        
        // Determine where to spawn the truck along the Y axis
        let actualY = random(min: truck.size.height/2, max: size.height - truck.size.height/2)
        
        // Position the truck slightly off-screen along the right edge,
        // and along a random position along the Y axis as calculated above
        truck.position = CGPoint(x: size.width + truck.size.width/2, y: actualY)
        
        // Add the truck to the scene
        addChild(truck)
        
        // Determine speed of the truck
        let actualDuration = random(min: CGFloat(8.0), max: CGFloat(16.0))
        
        // Create the actions
        let actionMove = SKAction.move(to: CGPoint(x: -truck.size.width/2, y: actualY), duration: TimeInterval(actualDuration))
        let actionMoveDone = SKAction.removeFromParent()
        let loseAction = SKAction.run() {
            let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
            let gameOverScene = GameOverScene(size: self.size, won: false)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        truck.run(SKAction.sequence([actionMove, loseAction, actionMoveDone]))
    }
    
    
    func addMonsterFromTruck(_ truckLocation: CGPoint) {
        
        // Create sprite
        let monster = SKSpriteNode(imageNamed: "monster")
        monster.physicsBody = SKPhysicsBody(rectangleOf: monster.size)
        monster.physicsBody?.isDynamic = true
        monster.physicsBody?.categoryBitMask = PhysicsCategory.Monster
        monster.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
        monster.physicsBody?.collisionBitMask = PhysicsCategory.None
        
        // Determine where to spawn the monster along the Y axis
        let actualY = random(min: monster.size.height/2, max: size.height - monster.size.height/2)
        
        // Position the monster slightly off-screen along the right edge,
        // and along a random position along the Y axis as calculated above
        monster.position = CGPoint(x: size.width + monster.size.width/2, y: actualY)
        
        let actionMoveX = SKAction.move(to: CGPoint(x: truckLocation.x, y: truckLocation.y), duration: TimeInterval(0))
        monster.run(SKAction.sequence([actionMoveX])) //need this for some reason starts at origin otherwise
        
        // Add the monster to the scene
        addChild(monster)
        
        // Determine speed of the monster
        let actualDuration = random(min: CGFloat(2.0), max: CGFloat(4.0))
        
        // Create the actions
        let actionMove = SKAction.move(to: CGPoint(x: -monster.size.width/2, y: actualY), duration: TimeInterval(actualDuration))
        let actionMoveDone = SKAction.removeFromParent()
        let loseAction = SKAction.run() {
            let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
            let gameOverScene = GameOverScene(size: self.size, won: false)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        monster.run(SKAction.sequence([actionMove, loseAction, actionMoveDone]))
    }
    
    
    
    
    
    func addTank(_ targetPlayer: Bool) {
        
        // Create sprite
        let tank = SKSpriteNode(imageNamed: "tank")
        tank.physicsBody = SKPhysicsBody(rectangleOf: tank.size)
        tank.physicsBody?.isDynamic = true
        tank.physicsBody?.categoryBitMask = PhysicsCategory.Tank
        tank.physicsBody?.contactTestBitMask = PhysicsCategory.Projectile
        tank.physicsBody?.collisionBitMask = PhysicsCategory.None
        
        // Determine where to spawn the truck along the Y axis
        let actualY = random(min: tank.size.height/2, max: size.height - tank.size.height/2)
        
        // Position the truck slightly off-screen along the right edge,
        // and along a random position along the Y axis as calculated above
        //        tank.position = CGPoint(x: size.width + tank.size.width/2, y: actualY)
        tank.position = CGPoint(x: size.width , y: actualY)
        
        // Add the truck to the scene
        addChild(tank)
        
        // Determine speed of the truck
        let actualDuration = random(min: CGFloat(8.0), max: CGFloat(16.0))
        
        // Create the actions
        let actionMove = SKAction.move(to: CGPoint(x: -tank.size.width/2, y: actualY), duration: TimeInterval(actualDuration))
        let actionMoveDone = SKAction.removeFromParent()
        let loseAction = SKAction.run() {
            let reveal = SKTransition.flipHorizontal(withDuration: 0.5)
            let gameOverScene = GameOverScene(size: self.size, won: false)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        tank.run(SKAction.sequence([actionMove, loseAction, actionMoveDone]))
        
        
        // 2 - Set up initial location of projectile
        let projectile = SKSpriteNode(imageNamed: "projectile")
        projectile.position = tank.position
        projectile.position.x -= 100; //align projectile start position with end of gun
        projectile.position.y += 20;
        
        projectile.physicsBody = SKPhysicsBody(circleOfRadius: projectile.size.width/2)
        projectile.physicsBody?.isDynamic = true
        projectile.physicsBody?.categoryBitMask = PhysicsCategory.TankProjectile
        projectile.physicsBody?.contactTestBitMask = PhysicsCategory.Player
        projectile.physicsBody?.collisionBitMask = PhysicsCategory.None
        projectile.physicsBody?.usesPreciseCollisionDetection = true
        
        // 3 - Determine offset of location to projectile
        var offset: CGPoint?
        if targetPlayer == true {
            offset = player.position - projectile.position
        }
        else {
            offset = CGPoint(x: -projectile.size.width/2, y: actualY) - projectile.position
        }
        
        // 4 - Bail out if you are shooting down or backwards
        //        if (offset.x < 0) { return }
        
        run(SKAction.playSoundFileNamed("tank.caf", waitForCompletion: false))
        
        // 5 - OK to add now - you've double checked position
        addChild(projectile)
        
        // 6 - Get the direction of where to shoot
        let direction = offset!.normalized()
        
        // 6a - rotate 180 Degrees to reverse direction of shot
        var rotateProjectileAction = SKAction.rotate(byAngle: CGFloat(atan(offset!.y / offset!.x)), duration:0.0)
        projectile.run(rotateProjectileAction)
        
        // 6b - rotate projectile in drection of shot
        rotateProjectileAction = SKAction.rotate(byAngle: CGFloat(Double.pi), duration:0.0)
        projectile.run(rotateProjectileAction)
        
        // 7 - Make it shoot far enough to be guaranteed off screen
        let shootAmount = direction * 1000
        
        // 8 - Add the shoot amount to the current position
        let realDest = shootAmount + projectile.position
        
        // 9 - Create the actions
        let actionMoveP = SKAction.move(to: realDest, duration: 6.0)
        let actionMoveDoneP = SKAction.removeFromParent()
        projectile.run(SKAction.sequence([actionMoveP, actionMoveDoneP]))
        
    }
    
    
    
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        
        if ammo == 0
        {
            return //cannot shoot anymore when out of ammo
        }
        ammo -= 1
        ammoLabel.text = ammomessage + "\(ammo)"
        
        
        
        // 1 - Choose one of the touches to work with
//fm        let touch = touches.anyObject() as! UITouch
        let touch = touches.first //as! UITouch
        
        let touchLocation = touch!.location(in: self)
        
        // 2 - Set up initial location of projectile
        let projectile = SKSpriteNode(imageNamed: "projectile")
        projectile.position = player.position
        projectile.position.x += 40; //align projectile start position with end of gun
        projectile.position.y -= 10;
        
        projectile.physicsBody = SKPhysicsBody(circleOfRadius: projectile.size.width/2)
        projectile.physicsBody?.isDynamic = true
        projectile.physicsBody?.categoryBitMask = PhysicsCategory.Projectile
        projectile.physicsBody?.contactTestBitMask = PhysicsCategory.Monster
        projectile.physicsBody?.collisionBitMask = PhysicsCategory.None
        projectile.physicsBody?.usesPreciseCollisionDetection = true
        
        // 3 - Determine offset of location to projectile
        let offset = touchLocation - projectile.position
        
        // 4 - Bail out if you are shooting down or backwards
        if (offset.x < 0) { return }
        
        run(SKAction.playSoundFileNamed("rifle.caf", waitForCompletion: false))
        //afconvert -f caff -d LEI16@44100 -c 1 in.wav out.caf
        
        // 5 - OK to add now - you've double checked position
        addChild(projectile)
        
        // 6 - Get the direction of where to shoot
        let direction = offset.normalized()
        
        // 6a - rotate projectile in drection of shot
        let rotateProjectileAction = SKAction.rotate(byAngle: CGFloat(atan(offset.y / offset.x)), duration:0.0)
        projectile.run(rotateProjectileAction)
        
        // 7 - Make it shoot far enough to be guaranteed off screen
        let shootAmount = direction * 1000
        
        // 8 - Add the shoot amount to the current position
        let realDest = shootAmount + projectile.position
        
        // 9 - Create the actions
        let actionMove = SKAction.move(to: realDest, duration: 2.0)
        let actionMoveDone = SKAction.removeFromParent()
        projectile.run(SKAction.sequence([actionMove, actionMoveDone]))
        
    }
    
    func projectileDidCollideWithMonster(_ projectile:SKSpriteNode, monster:SKSpriteNode) {
        
        print("Hit Monster")
        
        daeshGotten += 1
        daeshLabel.text = daeshToGetMessage + "\(bodyCount - daeshGotten)"
        
        let rotateAction = SKAction.rotate(byAngle: CGFloat(Double.pi), duration:0.25)
        let rotateActionDone = SKAction.removeFromParent()
        
        monster.physicsBody?.categoryBitMask = PhysicsCategory.None //prevent another hit while hit monster rotates and persists
        
        monster.run(SKAction.sequence([rotateAction, rotateActionDone]))
        
        projectile.removeFromParent()
        //    monster.removeFromParent()
        
        monstersDestroyed += 1
        
        scoreLabel.text = message + "\(monstersDestroyed)"
        
        if (monstersDestroyed >= bodyCount + self.appdelegate().userTotalScore) {
            
            self.appdelegate().userTotalScore = monstersDestroyed
            
            userDefaults.set(monstersDestroyed, forKey: "playerscore")
            
            motionManager.stopAccelerometerUpdates()
            let reveal = SKTransition.flipHorizontal(withDuration: 0.25)
            let gameOverScene = GameOverScene(size: self.size, won: true)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        
    }
    
    func projectileDidCollideWithTruck(_ projectile:SKSpriteNode, truck:SKSpriteNode) {
        
        daeshGotten += 1
        daeshLabel.text = daeshToGetMessage + "\(bodyCount - daeshGotten)"
        
        let monstersInTruck: Int = 5 + self.appdelegate().userTotalScore / (bodyCount * 5)   // make it more difficult the farther user goes by adding more monsters to truck
        
        for _ in 1...monstersInTruck {
            addMonsterFromTruck(truck.position) //spill out monsters when truck hit
        }
        
        print("Hit Truck")
        
        let rotateAction = SKAction.rotate(byAngle: CGFloat(Double.pi), duration:0.25)
        let rotateActionDone = SKAction.removeFromParent()
        
        truck.physicsBody?.categoryBitMask = PhysicsCategory.None //prevent another hit while hit truck rotates and persists
        
        truck.run(SKAction.sequence([rotateAction, rotateActionDone]))
        
        projectile.removeFromParent()
        //    truck.removeFromParent()
        
        monstersDestroyed += 1
        
        scoreLabel.text = message + "\(monstersDestroyed)"
        
        if (monstersDestroyed > bodyCount + self.appdelegate().userTotalScore) {
            
            self.appdelegate().userTotalScore = monstersDestroyed
            
            motionManager.stopAccelerometerUpdates()
            let reveal = SKTransition.flipHorizontal(withDuration: 0.25)
            let gameOverScene = GameOverScene(size: self.size, won: true)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
    }
    
    func projectileDidCollideWithTank(_ projectile:SKSpriteNode, tank:SKSpriteNode) {
        
        print("Hit Tank")
        
        daeshGotten += 1
        daeshLabel.text = daeshToGetMessage + "\(bodyCount - daeshGotten)"
        
        let rotateAction = SKAction.rotate(byAngle: CGFloat(Double.pi), duration:0.25)
        let rotateActionDone = SKAction.removeFromParent()
        
        tank.physicsBody?.categoryBitMask = PhysicsCategory.None //prevent another hit while hit tank rotates and persists
        
        tank.run(SKAction.sequence([rotateAction, rotateActionDone]))
        
        projectile.removeFromParent()
        //    tank.removeFromParent()
        
        monstersDestroyed += 1
        
        scoreLabel.text = message + "\(monstersDestroyed)"
        
        if (monstersDestroyed > bodyCount + self.appdelegate().userTotalScore) {
            
            self.appdelegate().userTotalScore = monstersDestroyed
            
            motionManager.stopAccelerometerUpdates()
            let reveal = SKTransition.flipHorizontal(withDuration: 0.25)
            let gameOverScene = GameOverScene(size: self.size, won: true)
            self.view?.presentScene(gameOverScene, transition: reveal)
        }
        
    }
    
    func projectileDidCollideWithPlayer(_ projectile:SKSpriteNode, player:SKSpriteNode) {
        
        print("Hit Player")
        
        let rotateAction = SKAction.rotate(byAngle: CGFloat(Double.pi), duration:0.25)
        let rotateActionDone = SKAction.removeFromParent()
        let gameEnd = SKAction.sequence([SKAction.run({self.endGame()}), SKAction.wait(forDuration: 3)])
        
        player.physicsBody?.categoryBitMask = PhysicsCategory.None //prevent another hit while hit player rotates and persists
        
        player.run(SKAction.sequence([rotateAction, gameEnd, rotateActionDone]))
        
        projectile.removeFromParent()
        //    player.removeFromParent()
        
        //monstersDestroyed++
        
        //scoreLabel.text = message + "\(monstersDestroyed)"
        
        //        if (monstersDestroyed > bodyCount + self.appdelegate().userTotalScore) {
        //
        //            self.appdelegate().userTotalScore = monstersDestroyed
        //
        //            let reveal = SKTransition.flipHorizontalWithDuration(0.25)
        //            let gameOverScene = GameOverScene(size: self.size, won: false)
        //            self.view?.presentScene(gameOverScene, transition: reveal)
        //        }
        
    }
    
    func endGame() {
        motionManager.stopAccelerometerUpdates()
        let reveal = SKTransition.flipHorizontal(withDuration: 0.25)
        let gameOverScene = GameOverScene(size: self.size, won: false)
        self.view?.presentScene(gameOverScene, transition: reveal)
    }
    
    func didBegin(_ contact: SKPhysicsContact) {
        
        // 1
        var firstBody: SKPhysicsBody
        var secondBody: SKPhysicsBody
        
        if contact.bodyA.categoryBitMask < contact.bodyB.categoryBitMask {
            firstBody = contact.bodyA
            secondBody = contact.bodyB
        }
        else {
            firstBody = contact.bodyB
            secondBody = contact.bodyA
        }
        
        // 2
        if ((firstBody.categoryBitMask & PhysicsCategory.Monster != 0) &&
            (secondBody.categoryBitMask & PhysicsCategory.Projectile != 0) &&
            secondBody.node != nil &&
            firstBody.node != nil
            ) {
                projectileDidCollideWithMonster(secondBody.node as! SKSpriteNode, monster: firstBody.node as! SKSpriteNode)
        }
        
        // 3
        if ((firstBody.categoryBitMask & PhysicsCategory.Truck != 0) &&
            (secondBody.categoryBitMask & PhysicsCategory.Projectile != 0) &&
            secondBody.node != nil &&
            firstBody.node != nil
            ) {
                projectileDidCollideWithTruck(secondBody.node as! SKSpriteNode, truck: firstBody.node as! SKSpriteNode)
        }
        
        // 4
        if ((firstBody.categoryBitMask & PhysicsCategory.Tank != 0) &&
            (secondBody.categoryBitMask & PhysicsCategory.Projectile != 0) &&
            secondBody.node != nil &&
            firstBody.node != nil
            ) {
                projectileDidCollideWithTank(secondBody.node as! SKSpriteNode, tank: firstBody.node as! SKSpriteNode)
        }
        
        // 5
        if ((firstBody.categoryBitMask & PhysicsCategory.Player != 0) &&
            (secondBody.categoryBitMask & PhysicsCategory.TankProjectile != 0) &&
            secondBody.node != nil &&
            firstBody.node != nil
            ) {
                projectileDidCollideWithPlayer(secondBody.node as! SKSpriteNode, player: firstBody.node as! SKSpriteNode)
        }
    }
    
}
