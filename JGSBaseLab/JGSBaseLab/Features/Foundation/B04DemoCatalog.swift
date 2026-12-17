//
//  B04DemoCatalog.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:33.
//  Modified by 梅继高 on 2026/12/17 00:33.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B04 演示目录与内置输入输出数据，同时供基础验证用例使用。
//

import Foundation
import JGSourceBase

/// One clickable demo entry inside a B04 group card.
struct B04DemoItem {
    let id: String
    let titleKey: String
    let expected: String
    let run: () -> String
}

/// One B04 group card (NSArray, NSDictionary, NSSet, NSNumber, NSData, NSDate).
struct B04DemoGroup {
    let id: String
    let titleKey: String
    let noteKey: String?
    let items: [B04DemoItem]
}

/// Built-in inputs and expected outputs for B04 (also exercised by BASE-10 ~ BASE-13).
enum B04DemoCatalog {

    static let groups: [B04DemoGroup] = [
        arrayGroup,
        dictionaryGroup,
        setGroup,
        numberGroup,
        dataGroup,
        dateGroup,
    ]

    static func group(withID id: String) -> B04DemoGroup? {
        groups.first { $0.id == id }
    }

    // MARK: - Shared Fixtures

    static let arrayFixture: [Any] = ["alpha", NSNumber(value: 42), "3.14", ["k": "v"], NSNull()]

    static let dictionaryFixture: [String: Any] = [
        "name": "JGSBaseLab",
        "count": NSNumber(value: 42),
        "ratio": "3.5",
        "list": [1, 2, 3],
        "nested": ["k": "v"],
        "empty": NSNull(),
    ]

    static let helloData = Data([0x48, 0x65, 0x6c, 0x6c, 0x6f])

    static let fixedTimestamp: TimeInterval = 1_700_000_000

    static let sha256HelloVector = "185f8db32271fe25f561a6fc938b2e264306ec304eda518007d1764826381969"

    static let utcTimeZone: TimeZone = TimeZone(secondsFromGMT: 0) ?? TimeZone.current

    static let posixLocale = Locale(identifier: "en_US_POSIX")

