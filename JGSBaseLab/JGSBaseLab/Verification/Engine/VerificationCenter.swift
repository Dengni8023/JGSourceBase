//
//  VerificationCenter.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:33.
//  Modified by 梅继高 on 2026/12/17 20:10.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：验证运行引擎，负责用例调度、进度状态、结果汇总与报告发布。
//

import Foundation

/// Engine lifecycle state (PRD §6.3: idle → running → finished / cancelled).
enum VerificationEngineState: String {
    case idle
    case running
    case finished
    case cancelled
}

/// In-memory verification runner, report publisher and result store (PRD §6).
///
/// Compatibility contract (used by every feature page's verification section and other agents):
/// `shared`, `didUpdateNotification`, `results`, `result(for:)`, `isCaseRunning(_:)`, `isRunning`,
/// `run(caseIDs:) async -> [VerificationResult]`.
///
/// M3 additions on top of that contract:
/// - `runAll()`: runs all registered cases serially in group order, publishes progress
///   (`totalCount` / `completedCount` / `currentCaseID`) and writes a `VerificationReport`
///   (`completed`, or `cancelled` when `cancel()` was requested — completed results are kept).
/// - `cancel()`: stops after the case currently executing; a `cancelled` report is generated.
/// - `markManual(caseID:status:note:)`: manual marking from V02, persisted into the latest report.
/// - Single-case / page runs (`run(caseIDs:)`) still run serially on the main actor (synchronous
///   runners may touch UIKit) and update the matching entries of the latest report (PRD §6.3).
///
/// Timeout policy (PRD §6.1 rule 5): synchronous runners are executed directly on the main actor
/// and cannot be preempted; when a runner returns after exceeding `case.timeout` its result is
/// downgraded to `failed` with the message "执行超时" (localized `verification.timeout`). This
/// keeps UI assertions main-thread-safe and never leaves the engine stuck.
@MainActor
final class VerificationCenter {

    static let shared = VerificationCenter()

    nonisolated static let didUpdateNotification = Notification.Name("JGSVerificationCenterDidUpdate")

    private(set) var results: [String: VerificationResult] = [:]
    private(set) var runningCaseIDs: Set<String> = []
    private(set) var isRunning = false

    // MARK: - M3 State

    private(set) var state: VerificationEngineState = .idle
    private(set) var totalCount: Int = 0
    private(set) var completedCount: Int = 0
    private(set) var currentCaseID: String?
    private(set) var isCancelling = false
    private(set) var lastErrorMessage: String?

    private var cancelRequested = false

    private init() {
        hydrateFromRecentReport()
    }

    // MARK: - Queries

    func result(for caseID: String) -> VerificationResult? {
        results[caseID]
    }

    func isCaseRunning(_ caseID: String) -> Bool {
        runningCaseIDs.contains(caseID)
    }

    /// Most recent persisted report (loaded from `ReportStore`).
    var recentReport: VerificationReport? {
        ReportStore.shared.recentReport
    }

    // MARK: - Run Selected Cases (existing API)

    /// Runs the given case IDs serially. UI-test and manual cases are recorded as skipped /
    /// pendingManual instead of being executed in-process (PRD §6.1 rule 3/4).
    @discardableResult
    func run(caseIDs: [String]) async -> [VerificationResult] {
        guard !isRunning else { return [] }
        isRunning = true
        isCancelling = false
        cancelRequested = false
        state = .running
        totalCount = caseIDs.count
        completedCount = 0
        currentCaseID = nil
        lastErrorMessage = nil
        defer {
            isRunning = false
            runningCaseIDs.removeAll()
            currentCaseID = nil
            if state == .running { state = .finished }
            postUpdate()
        }

        let manualIncluded = LabSettings.shared.includeManualHint
        var produced: [VerificationResult] = []
        for caseID in caseIDs {
            if cancelRequested { break }
            guard let testCase = CaseRegistry.testCase(for: caseID) else {
                let result = VerificationResult(
                    caseID: caseID,
                    status: .failed,
                    startedAt: Date(),
                    durationMs: 0,
                    message: L10n.tr("verification.unregistered"),
                    actual: nil,
                    manualNote: nil
                )
                results[caseID] = result
                produced.append(result)
                completedCount += 1
                postUpdate()
                continue
            }

            runningCaseIDs.insert(caseID)
            currentCaseID = caseID
            postUpdate()
            await Task.yield()

            let started = Date()
            let result = execute(testCase, startedAt: started, manualIncluded: manualIncluded)
            results[caseID] = result
            produced.append(result)
            runningCaseIDs.remove(caseID)
            completedCount += 1
            postUpdate()
            try? await Task.sleep(nanoseconds: 30_000_000)
        }

        // PRD §6.3: single/page reruns do not create a history report; they only update the
        // matching entries of the most recent report when one exists.
        if !produced.isEmpty {
            updateRecentReport(with: produced)
        }
        return produced
    }

