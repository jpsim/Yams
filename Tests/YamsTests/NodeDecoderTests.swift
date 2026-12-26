//
//  NodeDecoderTests.swift
//  
//
//  Created by Rob Napier on 6/3/23.
//

import Foundation
import XCTest
import Yams

final class NodeDecoderTests: XCTestCase {
    func testAliasCannotReferToAPreviousDocument() throws {
        let parser = try Parser(yaml: "--- &value first\n--- *value")
        XCTAssertNotNil(try parser.nextRoot())
        XCTAssertThrowsError(try parser.nextRoot())
    }

    func testDecodeAllDocuments() throws {
        let source = """
        ---
        value: 1
        ---
        value: 2
        """
        struct Document: Decodable {
            static let suffixKey = CodingUserInfoKey(rawValue: "suffix")!
            enum CodingKeys: String, CodingKey { case value }
            let value: String
            init(from decoder: Decoder) throws {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                let number = try container.decode(Int.self, forKey: .value)
                let suffix = decoder.userInfo[Self.suffixKey] as? String ?? ""
                value = "\(number)\(suffix)"
            }
        }
        let decoder = YAMLDecoder(encoding: .utf16)
        let data = try XCTUnwrap(source.data(using: Parser.Encoding.utf16.swiftStringEncoding))
        let documents = try decoder.decodeAll(Document.self, from: data, userInfo: [Document.suffixKey: "!"])
        XCTAssertEqual(documents.map(\.value), ["1!", "2!"])
        XCTAssertThrowsError(try decoder.decode(Document.self, from: source))
    }

    func testDecodeAllDistinguishesEmptyStreamAndNullDocument() throws {
        let decoder = YAMLDecoder()
        XCTAssertEqual(try decoder.decodeAll(Int.self, from: "# no documents"), [])
        XCTAssertEqual(try decoder.decodeAll(Int?.self, from: "--- null\n--- 1"), [nil, 1])
    }

    func testDecodeAllResolvesAliasesInTheirOwnDocument() throws {
        let yaml = "--- [&value 1, *value]\n--- [&value 2, *value]"
        XCTAssertEqual(try YAMLDecoder().decodeAll([Int].self, from: yaml), [[1, 1], [2, 2]])
    }

    func testDecodeAllScopesAliasDereferencingStrategyToEachDocument() throws {
        final class CustomStrategy: AliasDereferencingStrategy {
            private var values: [Anchor: Value] = [:]
            private(set) var hits = 0
            subscript(_ key: Anchor) -> Value? {
                get {
                    if values[key] != nil { hits += 1 }
                    return values[key]
                }
                set { values[key] = newValue }
            }
        }
        let yaml = "--- [&value 1, *value]\n--- [&value 2, *value]"
        let custom = CustomStrategy()
        let strategies: [AliasDereferencingStrategy] = [BasicAliasDereferencingStrategy(), custom]
        for strategy in strategies {
            let decoder = YAMLDecoder()
            decoder.options.aliasDereferencingStrategy = strategy
            XCTAssertEqual(try decoder.decodeAll([Int].self, from: yaml), [[1, 1], [2, 2]])
        }
        // The caller's strategy is still used for the alias in each document.
        XCTAssertEqual(custom.hits, 2)
    }

    func testDecodeAllReportsErrorsAfterAValidDocument() {
        let decoder = YAMLDecoder()
        XCTAssertThrowsError(try decoder.decodeAll(Int.self, from: "--- 1\n--- [")) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                return XCTFail("unexpected: \(error)")
            }
            XCTAssertNotNil(context.underlyingError as? YamlError)
        }
        let invalidType = "--- {key: 1}\n--- {key: invalid}"
        XCTAssertThrowsError(try decoder.decodeAll([String: Int].self, from: invalidType)) { error in
            guard case DecodingError.typeMismatch(_, let context) = error else {
                return XCTFail("unexpected: \(error)")
            }
            XCTAssertEqual(context.codingPath.map(\.stringValue), ["key"])
        }
    }

    func testMultiLevelPartialDecode() throws {
        let yaml = """
        ---
        topLevel:
          secondLevel:
            desired:
              name: My Name
              age: 123
        """

        struct Desired: Decodable {
            var name: String
            var age: Int
        }

        let node = try Yams.compose(yaml: yaml)!

        let desiredNode = try XCTUnwrap(node["topLevel"]?["secondLevel"]?["desired"])

        let desired = try YAMLDecoder().decode(Desired.self, from: desiredNode)

        XCTAssertEqual(desired.name, "My Name")
        XCTAssertEqual(desired.age, 123)
    }

    func testDecodeExplicitStringAndNullTags() throws {
        let yaml = #"[!!str null, !!null "null", null, "null"]"#
        let values = try YAMLDecoder().decode([String?].self, from: yaml)
        XCTAssertEqual(values, ["null", nil, nil, "null"])
    }

    func testCanonicalNullRoundTrip() throws {
        let values: [String?] = [nil, "null"]
        let encoder = YAMLEncoder()
        encoder.options.canonical = true
        let yaml = try encoder.encode(values)

        XCTAssertEqual(try YAMLDecoder().decode([String?].self, from: yaml), values)
        let loaded = try XCTUnwrap(Yams.load(yaml: yaml) as? [Any])
        XCTAssertTrue(loaded.first is NSNull)
        XCTAssertEqual(loaded.last as? String, "null")
    }

    func testDecodeBools() throws {
        let yaml = """
        ---
        topLevel:
          unquotedBool: true
          explicitBool: !!bool true
          explicitStringNotBool: !!str true
          singleQuotedStringNotBool: 'true'
          doubleQuotedStringNotBool: "true"
        """

        struct TopLevel: Decodable {
            var unquotedBool: BoolOrString
            var explicitBool: BoolOrString
            var explicitStringNotBool: BoolOrString
            var singleQuotedStringNotBool: BoolOrString
            var doubleQuotedStringNotBool: BoolOrString
        }

        let node = try Yams.compose(yaml: yaml)!

        let desiredNode = try XCTUnwrap(node["topLevel"])

        let desired = try YAMLDecoder().decode(TopLevel.self, from: desiredNode)

        XCTAssertEqual(desired.unquotedBool, .bool(true))
        XCTAssertEqual(desired.explicitBool, .bool(true))
        XCTAssertEqual(desired.explicitStringNotBool, .string("true"))
        XCTAssertEqual(desired.singleQuotedStringNotBool, .string("true"))
        XCTAssertEqual(desired.doubleQuotedStringNotBool, .string("true"))
    }
}

enum BoolOrString: Equatable {
    case bool(Bool)
    case string(String)
}

extension BoolOrString: Decodable {
    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else {
            self = .string(try container.decode(String.self))
        }
    }
}
