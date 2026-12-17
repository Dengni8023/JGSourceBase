//
//  V01VerificationCenterViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:29.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：V01 验证中心页，展示通过率、分组列表、一键运行/取消与最近报告入口。
//

import UIKit
import JGSourceBase

/// V01 验证中心 — pass-rate ring, one-tap run / cancel, 5 group lists and recent report entry
/// (PRD §5.5 V01, §6).
final class V01VerificationCenterViewController: JGSBasePageViewController {

    // MARK: - Views

    private let passRateCard = V01PassRateCardView()
    private let runButton = JGSPrimaryButton(title: L10n.tr("v01.action.runAll"), symbolName: "play.fill")
    private let reportButton = JGSSecondaryButton(title: L10n.tr("v01.action.viewReport"), symbolName: "doc.text")
    private let manualHintLabel = LabUI.captionLabel("", color: JGSTheme.statePending)
    private var groupViews: [V01GroupView] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()

        contentStack.addArrangedSubview(LabHeaderFactory.makeHeaderCard(for: page))
        contentStack.addArrangedSubview(passRateCard)
        buildActions()
        buildGroups()
        passRateCard.accessibilityIdentifier = "v01.passRateCard"

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("v01.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCenterUpdate(_:)),
            name: VerificationCenter.didUpdateNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCenterUpdate(_:)),
            name: ReportStore.didChangeNotification,
            object: nil
        )
        reload()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    // MARK: - Build

    private func buildActions() {
        runButton.accessibilityIdentifier = "v01.button.runAll"
        runButton.addTarget(self, action: #selector(handleRunAllTapped), for: .touchUpInside)

        reportButton.accessibilityIdentifier = "v01.button.viewLatestReport"
        reportButton.addTarget(self, action: #selector(handleViewLatestReport), for: .touchUpInside)

        manualHintLabel.accessibilityIdentifier = "v01.label.manualHint"
        manualHintLabel.isHidden = true

        let card = addCard(spacing: 10, views: [runButton, reportButton, manualHintLabel])
        card.accessibilityIdentifier = "v01.actionsCard"
    }

    private func buildGroups() {
        var views: [UIView] = []
        for (index, group) in VerificationGroup.allCases.enumerated() {
            if index > 0 {
                views.append(LabUI.separator())
            }
            let cases = VerificationCaseCatalog.cases(in: group)
            let groupView = V01GroupView(group: group, cases: cases)
            groupView.headerButton.tag = index
            groupView.headerButton.addTarget(self, action: #selector(handleToggleGroup(_:)), for: .touchUpInside)
            for testCase in cases {
                if let row = groupView.rowView(for: testCase.id) {
                    row.rowButton.addAction(UIAction { [weak self] _ in
                        self?.openCaseDetail(caseID: testCase.id)
                    }, for: .touchUpInside)
                    row.runButton.addAction(UIAction { [weak self] _ in
                        self?.runSingleCase(caseID: testCase.id)
                    }, for: .touchUpInside)
                }
            }
            groupViews.append(groupView)
            views.append(groupView)
        }
        let card = addCard(spacing: 12, views: views)
        card.accessibilityIdentifier = "v01.groupsCard"
    }

    // MARK: - Reload

    @objc private func handleCenterUpdate(_ notification: Notification) {
        reload()
    }

    private func reload() {
        let center = VerificationCenter.shared
        let report = ReportStore.shared.recentReport
        let isRunning = center.isRunning
        let allCases = CaseRegistry.allCases

        updateHero(center: center, report: report, totalRegistered: allCases.count, isRunning: isRunning)
        updateActions(center: center, report: report, totalRegistered: allCases.count, isRunning: isRunning)
        updateGroups(center: center, report: report, isRunning: isRunning)
    }

    private func updateHero(center: VerificationCenter, report: VerificationReport?, totalRegistered: Int, isRunning: Bool) {
        var model = V01PassRateCardView.Model()
        if let report {
            let summary = report.summary
            model.progress = CGFloat(summary.passRate)
            model.percentText = ReportExporter.passRateText(summary.passRate)
            model.passCountText = "\(summary.passed) / \(summary.total)"
            model.stateText = "\(ReportExporter.statusText(report.status)) · \(ReportDateCodec.displayString(from: report.generatedAt))"
            model.durationText = L10n.tr("v01.hero.duration", [ReportExporter.durationText(summary.totalDurationMs)])
            model.emptyHintHidden = true
            model.segments = [
                LabProgressBarView.Segment(count: summary.passed, color: JGSTheme.statePass),
                LabProgressBarView.Segment(count: summary.failed, color: JGSTheme.stateFail),
                LabProgressBarView.Segment(count: summary.skipped, color: JGSTheme.statePending.withAlphaComponent(0.45)),
                LabProgressBarView.Segment(count: summary.pendingManual, color: JGSTheme.statePending),
            ]
            model.barTotal = max(summary.total, 1)
            let env = report.environment
            model.environmentText = L10n.tr("v01.hero.environment", [
                env.deviceModel,
                "\(env.systemName) \(env.systemVersion)",
                LabAppInfo.localizedPosture(env.posture),
                "\(report.library.name) \(report.library.version)",
            ])
        } else {
            let env = LabAppInfo.environmentSnapshot()
            model.progress = 0
            model.percentText = "0%"
            model.passCountText = "— / \(totalRegistered)"
            model.stateText = L10n.tr("v01.hero.noReport")
            model.durationText = L10n.tr("v01.hero.duration", ["—"])
            model.emptyHintHidden = false
            model.segments = []
            model.barTotal = max(totalRegistered, 1)
            model.environmentText = L10n.tr("v01.hero.environment", [
                env.deviceModel,
                "\(env.systemName) \(env.systemVersion)",
                LabAppInfo.localizedPosture(env.posture),
                "\(LabAppInfo.libraryName) \(LabAppInfo.libraryVersion)",
            ])
        }

        if isRunning {
            let completed = center.completedCount
            let total = center.totalCount
            model.stateText = L10n.tr("v01.hero.running", [completed, total])
            model.segments = [LabProgressBarView.Segment(count: completed, color: JGSTheme.brandPrimary)]
            model.barTotal = max(total, 1)
            var progressParts = [L10n.tr("v01.hero.progress", [completed, total])]
            if let current = center.currentCaseID {
                progressParts.append(L10n.tr("v01.hero.currentCase", [current]))
            }
            model.progressText = progressParts.joined(separator: " · ")
            model.progressHidden = false
        } else {
            model.progressText = nil
            model.progressHidden = true
        }

        passRateCard.update(model: model)
    }

    private func updateActions(center: VerificationCenter, report: VerificationReport?, totalRegistered: Int, isRunning: Bool) {
        if isRunning {
            if center.isCancelling {
                runButton.updateTitle(L10n.tr("v01.action.cancelling"))
                runButton.configuration?.image = UIImage(systemName: "hourglass")?.withRenderingMode(.alwaysTemplate)
                runButton.isEnabled = false
            } else {
                runButton.updateTitle(L10n.tr("v01.action.cancel"))
                runButton.configuration?.image = UIImage(systemName: "stop.fill")?.withRenderingMode(.alwaysTemplate)
                runButton.isEnabled = true
            }
        } else {
            runButton.updateTitle(L10n.tr("v01.action.runAll"))
            runButton.configuration?.image = UIImage(systemName: "play.fill")?.withRenderingMode(.alwaysTemplate)
            runButton.isEnabled = totalRegistered > 0
        }

        reportButton.isEnabled = report != nil && !isRunning
        reportButton.accessibilityHint = report == nil ? L10n.tr("v01.hint.noReport") : nil

        if isRunning {
            manualHintLabel.isHidden = true
        } else if let report, report.summary.pendingManual > 0 {
            manualHintLabel.text = L10n.tr("v01.hint.pendingManual", [report.summary.pendingManual])
            manualHintLabel.textColor = JGSTheme.statePending
            manualHintLabel.isHidden = false
        } else if let report, !LabSettings.shared.includeManualHint, report.allResults.contains(where: { $0.type == .manual && $0.status == .skipped }) {
            manualHintLabel.text = L10n.tr("v01.hint.manualDisabled")
            manualHintLabel.textColor = JGSTheme.textSecondary
            manualHintLabel.isHidden = false
        } else {
            manualHintLabel.isHidden = true
        }
    }

    private func updateGroups(center: VerificationCenter, report: VerificationReport?, isRunning: Bool) {
        for groupView in groupViews {
            var passed = 0
            var failed = 0
            var skipped = 0
            var pendingManual = 0

            for testCase in groupView.cases {
                let status: VerificationStatus
                let result: VerificationResult?
                if center.isCaseRunning(testCase.id) {
                    status = .running
                    result = nil
                } else if let inMemory = center.result(for: testCase.id) {
                    status = inMemory.status
                    result = inMemory
                } else if let persisted = report?.caseResult(for: testCase.id) {
                    status = persisted.status
                    result = persisted.asVerificationResult()
                } else {
                    status = .notRun
                    result = nil
                }

                switch status {
                case .passed: passed += 1
                case .failed: failed += 1
                case .skipped: skipped += 1
                case .pendingManual: pendingManual += 1
                case .notRun, .running: break
                }

                groupView.rowView(for: testCase.id)?.update(
                    status: status,
                    durationMs: result?.durationMs,
                    message: result?.message
                )
                groupView.rowView(for: testCase.id)?.runButton.isEnabled = !isRunning
            }

            groupView.updateCounts(
                total: groupView.cases.count,
                passed: passed,
                failed: failed,
                skipped: skipped,
                pendingManual: pendingManual
            )
        }
    }

    // MARK: - Actions

    @objc private func handleRunAllTapped() {
        let center = VerificationCenter.shared
        if center.isRunning {
            guard !center.isCancelling else { return }
            presentCancelConfirmation()
            return
        }
        guard !CaseRegistry.allCases.isEmpty else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.noCases"))
            return
        }
        Task { [weak self] in
            let report = await VerificationCenter.shared.runAll()
            self?.handleRunAllFinished(report)
        }
    }

    private func handleRunAllFinished(_ report: VerificationReport?) {
        guard let report else { return }
        if let error = VerificationCenter.shared.lastErrorMessage, !error.isEmpty {
            JGSToast.show(withMessage: L10n.tr("v01.toast.saveFailed", [error]))
            return
        }
        if report.status == .cancelled {
            JGSToast.show(withMessage: L10n.tr("v01.toast.cancelled"))
        } else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.finished", [report.summary.passed, report.summary.total]))
        }
        reload()
    }

    private func presentCancelConfirmation() {
        let alert = UIAlertController(
            title: L10n.tr("v01.cancel.title"),
            message: L10n.tr("v01.cancel.message"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: L10n.tr("v01.cancel.keep"), style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: L10n.tr("v01.cancel.confirm"), style: .destructive) { [weak self] _ in
            VerificationCenter.shared.cancel()
            self?.reload()
        })
        present(alert, animated: true)
    }

    @objc private func handleViewLatestReport() {
        guard let report = ReportStore.shared.recentReport else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.noReport"))
            return
        }
        guard let v03Page = LabPages.page(withID: "V03") else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.pageUnavailable"))
            return
        }
        V03ReportViewController.selectedReportID = report.reportId
        let controller = V03ReportViewController(page: v03Page)
        navigationController?.pushViewController(controller, animated: true)
    }

    private func openCaseDetail(caseID: String) {
        guard let v02Page = LabPages.page(withID: "V02") else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.pageUnavailable"))
            return
        }
        V02CaseDetailViewController.selectedCaseID = caseID
        let controller = V02CaseDetailViewController(page: v02Page)
        navigationController?.pushViewController(controller, animated: true)
    }

    private func runSingleCase(caseID: String) {
        let center = VerificationCenter.shared
        guard !center.isRunning else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.busy"))
            return
        }
        Task { [weak self] in
            _ = await VerificationCenter.shared.run(caseIDs: [caseID])
            await MainActor.run { [weak self] in
                guard let self, let result = VerificationCenter.shared.result(for: caseID) else { return }
                let statusText = LabStatusPresentation.text(for: result.status)
                if result.status == .failed {
                    JGSToast.show(withMessage: L10n.tr("v01.toast.singleFailed", [caseID, result.message]))
                } else {
                    JGSToast.show(withMessage: L10n.tr("v01.toast.singleFinished", [caseID, statusText]))
                }
                self.reload()
            }
        }
    }

    @objc private func handleToggleGroup(_ sender: UIButton) {
        guard VerificationGroup.allCases.indices.contains(sender.tag),
              groupViews.indices.contains(sender.tag) else { return }
        groupViews[sender.tag].toggleExpanded()
    }
}

