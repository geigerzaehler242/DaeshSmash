//
//  MenuView.swift
//  DaeshSmash
//

import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var session: GameSession
    @EnvironmentObject private var store: StoreManager
    @State private var showPurchaseScreen = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.white
                    .onTapGesture {
                        session.startGame(size: geo.size)
                    }

                VStack(spacing: 18) {
                    Text("Stop the Daesh!")
                        .font(.custom("Chalkduster", size: 40))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                        .padding(.top, 36)
                        .allowsHitTesting(false)

                    Text("tap anywhere to start, tilt to move, tap to shoot!")
                        .font(.custom("Chalkduster", size: 20))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .allowsHitTesting(false)

                    Spacer()
                        .allowsHitTesting(false)

                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 12) {
                            Button("reset score") {
                                session.resetScore()
                            }
                            .font(.custom("Chalkduster", size: 24))
                            .foregroundStyle(.red)

                            Text("current user score: \(session.playerScore)")
                                .font(.custom("Chalkduster", size: 12))
                                .foregroundStyle(.black)
                                .allowsHitTesting(false)
                        }

                        Spacer()
                            .allowsHitTesting(false)

                        if !store.isPurchased {
                            VStack(alignment: .trailing, spacing: 12) {
                                Button("purchase App to Support Developer") {
                                    showPurchaseScreen = true
                                }
                                .font(.custom("Chalkduster", size: 24))
                                .foregroundStyle(.red)

                                Button("restore purchase") {
                                    Task { await store.restore() }
                                }
                                .font(.custom("Chalkduster", size: 24))
                                .foregroundStyle(.blue)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)

                    if let statusMessage = store.statusMessage {
                        Text(statusMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                            .allowsHitTesting(false)
                    }
                }
            }
        }
        .sheet(isPresented: $showPurchaseScreen) {
            PurchaseView()
                .environmentObject(store)
        }
        .onChange(of: store.isPurchased) { _, purchased in
            if purchased {
                showPurchaseScreen = false
            }
        }
    }
}
