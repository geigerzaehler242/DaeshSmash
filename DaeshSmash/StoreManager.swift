//
//  StoreManager.swift
//  DaeshSmash
//

import Foundation
import StoreKit

/// StoreKit 2 replacement for the original StoreKit 1 purchase/restore flow.
/// Product ID is unchanged: `com.pinionworks.daeshsmash.unlock`.
@MainActor
final class StoreManager: ObservableObject {
    static let productID = "com.pinionworks.daeshsmash.unlock"

    @Published private(set) var isPurchased = false
    @Published private(set) var product: Product?
    @Published var statusMessage: String?
    @Published var isBusy = false

    private var updatesTask: Task<Void, Never>?

    init() {
        isPurchased = UserDefaults.standard.bool(forKey: Self.productID)
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.handle(verification: update)
            }
        }
    }

    func start() async {
        await loadProduct(reportMissing: false)
        await refreshEntitlements()
    }

    func loadProduct(reportMissing: Bool = true) async {
        do {
            let products = try await Product.products(for: [Self.productID])
            product = products.first
            if product == nil {
                if reportMissing {
                    statusMessage = "The purchase is unavailable. Check the App Store Connect product setup."
                }
            } else if statusMessage == "The purchase is unavailable. Check the App Store Connect product setup." {
                statusMessage = nil
            }
        } catch {
            if reportMissing {
                statusMessage = error.localizedDescription
            }
        }
    }

    func purchase() async {
        guard AppStore.canMakePayments else {
            statusMessage = "Purchases are not allowed on this device."
            return
        }

        if product == nil {
            await loadProduct()
        }

        guard let product else { return }

        isBusy = true
        defer { isBusy = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                await handle(verification: verification)
            case .userCancelled:
                break
            case .pending:
                statusMessage = "The purchase is waiting for approval."
            @unknown default:
                break
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    func restore() async {
        isBusy = true
        defer { isBusy = false }

        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if isPurchased {
                statusMessage = "Purchase restored."
            } else {
                statusMessage = "No previous purchase was found."
            }
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    private func handle(verification: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = verification else {
            statusMessage = "The purchase could not be verified."
            return
        }

        if transaction.productID == Self.productID && transaction.revocationDate == nil {
            unlock()
        }

        await transaction.finish()
    }

    private func refreshEntitlements() async {
        var entitled = UserDefaults.standard.bool(forKey: Self.productID)

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            if transaction.productID == Self.productID && transaction.revocationDate == nil {
                entitled = true
            }
        }

        // Keep the original UserDefaults unlock so StoreKit 1 buyers stay unlocked
        // even before StoreKit 2 reports the entitlement.
        if entitled {
            unlock()
        }
    }

    private func unlock() {
        isPurchased = true
        UserDefaults.standard.set(true, forKey: Self.productID)
    }
}
