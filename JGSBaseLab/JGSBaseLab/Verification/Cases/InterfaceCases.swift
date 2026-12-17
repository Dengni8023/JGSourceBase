//
//  InterfaceCases.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 22:00.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：界面 Tab 自动验证用例（UI-01 起）。
//

import Foundation
import UIKit
import JGSourceBase

/// Verification cases for the Interface tab (PRD Appendix A.2).
enum InterfaceCases {

    static let all: [VerificationCase] = [
        VerificationCase(
            id: "UI-01",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-01.title",
            purposeKey: "case.UI-01.purpose",
            expectedKey: "case.UI-01.expected",
            pageID: "U01",
            timeout: 10,
            run: runUI01
        ),
        VerificationCase(
            id: "UI-02",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-02.title",
            purposeKey: "case.UI-02.purpose",
            expectedKey: "case.UI-02.expected",
            pageID: "U01",
            timeout: 10,
            run: runUI02
        ),
        VerificationCase(
            id: "UI-03",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-03.title",
            purposeKey: "case.UI-03.purpose",
            expectedKey: "case.UI-03.expected",
            pageID: "U01",
            timeout: 10,
            run: runUI03
        ),
        VerificationCase(
            id: "UI-04",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-04.title",
            purposeKey: "case.UI-04.purpose",
            expectedKey: "case.UI-04.expected",
            pageID: "U01",
            timeout: 10,
            run: runUI04
        ),
        VerificationCase(
            id: "UI-05",
            group: .interface,
            type: .manual,
            titleKey: "case.UI-05.title",
            purposeKey: "case.UI-05.purpose",
            expectedKey: "case.UI-05.expected",
            pageID: "U01",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "UI-06",
            group: .interface,
            type: .manual,
            titleKey: "case.UI-06.title",
            purposeKey: "case.UI-06.purpose",
            expectedKey: "case.UI-06.expected",
            pageID: "U02",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "UI-07",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-07.title",
            purposeKey: "case.UI-07.purpose",
            expectedKey: "case.UI-07.expected",
            pageID: "U03",
            timeout: 10,
            run: runUI07
        ),
        VerificationCase(
            id: "UI-08",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-08.title",
            purposeKey: "case.UI-08.purpose",
            expectedKey: "case.UI-08.expected",
            pageID: "U03",
            timeout: 10,
            run: runUI08
        ),
        VerificationCase(
            id: "UI-09",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-09.title",
            purposeKey: "case.UI-09.purpose",
            expectedKey: "case.UI-09.expected",
            pageID: "U04",
            timeout: 10,
            run: runUI09
        ),
        VerificationCase(
            id: "UI-10",
            group: .interface,
            type: .automated,
            titleKey: "case.UI-10.title",
            purposeKey: "case.UI-10.purpose",
            expectedKey: "case.UI-10.expected",
            pageID: "U04",
            timeout: 10,
            run: runUI10
        ),
    ]

    // MARK: - U01 Cases (HUD)

    /// UI-01: `showLoadingHUD` adds a HUD view to the key window within 300ms.
    private static func runUI01() throws -> VerificationOutcome {
        U01HUDLabProbe.clearAllHUDs()
        guard JGSKeyWindow() != nil else {
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-01.fail", ["keyWindow=nil"]),
                actual: "keyWindow=nil"
            )
        }

        let started = Date()
        JGSLoadingHUD.show(.indicator, message: "UI-01")
        let appear = U01HUDLabProbe.waitUntil(timeout: 0.3) {
            JGSKeyWindow().map { U01HUDLabProbe.hasHUD(in: $0) } ?? false
        }
        let elapsedMs = max(0, Int((Date().timeIntervalSince(started) * 1000).rounded()))
        U01HUDLabProbe.clearAllHUDs()

