//
//  RepresenterTests.swift
//  Yams
//
//  Created by Norio Nomura on 1/14/17.
//  Copyright (c) 2017 Yams. All rights reserved.
//

import Foundation
import XCTest
import Yams

final class RepresenterTests: XCTestCase, @unchecked Sendable {
    func testBool() throws {
        XCTAssertEqual(try Node(true), "true")
        XCTAssertEqual(try Node(false), "false")
    }

    func testData() throws {
        let base64EncodedString = """
            R0lGODlhDAAMAIQAAP//9/X17unp5WZmZgAAAOfn515eXvPz7Y6OjuDg4J+fn5\
            OTk6enp56enmlpaWNjY6Ojo4SEhP/++f/++f/++f/++f/++f/++f/++f/++f/+\
            +f/++f/++f/++f/++f/++SH+Dk1hZGUgd2l0aCBHSU1QACwAAAAADAAMAAAFLC\
            AgjoEwnuNAFOhpEMTRiggcz4BNJHrv/zCFcLiwMWYNG84BwwEeECcgggoBADs=
            """
        let data = Data(base64Encoded: base64EncodedString, options: .ignoreUnknownCharacters)!
        XCTAssertEqual(try Node(data), Node(base64EncodedString, Tag(.binary)))
    }

    func testDate() throws {
        do {
            let date = timestamp( 0, 2001, 12, 15, 02, 59, 43)
            XCTAssertEqual(try Node(date), "2001-12-15T02:59:43Z")
        }
        do { // fractional seconds
            let date = timestamp( 0, 2001, 12, 15, 02, 59, 43, 0.1)
            XCTAssertEqual(try Node(date), "2001-12-15T02:59:43.1Z")
        }
        do { // fractional seconds before the reference date (2001-01-01)
            XCTAssertEqual(try Node(Date(timeIntervalSince1970: -1.5)), "1969-12-31T23:59:58.5Z")
            XCTAssertEqual(try Node(Date(timeIntervalSince1970: 1000.25)), "1970-01-01T00:16:40.25Z")
            XCTAssertEqual(try Node(Date(timeIntervalSinceReferenceDate: -0.75)), "2000-12-31T23:59:59.25Z")
        }
    }

    func testDouble() throws {
        XCTAssertEqual(try Node(Double.infinity), ".inf")
        XCTAssertEqual(try Node(-Double.infinity), "-.inf")
        XCTAssertEqual(try Node(Double.nan), ".nan")
        XCTAssertEqual(try Node(Double(6.8523015e+5)), "6.8523015e+5")
        XCTAssertEqual(try Node(Double(6.8523015e-5)), "6.8523015e-5")
        XCTAssertEqual(try Node(Double.greatestFiniteMagnitude), "1.79769313486232e+308")
        XCTAssertEqual(try Node(Double.leastNormalMagnitude), "2.2250738585072e-308")
    }

    func testFloat() throws {
        XCTAssertEqual(try Node(Float.infinity), ".inf")
        XCTAssertEqual(try Node(-Float.infinity), "-.inf")
        XCTAssertEqual(try Node(Float.nan), ".nan")
        XCTAssertEqual(try Node(Float(6.852301e+5)), "6.852301e+5")
        XCTAssertEqual(try Node(Float(6.852301e-5)), "6.852301e-5")
        XCTAssertEqual(try Node(Float.greatestFiniteMagnitude), "3.402823e+38")
        XCTAssertEqual(try Node(Float.leastNormalMagnitude), "1.175494e-38")
    }