// MARK: - Pass Rate Card

/// Gradient hero card showing the latest full-run pass rate ring, counts, duration, progress and
/// environment summary.
private final class V01PassRateCardView: UIView {

    struct Model {
        var progress: CGFloat = 0
        var percentText: String = "0%"
        var passCountText: String = "—"
        var stateText: String = ""
        var durationText: String = ""
        var environmentText: String = ""
        var emptyHintHidden: Bool = true
        var progressText: String?
        var progressHidden: Bool = true
        var segments: [LabProgressBarView.Segment] = []
        var barTotal: Int = 0
    }

    private let gradientLayer = CAGradientLayer()
    private let ring = JGSPassRateRing()
    private let percentLabel = UILabel()
    private let percentCaptionLabel = UILabel()
    private let passCountLabel = UILabel()
    private let stateLabel = UILabel()
    private let durationLabel = UILabel()
    private let emptyHintLabel = UILabel()
    private let progressLabel = UILabel()
    private let progressBar = LabProgressBarView()
    private let environmentLabel = UILabel()

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgHero
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true

        gradientLayer.colors = [JGSTheme.bgHero.cgColor, JGSTheme.heroGradientAccent.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        configureViews()
        configureLayout()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureViews() {
        ring.isAccessibilityElement = true
        ring.accessibilityIdentifier = "v01.ring.passRate"

        percentLabel.translatesAutoresizingMaskIntoConstraints = false
        percentLabel.font = UIFontMetrics(forTextStyle: .title2).scaledFont(
            for: .systemFont(ofSize: 20, weight: .bold),
            maximumPointSize: 26
        )
        percentLabel.textColor = JGSTheme.heroTextPrimary
        percentLabel.textAlignment = .center
        percentLabel.adjustsFontSizeToFitWidth = true
        percentLabel.minimumScaleFactor = 0.6
        percentLabel.text = "0%"
        percentLabel.accessibilityIdentifier = "v01.label.passRate"

        percentCaptionLabel.translatesAutoresizingMaskIntoConstraints = false
        percentCaptionLabel.font = JGSTheme.Fonts.caption
        percentCaptionLabel.textColor = JGSTheme.heroTextSecondary
        percentCaptionLabel.textAlignment = .center
        percentCaptionLabel.text = L10n.tr("v01.ring.caption")

        passCountLabel.translatesAutoresizingMaskIntoConstraints = false
        passCountLabel.font = JGSTheme.Fonts.pageTitle
        passCountLabel.textColor = JGSTheme.heroTextPrimary
        passCountLabel.numberOfLines = 1
        passCountLabel.adjustsFontSizeToFitWidth = true
        passCountLabel.minimumScaleFactor = 0.7
        passCountLabel.accessibilityIdentifier = "v01.label.passCount"

        stateLabel.translatesAutoresizingMaskIntoConstraints = false
        stateLabel.font = JGSTheme.Fonts.secondary
        stateLabel.textColor = JGSTheme.heroTextSecondary
        stateLabel.numberOfLines = 0
        stateLabel.accessibilityIdentifier = "v01.label.reportState"

        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = JGSTheme.Fonts.caption
        durationLabel.textColor = JGSTheme.heroTextTertiary
        durationLabel.numberOfLines = 0
        durationLabel.accessibilityIdentifier = "v01.label.duration"

        emptyHintLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyHintLabel.font = JGSTheme.Fonts.secondary
        emptyHintLabel.textColor = JGSTheme.heroTextPrimary
        emptyHintLabel.numberOfLines = 0
        emptyHintLabel.text = L10n.tr("v01.empty.message")
        emptyHintLabel.accessibilityIdentifier = "v01.emptyState.label"

        progressLabel.translatesAutoresizingMaskIntoConstraints = false
        progressLabel.font = JGSTheme.Fonts.caption
        progressLabel.textColor = JGSTheme.heroTextSecondary
        progressLabel.numberOfLines = 0
        progressLabel.accessibilityIdentifier = "v01.label.progress"
        progressLabel.isHidden = true

        environmentLabel.translatesAutoresizingMaskIntoConstraints = false
        environmentLabel.font = JGSTheme.Fonts.caption
        environmentLabel.textColor = JGSTheme.heroTextTertiary
        environmentLabel.numberOfLines = 0
        environmentLabel.accessibilityIdentifier = "v01.label.environment"
    }

    private func configureLayout() {
        let ringContainer = UIView()
        ringContainer.translatesAutoresizingMaskIntoConstraints = false
        ringContainer.addSubview(ring)
        ringContainer.addSubview(percentLabel)
        ringContainer.addSubview(percentCaptionLabel)

        NSLayoutConstraint.activate([
            ringContainer.widthAnchor.constraint(equalToConstant: 112),
            ringContainer.heightAnchor.constraint(equalToConstant: 112),
            ring.centerXAnchor.constraint(equalTo: ringContainer.centerXAnchor),
            ring.centerYAnchor.constraint(equalTo: ringContainer.centerYAnchor),
            ring.widthAnchor.constraint(equalToConstant: 104),
            ring.heightAnchor.constraint(equalToConstant: 104),
            percentLabel.centerXAnchor.constraint(equalTo: ringContainer.centerXAnchor),
            percentLabel.centerYAnchor.constraint(equalTo: ringContainer.centerYAnchor, constant: -8),
            percentLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 84),
            percentCaptionLabel.centerXAnchor.constraint(equalTo: ringContainer.centerXAnchor),
            percentCaptionLabel.topAnchor.constraint(equalTo: percentLabel.bottomAnchor, constant: 2),
            percentCaptionLabel.widthAnchor.constraint(lessThanOrEqualToConstant: 84),
        ])

        let statsStack = LabUI.verticalStack(spacing: 5, views: [
            passCountLabel,
            stateLabel,
            durationLabel,
            emptyHintLabel,
        ])
        statsStack.setCustomSpacing(2, after: passCountLabel)

        let topRow = LabUI.horizontalStack(spacing: 14, alignment: .center, views: [ringContainer, statsStack])

        let mainStack = LabUI.verticalStack(spacing: 10, views: [
            topRow,
            progressLabel,
            progressBar,
            environmentLabel,
        ])
        mainStack.setCustomSpacing(6, after: progressLabel)
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    func update(model: Model) {
        ring.setProgress(model.progress, animated: true)
        percentLabel.text = model.percentText
        passCountLabel.text = model.passCountText
        stateLabel.text = model.stateText
        durationLabel.text = model.durationText
        emptyHintLabel.isHidden = model.emptyHintHidden
        environmentLabel.text = model.environmentText

        ring.accessibilityLabel = model.percentText
        ring.accessibilityValue = L10n.tr("v01.ring.value", [model.passCountText])

        if model.progressHidden {
            progressLabel.isHidden = true
            progressLabel.text = nil
        } else {
            progressLabel.isHidden = false
            progressLabel.text = model.progressText
        }
        progressBar.isHidden = false
        progressBar.update(total: model.barTotal, segments: model.segments)
    }
}

// MARK: - Group View

/// One verification group inside V01: collapsible header (name, counts, progress bar) + case rows.
private final class V01GroupView: UIView {

