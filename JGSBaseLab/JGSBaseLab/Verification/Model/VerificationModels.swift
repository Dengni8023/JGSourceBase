//
//  VerificationModels.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:33.
//  Modified by 梅继高 on 2026/12/17 00:23.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：验证领域模型（用例类型、结果状态、分组与报告条目）。
//

import Foundation

/// Verification case type (PRD §6.1).
enum VerificationCaseType: String, Codable {
    case automated
    case uiTest
    case manual
}

/// Verification result status (PRD §6.1).
enum VerificationStatus: String, Codable {
    case notRun
    case running
    case passed
    case failed
    case skipped
    case pendingManual
}

/// Verification group (PRD §6.2).
enum VerificationGroup: String, CaseIterable, Codable {
    case device
    case interface
    case security
    case foundation
    case adaptation
}

/// Outcome produced by a single case runner.
struct VerificationOutcome {
    let status: VerificationStatus
    let message: String
    let actual: String?
}

/// Synchronous runner for an in-process assertion case.
typealias VerificationRunner = () throws -> VerificationOutcome

/// Definition of one verification case. IDs must match PRD Appendix A exactly.
struct VerificationCase: Identifiable {
    let id: String
    let group: VerificationGroup
    let type: VerificationCaseType
    let titleKey: String
    let purposeKey: String
    let expectedKey: String
    let pageID: String?
    let timeout: TimeInterval
    let run: VerificationRunner?

    var title: String { L10n.tr(titleKey) }
    var purpose: String { L10n.tr(purposeKey) }
    var expected: String { L10n.tr(expectedKey) }
}

/// Result of one execution, persisted later by the report exporter (M3).
struct VerificationResult: Codable {
    let caseID: String
    let status: VerificationStatus
    let startedAt: Date
    let durationMs: Int
    let message: String
    let actual: String?
    let manualNote: String?
}

// MARK: - Reports (PRD §6.3, §6.4, Appendix B)

/// Overall report status. Only these two values are allowed by Appendix B.
enum VerificationReportStatus: String, Codable {
    case completed
    case cancelled
}

struct VerificationReportApp: Codable, Equatable {
    var name: String
    var version: String
    var build: String
    var bundleId: String
}

struct VerificationReportLibrary: Codable, Equatable {
    var name: String
    var version: String
    var build: String
}

struct VerificationReportEnvironment: Codable, Equatable {
    var deviceModel: String
    var machineIdentifier: String
    var systemName: String
    var systemVersion: String
    var isSimulator: Bool
    var isFoldable: Bool
    var posture: String
    var locale: String
    var theme: String
}

struct VerificationReportSummary: Codable, Equatable {
    var total: Int
    var passed: Int
    var failed: Int
    var skipped: Int
    var pendingManual: Int
    /// passed / (total - skipped - pendingManual), rounded to 3 decimals; 0 when denominator is 0.
    var passRate: Double
    var totalDurationMs: Int
}

/// One case entry inside a report group (Appendix B `groups[].results[]`).
/// Custom Codable keeps all keys present (nil optionals encode as JSON `null`).
struct VerificationReportCaseResult: Codable {
    var caseId: String
    var title: String
    var type: VerificationCaseType
    var status: VerificationStatus
    var startedAt: Date
    var durationMs: Int
    var message: String
    var actual: String?
    var manualNote: String?

    enum CodingKeys: String, CodingKey {
        case caseId
        case title
        case type
        case status
        case startedAt
        case durationMs
        case message
        case actual
        case manualNote
    }