        let actual = "elapsedMs=\(elapsedMs); hudFound=\(appear.satisfied)"
        if appear.satisfied {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-01.pass", [elapsedMs]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-01.fail", [actual]),
            actual: actual
        )
    }

    /// UI-02: `hideLoading` and `hideAllLoading` both remove the HUD from the key window within 500ms.
    private static func runUI02() throws -> VerificationOutcome {
        U01HUDLabProbe.clearAllHUDs()
        guard JGSKeyWindow() != nil else {
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-02.fail", ["keyWindow=nil"]),
                actual: "keyWindow=nil"
            )
        }

        // 1) hideLoading
        JGSLoadingHUD.show(.indicator, message: "UI-02")
        let appear1 = U01HUDLabProbe.waitUntil(timeout: 0.3) { U01HUDLabProbe.keyWindowHUDCount() > 0 }
        guard appear1.satisfied else {
            U01HUDLabProbe.clearAllHUDs()
            let actual = "hideLoading: hud not shown"
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-02.fail", [actual]),
                actual: actual
            )
        }
        JGSLoadingHUD.hideLoading()
        let hide1 = U01HUDLabProbe.waitUntil(timeout: 0.5) { U01HUDLabProbe.keyWindowHUDCount() == 0 }
        let hide1Ms = max(0, Int((hide1.elapsed * 1000).rounded()))

        // 2) hideAllLoading
        JGSLoadingHUD.show(.spinningCircle, message: "UI-02")
        let appear2 = U01HUDLabProbe.waitUntil(timeout: 0.3) { U01HUDLabProbe.keyWindowHUDCount() > 0 }
        guard appear2.satisfied else {
            U01HUDLabProbe.clearAllHUDs()
            let actual = "hideAllLoading: hud not shown"
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-02.fail", [actual]),
                actual: actual
            )
        }
        JGSLoadingHUD.hideAllLoading()
        let hide2 = U01HUDLabProbe.waitUntil(timeout: 0.5) { U01HUDLabProbe.keyWindowHUDCount() == 0 }
        let hide2Ms = max(0, Int((hide2.elapsed * 1000).rounded()))
        U01HUDLabProbe.clearAllHUDs()

        let actual = "hideLoading=\(hide1.satisfied ? "removed" : "stillVisible") (\(hide1Ms)ms); hideAllLoading=\(hide2.satisfied ? "removed" : "stillVisible") (\(hide2Ms)ms)"
        if hide1.satisfied && hide2.satisfied {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-02.pass", [hide1Ms, hide2Ms]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-02.fail", [actual]),
            actual: actual
        )
    }

    /// UI-03: every `JGSHUDType` case can be shown and hidden without crashing or leaving residue.
    private static func runUI03() throws -> VerificationOutcome {
        U01HUDLabProbe.clearAllHUDs()
        guard JGSKeyWindow() != nil else {
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-03.fail", ["keyWindow=nil"]),
                actual: "keyWindow=nil"
            )
        }

        let style = JGSLoadingHUDStyle.shared()
        let previousCustomView = style.customView
        let probeView = UIView()
        probeView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            probeView.widthAnchor.constraint(equalToConstant: 32),
            probeView.heightAnchor.constraint(equalToConstant: 32),
        ])
        style.customView = probeView
        defer { style.customView = previousCustomView }

        let types: [(JGSHUDType, String)] = [
            (.spinningCircle, "spinningCircle"),
            (.indicator, "indicator"),
            (.customView, "customView"),
        ]
        var failures: [String] = []
        var shownCount = 0

        for (type, name) in types {
            JGSLoadingHUD.show(type, message: "UI-03")
            U01HUDLabProbe.spinRunLoop(for: 0.1)
            if U01HUDLabProbe.keyWindowHUDCount() > 0 {
                shownCount += 1
            } else {
                failures.append("\(name):notShown")
            }
            JGSLoadingHUD.hideAllLoading()
            let removed = U01HUDLabProbe.waitUntil(timeout: 0.5) { U01HUDLabProbe.keyWindowHUDCount() == 0 }
            if !removed.satisfied {
                failures.append("\(name):notRemoved")
            }
        }

        let residualCheck = U01HUDLabProbe.waitUntil(timeout: 0.5) { U01HUDLabProbe.keyWindowHUDCount() == 0 }
        let residualCount = U01HUDLabProbe.keyWindowHUDCount()
        if !residualCheck.satisfied || residualCount > 0 {
            failures.append("residual:\(residualCount)")
        }
        U01HUDLabProbe.clearAllHUDs()

        let actual = "types=\(types.count); shown=\(shownCount); residual=\(residualCount); failures=\(failures.isEmpty ? "none" : failures.joined(separator: ","))"
        if failures.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-03.pass", [types.count]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-03.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    /// UI-04: a Toast with 1s duration appears and auto-dismisses within 1.5s.
    private static func runUI04() throws -> VerificationOutcome {
        U01HUDLabProbe.clearAllHUDs()
        guard JGSKeyWindow() != nil else {
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-04.fail", ["keyWindow=nil"]),
                actual: "keyWindow=nil"
            )
        }

        let style = JGSToastStyle.shared()
        let previousDuration = style.duration
        style.duration = 1.0
        let started = Date()
        JGSToast.show(withMessage: "UI-04", in: nil, position: .center, completion: nil)
        style.duration = previousDuration

        let appear = U01HUDLabProbe.waitUntil(timeout: 0.3) { U01HUDLabProbe.keyWindowHUDCount() > 0 }
        guard appear.satisfied else {
            let actual = "toast not shown within 300ms"
            JGSToast.hideAllToast()
            U01HUDLabProbe.clearAllHUDs()
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-04.fail", [actual]),
                actual: actual
            )
        }

        let disappear = U01HUDLabProbe.waitUntil(timeout: 1.5) { U01HUDLabProbe.keyWindowHUDCount() == 0 }
        let removalMs = max(0, Int((Date().timeIntervalSince(started) * 1000).rounded()))
        let removed = disappear.satisfied && U01HUDLabProbe.keyWindowHUDCount() == 0
        if !removed {
            JGSToast.hideAllToast()
            U01HUDLabProbe.clearAllHUDs()
        }

        let actual = "appeared=true; removed=\(removed); removalMs=\(removalMs)"
        if removed {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-04.pass", [removalMs]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-04.fail", [actual]),
            actual: actual
        )
    }

    // MARK: - U03 Cases (String & URL)

    /// UI-07: 5 string operation groups match expectations; empty / emoji inputs do not crash.
    private static func runUI07() throws -> VerificationOutcome {
        let sample = "Hello, JGSourceBase!"
        let sub = U03StringURLLab.substring(sample, range: 1..<5)
        let contains = sample.contains("JGS")
        let hasPrefix = sample.hasPrefix("Hello")
        let hasSuffix = sample.hasSuffix("Base!")
        let replaced = "a-b-a".replacingOccurrences(of: "a", with: "★")
        let trimmed = U03StringURLLab.trim("  \tJGSource Base \n ")

        var failures: [String] = []
        if sub != "ello" { failures.append("substring") }
        if !contains { failures.append("contains") }
        if !hasPrefix { failures.append("prefix") }
        if !hasSuffix { failures.append("suffix") }
        if replaced != "★-b-★" { failures.append("replace") }
        if trimmed != "JGSource Base" { failures.append("trim") }

        // Edge inputs: empty / short / emoji must be safe and deterministic.
        let emptySub = U03StringURLLab.substring("", range: 1..<5)
        let emojiSub = U03StringURLLab.substring("😀🚀", range: 0..<10)
        let emojiTrim = U03StringURLLab.trim("👋  ")
        let emojiContains = "😀🚀".contains("🚀")
        let emojiReplaced = "😀🚀".replacingOccurrences(of: "🚀", with: "✨")
        let edgesOK = emptySub.isEmpty && emojiSub == "😀🚀" && emojiTrim == "👋" && emojiContains && emojiReplaced == "😀✨"
        if !edgesOK { failures.append("edge") }

        let actual = "sub=\(sub); contains=\(contains); prefix=\(hasPrefix); suffix=\(hasSuffix); replace=\(replaced); trim=\(trimmed); edges=\(edgesOK)"
        if failures.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-07.pass", [sub, trimmed]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-07.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    /// UI-08: URL parsing, query lookup and parameter appending match expectations; invalid URL returns nil.
    private static func runUI08() throws -> VerificationOutcome {
        var failures: [String] = []

        let analysis = U03StringURLLab.analyzeURL(U03StringURLLab.defaultURL)
        let scheme = analysis.info?.scheme
        let host = analysis.info?.host
        let path = analysis.info?.path
        let query = analysis.info?.query
        if scheme != "https" { failures.append("scheme") }
        if host != "example.com" { failures.append("host") }
        if path != "/path/to/page" { failures.append("path") }
        if query != "name=jgs&lang=zh-CN" { failures.append("query") }

        let params = analysis.info?.queryParams ?? [:]
        if params["name"] != "jgs" || params["lang"] != "zh-CN" || params.count != 2 {
            failures.append("queryParams")
        }
        if let url = analysis.info?.url {
            let nsurl = url as NSURL
            if nsurl.jg_query(forKey: "name") != "jgs" || !nsurl.jg_existQuery(forKey: "lang") {
                failures.append("queryLookup")
            }
        } else {
            failures.append("url")
        }

        // Append query parameters (values encoded with `jg_URLEncode`).
        let appendParams: [(String, String)] = [("q", "中文 空格"), ("page", "2")]
        let expectedAppended = "https://example.com/search?q=%E4%B8%AD%E6%96%87%20%E7%A9%BA%E6%A0%BC&page=2"
        let appended = U03StringURLLab.appendingQuery(to: "https://example.com/search", params: appendParams)
        if appended != expectedAppended {
            failures.append("append")
        }
        let appendedURL: URL? = (appended ?? "").jg_URL
        if appendedURL?.absoluteString != expectedAppended {
            failures.append("appendURL")
        }

        // Invalid URL must yield nil (no crash).
        let invalidURL: URL? = U03StringURLLab.invalidURL.jg_URL
        if invalidURL != nil { failures.append("invalidURL") }
        if U03StringURLLab.analyzeURL(U03StringURLLab.invalidURL).info != nil {
            failures.append("invalidAnalysis")
        }
        if U03StringURLLab.analyzeURL("").info != nil {
            failures.append("emptyAnalysis")
        }

        // Chinese / whitespace inside URL is normalized by `jg_URLString`, then parsed.
        let chineseAnalysis = U03StringURLLab.analyzeURL(U03StringURLLab.chineseURL)
        let chineseParams = chineseAnalysis.info?.queryParams ?? [:]
        if chineseAnalysis.info == nil || chineseParams["keyword"] != "中文 空格" || chineseParams["lang"] != "zh-CN" {
            failures.append("chineseURL")
        }

        // Emoji / over-long inputs must not crash.
        _ = U03StringURLLab.analyzeURL("😀🚀")
        let longInput = U03StringURLLab.defaultURL + String(repeating: "a", count: U03StringURLLab.maxURLLength + 16)
        let longAnalysis = U03StringURLLab.analyzeURL(longInput)
        if longAnalysis.info == nil || longAnalysis.messageKey != "u03.info.urlTruncated" {
            failures.append("longURL")
        }

        let actual = "scheme=\(scheme ?? "nil"); host=\(host ?? "nil"); path=\(path ?? "nil"); queryParams=\(params.count); appendedMatch=\(appended == expectedAppended); invalidURLNil=\(invalidURL == nil); chineseURL=\(chineseAnalysis.info != nil); failures=\(failures.isEmpty ? "none" : failures.joined(separator: ","))"
        if failures.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-08.pass", [scheme ?? "-", host ?? "-", path ?? "-"]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-08.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    // MARK: - U04 Cases (Color & Image)

    /// UI-09: `#2563EB` (brand blue) resolves to RGB 37/99/235 (±1), 8-digit hex alpha is correct, invalid returns nil.
    private static func runUI09() throws -> VerificationOutcome {
        var failures: [String] = []

        let baseColor = U04ColorImageLab.color(hex: "#2563EB")
        let baseReadout = baseColor.flatMap { U04ColorImageLab.readout(for: $0) }
        let baseOK: Bool = {
            guard let r = baseReadout else { return false }
            return abs(r.red - 37) <= 1 && abs(r.green - 99) <= 1 && abs(r.blue - 235) <= 1 && abs(r.alpha - 1.0) <= 0.01
        }()
        if !baseOK { failures.append("rgb") }

        let alphaColor = U04ColorImageLab.color(hex: "#2563EB80")
        let alphaReadout = alphaColor.flatMap { U04ColorImageLab.readout(for: $0) }
        let expectedAlpha = 128.0 / 255.0
        let alphaOK: Bool = {
            guard let r = alphaReadout else { return false }
            return abs(r.red - 37) <= 1
                && abs(r.green - 99) <= 1
                && abs(r.blue - 235) <= 1
                && abs(r.alpha - CGFloat(expectedAlpha)) <= 0.01
        }()
        if !alphaOK { failures.append("alphaHex") }

        let invalidSamples = ["", "   ", "#12345", "#GGGGGG", "#2563EBZZ", "2563EBG", "0x12"]
        let invalidAllNil = invalidSamples.allSatisfy { sample in
            U04ColorImageLab.parseHex(sample) == nil && U04ColorImageLab.color(hex: sample) == nil
        }
        if !invalidAllNil { failures.append("invalidHex") }

        // The library hex constructor asserts on malformed input (NSCAssert only fires in Debug,
        // because `matches.copy` is always non-nil); malformed handling is covered by parseHex above.
        let libraryColor = JGSColorHexString("#2563EB")
        var libraryOK = false
        if let libraryReadout = U04ColorImageLab.readout(for: libraryColor) {
            libraryOK = abs(libraryReadout.red - 37) <= 1
                && abs(libraryReadout.green - 99) <= 1
                && abs(libraryReadout.blue - 235) <= 1
        }
        if !libraryOK { failures.append("libraryHex") }

        let actual = "rgb=\(baseReadout?.red ?? -1)/\(baseReadout?.green ?? -1)/\(baseReadout?.blue ?? -1); alpha=\(String(format: "%.3f", alphaReadout?.alpha ?? -1)); invalid=nil:\(invalidAllNil); failures=\(failures.isEmpty ? "none" : failures.joined(separator: ","))"
        if failures.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-09.pass", [
                    baseReadout?.red ?? 0,
                    baseReadout?.green ?? 0,
                    baseReadout?.blue ?? 0,
                ]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-09.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    /// UI-10: sample scales to exactly 120×120; rounded/circle clips are non-nil with unchanged size;
    /// JPEG/PNG encodings are non-empty.
    private static func runUI10() throws -> VerificationOutcome {
        var failures: [String] = []

        let source = U04ColorImageLab.sampleImage()
        let scaled = U04ColorImageLab.scaledSample(source)
        let target = U04ColorImageLab.scaledSize
        let scaledOK: Bool = {
            guard let scaled else { return false }
            return abs(scaled.size.width - target.width) <= 0.01 && abs(scaled.size.height - target.height) <= 0.01
        }()
        if !scaledOK { failures.append("scaled") }

        guard let scaled else {
            let actual = "scaled=nil; source=\(sizeText(source.size))"
            return VerificationOutcome(
                status: .failed,
                message: L10n.tr("case.UI-10.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
                actual: actual
            )
        }

        let rounded = U04ColorImageLab.roundedImage(scaled, cornerRadius: U04ColorImageLab.cornerRadius)
        let roundedOK: Bool = {
            guard let rounded else { return false }
            return abs(rounded.size.width - scaled.size.width) <= 0.01 && abs(rounded.size.height - scaled.size.height) <= 0.01
        }()
        if !roundedOK { failures.append("rounded") }

        let circle = U04ColorImageLab.circleImage(scaled)
        let circleOK: Bool = {
            guard let circle else { return false }
            return abs(circle.size.width - scaled.size.width) <= 0.01 && abs(circle.size.height - scaled.size.height) <= 0.01
        }()
        if !circleOK { failures.append("circle") }

        let jpeg = scaled.jpegData(compressionQuality: 0.8)
        let png = scaled.pngData()
        let libraryCompressed = scaled.jg_compressSizeAndQualityData(withExpectKBSize: 20, minQuality: 0.4)
        let encodedOK = (jpeg?.isEmpty == false) && (png?.isEmpty == false) && !libraryCompressed.isEmpty
        if !encodedOK { failures.append("encoding") }

        let actual = "scaled=\(sizeText(scaled.size)); rounded=\(roundedOK); circle=\(circleOK); jpeg=\(jpeg?.count ?? 0)B; png=\(png?.count ?? 0)B; libCompressed=\(libraryCompressed.count)B; failures=\(failures.isEmpty ? "none" : failures.joined(separator: ","))"
        if failures.isEmpty {
            return VerificationOutcome(
                status: .passed,
                message: L10n.tr("case.UI-10.pass", [jpeg?.count ?? 0, png?.count ?? 0]),
                actual: actual
            )
        }
        return VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.UI-10.fail", [failures.joined(separator: L10n.tr("common.listSeparator"))]),
            actual: actual
        )
    }

    // MARK: - Helpers

    private static func sizeText(_ size: CGSize) -> String {
        String(format: "%.0fx%.0f", size.width, size.height)
    }
}
