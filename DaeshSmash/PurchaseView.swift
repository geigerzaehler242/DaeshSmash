//
//  PurchaseView.swift
//  DaeshSmash
//

import StoreKit
import SwiftUI

struct PurchaseView: View {
    @EnvironmentObject private var store: StoreManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("purchase App for no Ads")
                    .font(.custom("Chalkduster", size: 28))
                    .multilineTextAlignment(.center)

                if let product = store.product {
                    VStack(spacing: 8) {
                        Text(product.displayName)
                            .font(.headline)
                        Text(product.description)
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        Text(product.displayPrice)
                            .font(.title2.weight(.semibold))
                    }
                    .padding(.horizontal)
                } else {
                    Text("Loading purchase…")
                        .foregroundStyle(.secondary)
                }

                if let statusMessage = store.statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Button {
                    Task { await store.purchase() }
                } label: {
                    Text(store.isBusy ? "Purchasing…" : "Buy")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.isBusy || store.product == nil || store.isPurchased)

                Button("restore purchase") {
                    Task { await store.restore() }
                }
                .disabled(store.isBusy)

                Spacer()
            }
            .padding(24)
            .navigationTitle("Purchase")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                await store.loadProduct()
            }
        }
    }
}