    static func jsonString(_ object: Any) -> String {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes]),
              let string = String(data: data, encoding: .utf8) else { return "nil" }
        return string
    }

    // MARK: - NSArray / Array

    private static let arrayGroup = B04DemoGroup(
        id: "array",
        titleKey: "b04.section.array",
        noteKey: "b04.note.array",
        items: [
            B04DemoItem(
                id: "array.stringAt",
                titleKey: "b04.item.array.stringAt",
                expected: "alpha / 42",
                run: {
                    let array = arrayFixture as NSArray
                    let first = array.jg_string(at: 0) ?? "nil"
                    let second = array.jg_string(at: 1) ?? "nil"
                    return "\(first) / \(second)"
                }
            ),
            B04DemoItem(
                id: "array.numberAt",
                titleKey: "b04.item.array.numberAt",
                expected: "3.14",
                run: {
                    let array = arrayFixture as NSArray
                    return array.jg_number(at: 2)?.stringValue ?? "nil"
                }
            ),
            B04DemoItem(
                id: "array.dictionaryAt",
                titleKey: "b04.item.array.dictionaryAt",
                expected: "{\"k\":\"v\"}",
                run: {
                    let array = arrayFixture as NSArray
                    guard let dict = array.jg_dictionary(at: 3) else { return "nil" }
                    var converted: [String: Any] = [:]
                    for (key, value) in dict {
                        converted[String(describing: key)] = value
                    }
                    return jsonString(converted)
                }
            ),
            B04DemoItem(
                id: "array.outOfBounds",
                titleKey: "b04.item.array.outOfBounds",
                expected: "nil / nil / nil",
                run: {
                    let array = arrayFixture as NSArray
                    let outOfBounds: Any? = array.jg_object(at: 99)
                    let first = outOfBounds.map { String(describing: $0) } ?? "nil"
                    let wrongType = array.jg_dictionary(at: 0)
                    let second = wrongType.map { String(describing: $0) } ?? "nil"
                    let third = arrayFixture.jg_int(at: 99).map { String(describing: $0) } ?? "nil"
                    return "\(first) / \(second) / \(third)"
                }
            ),
        ]
    )

    // MARK: - NSDictionary / Dictionary

    private static let dictionaryGroup = B04DemoGroup(
        id: "dictionary",
        titleKey: "b04.section.dictionary",
        noteKey: "b04.note.dictionary",
        items: [
            B04DemoItem(
                id: "dictionary.stringForKey",
                titleKey: "b04.item.dict.stringForKey",
                expected: "JGSBaseLab / 42 / JGSBaseLab",
                run: {
                    let dictionary = dictionaryFixture as NSDictionary
                    let a = dictionary.jg_string(forKey: "name") ?? "nil"
                    let b = dictionary.jg_string(forKey: "count") ?? "nil"
                    let c = dictionaryFixture.jg_string(forKey: "name") ?? "nil"
                    return "\(a) / \(b) / \(c)"
                }
            ),
            B04DemoItem(
                id: "dictionary.numberForKey",
                titleKey: "b04.item.dict.numberForKey",
                expected: "42 / 3.5 / 42",
                run: {
                    let dictionary = dictionaryFixture as NSDictionary
                    let count = dictionary.jg_int(forKey: "count")
                    let ratio = dictionary.jg_double(forKey: "ratio")
                    let swiftCount = dictionaryFixture.jg_int(forKey: "count") ?? -1
                    return "\(count) / \(ratio) / \(swiftCount)"
                }
            ),
            B04DemoItem(
                id: "dictionary.safeAccess",
                titleKey: "b04.item.dict.safeAccess",
                expected: "nil / nil / 3 / nil",
                run: {
                    let dictionary = dictionaryFixture as NSDictionary
                    let wrongType = dictionary.jg_string(forKey: "list") ?? "nil"
                    let objectValue: Any? = dictionary.jg_object(forKey: "empty")
                    let nullValue = objectValue.map { String(describing: $0) } ?? "nil"
                    let listCount = dictionary.jg_array(forKey: "list")?.count ?? -1
                    let missing = dictionary.jg_dictionary(forKey: "missing")?.description ?? "nil"
                    return "\(wrongType) / \(nullValue) / \(listCount) / \(missing)"
                }
            ),
            B04DemoItem(
                id: "dictionary.merge",
                titleKey: "b04.item.dict.merge",
                expected: "{\"a\":3,\"b\":2}",
                run: {
                    // Library does not provide a merge API; standard Swift Dictionary merging is used.
                    let merged = ["a": 1].merging(["b": 2, "a": 3]) { _, new in new }
                    return jsonString(merged)
                }
            ),
        ]
    )

    // MARK: - NSSet / Set

    private static let setGroup = B04DemoGroup(
        id: "set",
        titleKey: "b04.section.set",
        noteKey: "b04.note.set",
        items: [
            B04DemoItem(
                id: "set.empty",
                titleKey: "b04.item.set.empty",
                expected: "true / true",
                run: {
                    let emptyNS = NSSet().count == 0
                    let emptySwift = Set<Int>().isEmpty
                    return "\(emptyNS ? "true" : "false") / \(emptySwift ? "true" : "false")"
                }
            ),
            B04DemoItem(
                id: "set.contains",
                titleKey: "b04.item.set.contains",
                expected: "true / false / true",
                run: {
                    let nsSet = NSSet(array: ["a", "b", "a"])
                    let swiftSet: Set<Int> = [1, 2, 3]
                    let a = nsSet.contains("a") ? "true" : "false"
                    let z = nsSet.contains("z") ? "true" : "false"
                    let two = swiftSet.contains(2) ? "true" : "false"
                    return "\(a) / \(z) / \(two)"
                }
            ),
            B04DemoItem(
                id: "set.convert",
                titleKey: "b04.item.set.convert",
                expected: "2 / [1, 2, 3] / [a, b] / nil",
                run: {
                    let nsSet = NSSet(array: ["a", "b", "a"])
                    let converted = Set(nsSet.allObjects.compactMap { $0 as? String }).sorted()
                    let ints: [Int] = [1, 2, 2, 3]
                    let strings: [String] = ["a", "b"]
                    let source: [Any] = [ints, strings]
                    let intSet: Set<Int>? = source.jg_set(at: 0)
                    let stringSet: Set<String>? = source.jg_set(at: 1)
                    let missing: Set<Int>? = source.jg_set(at: 9)
                    let intsText = intSet.map { "\($0.sorted())" } ?? "nil"
                    let stringsText = stringSet.map { "\($0.sorted())" } ?? "nil"
                    return "\(nsSet.count) / \(intsText) / \(stringsText) / \(missing == nil ? "nil" : "non-nil")"
                }
            ),
        ]
    )

    // MARK: - NSNumber

    private static let numberGroup = B04DemoGroup(
        id: "number",
        titleKey: "b04.section.number",
        noteKey: "b04.note.number",
        items: [
            B04DemoItem(
                id: "number.parse",
                titleKey: "b04.item.number.parse",
                expected: "42 / 1 / nil",
                run: {
                    let number = (NSNumber.jg_transform(from: "42") as? NSNumber)?.stringValue ?? "nil"
                    let boolean = (NSNumber.jg_transform(from: "true") as? NSNumber)?.stringValue ?? "nil"
                    let invalid = (NSNumber.jg_transform(from: "abc") as? NSNumber)?.stringValue ?? "nil"
                    return "\(number) / \(boolean) / \(invalid)"
                }
            ),
            B04DemoItem(
                id: "number.convert",
                titleKey: "b04.item.number.convert",
                expected: "42 / 1.5 / true",
                run: {
                    let intValue = Int.jg_transform(from: NSNumber(value: 42)).map(String.init) ?? "nil"
                    let doubleValue = Double.jg_transform(from: NSNumber(value: 1.5)).map { "\($0)" } ?? "nil"
                    let boolValue = Bool.jg_transform(from: NSNumber(value: true)).map { $0 ? "true" : "false" } ?? "nil"
                    return "\(intValue) / \(doubleValue) / \(boolValue)"
                }
            ),
            B04DemoItem(
                id: "number.string",
                titleKey: "b04.item.number.string",
                expected: "true / 42",
                run: {
                    let boolString = String.jg_transform(from: NSNumber(value: true)) ?? "nil"
                    let numberString = String.jg_transform(from: NSNumber(value: 42)) ?? "nil"
                    return "\(boolString) / \(numberString)"
                }
            ),
            B04DemoItem(
                id: "number.format",
                titleKey: "b04.item.number.format",
                expected: "1234567.5 / 1,234,567.5",
                run: {
                    let number = NSNumber(value: 1234567.5)
                    let formatter = NumberFormatter()
                    formatter.locale = posixLocale
                    formatter.numberStyle = .decimal
                    formatter.usesGroupingSeparator = true
                    formatter.groupingSeparator = ","
                    formatter.groupingSize = 3
                    formatter.decimalSeparator = "."
                    formatter.minimumFractionDigits = 0
                    formatter.maximumFractionDigits = 3
                    let formatted = formatter.string(from: number) ?? "nil"
                    return "\(number.stringValue) / \(formatted)"
                }
            ),
        ]
    )

    // MARK: - NSData

    private static let dataGroup = B04DemoGroup(
        id: "data",
        titleKey: "b04.section.data",
        noteKey: "b04.note.data",
        items: [
            B04DemoItem(
                id: "data.hex",
                titleKey: "b04.item.data.hex",
                expected: "48656c6c6f / true / Hello",
                run: {
                    let hex = helloData.jg_hex(.lowercase)
                    let roundTrip = "48656c6c6f".jg_hexToData == helloData
                    let text = "48656c6c6f".jg_hexTo ?? "nil"
                    return "\(hex) / \(roundTrip ? "true" : "false") / \(text)"
                }
            ),
            B04DemoItem(
                id: "data.base64",
                titleKey: "b04.item.data.base64",
                expected: "SGVsbG8= / true / Hello",
                run: {
                    let encoded = helloData.jg_base64EncodeString
                    let payload = "SGVsbG8=".data(using: .utf8)
                    let decodedData = payload?.jg_base64DecodeData
                    let decodedText = payload?.jg_base64DecodeString ?? "nil"
                    let roundTrip = decodedData == helloData
                    return "\(encoded) / \(roundTrip ? "true" : "false") / \(decodedText)"
                }
            ),
            B04DemoItem(
                id: "data.sha256",
                titleKey: "b04.item.data.sha256",
                expected: sha256HelloVector,
                run: {
                    return helloData.jg_sha256(.lowercase)
                }
            ),
            B04DemoItem(
                id: "data.subdata",
                titleKey: "b04.item.data.subdata",
                expected: "656c6c / ell",
                run: {
                    // Sub-data slicing comes from Foundation; hex/utf8 helpers come from the library.
                    let slice = helloData.subdata(in: 1..<4)
                    let hex = slice.jg_hex(.lowercase)
                    let text = slice.jg_utf8String ?? "nil"
                    return "\(hex) / \(text)"
                }
            ),
        ]
    )

    // MARK: - NSDate

    private static let dateGroup = B04DemoGroup(
        id: "date",
        titleKey: "b04.section.date",
        noteKey: "b04.note.date",
        items: [
            B04DemoItem(
                id: "date.formatUTC",
                titleKey: "b04.item.date.formatUTC",
                expected: "2023-11-14 22:13:20",
                run: {
                    let date = Date(timeIntervalSince1970: fixedTimestamp) as NSDate
                    return date.jg_string(withFormat: "yyyy-MM-dd HH:mm:ss", timeZone: utcTimeZone, local: posixLocale) ?? "nil"
                }
            ),
            B04DemoItem(
                id: "date.parseUTC",
                titleKey: "b04.item.date.parseUTC",
                expected: "1700000000",
                run: {
                    let parsed = NSDate.jg_date(
                        with: "2023-11-14 22:13:20",
                        format: "yyyy-MM-dd HH:mm:ss",
                        timeZone: utcTimeZone,
                        local: posixLocale
                    )
                    guard let parsed else { return "nil" }
                    return "\(Int64(parsed.timeIntervalSince1970))"
                }
            ),
            B04DemoItem(
                id: "date.components",
                titleKey: "b04.item.date.components",
                expected: "2023 / 11 / false",
                run: {
                    let date = Date(timeIntervalSince1970: fixedTimestamp) as NSDate
                    let leap = date.jg_isLeapYear ? "true" : "false"
                    return "\(date.jg_year) / \(date.jg_month) / \(leap)"
                }
            ),
            B04DemoItem(
                id: "date.arithmetic",
                titleKey: "b04.item.date.arithmetic",
                expected: "86400 / true / true",
                run: {
                    let fixed = Date(timeIntervalSince1970: fixedTimestamp)
                    let next = (fixed as NSDate).jg_date(byAddingDays: 1)
                    let delta = next.map { Int(($0.timeIntervalSince(fixed)).rounded()) } ?? -1
                    let today = (Date() as NSDate).jg_isToday ? "true" : "false"
                    let yesterdayDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
                    let yesterday = (yesterdayDate as NSDate).jg_isYesterday ? "true" : "false"
                    return "\(delta) / \(today) / \(yesterday)"
                }
            ),
        ]
    )
}
