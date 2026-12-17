//
//  JSONDemoModels.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:32.
//  Modified by 梅继高 on 2026/12/17 00:43.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B03 演示用 JSON 模型定义与转换辅助数据。
//

import Foundation
import JGSourceBase

// MARK: - Support

/// Helpers shared by the B03 demo models and BASE-06 ~ BASE-09.
enum JSONDemoSupport {

    /// Coerces `object` (JSON string, JSON data, dictionary or NSDictionary) into `[String: Any]`.
    /// Strings must start with `{` or `[` to follow the library's own JSON collection rule.
    static func dictionary(from object: Any?) -> [String: Any]? {
        guard let object else { return nil }
        if let dict = object as? [String: Any] { return dict }
        return [String: Any].jg_transform(from: object)
    }

    /// Coerces `object` into `[Any]` (array literal, NSArray or JSON string).
    static func array(from object: Any?) -> [Any]? {
        guard let object else { return nil }
        if let array = object as? [Any] { return array }
        return [Any].jg_transform(from: object)
    }

    /// Recursively converts library plain values (including `[AnyHashable: Any]` returned by
    /// `NSDictionary.jg_plainValue()` and bridged `NSArray`/`NSDictionary`) into `[String: Any]`
    /// / `[Any]` containers accepted by `JSONSerialization`.
    static func normalizedJSONObject(_ object: Any) -> Any? {
        if object is NSNull { return NSNull() }
        if let string = object as? String { return string }
        if let number = object as? NSNumber { return number }
        if let array = object as? [Any] {
            var result: [Any] = []
            for element in array {
                guard let normalized = normalizedJSONObject(element) else { return nil }
                result.append(normalized)
            }
            return result
        }
        if let dictionary = object as? [String: Any] {
            var result: [String: Any] = [:]
            for (key, value) in dictionary {
                guard let normalized = normalizedJSONObject(value) else { return nil }
                result[key] = normalized
            }
            return result
        }
        if let dictionary = object as? [AnyHashable: Any] {
            var result: [String: Any] = [:]
            for (key, value) in dictionary {
                guard let name = key.base as? String,
                      let normalized = normalizedJSONObject(value) else { return nil }
                result[name] = normalized
            }
            return result
        }
        return nil
    }

    /// Compact JSON string with deterministic key ordering; `nil` when not a valid JSON object.
    static func sortedJSONString(_ object: Any) -> String? {
        guard let normalized = normalizedJSONObject(object),
              JSONSerialization.isValidJSONObject(normalized),
              let data = try? JSONSerialization.data(withJSONObject: normalized, options: [.sortedKeys, .withoutEscapingSlashes]),
              let string = String(data: data, encoding: .utf8) else { return nil }
        return string
    }

    /// Pretty-printed JSON string with deterministic key ordering.
    static func prettyJSONString(_ object: Any) -> String? {
        guard let normalized = normalizedJSONObject(object),
              JSONSerialization.isValidJSONObject(normalized),
              let data = try? JSONSerialization.data(withJSONObject: normalized, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]),
              let string = String(data: data, encoding: .utf8) else { return nil }
        return string
    }

    /// Fragment-tolerant JSON syntax check.
    static func isValidJSON(_ string: String) -> Bool {
        guard let data = string.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])) != nil
    }
}

// MARK: - Basic Model (Int / Double / Bool / String / URL / collections / optionals)

struct JSONBasicModel: JGSTransformable, Equatable {
    let id: Int
    let score: Double
    let active: Bool
    let name: String
    let homepage: URL
    let tags: [String]
    let scores: [String: Int]
    let note: String?
    let optionalCount: Int?

    static func jg_transform(from object: Any?) -> JSONBasicModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let id = Int.jg_transform(from: dict["id"]),
              let score = Double.jg_transform(from: dict["score"]),
              let active = Bool.jg_transform(from: dict["active"]),
              let name = String.jg_transform(from: dict["name"]),
              let homepage = URL.jg_transform(from: dict["homepage"]),
              let tags = [String].jg_transform(from: dict["tags"]),
              let scores = [String: Int].jg_transform(from: dict["scores"])
        else { return nil }

        // Optionals degrade gracefully: missing key, NSNull or mismatched type -> nil.
        let note = String.jg_transform(from: dict["note"])
        let optionalCount = Int.jg_transform(from: dict["optionalCount"])
        return JSONBasicModel(
            id: id,
            score: score,
            active: active,
            name: name,
            homepage: homepage,
            tags: tags,
            scores: scores,
            note: note,
            optionalCount: optionalCount
        )
    }

    func jg_plainValue() -> Any? {
        var result: [String: Any] = [
            "id": id,
            "score": score,
            "active": active,
            "name": name,
            "homepage": homepage.absoluteString,
            "tags": tags,
            "scores": scores,
        ]
        if let note { result["note"] = note }
        if let optionalCount { result["optionalCount"] = optionalCount }
        return result
    }
}