    let headerButton = UIButton(type: .custom)
    let cases: [VerificationCase]

    private let chevronView = UIImageView()
    private let titleLabel = UILabel()
    private let totalLabel = UILabel()
    private let countsLabel = UILabel()
    private let progressBar = LabProgressBarView()
    private let rowsContainer = UIStackView()
    private var rows: [String: V01CaseRowView] = [:]
    private var isExpanded = false

    init(group: VerificationGroup, cases: [VerificationCase]) {
        self.cases = cases
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        accessibilityIdentifier = "v01.groupContainer.\(group.rawValue)"

        let raw = group.rawValue

        chevronView.translatesAutoresizingMaskIntoConstraints = false
        chevronView.image = UIImage(systemName: "chevron.right")?.withRenderingMode(.alwaysTemplate)
        chevronView.tintColor = JGSTheme.textTertiary
        chevronView.contentMode = .scaleAspectFit
        chevronView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        chevronView.setContentHuggingPriority(.required, for: .horizontal)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = VerificationGroupPresentation.title(for: group)
        titleLabel.accessibilityIdentifier = "v01.group.\(raw).title"
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        totalLabel.translatesAutoresizingMaskIntoConstraints = false
        totalLabel.font = JGSTheme.Fonts.caption
        totalLabel.textColor = JGSTheme.textSecondary
        totalLabel.textAlignment = .right
        totalLabel.accessibilityIdentifier = "v01.group.\(raw).total"
        totalLabel.setContentHuggingPriority(.required, for: .horizontal)
        totalLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let titleRow = LabUI.horizontalStack(spacing: 6, alignment: .center, views: [chevronView, titleLabel, totalLabel])

        countsLabel.translatesAutoresizingMaskIntoConstraints = false
        countsLabel.font = JGSTheme.Fonts.caption
        countsLabel.textColor = JGSTheme.textSecondary
        countsLabel.numberOfLines = 0
        countsLabel.accessibilityIdentifier = "v01.group.\(raw).counts"

        let headerContent = LabUI.verticalStack(spacing: 6, views: [titleRow, countsLabel, progressBar])

        let headerContainer = UIView()
        headerContainer.translatesAutoresizingMaskIntoConstraints = false
        headerContainer.addSubview(headerContent)
        headerButton.translatesAutoresizingMaskIntoConstraints = false
        headerButton.backgroundColor = .clear
        headerButton.accessibilityIdentifier = "v01.group.\(raw)"
        headerButton.accessibilityLabel = VerificationGroupPresentation.title(for: group)
        headerContainer.addSubview(headerButton)
        NSLayoutConstraint.activate([
            headerContent.topAnchor.constraint(equalTo: headerContainer.topAnchor, constant: 4),
            headerContent.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor, constant: -4),
            headerContent.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor),
            headerContent.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
            headerButton.topAnchor.constraint(equalTo: headerContainer.topAnchor),
            headerButton.bottomAnchor.constraint(equalTo: headerContainer.bottomAnchor),
            headerButton.leadingAnchor.constraint(equalTo: headerContainer.leadingAnchor),
            headerButton.trailingAnchor.constraint(equalTo: headerContainer.trailingAnchor),
        ])

