//
//  GameViewController.swift
//  DaeshSmash
//
//

import UIKit
import SpriteKit
//import iAd
import StoreKit


class GameViewController: UIViewController, /*ADBannerViewDelegate,*/ SKProductsRequestDelegate, SKPaymentTransactionObserver, GameStartPurchaseDelegate {
    
    let userDefaults = UserDefaults.standard
    
//    var adBannerView: ADBannerView = ADBannerView()
    
    func appdelegate() -> AppDelegate {
        return UIApplication.shared.delegate as! AppDelegate
    }
    
    func didTapPurchaseButton() { //this is called as delegate in gamestart scene!!
        
        print("About to fetch the products")
        //check that we are allow to make the purchase.
        if (AppStore.canMakePayments)
        {
            let productsRequest: SKProductsRequest = SKProductsRequest(productIdentifiers: appdelegate().productID)
            productsRequest.delegate = self
            productsRequest.start()
            
            print("Fetching Products")
        }
        else {
            print("cannot make purchases")
        }
    }
    
    func didTapRestoreButton() { //this is called as delegate in gamestart scene!!
        SKPaymentQueue.default().restoreCompletedTransactions()
    }
    
//    func loadAds() {
        
//        let SH = UIScreen.main.bounds.size.height
//        let SW = UIScreen.main.bounds.size.width
        
        //adBannerView = self.appdelegate().adBannerView //if you want to share common iad
//        adBannerView = ADBannerView(frame: CGRect.zero)
//        adBannerView.frame = CGRect(x: 0, y: SH - 25, width: SW, height: 0)
//        adBannerView.delegate = self
//        adBannerView.isHidden = true
//        view.addSubview(adBannerView)
//    }
    
    override func viewDidLoad() {
        
        super.viewDidLoad()
        
//        let defaults = NSUserDefaults.standardUserDefaults()
        
        //read from user defaults the current total monsters destroyed from each level
        var playerscore: Int? = userDefaults.object(forKey: "playerscore") as! Int?
        if(playerscore == nil) {
            playerscore = 0
            userDefaults.set(playerscore, forKey: "playerscore")
            userDefaults.synchronize()
        }
        else {
            self.appdelegate().userTotalScore = userDefaults.object(forKey: "playerscore") as! Int
        }
        
        
        let scene = GameStartScene(size: view.bounds.size)
        let skView = view as! SKView
        skView.showsFPS = false
        skView.showsNodeCount = false
        skView.ignoresSiblingOrder = true
        scene.scaleMode = .resizeFill
        
        skView.presentScene(scene)
        
        scene.delegateM = self  //delegate for use when user purchases game in start scene
        self.appdelegate().gameViewController = self
        
        if (userDefaults.bool(forKey: appdelegate().productString) == false) //dont show ads if app was purchased
        {
            //self.canDisplayBannerAds = true
//            loadAds() //iAd
        }
        
//        SKPaymentQueue.default().add(self)
    }
    
    override var prefersStatusBarHidden : Bool {
        return true
    }
    
    
    
    
    
    
    // MARK: - Storekit
    
    //received from Apple an SKProductsResponse with products inside it.
    func productsRequest(_ request: SKProductsRequest, didReceive response: SKProductsResponse) {
        
        print("got the request from Apple")
        
        let count : Int = response.products.count
        
        if (count > 0) {
            
//            var validProducts = response.products
            let validProduct: SKProduct = response.products[0] 
            
            if ( appdelegate().productID.contains(validProduct.productIdentifier) ) {
                
                print(validProduct.localizedTitle)
                print(validProduct.localizedDescription)
                print(validProduct.price)
                buyProduct(validProduct)
            }
            else {
                print("invalid product: \(validProduct.productIdentifier)")
            }
        } else {
            print("error: there were no products in response. check itunes connect setup")
        }
    }
    
    //initialize an SKPayment with the product we passed in and then we send the payment to the queue
    func buyProduct(_ product: SKProduct) {
        
        print("Sending the Payment Request to Apple")
        let payment = SKPayment(product: product)
        SKPaymentQueue.default().add(payment)
    }
    
    func request(_ request: SKRequest, didFailWithError error: Error) {
        print("\(error)");
    }
    
    //rely on the observer to know when Apple processes the transaction.
    func paymentQueue(_ queue: SKPaymentQueue, updatedTransactions transactions: [SKPaymentTransaction])    {
        print("Received Payment Transaction Response from Apple")
        
        for transaction: AnyObject in transactions {
            
            if let trans: SKPaymentTransaction = transaction as? SKPaymentTransaction {
                
                switch trans.transactionState {
                    
                case .purchased:
                    
                    print("Product Purchased")
                    provideContentForProductIdentifier(transaction.payment.productIdentifier)
                    SKPaymentQueue.default().finishTransaction(transaction as! SKPaymentTransaction)
//                    purchaseInAppButton.hidden = true
                    
                case .failed:
                    
                    print("Purchased Failed");
                    SKPaymentQueue.default().finishTransaction(transaction as! SKPaymentTransaction)
                    
                case .restored:
                    
                    print("Product Purchase Restored")
                    provideContentForProductIdentifier(transaction.original!!.payment.productIdentifier)
                    SKPaymentQueue.default().finishTransaction(transaction as! SKPaymentTransaction)
//                    purchaseInAppButton.hidden = true
                    
                default:
                    break
                }
            }
        }
    }
    
    func provideContentForProductIdentifier(_ productIdentifier: String) {
        
        appdelegate().purchasedProductIdentifiers.append(productIdentifier)
        
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: productIdentifier)
        defaults.synchronize()
        
    }

    
    
    // MARK: - iAd
//    func bannerViewWillLoadAd(_ banner: ADBannerView!) {
//        
//        print("Ad about to load")
//    }
//    
//    func bannerViewDidLoadAd(_ banner: ADBannerView!) {
//        
//        UIView.beginAnimations(nil , context: nil)
//        UIView.setAnimationDuration(1)
//        
//        adBannerView.isHidden = false
//        
//        adBannerView.alpha = 1
//        print("Displaying the Ad")
//        
//        UIView.commitAnimations()
//    }
//    
//    func bannerViewActionDidFinish(_ banner: ADBannerView!) {
//        
//        print("Close the Ad")
//        
//        //unpause game here
//        let skView = self.view as! SKView
//        skView.isPaused = false
//        
//    }
//    
//    func bannerViewActionShouldBegin(_ banner: ADBannerView!, willLeaveApplication willLeave: Bool) -> Bool {
//        
//        //pause game here
//        
//        //      if let scene = GameScene.unarchiveFromFile("GameScene") as? GameScene {
//        // Configure the view.
//        let skView = self.view as! SKView
//        skView.isPaused = true
//        //      }
//        
//        print("Leave the application to the Ad")
//        return true
//    }
//    
//    func bannerView(_ banner: ADBannerView!, didFailToReceiveAdWithError error: Error!) {
//        
//        
//        UIView.beginAnimations(nil , context: nil)
//        UIView.setAnimationDuration(1)
//        
//        adBannerView.alpha = 0
//        
//        print("Ad is not available")
//        
//        UIView.commitAnimations()
//    }

    
    
}
