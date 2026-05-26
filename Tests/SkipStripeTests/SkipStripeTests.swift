// Copyright 2023–2026 Skip
// SPDX-License-Identifier: MPL-2.0

import XCTest
import OSLog
import Foundation
@testable import SkipStripe

let logger: Logger = Logger(subsystem: "SkipStripe", category: "Tests")

@available(macOS 13, *)
final class SkipStripeTests: XCTestCase {

    func testSkipStripe() throws {
        logger.log("running testSkipStripe")
        XCTAssertEqual(1 + 2, 3, "basic test")
    }

    func testDecodeType() throws {
        // load the TestData.json file from the Resources folder and decode it into a struct
        let resourceURL: URL = try XCTUnwrap(Bundle.module.url(forResource: "TestData", withExtension: "json"))
        let testData = try JSONDecoder().decode(TestData.self, from: Data(contentsOf: resourceURL))
        XCTAssertEqual("SkipStripe", testData.testModuleName)
    }

    // The platform mapping (`platformCollectionMode` etc.) only exists on iOS/Android, so it can't be
    // exercised here. These assertions guard the cross-platform wrapper surface: the field defaults
    // (all `.automatic`, matching the Stripe SDK default → no behavior change when unset), per-field
    // overrides, and value/Equatable semantics — the contract the app's billing-collection setup relies on.
    // Note: enum cases are written out fully (e.g. `Mode.always`) rather than as leading-dot shorthand
    // because Skip transpiles this test module too, and its type inference can't resolve a bare `.always`
    // to a nested enum case.
    func testBillingDetailsCollectionConfigurationDefaults() throws {
        typealias BDCC = StripePaymentConfiguration.BillingDetailsCollectionConfiguration
        typealias Mode = BDCC.CollectionMode
        typealias AddrMode = BDCC.AddressCollectionMode
        let defaults = BDCC()
        XCTAssertEqual(defaults.name, Mode.automatic)
        XCTAssertEqual(defaults.phone, Mode.automatic)
        XCTAssertEqual(defaults.email, Mode.automatic)
        XCTAssertEqual(defaults.address, AddrMode.automatic)
        XCTAssertEqual(defaults.attachDefaultsToPaymentMethod, false)
        // unset on the parent config by default
        let config = StripePaymentConfiguration(merchantName: "M", customerID: "c", ephemeralKeySecret: "e", clientSecret: "s")
        XCTAssertNil(config.billingDetailsCollectionConfiguration)
    }

    func testBillingDetailsCollectionConfigurationOverrides() throws {
        typealias BDCC = StripePaymentConfiguration.BillingDetailsCollectionConfiguration
        typealias Mode = BDCC.CollectionMode
        typealias AddrMode = BDCC.AddressCollectionMode
        // mirrors the iOS app's setup: collect name + email always, leave the rest automatic
        var bdcc = BDCC()
        bdcc.name = Mode.always
        bdcc.email = Mode.always
        XCTAssertEqual(bdcc.name, Mode.always)
        XCTAssertEqual(bdcc.email, Mode.always)
        XCTAssertEqual(bdcc.phone, Mode.automatic)
        XCTAssertEqual(bdcc.address, AddrMode.automatic)
        // value semantics + Equatable
        XCTAssertEqual(bdcc, BDCC(name: Mode.always, email: Mode.always))
        XCTAssertNotEqual(bdcc, BDCC())
        XCTAssertEqual(BDCC(address: AddrMode.full).address, AddrMode.full)
        XCTAssertEqual(BDCC(address: AddrMode.never).address, AddrMode.never)
    }

}

struct TestData : Codable, Hashable {
    var testModuleName: String
}
