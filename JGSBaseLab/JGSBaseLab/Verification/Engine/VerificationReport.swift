//
//  VerificationReport.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:23.
//  Modified by 梅继高 on 2026/12/17 00:23.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：验证报告模型与 ISO 8601 日期编解码，定义报告序列化结构。
//

import Foundation

/// ISO 8601 date codec used by the report schema (Appendix B: dates carry a timezone offset,
/// e.g. `2026-12-16T21:30:00+08:00`). `JSONEncoder.DateEncodingStrategy.iso8601` always converts
/// to UTC with a `Z` suffix and loses the local offset, so reports encode/decode dates manually.
enum ReportDateCodec {

    static func string(from date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
        return formatter.string(from: date)
    }

    static func date(from string: String) -> Date? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let formats = [
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZZZZZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
        ]
        for format in formats {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.dateFormat = format
            if let date = formatter.date(from: trimmed) {
                return date
            }
        }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        if let date = iso.date(from: trimmed) { return date }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: trimmed)
    }

    /// Human readable formatter for Markdown (`2026-12-16 21:30:00 +0800`) and UI headers.
    static func displayString(from date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        return formatter.string(from: date)
    }

    static func compactFilenameString(from date: Date, timeZone: TimeZone = .current) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: date)
    }
}

/// JSON coding helpers for reports. Keys are sorted for deterministic exports and the encoding
/// stays UTF-8 without escaping Chinese characters.
enum VerificationReportJSON {

    static func encode(_ report: VerificationReport) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try? encoder.encode(report)
    }

    static func decode(_ data: Data) -> VerificationReport? {
        try? JSONDecoder().decode(VerificationReport.self, from: data)
    }
}

/// Sanitizes text that ends up in reports: masks obvious secret assignments, normalizes control
/// characters and enforces the Appendix B length limits (message / actual ≤ 2048, note ≤ 200).
enum ReportSanitizer {

    static let maxMessageLength = 2048
    static let maxManualNoteLength = 200

    private static let secretPatterns: [NSRegularExpression] = {
        let patterns = [
            "(?i)\\b(password|passwd|pwd|secret|token|private[_-]?key|api[_-]?key|aes[_-]?key|secret[_-]?key|key)\\s*([=:])\\s*[^\\s,;|]+",
            "(?i)\\b(-----BEGIN [A-Z ]*PRIVATE KEY-----)[\\s\\S]*?(-----END [A-Z ]*PRIVATE KEY-----)",
        ]
        return patterns.compactMap { try? NSRegularExpression(pattern: $0, options: []) }
    }()

    static func redactingSecrets(_ text: String) -> String {
        var result = text
        for regex in secretPatterns {
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            let isPEM = regex.pattern.contains("PRIVATE KEY")
            let template = isPEM ? "[REDACTED PRIVATE KEY]" : "$1$2***"
            result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: template)
        }
        return result
    }

    static func sanitize(_ text: String, maxLength: Int) -> String {
        let redacted = redactingSecrets(text)
        // Drop NUL and other non-printable control characters except newline / tab.
        let filtered = String(redacted.unicodeScalars.filter { scalar in
            if scalar == "\n" || scalar == "\t" || scalar == "\r" { return true }
            return scalar.properties.generalCategory != .control
        })
        guard maxLength > 0, filtered.count > maxLength else { return filtered }
        return String(filtered.prefix(maxLength))
    }
}

/// Localized group titles for verification groups (PRD §6.2).
enum VerificationGroupPresentation {

    static func titleKey(for group: VerificationGroup) -> String {
        switch group {
        case .device: return "verification.group.device"
        case .interface: return "verification.group.interface"
        case .security: return "verification.group.security"
        case .foundation: return "verification.group.foundation"
        case .adaptation: return "verification.group.adaptation"
        }
    }

    static func title(for group: VerificationGroup) -> String {
        L10n.tr(titleKey(for: group))
    }
}

/// Deterministic case ordering: group order (device → interface → security → foundation →
/// adaptation), then case ID ascending (zero-padded IDs ⇒ lexicographic order == Appendix A order).
enum VerificationCaseCatalog {

    static func orderedCases(_ cases: [VerificationCase] = CaseRegistry.allCases) -> [VerificationCase] {
        let groupOrder = VerificationGroup.allCases
        let indexed = Dictionary(uniqueKeysWithValues: groupOrder.enumerated().map { ($1, $0) })
        return cases.sorted { lhs, rhs in
            let lhsIndex = indexed[lhs.group] ?? Int.max
            let rhsIndex = indexed[rhs.group] ?? Int.max
            if lhsIndex != rhsIndex { return lhsIndex < rhsIndex }
            return lhs.id < rhs.id
        }
    }

    static func cases(in group: VerificationGroup, from cases: [VerificationCase] = CaseRegistry.allCases) -> [VerificationCase] {
        cases.filter { $0.group == group }.sorted { $0.id < $1.id }
    }
}

