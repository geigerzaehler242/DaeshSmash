//
//  DaeshSmashTests.swift
//  DaeshSmashTests
//

import XCTest
@testable import DaeshSmash

final class DaeshSmashTests: XCTestCase {

    func testScorePersistenceKeyIsUnchanged() {
        XCTAssertEqual(ScoreStore.defaultsKey, "playerscore")
    }

    @MainActor
    func testUnlockProductIDIsUnchanged() {
        XCTAssertEqual(StoreManager.productID, "com.pinionworks.daeshsmash.unlock")
    }
}
