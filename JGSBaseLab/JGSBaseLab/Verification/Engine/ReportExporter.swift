//
//  ReportExporter.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:23.
//  Modified by 梅继高 on 2026/12/17 00:23.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：报告导出器，生成 Markdown 与 JSON 两种格式并保证敏感信息脱敏。
//

import Foundation

/// Builds the two export formats: Markdown (PRD §6.4 template) and JSON (Appendix B schema).
/// Exports never include raw secrets: report entries are sanitized when the report is built.
enum ReportExporter {

    enum Format {
        case markdown
        case json

        var fileExtension: String {
            switch self {
            case .markdown: return "md"
            case .json: return "json"
            }
        }
    }

    enum ExportError: LocalizedError {
        case encodingFailed
        case directoryUnavailable
        case writeFailed(String)

        var errorDescription: String? {
            switch self {
            case .encodingFailed:
                return L10n.tr("report.error.encode")
            case .directoryUnavailable:
                return L10n.tr("report.error.directory")
            case .writeFailed(let reason):
                return L10n.tr("report.error.write", [reason])
            }
        }
    }

    // MARK: - JSON

    static func jsonString(for report: VerificationReport) throws -> String {
        guard let data = VerificationReportJSON.encode(report),
              let string = String(data: data, encoding: .utf8) else {
            throw ExportError.encodingFailed
        }
        return string
    }

    // MARK: - Markdown (PRD §6.4)

    static func markdownString(for report: VerificationReport) -> String {
        var lines: [String] = []

        lines.append("# \(L10n.tr("report.md.title"))")
        lines.append("")
        lines.append(L10n.tr("report.md.field.reportId", [report.reportId]))
        lines.append(L10n.tr("report.md.field.status", [statusText(report.status)]))
        lines.append(L10n.tr("report.md.field.generatedAt", [ReportDateCodec.displayString(from: report.generatedAt)]))
        lines.append(L10n.tr("report.md.field.appVersion", [report.app.version, report.app.build]))
        lines.append(L10n.tr("report.md.field.library", [report.library.version, report.library.build]))

        let env = report.environment
        let systemText = "\(env.systemName) \(env.systemVersion)"
        let postureText = LabAppInfo.localizedPosture(env.posture)
        lines.append(L10n.tr("report.md.field.device", [env.deviceModel, env.machineIdentifier, systemText, postureText]))

        let runtimeText = L10n.tr(env.isSimulator ? "report.md.env.simulator" : "report.md.env.device")
        let themeText = LabAppInfo.localizedTheme(env.theme)
        lines.append(L10n.tr("report.md.field.environment", [runtimeText, themeText]))
        lines.append("")

        let summary = report.summary
        lines.append("## \(L10n.tr("report.md.summary"))")
        lines.append("")
        lines.append("| \(L10n.tr("report.md.col.total")) | \(L10n.tr("report.md.col.passed")) | \(L10n.tr("report.md.col.failed")) | \(L10n.tr("report.md.col.skipped")) | \(L10n.tr("report.md.col.pendingManual")) | \(L10n.tr("report.md.col.passRate")) | \(L10n.tr("report.md.col.totalDuration")) |")
        lines.append("| --- | --- | --- | --- | --- | --- | --- |")
        lines.append("| \(summary.total) | \(summary.passed) | \(summary.failed) | \(summary.skipped) | \(summary.pendingManual) | \(passRateText(summary.passRate)) | \(durationText(summary.totalDurationMs)) |")
        lines.append("")

        if report.status == .cancelled {
            lines.append("> \(L10n.tr("report.md.cancelledWarning"))")
            lines.append("")
        }
        if summary.pendingManual > 0 {
            lines.append("> ⚠️ \(L10n.tr("report.md.pendingWarning", [summary.pendingManual]))")
            lines.append("")
        }

        lines.append("## \(L10n.tr("report.md.failedSection"))")
        lines.append("")
        let failed = report.failedResults()
        if failed.isEmpty {
            lines.append(L10n.tr("report.md.failed.none"))
        } else {
            for item in failed {
                lines.append(L10n.tr("report.md.failed.item", [item.caseId, item.title, item.message]))
            }
        }
        lines.append("")

        lines.append("## \(L10n.tr("report.md.groupSection"))")
        lines.append("")
        for group in report.groups {
            lines.append(L10n.tr("report.md.group.heading", [group.title, group.passed, group.total]))
            lines.append("")
            if group.results.isEmpty {
                lines.append(L10n.tr("report.md.group.empty"))
                lines.append("")
                continue
            }
            lines.append("| \(L10n.tr("report.md.col.case")) | \(L10n.tr("report.md.col.title")) | \(L10n.tr("report.md.col.type")) | \(L10n.tr("report.md.col.status")) | \(L10n.tr("report.md.col.duration")) | \(L10n.tr("report.md.col.note")) |")
            lines.append("| --- | --- | --- | --- | --- | --- |")
            for item in group.results {
                let note = item.manualNote.map { "\(item.message) \($0)" } ?? item.message
                lines.append("| \(escape(item.caseId)) | \(escape(item.title)) | \(item.type.rawValue) | \(item.status.rawValue) | \(durationText(item.durationMs)) | \(escape(note)) |")
            }
            lines.append("")
        }

        return lines.joined(separator: "\n")
    }

    // MARK: - Write

    /// Writes the exported file into `Documents/Reports/` with a timestamped file name.
    static func export(_ report: VerificationReport, as format: Format) -> Result<URL, ExportError> {
        let store = ReportStore.shared
        guard store.ensureDirectory() else {
            return .failure(.directoryUnavailable)
        }
        let directory = URL(fileURLWithPath: store.storageDirectoryPath, isDirectory: true)

        let content: String
        switch format {
        case .markdown:
            content = markdownString(for: report)
        case .json:
            do {
                content = try jsonString(for: report)
            } catch {
                return .failure(.encodingFailed)
            }
        }

        guard let data = content.data(using: .utf8) else {
            return .failure(.encodingFailed)
        }

        let timestamp = ReportDateCodec.compactFilenameString(from: Date())
        let baseName = "JGSBaseLab-Report-\(timestamp)"
        var url = directory.appendingPathComponent("\(baseName).\(format.fileExtension)")
        var counter = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = directory.appendingPathComponent("\(baseName)-\(counter).\(format.fileExtension)")
            counter += 1
        }

        do {
            try data.write(to: url, options: .atomic)
            return .success(url)
        } catch {
            return .failure(.writeFailed(error.localizedDescription))
        }
    }

    // MARK: - Formatting

    static func statusText(_ status: VerificationReportStatus) -> String {
        L10n.tr(status == .cancelled ? "report.status.cancelled" : "report.status.completed")
    }

    /// `0.984` → `98.4%`
    static func passRateText(_ rate: Double) -> String {
        String(format: "%.1f%%", max(0, min(1, rate)) * 100)
    }

    /// `3` → `3ms`, `3200` → `3.2s`
    static func durationText(_ milliseconds: Int) -> String {
        let ms = max(0, milliseconds)
        if ms >= 1000 {
            return String(format: "%.1fs", Double(ms) / 1000)
        }
        return "\(ms)ms"
    }

    /// Escapes text for a Markdown table cell (pipes and line breaks).
    static func escape(_ text: String) -> String {
        let flattened = text
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
        return flattened.replacingOccurrences(of: "|", with: "\\|")
    }
}