    // MARK: - Run All / Cancel

    /// Runs every registered case serially in group order and saves a report.
    /// Returns the generated report (also available through `ReportStore.shared.recentReport`).
    @discardableResult
    func runAll() async -> VerificationReport? {
        guard !isRunning else { return nil }

        let manualIncluded = LabSettings.shared.includeManualHint
        let ordered = VerificationCaseCatalog.orderedCases()
        isRunning = true
        isCancelling = false
        cancelRequested = false
        state = .running
        totalCount = ordered.count
        completedCount = 0
        currentCaseID = nil
        lastErrorMessage = nil
        results.removeAll()
        postUpdate()

        var runResults: [String: VerificationResult] = [:]
        for testCase in ordered {
            if cancelRequested { break }
            runningCaseIDs.insert(testCase.id)
            currentCaseID = testCase.id
            postUpdate()
            // Yield so the UI can redraw / scroll and the cancel button stays responsive.
            await Task.yield()

            let started = Date()
            let result = execute(testCase, startedAt: started, manualIncluded: manualIncluded)
            results[testCase.id] = result
            runResults[testCase.id] = result
            runningCaseIDs.remove(testCase.id)
            completedCount += 1
            postUpdate()
            // Give the main run loop a moment to process UIKit animations / timers produced by the
            // case (HUD / Toast cleanup, layout passes) before the next case begins.
            try? await Task.sleep(nanoseconds: 30_000_000)
        }

        let wasCancelled = cancelRequested
        let report = VerificationReportBuilder.makeReport(
            status: wasCancelled ? .cancelled : .completed,
            results: runResults,
            manualIncluded: manualIncluded
        )
        let savedURL = ReportStore.shared.save(report)
        if savedURL == nil {
            lastErrorMessage = ReportStore.shared.lastErrorMessage ?? L10n.tr("report.error.save")
        }

        state = wasCancelled ? .cancelled : .finished
        isRunning = false
        isCancelling = false
        cancelRequested = false
        runningCaseIDs.removeAll()
        currentCaseID = nil
        postUpdate()
        return report
    }

    /// Requests cancellation of the active run. The engine stops before the next case and stores
    /// a `cancelled` report that keeps the results already produced (PRD V01 acceptance).
    func cancel() {
        guard isRunning else { return }
        cancelRequested = true
        isCancelling = true
        state = .cancelled
        postUpdate()
    }

    // MARK: - Manual Marking (V02)