// MARK: - Nested Model

struct JSONAuthorModel: JGSTransformable, Equatable {
    let id: Int
    let name: String
    let email: String?

    static func jg_transform(from object: Any?) -> JSONAuthorModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let id = Int.jg_transform(from: dict["id"]),
              let name = String.jg_transform(from: dict["name"]) else { return nil }
        return JSONAuthorModel(id: id, name: name, email: String.jg_transform(from: dict["email"]))
    }

    func jg_plainValue() -> Any? {
        var result: [String: Any] = ["id": id, "name": name]
        if let email { result["email"] = email }
        return result
    }
}

struct JSONItemModel: JGSTransformable, Equatable {
    let title: String
    let done: Bool
    let weight: Double

    static func jg_transform(from object: Any?) -> JSONItemModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let title = String.jg_transform(from: dict["title"]),
              let done = Bool.jg_transform(from: dict["done"]),
              let weight = Double.jg_transform(from: dict["weight"]) else { return nil }
        return JSONItemModel(title: title, done: done, weight: weight)
    }

    func jg_plainValue() -> Any? {
        return ["title": title, "done": done, "weight": weight]
    }
}

struct JSONMetaModel: JGSTransformable, Equatable {
    let version: Int
    let labels: [String]

    static func jg_transform(from object: Any?) -> JSONMetaModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let version = Int.jg_transform(from: dict["version"]),
              let labels = [String].jg_transform(from: dict["labels"]) else { return nil }
        return JSONMetaModel(version: version, labels: labels)
    }

    func jg_plainValue() -> Any? {
        return ["version": version, "labels": labels]
    }
}

struct JSONNestedModel: JGSTransformable, Equatable {
    let title: String
    let author: JSONAuthorModel
    let items: [JSONItemModel]
    let meta: JSONMetaModel?

    static func jg_transform(from object: Any?) -> JSONNestedModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let title = String.jg_transform(from: dict["title"]),
              let author = JSONAuthorModel.jg_transform(from: dict["author"]),
              let rawItems = JSONDemoSupport.array(from: dict["items"]) else { return nil }

        // Custom `JGSTransformable` structs are transformed element by element via concrete calls:
        // the library's `_collectionTransform` dispatches through `JGSTransformable.Type`, which
        // only handles built-in / bridge / RawRepresentable types.
        var items: [JSONItemModel] = []
        for raw in rawItems {
            guard let item = JSONItemModel.jg_transform(from: raw) else { return nil }
            items.append(item)
        }
        let meta = JSONMetaModel.jg_transform(from: dict["meta"])
        return JSONNestedModel(title: title, author: author, items: items, meta: meta)
    }

    func jg_plainValue() -> Any? {
        var result: [String: Any] = [
            "title": title,
            "author": author.jg_plainValue() ?? [:],
            "items": items.compactMap { $0.jg_plainValue() },
        ]
        if let meta { result["meta"] = meta.jg_plainValue() }
        return result
    }
}

// MARK: - Bridge Model (NSString / NSNumber / NSArray / NSDictionary)

struct JSONBridgeModel: JGSTransformable, Equatable {
    let nsString: NSString
    let nsNumber: NSNumber
    let nsArray: NSArray
    let nsDictionary: NSDictionary

    static func jg_transform(from object: Any?) -> JSONBridgeModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let nsString = NSString.jg_transform(from: dict["nsString"]) as? NSString,
              let nsNumber = NSNumber.jg_transform(from: dict["nsNumber"]) as? NSNumber,
              let nsArray = NSArray.jg_transform(from: dict["nsArray"]) as? NSArray,
              let nsDictionary = NSDictionary.jg_transform(from: dict["nsDictionary"]) as? NSDictionary
        else { return nil }
        return JSONBridgeModel(nsString: nsString, nsNumber: nsNumber, nsArray: nsArray, nsDictionary: nsDictionary)
    }

    func jg_plainValue() -> Any? {
        var result: [String: Any] = [:]
        result["nsString"] = nsString
        result["nsNumber"] = nsNumber
        result["nsArray"] = nsArray.jg_plainValue() ?? [Any]()
        result["nsDictionary"] = nsDictionary.jg_plainValue() ?? [AnyHashable: Any]()
        return result
    }

    static func == (lhs: JSONBridgeModel, rhs: JSONBridgeModel) -> Bool {
        return lhs.nsString == rhs.nsString
            && lhs.nsNumber == rhs.nsNumber
            && lhs.nsArray == rhs.nsArray
            && lhs.nsDictionary == rhs.nsDictionary
    }
}

// MARK: - Enum / Custom Transformable Model

/// RawRepresentable enum conforming to `JGSJSONEnum` (inherits `JGSTransformable`).
enum JSONDemoStatus: Int, JGSJSONEnum, CaseIterable {
    case idle = 0
    case running = 1
    case done = 2

