//
//  U03StringURLLabSupport.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 00:26.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U03 字符串与 URL 辅助工具及演示输入输出。
//

import Foundation
import UIKit
import JGSourceBase

/// String / URL helpers shared by U03 and UI-07 ~ UI-08.
///
/// Library facts (verified against the built `JGSourceBase` module):
/// - `NSString+JGSURL` exposes `jg_URLEncode` (percent encode), `jg_URL` as `String?` (sanitized
///   URL string, Chinese characters & whitespace percent-encoded) and `jg_URL` as `URL?`.
/// - `NSString+JGSBase` exposes Base64 / Hash / Hex helpers.
/// - Truncation, contains, prefix/suffix, replace and trim are **not** exposed by the library
///   (the Swift `jg_substring` extension is `internal`), so they are implemented with Foundation
///   standard APIs here and labelled as such on the page.
/// - `NSURL+JGSBase` exposes `jg_queryItems`, `jg_queryParams`, `jg_query(forKey:)` etc.
enum U03StringURLLab {

    // MARK: - Constants

    static let maxURLLength = 2048
    static let defaultURL = "https://example.com/path/to/page?name=jgs&lang=zh-CN#section"
    static let chineseURL = "https://example.com/路径/页面?keyword=中文 空格&lang=zh-CN"
    static let invalidURL = "ht!tp://%%%"

    static let presetEnglish = "Hello, JGSourceBase!"
    static let presetChinese = "你好，JGSourceBase 👋🚀"
    static let presetWhitespace = "  \t JGSourceBase \n  "

    /// Parameters appended by the “拼接参数” demo button.
    static let demoAppendParams: [(String, String)] = [("from", "jgs"), ("keyword", "中文 空格")]

    // MARK: - Models

    struct URLInfo {
        let input: String
        let sanitized: String?
        let url: URL?
        let scheme: String?
        let host: String?
        let path: String?
        let query: String?
        let queryItems: [URLQueryItem]
        let queryParams: [String: String]
        let encoded: String?
        let decoded: String?
    }

    struct URLAnalysis {
        let info: URLInfo?
        let messageKey: String?
        let isError: Bool
    }

    // MARK: - String Helpers (Foundation standard APIs)

    /// Safe UTF-16-independent range substring based on `Character` offsets; out-of-bounds values
    /// are clamped, so empty / short / emoji strings never trap.
    static func substring(_ input: String, range: Range<Int>) -> String {
        let count = input.count
        let lower = max(0, min(range.lowerBound, count))
        let upper = max(lower, min(range.upperBound, count))
        let start = input.index(input.startIndex, offsetBy: lower)
        let end = input.index(input.startIndex, offsetBy: upper)
        return String(input[start..<end])
    }

    static func prefix(_ input: String, length: Int) -> String {
        String(input.prefix(max(0, length)))
    }

    static func suffix(_ input: String, length: Int) -> String {
        String(input.suffix(max(0, length)))
    }

    static func trim(_ input: String) -> String {
        input.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - URL Helpers (library extensions first)

    static func analyzeURL(_ raw: String) -> URLAnalysis {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return URLAnalysis(info: nil, messageKey: "u03.error.urlEmpty", isError: true)
        }

        var working = trimmed
        var truncated = false
        if working.count > maxURLLength {
            working = String(working.prefix(maxURLLength))
            truncated = true
        }

        let sanitized: String? = working.jg_URL
        let url: URL? = working.jg_URL
        let encoded: String? = working.jg_URLEncode
        let decoded: String? = working.removingPercentEncoding

        guard let url else {
            return URLAnalysis(info: nil, messageKey: "u03.error.urlInvalid", isError: true)
        }

        let nsurl = url as NSURL
        let info = URLInfo(
            input: working,
            sanitized: sanitized,
            url: url,
            scheme: url.scheme,
            host: url.host,
            path: url.path,
            query: url.query,
            queryItems: nsurl.jg_queryItems ?? [],
            queryParams: nsurl.jg_queryParams ?? [:],
            encoded: encoded,
            decoded: decoded
        )

        if truncated {
            return URLAnalysis(info: info, messageKey: "u03.info.urlTruncated", isError: false)
        }
        if url.scheme == nil || url.host == nil {
            return URLAnalysis(info: info, messageKey: "u03.info.urlIncomplete", isError: false)
        }
        return URLAnalysis(info: info, messageKey: nil, isError: false)
    }

    /// Appends `key=value` pairs (percent-encoded with the library `jg_URLEncode`) before the
    /// fragment, then normalizes the result with `jg_URL` (`String?`).
    static func appendingQuery(to base: String, params: [(String, String)]) -> String? {
        let trimmed = base.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let parts = trimmed.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
        var basePart = String(parts[0])
        let fragmentPart: String? = parts.count > 1 ? String(parts[1]) : nil

        for (key, value) in params {
            let separator: String
            if basePart.hasSuffix("?") || basePart.hasSuffix("&") {
                separator = ""
            } else {
                separator = basePart.contains("?") ? "&" : "?"
            }
            let encodedValue = value.jg_URLEncode ?? value
            basePart += "\(separator)\(key)=\(encodedValue)"
        }

        var combined = basePart
        if let fragmentPart {
            combined += "#" + fragmentPart
        }
        let sanitized: String? = combined.jg_URL
        return sanitized ?? combined
    }

    /// Deterministic, locale-independent summary of query parameters (sorted by key).
    static func queryParamsText(_ params: [String: String]) -> String? {
        guard !params.isEmpty else { return nil }
        return params.keys.sorted().map { key in
            "\(key) = \(params[key] ?? "")"
        }.joined(separator: "\n")
    }
}
