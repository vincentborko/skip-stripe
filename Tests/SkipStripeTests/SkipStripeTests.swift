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

    // The platform mapping (`platformPrimaryColor` UIColor / Android Colors.Builder) only exists on
    // iOS/Android, but the bug-prone core — packing 0...1 sRGB components into an Android @ColorInt ARGB
    // Int (channel ordering, 0...255 scaling, rounding, clamping) — is pure arithmetic and exercised here.
    func testAppearancePrimaryColorPacking() throws {
        typealias PrimaryColor = StripePaymentConfiguration.Appearance.PrimaryColor
        // Channel ordering + scaling, verified by extracting each byte back out (independent of the packing
        // formula). ARGB layout: alpha bits 24-31, red 16-23, green 8-15, blue 0-7.
        let c = PrimaryColor(red: 0.2, green: 0.4, blue: 0.6, opacity: 0.8).argbColorInt
        XCTAssertEqual((c >> 24) & 0xFF, 204, "alpha = 0.8 * 255")
        XCTAssertEqual((c >> 16) & 0xFF, 51, "red = 0.2 * 255")
        XCTAssertEqual((c >> 8) & 0xFF, 102, "green = 0.4 * 255")
        XCTAssertEqual(c & 0xFF, 153, "blue = 0.6 * 255")
        // opacity defaults to fully opaque (alpha 255)
        XCTAssertEqual((PrimaryColor(red: 0, green: 0, blue: 0).argbColorInt >> 24) & 0xFF, 255)
        // half opacity rounds 127.5 → 128
        XCTAssertEqual((PrimaryColor(red: 0, green: 0, blue: 0, opacity: 0.5).argbColorInt >> 24) & 0xFF, 128)
        // out-of-range components are clamped to 0...1 before scaling
        let clamped = PrimaryColor(red: 2.0, green: -1.0, blue: 0.5, opacity: 5.0).argbColorInt
        XCTAssertEqual((clamped >> 16) & 0xFF, 255, "red clamps high")
        XCTAssertEqual((clamped >> 8) & 0xFF, 0, "green clamps low")
        XCTAssertEqual(clamped & 0xFF, 128, "blue 0.5 → 128")
        XCTAssertEqual((clamped >> 24) & 0xFF, 255, "opacity clamps high")
    }

    func testAppearanceDefaults() throws {
        typealias Appearance = StripePaymentConfiguration.Appearance
        // unset → nil primary color, and unset on the parent config (→ SDK default appearance, no behavior change)
        XCTAssertNil(Appearance().primaryColor)
        let config = StripePaymentConfiguration(merchantName: "M", customerID: "c", ephemeralKeySecret: "e", clientSecret: "s")
        XCTAssertNil(config.appearance)
        // default opacity is fully opaque
        XCTAssertEqual(Appearance.PrimaryColor(red: 0.1, green: 0.2, blue: 0.3).opacity, 1.0)
        // value semantics + Equatable
        let brand = Appearance.PrimaryColor(red: 0.1, green: 0.2, blue: 0.3)
        XCTAssertEqual(Appearance(primaryColor: brand), Appearance(primaryColor: brand))
        XCTAssertNotEqual(Appearance(primaryColor: brand), Appearance())
    }

}

struct TestData : Codable, Hashable {
    var testModuleName: String
}
