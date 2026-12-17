//
//  ReportStore.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:23.
//  Modified by 梅继高 on 2026/12/17 20:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：验证报告存储与索引管理，持久化到 Documents/Reports。
//

import Foundation

/// Persists verification reports in `Documents/Reports/` as Appendix B JSON files (PRD §6.3).
///
/// Layout:
/// - internal history files: `Documents/Reports/report-<yyyyMMdd-HHmmss>.json` (max 20, oldest pruned)
/// - exported Markdown / JSON: written by `ReportExporter` with `JGSBaseLab-Report-*.md|json`
/// - `UserDefaults` index: `jgs.lab.reports.recentID` + `jgs.lab.reports.historyIDs`
///
/// Main-thread use only. All file I/O failures are surfaced through `lastErrorMessage` and never
/// crash the app; in-memory state still updates so the UI stays usable.
final class ReportStore {

    static let shared = ReportStore()

    static let didChangeNotification = Notification.Name("JGSLabReportStoreDidChange")
    static let maxReportCount = 20

    private enum DefaultsKeys {
        static let recentID = "jgs.lab.reports.recentID"
        static let historyIDs = "jgs.lab.reports.historyIDs"
    }

    private let fileManager = FileManager.default
    private let directoryURL: URL
    private var fileURLs: [String: URL] = [:]

    /// Reports ordered newest first (`generatedAt` descending).
    private(set) var reports: [VerificationReport] = []
    private(set) var lastErrorMessage: String?

    private init() {
        let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        directoryURL = documents.appendingPathComponent("Reports", isDirectory: true)
        #if DEBUG
        // UI tests launch with `-JGSBaseLabResetState` and expect a clean verification history.
        // Internal reports live on disk (not in UserDefaults), so drop them here before loading.
        if CommandLine.arguments.contains("-JGSBaseLabResetState") {
            for url in existingReportFileURLs() {
                try? fileManager.removeItem(at: url)
            }
            UserDefaults.standard.removeObject(forKey: DefaultsKeys.recentID)
            UserDefaults.standard.removeObject(forKey: DefaultsKeys.historyIDs)
        }
        #endif
        ensureDirectory()
        loadFromDisk()
    }

    // MARK: - Queries

    var recentReport: VerificationReport? {
        reports.first
    }

    var recentReportID: String? {
        reports.first?.reportId
    }

    func report(withID reportID: String) -> VerificationReport? {
        reports.first { $0.reportId == reportID }
    }

    var storageDirectoryPath: String {
        directoryURL.path
    }

    // MARK: - Directory

    @discardableResult
    func ensureDirectory() -> Bool {
        if fileManager.fileExists(atPath: directoryURL.path) { return true }
        do {
            try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true, attributes: nil)
            return true
        } catch {
            lastErrorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: - Save

    /// Saves (or rewrites) a report and refreshes the history index. Returns the file URL on
    /// success, `nil` if the disk write failed (the report is still kept in memory).
    @discardableResult
    func save(_ report: VerificationReport) -> URL? {
        ensureDirectory()
        let url = fileURLs[report.reportId] ?? makeFileURL(for: report)
        fileURLs[report.reportId] = url

        var writeSucceeded = true
        if let data = VerificationReportJSON.encode(report) {
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                writeSucceeded = false
                lastErrorMessage = error.localizedDescription
            }
        } else {
            writeSucceeded = false
            lastErrorMessage = L10n.tr("report.error.encode")
        }

        if let index = reports.firstIndex(where: { $0.reportId == report.reportId }) {
            reports[index] = report
        } else {
            reports.append(report)
        }
        reports.sort { lhs, rhs in
            if lhs.generatedAt != rhs.generatedAt { return lhs.generatedAt > rhs.generatedAt }
            return lhs.reportId < rhs.reportId
        }
        pruneOverflow()
        persistIndex()
        postChange()

        if writeSucceeded { lastErrorMessage = nil }
        return writeSucceeded ? url : nil
    }