    func testInteger() throws {
        if MemoryLayout<Int>.size == 4 {
            XCTAssertEqual(try Node(Int.max), "2147483647")
            XCTAssertEqual(try Node(Int.min), "-2147483648")
            XCTAssertEqual(try Node(UInt.max), "4294967295")
        } else if MemoryLayout<Int>.size == 8 {
            XCTAssertEqual(try Node(Int.max), "9223372036854775807")
            XCTAssertEqual(try Node(Int.min), "-9223372036854775808")
            XCTAssertEqual(try Node(UInt.max), "18446744073709551615")
        }
        XCTAssertEqual(try Node(Int(0)), "0")
        XCTAssertEqual(try Node(UInt(0)), "0")

        XCTAssertEqual(try Node(Int16.max), "32767")
        XCTAssertEqual(try Node(Int16(0)), "0")
        XCTAssertEqual(try Node(Int16.min), "-32768")
        XCTAssertEqual(try Node(Int32.max), "2147483647")
        XCTAssertEqual(try Node(Int32(0)), "0")
        XCTAssertEqual(try Node(Int32.min), "-2147483648")
        XCTAssertEqual(try Node(Int64.max), "9223372036854775807")
        XCTAssertEqual(try Node(Int64(0)), "0")
        XCTAssertEqual(try Node(Int64.min), "-9223372036854775808")
        XCTAssertEqual(try Node(Int8.max), "127")
        XCTAssertEqual(try Node(Int8(0)), "0")
        XCTAssertEqual(try Node(Int8.min), "-128")

        XCTAssertEqual(try Node(UInt16.max), "65535")
        XCTAssertEqual(try Node(UInt16(0)), "0")
        XCTAssertEqual(try Node(UInt32.max), "4294967295")
        XCTAssertEqual(try Node(UInt32(0)), "0")
        XCTAssertEqual(try Node(UInt64.max), "18446744073709551615")
        XCTAssertEqual(try Node(UInt64(0)), "0")
        XCTAssertEqual(try Node(UInt8.max), "255")
        XCTAssertEqual(try Node(UInt8(0)), "0")
    }

    func testNSNumber() throws {
        XCTAssertEqual(try Node(NSNumber(value: 123_456_789)), "123456789")
        XCTAssertEqual(try Node(NSNumber(value: Int64.min)), "-9223372036854775808")
        XCTAssertEqual(try Node(NSNumber(value: UInt64.max)), "18446744073709551615")
        XCTAssertEqual(try Node(NSNumber(value: 1234.56789012)), "1.23456789012e+3")
        XCTAssertEqual(try Node(NSNumber(value: Float(6.852301e+5))), "6.852301e+5")
    }

    func testNSNumberFromJSONSerialization() throws {
        let json = try JSONSerialization.jsonObject(with: Data(#"{"id": 1234567890123}"#.utf8))
        XCTAssertEqual(try Yams.dump(object: json), "id: 1234567890123\n")
    }

    func testString() throws {
        XCTAssertEqual(Node("test"), "test")
    }

    func testUUID() throws {
        try XCTAssertEqual(
            Node(UUID(uuidString: "B5C6C790-BC0A-4781-9AFF-F9896E0C030C")),
            "B5C6C790-BC0A-4781-9AFF-F9896E0C030C"
        )
    }

    func testOptional() throws {
        // Optional.none
        XCTAssertEqual(try Node(Int?.none), "null")

        // Optional.some(.none)
        XCTAssertEqual(try Node(Int??.some(nil)), "null")

        // Keyed null - https://github.com/jpsim/Yams/issues/232
        let keyedNullString = """
            A: null

            """
        let keyedNullObject = try Yams.load(yaml: keyedNullString)
        let keyedNullDump = try Yams.dump(object: keyedNullObject)
        XCTAssertEqual(keyedNullDump, keyedNullString)
    }

    func testArray() throws {
        let ints = [1, 2, 3]
        XCTAssertEqual(try Node(ints), [1, 2, 3])
    }

    func testDictionary() throws {
        let stringToString = ["key": "value"]
        XCTAssertEqual(try Node(stringToString), ["key": "value"])

        let intToInt = [1: 2]
        XCTAssertEqual(try Node(intToInt), [1: 2])
    }

    func testEmptyDictionary() throws {
        XCTAssertEqual(try Yams.dump(object: NSDictionary()), "{}\n")
    }
}

extension RepresenterTests {
    static var allTests: [(String, (RepresenterTests) -> () throws -> Void)] {
        return [
            ("testBool", testBool),
            ("testData", testData),
            ("testDate", testDate),
            ("testDouble", testDouble),
            ("testFloat", testFloat),
            ("testInteger", testInteger),
            ("testNSNumber", testNSNumber),
            ("testNSNumberFromJSONSerialization", testNSNumberFromJSONSerialization),
            ("testString", testString),
            ("testUUID", testUUID),
            ("testOptional", testOptional),
            ("testArray", testArray),
            ("testDictionary", testDictionary),
            ("testEmptyDictionary", testEmptyDictionary)
        ]
    }
}