/// Builds `VerificationReport` snapshots (Appendix B).
enum VerificationReportBuilder {

    /// - Parameters:
    ///   - status: completed / cancelled
    ///   - results: actual execution results keyed by case ID
    ///   - manualIncluded: when false manual cases without a result are recorded as skipped
    ///     (LabSettings.includeManualHint == false); when true they are pendingManual.
    static func makeReport(
        status: VerificationReportStatus,
        results: [String: VerificationResult],
        generatedAt: Date = Date(),
        reportId: String = UUID().uuidString,
        manualIncluded: Bool = true
    ) -> VerificationReport {
        let ordered = VerificationCaseCatalog.orderedCases()
        var groups: [VerificationReportGroup] = []

        for group in VerificationGroup.allCases {
            let groupCases = ordered.filter { $0.group == group }
            var items: [VerificationReportCaseResult] = []
            for testCase in groupCases {
                let result = results[testCase.id]
                items.append(makeCaseResult(
                    testCase: testCase,
                    result: result,
                    reportStatus: status,
                    manualIncluded: manualIncluded,
                    fallbackStartedAt: generatedAt
                ))
            }
            groups.append(VerificationReportGroup(
                id: group.rawValue,
                title: VerificationGroupPresentation.title(for: group),
                total: items.count,
                passed: items.filter { $0.status == .passed }.count,
                failed: items.filter { $0.status == .failed }.count,
                skipped: items.filter { $0.status == .skipped }.count,
                pendingManual: items.filter { $0.status == .pendingManual }.count,
                results: items
            ))
        }

        let all = groups.flatMap(\.results)
        let environment = LabAppInfo.environmentSnapshot()
        return VerificationReport(
            schemaVersion: VerificationReport.currentSchemaVersion,
            reportId: reportId,
            generatedAt: generatedAt,
            status: status,
            app: LabAppInfo.appSnapshot(),
            library: LabAppInfo.librarySnapshot(),
            environment: environment,
            summary: VerificationReportSummary.make(from: all),
            groups: groups
        )
    }

    static func recount(group: VerificationReportGroup) -> VerificationReportGroup {
        var updated = group
        updated.total = group.results.count
        updated.passed = group.results.filter { $0.status == .passed }.count
        updated.failed = group.results.filter { $0.status == .failed }.count
        updated.skipped = group.results.filter { $0.status == .skipped }.count
        updated.pendingManual = group.results.filter { $0.status == .pendingManual }.count
        return updated
    }

    /// Converts an in-memory `VerificationResult` into a sanitized report entry.
    static func makeCaseResult(
        caseId: String,
        title: String,
        type: VerificationCaseType,
        result: VerificationResult,
        fallbackStartedAt: Date
    ) -> VerificationReportCaseResult {
        let message = ReportSanitizer.sanitize(result.message, maxLength: ReportSanitizer.maxMessageLength)
        let actual = result.actual.map { ReportSanitizer.sanitize($0, maxLength: ReportSanitizer.maxMessageLength) }
        let note = result.manualNote.map { ReportSanitizer.sanitize($0, maxLength: ReportSanitizer.maxManualNoteLength) }
        return VerificationReportCaseResult(
            caseId: caseId,
            title: title,
            type: type,
            status: result.status,
            startedAt: result.startedAt,
            durationMs: max(0, result.durationMs),
            message: message,
            actual: actual,
            manualNote: note
        )
    }

    private static func makeCaseResult(
        testCase: VerificationCase,
        result: VerificationResult?,
        reportStatus: VerificationReportStatus,
        manualIncluded: Bool,
        fallbackStartedAt: Date
    ) -> VerificationReportCaseResult {
        if let result, result.status != .notRun, result.status != .running {
            return makeCaseResult(
                caseId: testCase.id,
                title: testCase.title,
                type: testCase.type,
                result: result,
                fallbackStartedAt: fallbackStartedAt
            )
        }

        let status: VerificationStatus
        let message: String
        switch testCase.type {
        case .automated:
            status = .notRun
            message = L10n.tr(reportStatus == .cancelled ? "report.case.cancelled" : "report.case.notRun")
        case .uiTest:
            status = .skipped
            message = L10n.tr("verification.skipped.uiTest")
        case .manual:
            if manualIncluded {
                status = .pendingManual
                message = L10n.tr("verification.pendingManual")
            } else {
                status = .skipped
                message = L10n.tr("verification.skipped.manualDisabled")
            }
        }
        return VerificationReportCaseResult(
            caseId: testCase.id,
            title: testCase.title,
            type: testCase.type,
            status: status,
            startedAt: result?.startedAt ?? fallbackStartedAt,
            durationMs: result?.durationMs ?? 0,
            message: ReportSanitizer.sanitize(message, maxLength: ReportSanitizer.maxMessageLength),
            actual: nil,
            manualNote: nil
        )
    }
}