    /// Marks a manual case as passed / failed / pendingManual with an optional note (≤ 200 chars).
    /// The result is written to the latest report (created when none exists yet) and statistics
    /// refresh immediately through `didUpdateNotification`.
    @discardableResult
    func markManual(caseID: String, status: VerificationStatus, note: String?) -> Bool {
        guard let testCase = CaseRegistry.testCase(for: caseID) else {
            lastErrorMessage = L10n.tr("verification.unregistered")
            postUpdate()
            return false
        }
        guard testCase.type == .manual else {
            lastErrorMessage = L10n.tr("report.error.manualOnly")
            return false
        }
        guard status == .passed || status == .failed || status == .pendingManual else {
            lastErrorMessage = L10n.tr("report.error.invalidStatus")
            return false
        }
        let trimmedNote = note?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard trimmedNote.count <= ReportSanitizer.maxManualNoteLength else {
            lastErrorMessage = L10n.tr("report.error.noteTooLong", [ReportSanitizer.maxManualNoteLength])
            return false
        }
        let manualNote: String? = trimmedNote.isEmpty ? nil : trimmedNote

        let message: String
        switch status {
        case .passed:
            message = L10n.tr("verification.manual.passed")
        case .failed:
            message = L10n.tr("verification.manual.failed")
        default:
            message = L10n.tr("verification.pendingManual")
        }

        let result = VerificationResult(
            caseID: caseID,
            status: status,
            startedAt: Date(),
            durationMs: 0,
            message: message,
            actual: nil,
            manualNote: manualNote
        )
        results[caseID] = result

        if ReportStore.shared.recentReport != nil {
            ReportStore.shared.updateRecent { report in
                report.updatingResults([caseID: result])
            }
        } else {
            let report = VerificationReportBuilder.makeReport(
                status: .completed,
                results: results,
                manualIncluded: LabSettings.shared.includeManualHint
            )
            if ReportStore.shared.save(report) == nil {
                lastErrorMessage = ReportStore.shared.lastErrorMessage ?? L10n.tr("report.error.save")
                postUpdate()
                return false
            }
        }

        lastErrorMessage = nil
        postUpdate()
        return true
    }

    // MARK: - Report Store Integration

    /// Called after V04 clears the verification history: drops in-memory results as well.
    func handleReportsCleared() {
        guard !isRunning else { return }
        results.removeAll()
        runningCaseIDs.removeAll()
        lastErrorMessage = nil
        postUpdate()
    }

    // MARK: - Execution

    private func execute(_ testCase: VerificationCase, startedAt: Date, manualIncluded: Bool) -> VerificationResult {
        func elapsed() -> Int {
            max(0, Int(Date().timeIntervalSince(startedAt) * 1000))
        }

        switch testCase.type {
        case .automated:
            guard let runner = testCase.run else {
                return VerificationResult(
                    caseID: testCase.id,
                    status: .failed,
                    startedAt: startedAt,
                    durationMs: elapsed(),
                    message: L10n.tr("verification.noRunner"),
                    actual: nil,
                    manualNote: nil
                )
            }
            do {
                // Synchronous runners stay on the main actor: UI assertions need the main thread.
                let outcome = try runner()
                let duration = elapsed()
                let timedOut = testCase.timeout > 0 && Double(duration) > testCase.timeout * 1000
                return VerificationResult(
                    caseID: testCase.id,
                    status: timedOut ? .failed : outcome.status,
                    startedAt: startedAt,
                    durationMs: duration,
                    message: timedOut ? L10n.tr("verification.timeout") : outcome.message,
                    actual: outcome.actual,
                    manualNote: nil
                )
            } catch {
                return VerificationResult(
                    caseID: testCase.id,
                    status: .failed,
                    startedAt: startedAt,
                    durationMs: elapsed(),
                    message: error.localizedDescription,
                    actual: nil,
                    manualNote: nil
                )
            }
        case .uiTest:
            return VerificationResult(
                caseID: testCase.id,
                status: .skipped,
                startedAt: startedAt,
                durationMs: 0,
                message: L10n.tr("verification.skipped.uiTest"),
                actual: nil,
                manualNote: nil
            )
        case .manual:
            return VerificationResult(
                caseID: testCase.id,
                status: manualIncluded ? .pendingManual : .skipped,
                startedAt: startedAt,
                durationMs: 0,
                message: L10n.tr(manualIncluded ? "verification.pendingManual" : "verification.skipped.manualDisabled"),
                actual: nil,
                manualNote: nil
            )
        }
    }

    private func updateRecentReport(with produced: [VerificationResult]) {
        guard ReportStore.shared.recentReport != nil else { return }
        let map = Dictionary(produced.map { ($0.caseID, $0) }, uniquingKeysWith: { _, latest in latest })
        ReportStore.shared.updateRecent { report in
            report.updatingResults(map)
        }
    }

    private func hydrateFromRecentReport() {
        guard let report = ReportStore.shared.recentReport else { return }
        for group in report.groups {
            for item in group.results where item.status != .notRun && item.status != .running {
                results[item.caseId] = item.asVerificationResult()
            }
        }
    }

    private func postUpdate() {
        NotificationCenter.default.post(name: Self.didUpdateNotification, object: self)
    }
}
