//
//  FoundationCases.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 00:46.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：基础 Tab 自动验证用例（BASE-01 ~ BASE-16），并在结束时恢复被修改状态。
//

import Foundation
import JGSourceBase

/// Verification cases for the Foundation tab (PRD Appendix A.2 — BASE-01 ~ BASE-16).
///
/// Every case restores the state it touches (Keychain items, demo-prefixed UserDefaults keys,
/// temporary files, `LabLogConfig.shared` / `JGSLogger` and `LabLogBuffer.shared`) before returning.
enum FoundationCases {

    static let all: [VerificationCase] = [
        VerificationCase(
            id: "BASE-01",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-01.title",
            purposeKey: "case.BASE-01.purpose",
            expectedKey: "case.BASE-01.expected",
            pageID: "B01",
            timeout: 10,
            run: runBASE01
        ),
        VerificationCase(
            id: "BASE-02",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-02.title",
            purposeKey: "case.BASE-02.purpose",
            expectedKey: "case.BASE-02.expected",
            pageID: "B01",
            timeout: 10,
            run: runBASE02
        ),
        VerificationCase(
            id: "BASE-03",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-03.title",
            purposeKey: "case.BASE-03.purpose",
            expectedKey: "case.BASE-03.expected",
            pageID: "B01",
            timeout: 10,
            run: runBASE03
        ),
        VerificationCase(
            id: "BASE-04",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-04.title",
            purposeKey: "case.BASE-04.purpose",
            expectedKey: "case.BASE-04.expected",
            pageID: "B02",
            timeout: 10,
            run: runBASE04
        ),
        VerificationCase(
            id: "BASE-05",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-05.title",
            purposeKey: "case.BASE-05.purpose",
            expectedKey: "case.BASE-05.expected",
            pageID: "B02",
            timeout: 10,
            run: runBASE05
        ),
        VerificationCase(
            id: "BASE-06",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-06.title",
            purposeKey: "case.BASE-06.purpose",
            expectedKey: "case.BASE-06.expected",
            pageID: "B03",
            timeout: 10,
            run: runBASE06
        ),
        VerificationCase(
            id: "BASE-07",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-07.title",
            purposeKey: "case.BASE-07.purpose",
            expectedKey: "case.BASE-07.expected",
            pageID: "B03",
            timeout: 10,
            run: runBASE07
        ),
        VerificationCase(
            id: "BASE-08",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-08.title",
            purposeKey: "case.BASE-08.purpose",
            expectedKey: "case.BASE-08.expected",
            pageID: "B03",
            timeout: 10,
            run: runBASE08
        ),
        VerificationCase(
            id: "BASE-09",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-09.title",
            purposeKey: "case.BASE-09.purpose",
            expectedKey: "case.BASE-09.expected",
            pageID: "B03",
            timeout: 10,
            run: runBASE09
        ),
        VerificationCase(
            id: "BASE-10",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-10.title",
            purposeKey: "case.BASE-10.purpose",
            expectedKey: "case.BASE-10.expected",
            pageID: "B04",
            timeout: 10,
            run: runBASE10
        ),
        VerificationCase(
            id: "BASE-11",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-11.title",
            purposeKey: "case.BASE-11.purpose",
            expectedKey: "case.BASE-11.expected",
            pageID: "B04",
            timeout: 10,
            run: runBASE11
        ),
        VerificationCase(
            id: "BASE-12",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-12.title",
            purposeKey: "case.BASE-12.purpose",
            expectedKey: "case.BASE-12.expected",
            pageID: "B04",
            timeout: 10,
            run: runBASE12
        ),
        VerificationCase(
            id: "BASE-13",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-13.title",
            purposeKey: "case.BASE-13.purpose",
            expectedKey: "case.BASE-13.expected",
            pageID: "B04",
            timeout: 10,
            run: runBASE13
        ),
        VerificationCase(
            id: "BASE-14",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-14.title",
            purposeKey: "case.BASE-14.purpose",
            expectedKey: "case.BASE-14.expected",
            pageID: "B05",
            timeout: 10,
            run: runBASE14
        ),
        VerificationCase(
            id: "BASE-15",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-15.title",
            purposeKey: "case.BASE-15.purpose",
            expectedKey: "case.BASE-15.expected",
            pageID: "B05",
            timeout: 10,
            run: runBASE15
        ),
        VerificationCase(
            id: "BASE-16",
            group: .foundation,
            type: .automated,
            titleKey: "case.BASE-16.title",
            purposeKey: "case.BASE-16.purpose",
            expectedKey: "case.BASE-16.expected",
            pageID: "B05",
            timeout: 10,
            run: runBASE16
        ),
    ]

    // MARK: - B01 Keychain