    var titleKey: String {
        switch self {
        case .idle: return "b03.status.idle"
        case .running: return "b03.status.running"
        case .done: return "b03.status.done"
        }
    }
}

/// Custom `JGSTransformable` value type: normalizes the raw string to upper case when parsing.
struct JSONTagCode: JGSTransformable, Equatable {
    let raw: String

    static func jg_transform(from object: Any?) -> JSONTagCode? {
        guard let string = String.jg_transform(from: object) else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return JSONTagCode(raw: trimmed.uppercased())
    }

    func jg_plainValue() -> Any? {
        return raw
    }
}

struct JSONCustomModel: JGSTransformable, Equatable {
    let status: JSONDemoStatus
    let tag: JSONTagCode
    let fallback: JSONDemoStatus?

    static func jg_transform(from object: Any?) -> JSONCustomModel? {
        guard let dict = JSONDemoSupport.dictionary(from: object),
              let status = JSONDemoStatus.jg_transform(from: dict["status"]),
              let tag = JSONTagCode.jg_transform(from: dict["tag"]) else { return nil }
        let fallback = JSONDemoStatus.jg_transform(from: dict["fallback"])
        return JSONCustomModel(status: status, tag: tag, fallback: fallback)
    }

    func jg_plainValue() -> Any? {
        var result: [String: Any] = [
            "status": status.rawValue,
            "tag": tag.jg_plainValue() ?? tag.raw,
        ]
        if let fallback { result["fallback"] = fallback.rawValue }
        return result
    }
}

// MARK: - Samples

/// Built-in demo JSON payloads and pre-built demo instances used by B03 and BASE-06 ~ BASE-09.
enum JSONDemoSamples {

    static let basicJSON = """
    {"id":101,"score":98.5,"active":true,"name":"JGSBaseLab","homepage":"https://example.com/docs?lang=zh","tags":["swift","ios"],"scores":{"math":95,"code":100},"note":"hello","optionalCount":7}
    """

    static let basicJSONWithNullOptionals = """
    {"id":101,"score":98.5,"active":true,"name":"JGSBaseLab","homepage":"https://example.com/docs?lang=zh","tags":["swift","ios"],"scores":{"math":95,"code":100},"note":null,"optionalCount":null}
    """

    static let nestedJSON = """
    {"title":"Project","author":{"id":7,"name":"MeiJiGao","email":"dev@example.com"},"items":[{"title":"Task A","done":true,"weight":1.5},{"title":"Task B","done":false,"weight":2.25}],"meta":{"version":3,"labels":["alpha","beta"]}}
    """

    static let bridgeJSON = """
    {"nsString":"hello","nsNumber":123.5,"nsArray":["a","b",3],"nsDictionary":{"k":"v","n":2}}
    """

    static let customJSON = """
    {"status":1,"tag":"alpha","fallback":2}
    """

    static let invalidNonObjectJSON = "\"just a string\""

    static let invalidTypeMismatchJSON = """
    {"id":"not-a-number","score":98.5,"active":true,"name":"JGSBaseLab","homepage":"https://example.com","tags":[],"scores":{}}
    """

    static let invalidMissingFieldJSON = """
    {"id":101,"score":98.5,"active":true,"name":"JGSBaseLab","homepage":"https://example.com"}
    """

    static let invalidNullJSON = """
    {"id":null,"score":null,"active":null,"name":null,"homepage":null,"tags":null,"scores":null}
    """

    /// Constant literal URL; guaranteed valid by construction.
    private static let demoHomepage = URL(string: "https://example.com/docs?lang=zh") ?? URL(fileURLWithPath: "/")

    static let basicModel = JSONBasicModel(
        id: 101,
        score: 98.5,
        active: true,
        name: "JGSBaseLab",
        homepage: demoHomepage,
        tags: ["swift", "ios"],
        scores: ["math": 95, "code": 100],
        note: "hello",
        optionalCount: 7
    )

    static let nestedModel = JSONNestedModel(
        title: "Project",
        author: JSONAuthorModel(id: 7, name: "MeiJiGao", email: "dev@example.com"),
        items: [
            JSONItemModel(title: "Task A", done: true, weight: 1.5),
            JSONItemModel(title: "Task B", done: false, weight: 2.25),
        ],
        meta: JSONMetaModel(version: 3, labels: ["alpha", "beta"])
    )

    static let bridgeModel: JSONBridgeModel = {
        let array: NSArray = ["a", "b", NSNumber(value: 3)] as [Any] as NSArray
        let dictionary: NSDictionary = ["k": "v", "n": NSNumber(value: 2)] as [String: Any] as NSDictionary
        return JSONBridgeModel(
            nsString: "hello" as NSString,
            nsNumber: NSNumber(value: 123.5),
            nsArray: array,
            nsDictionary: dictionary
        )
    }()

    static let customModel = JSONCustomModel(
        status: .running,
        tag: JSONTagCode(raw: "ALPHA"),
        fallback: .done
    )
}