    init(
        caseId: String,
        title: String,
        type: VerificationCaseType,
        status: VerificationStatus,
        startedAt: Date,
        durationMs: Int,
        message: String,
        actual: String?,
        manualNote: String?
    ) {
        self.caseId = caseId
        self.title = title
        self.type = type
        self.status = status
        self.startedAt = startedAt
        self.durationMs = durationMs
        self.message = message
        self.actual = actual
        self.manualNote = manualNote
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        caseId = try container.decode(String.self, forKey: .caseId)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? caseId
        type = try container.decodeIfPresent(VerificationCaseType.self, forKey: .type) ?? .automated
        status = try container.decodeIfPresent(VerificationStatus.self, forKey: .status) ?? .notRun
        if let date = try? container.decode(Date.self, forKey: .startedAt) {
            startedAt = date
        } else {
            let raw = (try? container.decode(String.self, forKey: .startedAt)) ?? ""
            startedAt = ReportDateCodec.date(from: raw) ?? Date(timeIntervalSince1970: 0)
        }
        durationMs = try container.decodeIfPresent(Int.self, forKey: .durationMs) ?? 0
        message = try container.decodeIfPresent(String.self, forKey: .message) ?? ""
        actual = try container.decodeIfPresent(String.self, forKey: .actual)
        manualNote = try container.decodeIfPresent(String.self, forKey: .manualNote)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(caseId, forKey: .caseId)
        try container.encode(title, forKey: .title)
        try container.encode(type, forKey: .type)
        try container.encode(status, forKey: .status)
        try container.encode(ReportDateCodec.string(from: startedAt), forKey: .startedAt)
        try container.encode(durationMs, forKey: .durationMs)
        try container.encode(message, forKey: .message)
        if let actual {
            try container.encode(actual, forKey: .actual)
        } else {
            try container.encodeNil(forKey: .actual)
        }
        if let manualNote {
            try container.encode(manualNote, forKey: .manualNote)
        } else {
            try container.encodeNil(forKey: .manualNote)
        }
    }
}

/// One group inside a report (Appendix B `groups[]`).
struct VerificationReportGroup: Codable, Equatable {
    var id: String
    var title: String
    var total: Int
    var passed: Int
    var failed: Int
    var skipped: Int
    var pendingManual: Int
    var results: [VerificationReportCaseResult]
}

extension VerificationReportCaseResult: Equatable {}

/// Full verification report (Appendix B, schemaVersion = 1).
struct VerificationReport: Codable {
    static let currentSchemaVersion = 1

    var schemaVersion: Int
    var reportId: String
    var generatedAt: Date
    var status: VerificationReportStatus
    var app: VerificationReportApp
    var library: VerificationReportLibrary
    var environment: VerificationReportEnvironment
    var summary: VerificationReportSummary
    var groups: [VerificationReportGroup]

    enum CodingKeys: String, CodingKey {
        case schemaVersion
        case reportId
        case generatedAt
        case status
        case app
        case library
        case environment
        case summary
        case groups
    }

    init(
        schemaVersion: Int = VerificationReport.currentSchemaVersion,
        reportId: String,
        generatedAt: Date,
        status: VerificationReportStatus,
        app: VerificationReportApp,
        library: VerificationReportLibrary,
        environment: VerificationReportEnvironment,
        summary: VerificationReportSummary,
        groups: [VerificationReportGroup]
    ) {
        self.schemaVersion = schemaVersion
        self.reportId = reportId
        self.generatedAt = generatedAt
        self.status = status
        self.app = app
        self.library = library
        self.environment = environment
        self.summary = summary
        self.groups = groups
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? 1
        reportId = try container.decode(String.self, forKey: .reportId)
        if let date = try? container.decode(Date.self, forKey: .generatedAt) {
            generatedAt = date
        } else {
            let raw = (try? container.decode(String.self, forKey: .generatedAt)) ?? ""
            generatedAt = ReportDateCodec.date(from: raw) ?? Date(timeIntervalSince1970: 0)
        }
        status = try container.decodeIfPresent(VerificationReportStatus.self, forKey: .status) ?? .completed
        app = try container.decode(VerificationReportApp.self, forKey: .app)
        library = try container.decode(VerificationReportLibrary.self, forKey: .library)
        environment = try container.decode(VerificationReportEnvironment.self, forKey: .environment)
        summary = try container.decodeIfPresent(VerificationReportSummary.self, forKey: .summary) ?? VerificationReportSummary(
            total: 0, passed: 0, failed: 0, skipped: 0, pendingManual: 0, passRate: 0, totalDurationMs: 0
        )
        groups = try container.decodeIfPresent([VerificationReportGroup].self, forKey: .groups) ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(reportId, forKey: .reportId)
        try container.encode(ReportDateCodec.string(from: generatedAt), forKey: .generatedAt)
        try container.encode(status, forKey: .status)
        try container.encode(app, forKey: .app)
        try container.encode(library, forKey: .library)
        try container.encode(environment, forKey: .environment)
        try container.encode(summary, forKey: .summary)
        try container.encode(groups, forKey: .groups)
    }
}