        rowsContainer.translatesAutoresizingMaskIntoConstraints = false
        rowsContainer.axis = .vertical
        rowsContainer.spacing = 8
        rowsContainer.alignment = .fill
        rowsContainer.isHidden = true
        rowsContainer.accessibilityIdentifier = "v01.row.\(raw)"

        if cases.isEmpty {
            let emptyLabel = LabUI.captionLabel(L10n.tr("v01.group.empty"))
            rowsContainer.addArrangedSubview(emptyLabel)
        } else {
            for (index, testCase) in cases.enumerated() {
                let row = V01CaseRowView(testCase: testCase)
                rows[testCase.id] = row
                rowsContainer.addArrangedSubview(row)
                if index < cases.count - 1 {
                    rowsContainer.addArrangedSubview(LabUI.separator())
                }
            }
        }

        let mainStack = LabUI.verticalStack(spacing: 10, views: [headerContainer, rowsContainer])
        addSubview(mainStack)
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])

        updateCounts(total: cases.count, passed: 0, failed: 0, skipped: 0, pendingManual: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func rowView(for caseID: String) -> V01CaseRowView? {
        rows[caseID]
    }

    func toggleExpanded() {
        isExpanded.toggle()
        rowsContainer.isHidden = !isExpanded
        let symbol = isExpanded ? "chevron.down" : "chevron.right"
        chevronView.image = UIImage(systemName: symbol)?.withRenderingMode(.alwaysTemplate)
        headerButton.accessibilityValue = isExpanded ? L10n.tr("v01.group.expanded") : L10n.tr("v01.group.collapsed")
    }

    func updateCounts(total: Int, passed: Int, failed: Int, skipped: Int, pendingManual: Int) {
        totalLabel.text = "\(passed)/\(total)"
        countsLabel.text = L10n.tr("v01.group.summary", [passed, failed, pendingManual])
        progressBar.update(total: total, segments: [
            LabProgressBarView.Segment(count: passed, color: JGSTheme.statePass),
            LabProgressBarView.Segment(count: failed, color: JGSTheme.stateFail),
            LabProgressBarView.Segment(count: skipped, color: JGSTheme.statePending.withAlphaComponent(0.45)),
            LabProgressBarView.Segment(count: pendingManual, color: JGSTheme.statePending),
        ])
        headerButton.accessibilityValue = "\(L10n.tr("v01.group.summary", [passed, failed, pendingManual])) · \(passed)/\(total)"
    }
}