    /// BASE-01: save -> read round trip and remove -> nil.
    private static func runBASE01() throws -> VerificationOutcome {
        let key = FoundationDemo.keychainKeyPrefix + "case01." + UUID().uuidString
        let value = "JGSBaseLab-keychain-value"
        defer { JGSKeychainUtils.remove(fromKeychain: key) }

        JGSKeychainUtils.save(toKeychain: value, forKey: key)
        let readBack = (JGSKeychainUtils.read(fromKeychain: key) as? String) ?? ""
        let writeReadMatched = readBack == value

        JGSKeychainUtils.remove(fromKeychain: key)
        let afterDelete = JGSKeychainUtils.read(fromKeychain: key)
        let deleted = afterDelete == nil

        var issues: [String] = []
        if !writeReadMatched { issues.append("writeReadMismatch") }
        if !deleted { issues.append("readAfterDeleteNotNil") }

        let actual = "key=\(key); writeReadMatch=\(writeReadMatched); readAfterDeleteNil=\(deleted)"
        return makeOutcome(
            "BASE-01",
            valid: issues.isEmpty,
            passArguments: [key],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-02: saving the same key twice overwrites the previous value.
    private static func runBASE02() throws -> VerificationOutcome {
        let key = FoundationDemo.keychainKeyPrefix + "case02." + UUID().uuidString
        let firstValue = "JGSBaseLab-value-v1"
        let secondValue = "JGSBaseLab-value-v2"
        defer { JGSKeychainUtils.remove(fromKeychain: key) }

        JGSKeychainUtils.save(toKeychain: firstValue, forKey: key)
        let firstRead = (JGSKeychainUtils.read(fromKeychain: key) as? String) ?? ""
        JGSKeychainUtils.save(toKeychain: secondValue, forKey: key)
        let secondRead = (JGSKeychainUtils.read(fromKeychain: key) as? String) ?? ""

        var issues: [String] = []
        if firstRead != firstValue { issues.append("firstValue") }
        if secondRead != secondValue { issues.append("overwrittenValue") }

        let actual = "first=\(firstRead == firstValue ? "v1" : "unexpected"); second=\(secondRead == secondValue ? "v2" : "unexpected")"
        return makeOutcome(
            "BASE-02",
            valid: issues.isEmpty,
            passArguments: [firstRead, secondRead],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-03: reading a missing key returns nil without crashing; saving nil removes safely.
    private static func runBASE03() throws -> VerificationOutcome {
        let key = FoundationDemo.keychainKeyPrefix + "case03.missing." + UUID().uuidString
        defer { JGSKeychainUtils.remove(fromKeychain: key) }

        let initialRead = JGSKeychainUtils.read(fromKeychain: key)
        JGSKeychainUtils.save(toKeychain: nil, forKey: key)
        let readAfterNilSave = JGSKeychainUtils.read(fromKeychain: key)

        var issues: [String] = []
        if initialRead != nil { issues.append("missingKeyNotNil") }
        if readAfterNilSave != nil { issues.append("nilSaveNotNil") }

        let actual = "missingReadNil=\(initialRead == nil); readAfterSaveNilNil=\(readAfterNilSave == nil)"
        return makeOutcome(
            "BASE-03",
            valid: issues.isEmpty,
            passArguments: [String(describing: initialRead)],
            issues: issues,
            actual: actual
        )
    }

    // MARK: - B02 UserDefaults

    /// BASE-04: JGSUserDefaults write -> read -> remove round trip.
    private static func runBASE04() throws -> VerificationOutcome {
        let key = FoundationDemo.userDefaultsPrefix + "case04." + UUID().uuidString
        let value = "JGSBaseLab-userdefaults-value"
        let defaults = JGSUserDefaults()
        defer { defaults.removeObject(forKey: key) }

        defaults.set(value, forKey: key)
        let stringValue = defaults.string(forKey: key)
        let objectValue = defaults.object(forKey: key) as? String
        defaults.removeObject(forKey: key)
        let afterDelete = defaults.object(forKey: key)

        var issues: [String] = []
        if stringValue != value { issues.append("stringRead") }
        if objectValue != value { issues.append("objectRead") }
        if afterDelete != nil { issues.append("delete") }

        let actual = "key=\(key); stringMatch=\(stringValue == value); objectMatch=\(objectValue == value); deleted=\(afterDelete == nil)"
        return makeOutcome(
            "BASE-04",
            valid: issues.isEmpty,
            passArguments: [key],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-05: String / Int / Double / Bool / Array / Dictionary / Data round trip.
    private static func runBASE05() throws -> VerificationOutcome {
        let base = FoundationDemo.userDefaultsPrefix + "case05." + UUID().uuidString
        let writer = JGSUserDefaults()
        let reader = JGSUserDefaults()
        let stringKey = base + ".string"
        let intKey = base + ".int"
        let doubleKey = base + ".double"
        let boolKey = base + ".bool"
        let arrayKey = base + ".array"
        let dictionaryKey = base + ".dictionary"
        let dataKey = base + ".data"
        let allKeys = [stringKey, intKey, doubleKey, boolKey, arrayKey, dictionaryKey, dataKey]
        defer { allKeys.forEach { writer.removeObject(forKey: $0) } }

        let helloData = Data("Hello".utf8)
        writer.set("JGSBaseLab", forKey: stringKey)
        writer.set(42, forKey: intKey)
        writer.set(3.5, forKey: doubleKey)
        writer.set(true, forKey: boolKey)
        writer.set(["a", "b"], forKey: arrayKey)
        writer.set(["k": "v"], forKey: dictionaryKey)
        writer.set(helloData, forKey: dataKey)

        let readString = reader.string(forKey: stringKey)
        let readInt = reader.integer(forKey: intKey)
        let readIntObject = reader.object(forKey: intKey) as? Int
        let readDouble = reader.double(forKey: doubleKey)
        let readBool = reader.bool(forKey: boolKey)
        let readArray = reader.stringArray(forKey: arrayKey)
        let readDictionary = reader.dictionary(forKey: dictionaryKey)
        let readData = reader.data(forKey: dataKey)

        var issues: [String] = []
        if readString != "JGSBaseLab" { issues.append("string") }
        if readInt != 42 || readIntObject != 42 { issues.append("int") }
        if readDouble != 3.5 { issues.append("double") }
        if readBool != true { issues.append("bool") }
        if readArray != ["a", "b"] { issues.append("array") }
        if (readDictionary?["k"] as? String) != "v" || readDictionary?.count != 1 { issues.append("dictionary") }
        if readData != helloData { issues.append("data") }

        let typeList = "String, Int, Double, Bool, Array, Dictionary, Data"
        let actual = "string=\(readString ?? "nil"); int=\(readInt); double=\(readDouble); bool=\(readBool); array=\(readArray ?? []); dictionaryCount=\(readDictionary?.count ?? -1); dataBytes=\(readData?.count ?? -1)"
        return makeOutcome(
            "BASE-05",
            valid: issues.isEmpty,
            passArguments: [typeList],
            issues: issues,
            actual: actual
        )
    }

    // MARK: - B03 JSON

    /// BASE-06: basic model parses every built-in type; null optionals degrade to nil.
    private static func runBASE06() throws -> VerificationOutcome {
        let sample = JSONDemoSamples.basicJSON
        guard let model = JSONBasicModel.jg_transform(from: sample) else {
            return makeOutcome(
                "BASE-06",
                valid: false,
                passArguments: [],
                issues: ["transformReturnedNil"],
                actual: "JSONBasicModel.jg_transform(from: basicJSON) = nil"
            )
        }

        var issues: [String] = []
        if model.id != 101 { issues.append("id") }
        if model.score != 98.5 { issues.append("score") }
        if model.active != true { issues.append("active") }
        if model.name != "JGSBaseLab" { issues.append("name") }
        if model.homepage.absoluteString != "https://example.com/docs?lang=zh" { issues.append("homepage") }
        if model.tags != ["swift", "ios"] { issues.append("tags") }
        if model.scores != ["math": 95, "code": 100] { issues.append("scores") }
        if model.note != "hello" { issues.append("note") }
        if model.optionalCount != 7 { issues.append("optionalCount") }

        let nullModel = JSONBasicModel.jg_transform(from: JSONDemoSamples.basicJSONWithNullOptionals)
        if nullModel == nil { issues.append("nullModelNil") }
        if nullModel?.id != 101 { issues.append("nullModelId") }
        if nullModel?.note != nil { issues.append("nullNote") }
        if nullModel?.optionalCount != nil { issues.append("nullOptionalCount") }

        let actual = "id=\(model.id); score=\(model.score); active=\(model.active); name=\(model.name); tags=\(model.tags); scores=\(model.scores); note=\(model.note ?? "nil"); optionalCount=\(model.optionalCount.map(String.init) ?? "nil"); nullOptionals=\(nullModel?.note == nil && nullModel?.optionalCount == nil)"
        return makeOutcome(
            "BASE-06",
            valid: issues.isEmpty,
            passArguments: ["\(model.id)", model.name, model.optionalCount.map(String.init) ?? "nil"],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-07: bridge types (NSString / NSNumber / NSArray / NSDictionary) convert both ways.
    private static func runBASE07() throws -> VerificationOutcome {
        let sample = JSONDemoSamples.bridgeJSON
        guard let model = JSONBridgeModel.jg_transform(from: sample) else {
            return makeOutcome(
                "BASE-07",
                valid: false,
                passArguments: [],
                issues: ["transformReturnedNil"],
                actual: "JSONBridgeModel.jg_transform(from: bridgeJSON) = nil"
            )
        }

        var issues: [String] = []
        let nsStringValue = model.nsString as String
        if nsStringValue != "hello" { issues.append("nsString") }
        if model.nsNumber.doubleValue != 123.5 { issues.append("nsNumber") }
        if model.nsArray.count != 3 { issues.append("nsArrayCount") }
        if model.nsDictionary.count != 2 { issues.append("nsDictionaryCount") }

        let plain = model.jg_plainValue()
        let plainDictionary = plain as? [String: Any]
        if plainDictionary == nil { issues.append("plainNotDictionary") }
        let jsonText = plain.flatMap { JSONDemoSupport.prettyJSONString($0) }
        if jsonText == nil { issues.append("plainNotValidJSON") }
        let reloaded = jsonText.flatMap { JSONBridgeModel.jg_transform(from: $0) }
        if reloaded == nil { issues.append("jsonReload") }

        let actual = "nsString=\(nsStringValue); nsNumber=\(model.nsNumber.stringValue); nsArray.count=\(model.nsArray.count); nsDictionary.count=\(model.nsDictionary.count); plainKeys=\((plainDictionary?.keys.map { $0 } ?? []).sorted()); jsonValid=\(jsonText != nil); reloaded=\(reloaded != nil)"
        return makeOutcome(
            "BASE-07",
            valid: issues.isEmpty,
            passArguments: [nsStringValue, model.nsNumber.stringValue, "\(model.nsArray.count)", "\(model.nsDictionary.count)"],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-08: enum (JGSJSONEnum) and custom JGSTransformable struct convert and round-trip.
    private static func runBASE08() throws -> VerificationOutcome {
        let sample = JSONDemoSamples.customJSON
        guard let model = JSONCustomModel.jg_transform(from: sample) else {
            return makeOutcome(
                "BASE-08",
                valid: false,
                passArguments: [],
                issues: ["transformReturnedNil"],
                actual: "JSONCustomModel.jg_transform(from: customJSON) = nil"
            )
        }

        var issues: [String] = []
        if model.status != .running || model.status.rawValue != 1 { issues.append("status") }
        if model.tag.raw != "ALPHA" { issues.append("tagNormalization") }
        if model.fallback != .done { issues.append("fallback") }

        let trimmed = JSONTagCode.jg_transform(from: "  beta  ")?.raw ?? "nil"
        if trimmed != "BETA" { issues.append("tagTrimUppercase") }

        let plain = model.jg_plainValue() as? [String: Any]
        let plainStatus = plain?["status"] as? Int
        let plainTag = plain?["tag"] as? String
        let plainFallback = plain?["fallback"] as? Int
        if plainStatus != 1 { issues.append("plainStatus") }
        if plainTag != "ALPHA" { issues.append("plainTag") }
        if plainFallback != 2 { issues.append("plainFallback") }

        let roundTripped = plain.flatMap { JSONCustomModel.jg_transform(from: $0) }
        if roundTripped != model { issues.append("roundTrip") }

        let actual = "status=\(model.status.rawValue); tag=\(model.tag.raw); fallback=\(model.fallback?.rawValue ?? -1); trimmedTag=\(trimmed); plain=\(String(describing: plain ?? [:])); roundTrip=\(roundTripped == model)"
        return makeOutcome(
            "BASE-08",
            valid: issues.isEmpty,
            passArguments: ["\(model.status.rawValue)", model.tag.raw, "\(model.fallback?.rawValue ?? -1)"],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-09: malformed inputs return nil / degrade without exceptions.
    private static func runBASE09() throws -> VerificationOutcome {
        var issues: [String] = []

        let nonObject = JSONBasicModel.jg_transform(from: JSONDemoSamples.invalidNonObjectJSON)
        if nonObject != nil { issues.append("nonObjectNotNil") }
        let plainText = JSONBasicModel.jg_transform(from: "plain text")
        if plainText != nil { issues.append("plainTextNotNil") }
        let brokenJSON = JSONBasicModel.jg_transform(from: "{broken json")
        if brokenJSON != nil { issues.append("brokenJSONNotNil") }
        let nilInput = JSONBasicModel.jg_transform(from: nil)
        if nilInput != nil { issues.append("nilInputNotNil") }

        let typeMismatch = JSONBasicModel.jg_transform(from: JSONDemoSamples.invalidTypeMismatchJSON)
        if typeMismatch != nil { issues.append("typeMismatchNotNil") }
        let missingField = JSONBasicModel.jg_transform(from: JSONDemoSamples.invalidMissingFieldJSON)
        if missingField != nil { issues.append("missingFieldNotNil") }
        let nullFields = JSONBasicModel.jg_transform(from: JSONDemoSamples.invalidNullJSON)
        if nullFields != nil { issues.append("nullFieldsNotNil") }

        let arrayInput = JSONBasicModel.jg_transform(from: "[1,2,3]")
        if arrayInput != nil { issues.append("arrayInputNotNil") }

        let nullOptionals = JSONBasicModel.jg_transform(from: JSONDemoSamples.basicJSONWithNullOptionals)
        if nullOptionals == nil { issues.append("nullOptionalsShouldDegrade") }
        if nullOptionals?.note != nil || nullOptionals?.optionalCount != nil { issues.append("nullOptionalsNotNil") }

        let nestedMissing = JSONNestedModel.jg_transform(from: "{}")
        if nestedMissing != nil { issues.append("nestedMissingNotNil") }
        let bridgeNull = JSONBridgeModel.jg_transform(from: JSONDemoSamples.invalidNullJSON)
        if bridgeNull != nil { issues.append("bridgeNullNotNil") }
        let customArray = JSONCustomModel.jg_transform(from: "[1,2,3]")
        if customArray != nil { issues.append("customArrayNotNil") }
        let customInvalidEnum = JSONCustomModel.jg_transform(from: "{\"status\":99,\"tag\":\"alpha\"}")
        if customInvalidEnum != nil { issues.append("customInvalidEnumNotNil") }
        let customBlankTag = JSONCustomModel.jg_transform(from: "{\"status\":1,\"tag\":\"   \"}")
        if customBlankTag != nil { issues.append("customBlankTagNotNil") }

        let actual = "nonObject=\(nonObject == nil ? "nil" : "non-nil"); typeMismatch=\(typeMismatch == nil ? "nil" : "non-nil"); missingField=\(missingField == nil ? "nil" : "non-nil"); nullFields=\(nullFields == nil ? "nil" : "non-nil"); nullOptionals.degraded=\(nullOptionals?.id == 101 && nullOptionals?.note == nil && nullOptionals?.optionalCount == nil)"
        return makeOutcome(
            "BASE-09",
            valid: issues.isEmpty,
            passArguments: [],
            issues: issues,
            actual: actual
        )
    }

    // MARK: - B04 Categories

    /// BASE-10: NSArray / NSDictionary safe accessors and out-of-bounds / wrong-type behavior.
    private static func runBASE10() throws -> VerificationOutcome {
        let array = B04DemoCatalog.arrayFixture as NSArray
        let dictionary = B04DemoCatalog.dictionaryFixture as NSDictionary
        let swiftArray = B04DemoCatalog.arrayFixture
        let swiftDictionary = B04DemoCatalog.dictionaryFixture
        var issues: [String] = []

        let string0 = array.jg_string(at: 0) ?? "nil"
        if string0 != "alpha" { issues.append("string0") }
        let string1 = array.jg_string(at: 1) ?? "nil"
        if string1 != "42" { issues.append("string1") }
        let number2 = array.jg_number(at: 2)?.stringValue ?? "nil"
        if number2 != "3.14" { issues.append("number2") }
        let dict3 = array.jg_dictionary(at: 3)
        let dict3Value = (dict3?["k"] as? String) ?? "nil"
        if dict3Value != "v" { issues.append("dictionary3") }

        let outOfBoundsObject: Any? = array.jg_object(at: 99)
        let outOfBoundsString = array.jg_string(at: 99)
        let wrongTypeDictionary = array.jg_dictionary(at: 0)
        let swiftOutOfBounds = swiftArray.jg_int(at: 99)
        if outOfBoundsObject != nil { issues.append("outOfBoundsObject") }
        if outOfBoundsString != nil { issues.append("outOfBoundsString") }
        if wrongTypeDictionary != nil { issues.append("wrongTypeDictionary") }
        if swiftOutOfBounds != nil { issues.append("swiftOutOfBounds") }

        let name = dictionary.jg_string(forKey: "name") ?? "nil"
        if name != "JGSBaseLab" { issues.append("dictName") }
        let count = dictionary.jg_int(forKey: "count")
        if count != 42 { issues.append("dictCount") }
        let ratio = dictionary.jg_double(forKey: "ratio")
        if ratio != 3.5 { issues.append("dictRatio") }
        let wrongType = dictionary.jg_string(forKey: "list")
        if wrongType != nil { issues.append("dictWrongType") }
        let nullObject: Any? = dictionary.jg_object(forKey: "empty")
        if nullObject != nil { issues.append("dictNull") }
        let listCount = dictionary.jg_array(forKey: "list")?.count
        if listCount != 3 { issues.append("dictArray") }
        let missing = dictionary.jg_dictionary(forKey: "missing")
        if missing != nil { issues.append("dictMissing") }
        let swiftCount = swiftDictionary.jg_int(forKey: "count")
        if swiftCount != 42 { issues.append("swiftDictInt") }
        let swiftName = swiftDictionary.jg_string(forKey: "name")
        if swiftName != "JGSBaseLab" { issues.append("swiftDictString") }

        let actual = "string0=\(string0); string1=\(string1); number2=\(number2); dict3.k=\(dict3Value); outOfBoundsObjectNil=\(outOfBoundsObject == nil); outOfBoundsStringNil=\(outOfBoundsString == nil); wrongTypeNil=\(wrongTypeDictionary == nil); dictName=\(name); dictCount=\(count); dictRatio=\(ratio); dictListCount=\(listCount.map(String.init) ?? "nil"); dictNullNil=\(nullObject == nil); dictMissingNil=\(missing == nil)"
        let passSummary = "string(0)=\(string0), string(1)=\(string1), number(2)=\(number2), dict(3).k=\(dict3Value), array.count=3, outOfBounds=nil, wrongType=nil, null=nil"
        return makeOutcome(
            "BASE-10",
            valid: issues.isEmpty,
            passArguments: [passSummary],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-11: Hex / Base64 / SHA-256 helpers against fixed "Hello" vectors.
    private static func runBASE11() throws -> VerificationOutcome {
        let data = B04DemoCatalog.helloData
        var issues: [String] = []

        let hex = data.jg_hex(.lowercase)
        let hexUpper = data.jg_hex(.uppercase)
        let hexToData = "48656c6c6f".jg_hexToData
        let hexText = "48656c6c6f".jg_hexTo ?? "nil"
        if hex != "48656c6c6f" { issues.append("hexLowercase") }
        if hexUpper != "48656C6C6F" { issues.append("hexUppercase") }
        if hexToData != data { issues.append("hexToData") }
        if hexText != "Hello" { issues.append("hexToText") }

        let base64 = data.jg_base64EncodeString
        let encodedData = "SGVsbG8=".data(using: .utf8)
        let decodedData = encodedData?.jg_base64DecodeData
        let decodedText = encodedData?.jg_base64DecodeString ?? "nil"
        if base64 != "SGVsbG8=" { issues.append("base64Encode") }
        if decodedData != data { issues.append("base64DecodeData") }
        if decodedText != "Hello" { issues.append("base64DecodeText") }

        let sha256 = data.jg_sha256(.lowercase)
        if sha256 != B04DemoCatalog.sha256HelloVector { issues.append("sha256") }
        let utf8 = data.jg_utf8String ?? "nil"
        if utf8 != "Hello" { issues.append("utf8") }

        let slice = data.subdata(in: 1..<4)
        if slice.jg_hex(.lowercase) != "656c6c" { issues.append("subdataHex") }
        if slice.jg_utf8String != "ell" { issues.append("subdataText") }

        let actual = "hex=\(hex); hexUpper=\(hexUpper); hexToDataMatch=\(hexToData == data); hexToText=\(hexText); base64=\(base64); base64RoundTrip=\(decodedData == data); sha256=\(sha256); subdata=\(slice.jg_hex(.lowercase))"
        return makeOutcome(
            "BASE-11",
            valid: issues.isEmpty,
            passArguments: [hex, base64, sha256],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-12: NSDate formatting / parsing with fixed UTC + POSIX locale.
    private static func runBASE12() throws -> VerificationOutcome {
        let format = "yyyy-MM-dd HH:mm:ss"
        let fixedText = "2023-11-14 22:13:20"
        let fixedTimestamp = B04DemoCatalog.fixedTimestamp
        let date = Date(timeIntervalSince1970: fixedTimestamp)
        var issues: [String] = []

        let formatted = (date as NSDate).jg_string(
            withFormat: format,
            timeZone: B04DemoCatalog.utcTimeZone,
            local: B04DemoCatalog.posixLocale
        )
        if formatted != fixedText { issues.append("formatUTC") }

        let parsed = NSDate.jg_date(
            with: fixedText,
            format: format,
            timeZone: B04DemoCatalog.utcTimeZone,
            local: B04DemoCatalog.posixLocale
        )
        let parsedInterval = parsed?.timeIntervalSince1970 ?? -1
        if abs(parsedInterval - fixedTimestamp) > 0.001 { issues.append("parseUTC") }

        let plainFormatted = (date as NSDate).jg_string(withFormat: format) ?? "nil"
        if plainFormatted.isEmpty || plainFormatted == format { issues.append("formatDefault") }

        let year = (date as NSDate).jg_year
        if year != 2023 { issues.append("jgYear") }

        let restored = parsed.map { $0 as Date } ?? Date(timeIntervalSince1970: 0)
        let formattedAgain = (restored as NSDate).jg_string(
            withFormat: format,
            timeZone: B04DemoCatalog.utcTimeZone,
            local: B04DemoCatalog.posixLocale
        )
        if formattedAgain != fixedText { issues.append("roundTrip") }

        let actual = "formattedUTC=\(formatted ?? "nil"); parsedInterval=\(parsedInterval); roundTrip=\(formattedAgain ?? "nil"); defaultFormatted=\(plainFormatted)"
        return makeOutcome(
            "BASE-12",
            valid: issues.isEmpty,
            passArguments: [formatted ?? "nil", "\(Int(parsedInterval.rounded()))"],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-13: NSSet / Set membership & conversion, and NSNumber type conversions.
    private static func runBASE13() throws -> VerificationOutcome {
        var issues: [String] = []

        let nsSet = NSSet(array: ["a", "b", "a"])
        if nsSet.count != 2 { issues.append("nsSetCount") }
        if !nsSet.contains("a") { issues.append("nsSetContains") }
        if nsSet.contains("z") { issues.append("nsSetNotContains") }
        let swiftSet: Set<Int> = [1, 2, 3]
        if !swiftSet.contains(2) { issues.append("swiftSetContains") }
        if Set([1, 2, 2, 3]).count != 3 { issues.append("swiftSetDeduplication") }

        let source: [Any] = [[1, 2, 2, 3], ["a", "b"]]
        let intSet: Set<Int>? = source.jg_set(at: 0)
        let stringSet: Set<String>? = source.jg_set(at: 1)
        let missingSet: Set<Int>? = source.jg_set(at: 9)
        if intSet != Set<Int>([1, 2, 3]) { issues.append("jgSetInt") }
        if stringSet != Set<String>(["a", "b"]) { issues.append("jgSetString") }
        if missingSet != nil { issues.append("jgSetMissing") }

        let number42 = NSNumber.jg_transform(from: "42") as? NSNumber
        if number42?.intValue != 42 || number42?.stringValue != "42" { issues.append("numberParseInt") }
        let numberTrue = NSNumber.jg_transform(from: "true") as? NSNumber
        if numberTrue?.boolValue != true || numberTrue?.stringValue != "1" { issues.append("numberParseBool") }
        let numberInvalid = NSNumber.jg_transform(from: "abc")
        if numberInvalid != nil { issues.append("numberParseInvalid") }
        if Int.jg_transform(from: NSNumber(value: 42)) != 42 { issues.append("intFromNumber") }
        if Double.jg_transform(from: NSNumber(value: 1.5)) != 1.5 { issues.append("doubleFromNumber") }
        if Bool.jg_transform(from: NSNumber(value: true)) != true { issues.append("boolFromNumber") }
        if String.jg_transform(from: NSNumber(value: true)) != "true" { issues.append("stringFromBool") }
        if String.jg_transform(from: NSNumber(value: 42)) != "42" { issues.append("stringFromNumber") }

        let intText = intSet.map { "\($0.sorted())" } ?? "nil"
        let stringText = stringSet.map { "\($0.sorted())" } ?? "nil"
        let actual = "NSSet.count=\(nsSet.count); contains(a)=\(nsSet.contains("a")); contains(z)=\(nsSet.contains("z")); Set<Int>.contains(2)=\(swiftSet.contains(2)); jg_set<Int>=\(intText); jg_set<String>=\(stringText); jg_setMissing=\(missingSet == nil ? "nil" : "non-nil"); number(42)=\(number42?.stringValue ?? "nil"); number(true)=\(numberTrue?.stringValue ?? "nil"); number(abc)=\(numberInvalid == nil ? "nil" : "non-nil")"
        let passSummary = "NSSet.count=2, contains(a)=true; Set<Int>.contains(2)=true; [1, 2, 3]; number(42)=42, number(true)=1, number(abc)=nil"
        return makeOutcome(
            "BASE-13",
            valid: issues.isEmpty,
            passArguments: [passSummary],
            issues: issues,
            actual: actual
        )
    }

    // MARK: - B05 Logger / File / Swizzle

    /// BASE-14: LabLogConfig -> JGSLogger sync, disabled mode, level filter and truncation rules.
    private static func runBASE14() throws -> VerificationOutcome {
        let config = LabLogConfig.shared
        let buffer = LabLogBuffer.shared

        let savedEnabled = config.isEnabled
        let savedMode = config.mode
        let savedLevel = config.level
        let savedUseNSLog = config.useNSLog
        let savedLengthLimit = config.lengthLimit
        let savedTruncating = config.truncating
        let savedSnapshot = buffer.snapshot()
        let savedCapacity = buffer.capacity

        defer {
            config.mode = savedMode
            config.level = savedLevel
            config.useNSLog = savedUseNSLog
            config.lengthLimit = savedLengthLimit
            config.truncating = savedTruncating
            // Restore the master switch last so `apply()` pushes the original mode.
            config.isEnabled = savedEnabled
            buffer.capacity = savedCapacity
            buffer.restore(savedSnapshot)
        }

        var issues: [String] = []
        let testLimit = 300 // > JGSLogger.lengthMin (0xff), below this the library treats the limit as unlimited.

        // 1) Every LabLogConfig field is pushed into JGSLogger.
        config.isEnabled = true
        config.mode = .func
        config.level = .warn
        config.useNSLog = false
        config.lengthLimit = testLimit
        config.truncating = .tail

        if config.mode != .func || config.level != .warn || config.useNSLog != false || config.lengthLimit != testLimit || config.truncating != .tail {
            issues.append("configReadBack")
        }
        if JGSLogger.mode != .func { issues.append("loggerMode") }
        if JGSLogger.level != .warn { issues.append("loggerLevel") }
        if JGSLogger.useNSLog != false { issues.append("loggerUseNSLog") }
        if JGSLogger.lengthLimit != testLimit { issues.append("loggerLengthLimit") }
        if JGSLogger.truncating != .tail { issues.append("loggerTruncating") }

        let file = "FoundationCases.swift"
        let function = "runBASE14"
        let longMessage = String(repeating: "0123456789", count: 50) // 500 characters
        let longCount = longMessage.count

        // 2) Disabled master switch -> JGSLogger.mode == .none and nothing is mirrored.
        config.isEnabled = false
        buffer.restore([])
        if JGSLogger.mode != .none { issues.append("disabledLoggerMode") }
        let appendedWhileDisabled = buffer.appendMirrored(level: .error, message: "case14-disabled", file: file, function: function, line: 0)
        if appendedWhileDisabled || !buffer.entries.isEmpty { issues.append("disabledStillAppends") }

        // 3) Level filter: level = .warn keeps warn/error only.
        config.isEnabled = true
        buffer.restore([])
        let debugAppended = buffer.appendMirrored(level: .debug, message: "case14-debug", file: file, function: function, line: 0)
        let infoAppended = buffer.appendMirrored(level: .info, message: "case14-info", file: file, function: function, line: 0)
        let warnAppended = buffer.appendMirrored(level: .warn, message: "case14-warn", file: file, function: function, line: 0)
        let errorAppended = buffer.appendMirrored(level: .error, message: "case14-error", file: file, function: function, line: 0)
        if debugAppended { issues.append("debugNotFiltered") }
        if infoAppended { issues.append("infoNotFiltered") }
        if !warnAppended { issues.append("warnFiltered") }
        if !errorAppended { issues.append("errorFiltered") }
        if buffer.entries.count != 2 { issues.append("filteredEntryCount") }
        if buffer.entries.map({ $0.level.rawValue }) != [JGSLogLevel.warn.rawValue, JGSLogLevel.error.rawValue] {
            issues.append("filteredLevels")
        }

        // 4) Truncation mirrors JGSLogger for tail / head / middle.
        config.truncating = .tail
        buffer.restore([])
        let tailAppended = buffer.appendMirrored(level: .warn, message: longMessage, file: file, function: function, line: 0)
        let expectedTail = String(longMessage.prefix(testLimit)) + "\n\n\t\t..." + " (log count: \(longCount))"
        if !tailAppended { issues.append("tailNotAppended") }
        if let last = buffer.entries.last {
            if !last.truncated { issues.append("tailNotTruncated") }
            if last.message != expectedTail { issues.append("tailContent") }
            if last.originalLength != longCount { issues.append("tailOriginalLength") }
        } else {
            issues.append("tailNoEntry")
        }

        buffer.restore([])
        let shortAppended = buffer.appendMirrored(level: .warn, message: "short message", file: file, function: function, line: 0)
        if !shortAppended || buffer.entries.last?.truncated != false || buffer.entries.last?.message != "short message" {
            issues.append("shortMessageTruncated")
        }

        config.truncating = .head
        if JGSLogger.truncating != .head { issues.append("loggerTruncatingHead") }
        buffer.restore([])
        let headAppended = buffer.appendMirrored(level: .warn, message: longMessage, file: file, function: function, line: 0)
        let expectedHead = "...\n\n\t\t" + String(longMessage.suffix(testLimit)) + " (log count: \(longCount))"
        if !headAppended { issues.append("headNotAppended") }
        if buffer.entries.last?.message != expectedHead { issues.append("headContent") }

        config.truncating = .middle
        if JGSLogger.truncating != .middle { issues.append("loggerTruncatingMiddle") }
        buffer.restore([])
        let middleAppended = buffer.appendMirrored(level: .warn, message: longMessage, file: file, function: function, line: 0)
        let expectedMiddle = String(longMessage.prefix(testLimit / 2)) + "\n\n\t\t...\n\n\t\t" + String(longMessage.suffix(testLimit / 2)) + " (log count: \(longCount))"
        if !middleAppended { issues.append("middleNotAppended") }
        if buffer.entries.last?.message != expectedMiddle { issues.append("middleContent") }

        let actual = "config(mode=\(config.mode.rawValue), level=\(config.level.rawValue), useNSLog=\(config.useNSLog), lengthLimit=\(config.lengthLimit), truncating=\(config.truncating.rawValue)); logger(mode=\(JGSLogger.mode.rawValue), level=\(JGSLogger.level.rawValue), useNSLog=\(JGSLogger.useNSLog), lengthLimit=\(JGSLogger.lengthLimit), truncating=\(JGSLogger.truncating.rawValue)); disabledAppended=\(appendedWhileDisabled); filter=debug:\(debugAppended)/info:\(infoAppended)/warn:\(warnAppended)/error:\(errorAppended); longMessageCount=\(longCount); tailTruncated=\(buffer.entries.last?.truncated ?? false)"
        let passSummary = "mode=func, level=warn, useNSLog=false, lengthLimit=\(testLimit), truncating=tail/head/middle; disabled→no append; filter keeps warn/error; 500-char message truncated per mode"
        return makeOutcome(
            "BASE-14",
            valid: issues.isEmpty,
            passArguments: [passSummary],
            issues: issues,
            actual: actual
        )
    }

    /// BASE-15: file write / read / append / exists / size / list / delete full flow with cleanup.
    private static func runBASE15() throws -> VerificationOutcome {
        let manager = FileManager.default
        let root = manager.temporaryDirectory.appendingPathComponent("jgs-foundation-case15-\(UUID().uuidString)", isDirectory: true)
        let fileName = FoundationDemo.demoFilePrefix + "case15.txt"
        let fileURL = root.appendingPathComponent(fileName)
        defer { try? manager.removeItem(at: root) }

        do {
            try manager.createDirectory(at: root, withIntermediateDirectories: true, attributes: nil)
            var issues: [String] = []

            let firstContent = FoundationFileSupport.demoInitialContent
            let appendContent = FoundationFileSupport.demoAppendContent

            // Write
            try FoundationFileSupport.writeText(firstContent, to: fileURL)
            let existsAfterWrite = FoundationFileSupport.fileExists(fileURL)
            let readAfterWrite = FoundationFileSupport.readText(at: fileURL)
            let sizeAfterWrite = FoundationFileSupport.fileSize(fileURL)
            if !existsAfterWrite { issues.append("existsAfterWrite") }
            if readAfterWrite != firstContent { issues.append("readAfterWrite") }
            if sizeAfterWrite != firstContent.utf8.count { issues.append("sizeAfterWrite") }

            // Append
            try FoundationFileSupport.appendText(appendContent, to: fileURL)
            let combined = firstContent + appendContent
            let readAfterAppend = FoundationFileSupport.readText(at: fileURL)
            let sizeAfterAppend = FoundationFileSupport.fileSize(fileURL)
            if readAfterAppend != combined { issues.append("readAfterAppend") }
            if sizeAfterAppend != combined.utf8.count { issues.append("sizeAfterAppend") }

            // List
            let listed = FoundationFileSupport.listDirectory(root) ?? []
            if listed != [fileName] { issues.append("listDirectory") }

            // MIME lookup (the only file helper JGSFileUtils provides besides plist/JSON sorting).
            let mime = JGSFileUtils.getMIMEType(ofFile: fileURL.path) ?? "nil"

            // Delete
            let removed = FoundationFileSupport.remove(fileURL)
            let existsAfterDelete = FoundationFileSupport.fileExists(fileURL)
            let readAfterDelete = FoundationFileSupport.readText(at: fileURL)
            let sizeAfterDelete = FoundationFileSupport.fileSize(fileURL)
            let listedAfterDelete = FoundationFileSupport.listDirectory(root) ?? []
            if !removed { issues.append("removeResult") }
            if existsAfterDelete { issues.append("existsAfterDelete") }
            if readAfterDelete != nil { issues.append("readAfterDelete") }
            if sizeAfterDelete != nil { issues.append("sizeAfterDelete") }
            if !listedAfterDelete.isEmpty { issues.append("listAfterDelete") }

            let actual = "file=\(fileName); writeBytes=\(firstContent.utf8.count); appendBytes=\(combined.utf8.count); listed=\(listed == [fileName]); mime=\(mime); removed=\(removed); existsAfterDelete=\(existsAfterDelete); remainingEntries=\(listedAfterDelete.count)"
            return makeOutcome(
                "BASE-15",
                valid: issues.isEmpty,
                passArguments: ["\(firstContent.utf8.count)", "\(combined.utf8.count)", mime],
                issues: issues,
                actual: actual
            )
        } catch {
            let errorText = error.localizedDescription
            return makeOutcome(
                "BASE-15",
                valid: false,
                passArguments: [],
                issues: ["error: \(errorText)"],
                actual: "error=\(errorText)"
            )
        }
    }

    /// BASE-16: JGSRuntimeSwizzledMethod swaps two methods and swapping again restores them.
    private static func runBASE16() throws -> VerificationOutcome {
        let target = FoundationCaseSwizzleTarget()
        let firstSelector = #selector(FoundationCaseSwizzleTarget.caseFirst)
        let secondSelector = #selector(FoundationCaseSwizzleTarget.caseSecond)
        var swapped = false
        defer {
            if swapped {
                JGSRuntimeSwizzledMethod(FoundationCaseSwizzleTarget.self, firstSelector, secondSelector)
            }
        }

        let beforeFirst = target.caseFirst()
        let beforeSecond = target.caseSecond()

        JGSRuntimeSwizzledMethod(FoundationCaseSwizzleTarget.self, firstSelector, secondSelector)
        swapped = true
        let swappedFirst = target.caseFirst()
        let swappedSecond = target.caseSecond()

        JGSRuntimeSwizzledMethod(FoundationCaseSwizzleTarget.self, firstSelector, secondSelector)
        swapped = false
        let restoredFirst = target.caseFirst()
        let restoredSecond = target.caseSecond()

        var issues: [String] = []
        if beforeFirst != "first" || beforeSecond != "second" { issues.append("before") }
        if swappedFirst != "second" || swappedSecond != "first" { issues.append("swapped") }
        if restoredFirst != "first" || restoredSecond != "second" { issues.append("restored") }

        let actual = "before=\(beforeFirst)/\(beforeSecond); swapped=\(swappedFirst)/\(swappedSecond); restored=\(restoredFirst)/\(restoredSecond)"
        return makeOutcome(
            "BASE-16",
            valid: issues.isEmpty,
            passArguments: ["\(beforeFirst)/\(beforeSecond)", "\(swappedFirst)/\(swappedSecond)", "\(restoredFirst)/\(restoredSecond)"],
            issues: issues,
            actual: actual
        )
    }

    // MARK: - Helpers

    private static func makeOutcome(
        _ caseID: String,
        valid: Bool,
        passArguments: [CVarArg],
        issues: [String],
        actual: String
    ) -> VerificationOutcome {
        if valid {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.\(caseID).pass", passArguments),
                actual: actual
            )
        }
        let detail = issues.isEmpty ? "unknown" : issues.joined(separator: ", ")
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.\(caseID).fail", [detail]),
            actual: actual
        )
    }
}

/// Test-only target for BASE-16 (`JGSRuntimeSwizzledMethod`).
@objcMembers
final class FoundationCaseSwizzleTarget: NSObject {
    dynamic func caseFirst() -> String { "first" }
    dynamic func caseSecond() -> String { "second" }
}