// MARK: - Report Helpers

extension VerificationReport {

    /// All case results flattened in the schema order (groups order, results order).
    var allResults: [VerificationReportCaseResult] {
        groups.flatMap(\.results)
    }

    func caseResult(for caseID: String) -> VerificationReportCaseResult? {
        for group in groups {
            if let match = group.results.first(where: { $0.caseId == caseID }) {
                return match
            }
        }
        return nil
    }

    func failedResults() -> [VerificationReportCaseResult] {
        allResults.filter { $0.status == .failed }
    }

    /// Returns a copy whose matching case entries are replaced and summary/group counters recomputed.
    func updatingResults(_ replacements: [String: VerificationResult]) -> VerificationReport {
        guard !replacements.isEmpty else { return self }
        var updatedGroups: [VerificationReportGroup] = []
        for group in groups {
            var updatedGroup = group
            var changed = false
            for (index, item) in group.results.enumerated() {
                guard let replacement = replacements[item.caseId] else { continue }
                let registered = CaseRegistry.testCase(for: item.caseId)
                updatedGroup.results[index] = VerificationReportBuilder.makeCaseResult(
                    caseId: item.caseId,
                    title: registered?.title ?? item.title,
                    type: registered?.type ?? item.type,
                    result: replacement,
                    fallbackStartedAt: generatedAt
                )
                changed = true
            }
            if changed {
                updatedGroup = VerificationReportBuilder.recount(group: updatedGroup)
            }
            updatedGroups.append(updatedGroup)
        }
        let summary = VerificationReportSummary.make(from: updatedGroups.flatMap(\.results))
        return VerificationReport(
            schemaVersion: schemaVersion,
            reportId: reportId,
            generatedAt: generatedAt,
            status: status,
            app: app,
            library: library,
            environment: environment,
            summary: summary,
            groups: updatedGroups
        )
    }
}

extension VerificationReportCaseResult {
    /// Bridges back to the in-memory result structure used by the verification sections.
    func asVerificationResult() -> VerificationResult {
        VerificationResult(
            caseID: caseId,
            status: status,
            startedAt: startedAt,
            durationMs: durationMs,
            message: message,
            actual: actual,
            manualNote: manualNote
        )
    }
}

extension VerificationReportSummary {
    static func make(from results: [VerificationReportCaseResult]) -> VerificationReportSummary {
        let passed = results.filter { $0.status == .passed }.count
        let failed = results.filter { $0.status == .failed }.count
        let skipped = results.filter { $0.status == .skipped }.count
        let pendingManual = results.filter { $0.status == .pendingManual }.count
        let total = results.count
        let denominator = total - skipped - pendingManual
        let passRate: Double
        if denominator > 0 {
            passRate = (Double(passed) / Double(denominator) * 1000).rounded() / 1000
        } else {
            passRate = 0
        }
        let totalDurationMs = results.reduce(0) { $0 + max(0, $1.durationMs) }
        return VerificationReportSummary(
            total: total,
            passed: passed,
            failed: failed,
            skipped: skipped,
            pendingManual: pendingManual,
            passRate: passRate,
            totalDurationMs: totalDurationMs
        )
    }
}