    /// Mutates the most recent report in place (single case rerun / manual marking, PRD §6.3).
    @discardableResult
    func updateRecent(_ transform: (VerificationReport) -> VerificationReport) -> VerificationReport? {
        guard let current = reports.first else { return nil }
        let updated = transform(current)
        guard updated.reportId == current.reportId else {
            save(updated)
            return updated
        }
        let url = fileURLs[updated.reportId]
        var writeSucceeded = true
        if let url, let data = VerificationReportJSON.encode(updated) {
            do {
                try data.write(to: url, options: .atomic)
            } catch {
                writeSucceeded = false
                lastErrorMessage = error.localizedDescription
            }
        } else if fileURLs[updated.reportId] == nil {
            _ = save(updated)
            return reports.first
        }
        reports[0] = updated
        persistIndex()
        postChange()
        if writeSucceeded { lastErrorMessage = nil }
        return updated
    }

    // MARK: - Clear

    /// Removes the internal report history (`report-*.json`) and index. Exported Markdown/JSON files
    /// (`JGSBaseLab-Report-*`) are deliberately kept: only "清除验证历史" controls history, and
    /// exported files stay accessible in the Files app (PRD V04 acceptance).
    func clearHistory() {
        let urls = Set(fileURLs.values).union(existingReportFileURLs())
        for url in urls {
            try? fileManager.removeItem(at: url)
        }
        fileURLs.removeAll()
        reports.removeAll()
        UserDefaults.standard.removeObject(forKey: DefaultsKeys.recentID)
        UserDefaults.standard.removeObject(forKey: DefaultsKeys.historyIDs)
        lastErrorMessage = nil
        postChange()
    }

    // MARK: - Disk

    private func loadFromDisk() {
        var entries: [(report: VerificationReport, url: URL)] = []
        for url in existingReportFileURLs() {
            guard let data = try? Data(contentsOf: url),
                  let report = VerificationReportJSON.decode(data) else { continue }
            entries.append((report, url))
        }
        entries.sort { lhs, rhs in
            if lhs.report.generatedAt != rhs.report.generatedAt {
                return lhs.report.generatedAt > rhs.report.generatedAt
            }
            return lhs.report.reportId < rhs.report.reportId
        }
        var seen = Set<String>()
        var loaded: [VerificationReport] = []
        var map: [String: URL] = [:]
        for entry in entries where !seen.contains(entry.report.reportId) {
            seen.insert(entry.report.reportId)
            loaded.append(entry.report)
            map[entry.report.reportId] = entry.url
        }
        reports = loaded
        fileURLs = map
        if loaded.count > Self.maxReportCount {
            pruneOverflow()
        }
        persistIndex()
    }

    private func existingReportFileURLs() -> [URL] {
        guard let names = try? fileManager.contentsOfDirectory(atPath: directoryURL.path) else { return [] }
        return names
            .filter { $0.hasPrefix("report-") && $0.hasSuffix(".json") }
            .map { directoryURL.appendingPathComponent($0) }
    }

    private func fileName(for report: VerificationReport) -> String {
        "report-\(ReportDateCodec.compactFilenameString(from: report.generatedAt)).json"
    }

    private func makeFileURL(for report: VerificationReport) -> URL {
        let base = fileName(for: report)
        var candidate = directoryURL.appendingPathComponent(base)
        if fileManager.fileExists(atPath: candidate.path) {
            let suffix = report.reportId.replacingOccurrences(of: "-", with: "").prefix(4).lowercased()
            let stem = "report-\(ReportDateCodec.compactFilenameString(from: report.generatedAt))-\(suffix)"
            candidate = directoryURL.appendingPathComponent("\(stem).json")
            var counter = 2
            while fileManager.fileExists(atPath: candidate.path) {
                candidate = directoryURL.appendingPathComponent("\(stem)-\(counter).json")
                counter += 1
            }
        }
        return candidate
    }

    private func pruneOverflow() {
        guard reports.count > Self.maxReportCount else { return }
        let overflow = reports[Self.maxReportCount...]
        for report in overflow {
            if let url = fileURLs[report.reportId] {
                try? fileManager.removeItem(at: url)
            }
            fileURLs.removeValue(forKey: report.reportId)
        }
        reports = Array(reports.prefix(Self.maxReportCount))
    }

    private func persistIndex() {
        let defaults = UserDefaults.standard
        defaults.set(reports.first?.reportId, forKey: DefaultsKeys.recentID)
        defaults.set(reports.map(\.reportId), forKey: DefaultsKeys.historyIDs)
    }

    private func postChange() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}
