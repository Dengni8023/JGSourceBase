//
//  V03ReportViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 00:30.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：V03 报告详情与导出页，展示报告汇总、失败用例、分组结果并支持 Markdown/JSON 导出分享。
//

import UIKit
import JGSourceBase

/// V03 报告详情与导出 — report header, summary, failed cases, collapsible group results and
/// Markdown / JSON export with the system share sheet (PRD §5.5 V03, §6.4, Appendix B).
///
/// Context: set `V03ReportViewController.selectedReportID` before pushing from V01. When opened
/// directly from the Lab page list the most recent report is shown; the context is consumed once
/// so later independent opens default to the latest report again.
final class V03ReportViewController: JGSBasePageViewController {

    /// Set by V01 before pushing; consumed by the next created instance.
    static var selectedReportID: String?

    private var pinnedReportID: String?
    private var expandedGroups: Set<String> = []
    private var expandedCaseIDs: Set<String> = []
    private var lastExportName: String?

    private var currentReport: VerificationReport? {
        if let pinnedReportID, let match = ReportStore.shared.report(withID: pinnedReportID) {
            return match
        }
        return ReportStore.shared.recentReport
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        pinnedReportID = Self.selectedReportID
        Self.selectedReportID = nil

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReportStoreChange(_:)),
            name: ReportStore.didChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReportStoreChange(_:)),
            name: VerificationCenter.didUpdateNotification,
            object: nil
        )
        render()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        render()
    }

    // MARK: - Render

    @objc private func handleReportStoreChange(_ notification: Notification) {
        // While a run is in progress the report only changes at the very end; skip the heavy
        // rebuild for every per-case progress notification.
        if VerificationCenter.shared.isRunning { return }
        render()
    }

    private func render() {
        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }

        contentStack.addArrangedSubview(LabHeaderFactory.makeHeaderCard(for: page))

        guard let report = currentReport else {
            renderEmptyState()
            addFooterNote(L10n.tr("v03.footer"))
            return
        }

        buildReportHeaderCard(report)
        buildSummaryCard(report)
        buildFailedCard(report)
        buildGroupsCard(report)
        buildExportCard(report)
        addFooterNote(L10n.tr("v03.footer"))
    }

    private func renderEmptyState() {
        let iconTile = JGSIconTileView(symbolName: "doc.text.magnifyingglass", side: 52, cornerRadius: 14)
        let title = LabUI.sectionTitle(L10n.tr("v03.empty.title"))
        title.textAlignment = .center
        title.accessibilityIdentifier = "v03.empty.title"
        let body = LabUI.bodyLabel(L10n.tr("v03.empty.message"), color: JGSTheme.textSecondary)
        body.textAlignment = .center
        body.accessibilityIdentifier = "v03.empty.label"
        let centerIcon = UIView()
        centerIcon.translatesAutoresizingMaskIntoConstraints = false
        centerIcon.addSubview(iconTile)
        NSLayoutConstraint.activate([
            iconTile.topAnchor.constraint(equalTo: centerIcon.topAnchor),
            iconTile.bottomAnchor.constraint(equalTo: centerIcon.bottomAnchor),
            iconTile.centerXAnchor.constraint(equalTo: centerIcon.centerXAnchor),
        ])
        let card = addCard(spacing: 10, views: [centerIcon, title, body])
        card.accessibilityIdentifier = "v03.emptyCard"
    }

    private func buildReportHeaderCard(_ report: VerificationReport) {
        let title = LabUI.sectionTitle(L10n.tr("v03.section.header"))
        title.accessibilityIdentifier = "v03.section.header"

        let env = report.environment
        let rows: [(key: String, value: String, mono: Bool, id: String, copy: Bool)] = [
            (L10n.tr("v03.row.reportId"), report.reportId, true, "v03.value.reportId", true),
            (L10n.tr("v03.row.status"), ReportExporter.statusText(report.status), false, "v03.value.status", false),
            (L10n.tr("v03.row.generatedAt"), ReportDateCodec.displayString(from: report.generatedAt), false, "v03.value.generatedAt", false),
            (L10n.tr("v03.row.appVersion"), "\(report.app.name) \(report.app.version) (\(report.app.build))", false, "v03.value.appVersion", false),
            (L10n.tr("v03.row.libraryVersion"), "\(report.library.name) \(report.library.version) (\(report.library.build))", false, "v03.value.libraryVersion", false),
            (L10n.tr("v03.row.deviceModel"), env.deviceModel, false, "v03.value.deviceModel", false),
            (L10n.tr("v03.row.machineIdentifier"), env.machineIdentifier, true, "v03.value.machineIdentifier", true),
            (L10n.tr("v03.row.systemVersion"), "\(env.systemName) \(env.systemVersion)", false, "v03.value.systemVersion", false),
            (L10n.tr("v03.row.isSimulator"), L10n.tr(env.isSimulator ? "common.yes" : "common.no"), false, "v03.value.isSimulator", false),
            (L10n.tr("v03.row.isFoldable"), L10n.tr(env.isFoldable ? "common.yes" : "common.no"), false, "v03.value.isFoldable", false),
            (L10n.tr("v03.row.posture"), LabAppInfo.localizedPosture(env.posture), false, "v03.value.posture", false),
            (L10n.tr("v03.row.locale"), env.locale, true, "v03.value.locale", false),
            (L10n.tr("v03.row.theme"), LabAppInfo.localizedTheme(env.theme), false, "v03.value.theme", false),
        ]

        var views: [UIView] = [title]
        for (index, spec) in rows.enumerated() {
            let row = JGSKeyValueRowView(
                key: spec.key,
                value: spec.value,
                monospaced: spec.mono,
                onCopy: spec.copy ? { [weak self] in self?.copyValue(spec.value, label: spec.key) } : nil
            )
            row.accessibilityIdentifier = "v03.row.\(spec.id)"
            row.valueAccessibilityIdentifier = spec.id
            if spec.copy {
                row.copyAccessibilityIdentifier = "v03.copy.\(spec.id)"
            }
            views.append(row)
            if index < rows.count - 1 {
                views.append(LabUI.separator())
            }
        }
        let card = addCard(spacing: 8, views: views)
        card.accessibilityIdentifier = "v03.card.header"
    }

    private func buildSummaryCard(_ report: VerificationReport) {
        let summary = report.summary
        let title = LabUI.sectionTitle(L10n.tr("v03.section.summary"))
        title.accessibilityIdentifier = "v03.section.summary"

        var views: [UIView] = [title]

        if report.status == .cancelled {
            let banner = LabBannerView(style: .warning, text: L10n.tr("v03.banner.cancelled"))
            banner.textAccessibilityIdentifier = "v03.banner.cancelled"
            banner.accessibilityIdentifier = "v03.banner.cancelled.container"
            views.append(banner)
        }
        if summary.pendingManual > 0 {
            let banner = LabBannerView(style: .warning, text: L10n.tr("v03.banner.pending", [summary.pendingManual]))
            banner.textAccessibilityIdentifier = "v03.banner.pending"
            views.append(banner)
        }

        let row1 = LabUI.horizontalStack(spacing: 8, alignment: .fill, views: [
            LabStatTileView(caption: L10n.tr("v03.stat.total"), valueIdentifier: "v03.summary.total"),
            LabStatTileView(caption: L10n.tr("v03.stat.passed"), valueIdentifier: "v03.summary.passed", valueColor: JGSTheme.statePass),
            LabStatTileView(caption: L10n.tr("v03.stat.failed"), valueIdentifier: "v03.summary.failed", valueColor: summary.failed > 0 ? JGSTheme.stateFail : JGSTheme.textPrimary),
            LabStatTileView(caption: L10n.tr("v03.stat.skipped"), valueIdentifier: "v03.summary.skipped", valueColor: summary.skipped > 0 ? JGSTheme.statePending : JGSTheme.textPrimary),
        ])
        row1.distribution = .fillEqually

        let row2 = LabUI.horizontalStack(spacing: 8, alignment: .fill, views: [
            LabStatTileView(caption: L10n.tr("v03.stat.pendingManual"), valueIdentifier: "v03.summary.pendingManual", valueColor: summary.pendingManual > 0 ? JGSTheme.statePending : JGSTheme.textPrimary),
            LabStatTileView(caption: L10n.tr("v03.stat.passRate"), valueIdentifier: "v03.summary.passRate", valueColor: JGSTheme.brandPrimary),
            LabStatTileView(caption: L10n.tr("v03.stat.duration"), valueIdentifier: "v03.summary.duration"),
        ])
        row2.distribution = .fillEqually

        let grid = LabUI.verticalStack(spacing: 8, views: [row1, row2])
        views.append(grid)

        let card = addCard(spacing: 10, views: views)
        card.accessibilityIdentifier = "v03.card.summary"

        // Fill values after the tiles are in the view hierarchy (lookup by tag-free identifiers).
        let tiles = (row1.arrangedSubviews + row2.arrangedSubviews).compactMap { $0 as? LabStatTileView }
        // Tiles are ordered: total, passed, failed, skipped, pendingManual, passRate, duration.
        let values = [
            "\(summary.total)",
            "\(summary.passed)",
            "\(summary.failed)",
            "\(summary.skipped)",
            "\(summary.pendingManual)",
            ReportExporter.passRateText(summary.passRate),
            ReportExporter.durationText(summary.totalDurationMs),
        ]
        for (tile, value) in zip(tiles, values) {
            tile.setValue(value)
        }
    }

    private func buildFailedCard(_ report: VerificationReport) {
        let title = LabUI.sectionTitle(L10n.tr("v03.section.failed"))
        title.accessibilityIdentifier = "v03.section.failed"

        var views: [UIView] = [title]
        let failed = report.failedResults()
        if failed.isEmpty {
            let empty = LabUI.bodyLabel(L10n.tr("v03.failed.none"), color: JGSTheme.textSecondary)
            empty.accessibilityIdentifier = "v03.failed.none"
            views.append(empty)
        } else {
            for (index, item) in failed.enumerated() {
                let label = LabUI.bodyLabel(L10n.tr("v03.failed.item", [item.caseId, item.title, item.message]), color: JGSTheme.stateFail)
                label.accessibilityIdentifier = "v03.failed.\(item.caseId)"
                views.append(label)
                if index < failed.count - 1 {
                    views.append(LabUI.separator())
                }
            }
        }
        let card = addCard(spacing: 8, views: views)
        card.accessibilityIdentifier = "v03.card.failed"
    }

    private func buildGroupsCard(_ report: VerificationReport) {
        var views: [UIView] = []
        for (index, group) in report.groups.enumerated() {
            if index > 0 {
                views.append(LabUI.separator())
            }
            let groupView = V03ReportGroupView(group: group, expandedCaseIDs: expandedCaseIDs)
            groupView.headerButton.addAction(UIAction { [weak self, weak groupView] _ in
                guard let groupView else { return }
                groupView.toggleExpanded()
                if groupView.isExpanded {
                    self?.expandedGroups.insert(group.id)
                } else {
                    self?.expandedGroups.remove(group.id)
                }
            }, for: .touchUpInside)
            groupView.onRowToggle = { [weak self] caseID, expanded in
                if expanded {
                    self?.expandedCaseIDs.insert(caseID)
                } else {
                    self?.expandedCaseIDs.remove(caseID)
                }
            }
            if expandedGroups.contains(group.id) {
                groupView.setExpanded(true)
            }
            views.append(groupView)
        }
        let card = addCard(spacing: 12, views: views)
        card.accessibilityIdentifier = "v03.card.groups"
    }

    private func buildExportCard(_ report: VerificationReport) {
        let title = LabUI.sectionTitle(L10n.tr("v03.section.export"))
        title.accessibilityIdentifier = "v03.section.export"

        let hint = LabUI.captionLabel(L10n.tr("v03.export.hint"), color: JGSTheme.textSecondary)
        hint.accessibilityIdentifier = "v03.label.exportHint"

        let markdownButton = JGSPrimaryButton(title: L10n.tr("v03.action.exportMarkdown"), symbolName: "doc.plaintext")
        markdownButton.accessibilityIdentifier = "v03.button.exportMarkdown"
        markdownButton.addTarget(self, action: #selector(handleExportMarkdown(_:)), for: .touchUpInside)

        let jsonButton = JGSSecondaryButton(title: L10n.tr("v03.action.exportJSON"), symbolName: "curlybraces")
        jsonButton.accessibilityIdentifier = "v03.button.exportJSON"
        jsonButton.addTarget(self, action: #selector(handleExportJSON(_:)), for: .touchUpInside)

        let row = LabUI.horizontalStack(spacing: 8, alignment: .fill, views: [markdownButton, jsonButton])
        row.distribution = .fillEqually

        let lastExportLabel = LabUI.captionLabel("", color: JGSTheme.textTertiary)
        lastExportLabel.accessibilityIdentifier = "v03.label.lastExport"
        if let lastExportName {
            lastExportLabel.text = L10n.tr("v03.label.lastExport", [lastExportName])
            lastExportLabel.isHidden = false
        } else {
            lastExportLabel.isHidden = true
        }

        let card = addCard(spacing: 10, views: [title, hint, row, lastExportLabel])
        card.accessibilityIdentifier = "v03.card.export"
        _ = report
    }

    // MARK: - Export

    @objc private func handleExportMarkdown(_ sender: UIButton) {
        performExport(as: .markdown, sender: sender)
    }

    @objc private func handleExportJSON(_ sender: UIButton) {
        performExport(as: .json, sender: sender)
    }

    private func performExport(as format: ReportExporter.Format, sender: UIButton) {
        guard let report = currentReport else {
            JGSToast.show(withMessage: L10n.tr("v03.toast.noReport"))
            return
        }
        switch ReportExporter.export(report, as: format) {
        case .success(let url):
            lastExportName = url.lastPathComponent
            JGSToast.show(withMessage: L10n.tr("v03.toast.exported", [url.lastPathComponent]))
            presentShareSheet(for: url, anchor: sender)
        case .failure(let error):
            presentExportError(error.localizedDescription)
        }
    }

    private func presentShareSheet(for url: URL, anchor: UIView) {
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let popover = activity.popoverPresentationController {
            popover.sourceView = anchor
            popover.sourceRect = anchor.bounds
            popover.permittedArrowDirections = .any
        }
        let presenter = presentedViewController ?? self
        guard presenter.viewIfLoaded?.window != nil else { return }
        presenter.present(activity, animated: true)
    }

    private func presentExportError(_ message: String) {
        let alert = UIAlertController(
            title: L10n.tr("v03.alert.exportFailed.title"),
            message: message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: L10n.tr("v03.alert.ok"), style: .default, handler: nil))
        present(alert, animated: true)
    }

    private func copyValue(_ value: String, label: String) {
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("v02.toast.copied", [label]))
    }
}

// MARK: - Report Group View

/// One collapsible group table inside V03.
private final class V03ReportGroupView: UIView {

    let headerButton = UIButton(type: .custom)
    var onRowToggle: ((String, Bool) -> Void)?

    private let chevronView = UIImageView()
    private let titleLabel = UILabel()
    private let countsLabel = UILabel()
    private let progressBar = LabProgressBarView()
    private let rowsContainer = UIStackView()
    private var countsText: String = ""
    private(set) var isExpanded = false

    init(group: VerificationReportGroup, expandedCaseIDs: Set<String>) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        accessibilityIdentifier = "v03.groupContainer.\(group.id)"

        let titleText = L10n.tr("v03.group.title", [group.title, group.passed, group.total])
        let countsText = L10n.tr("v03.group.counts", [group.passed, group.failed, group.pendingManual, group.skipped])
        self.countsText = countsText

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
        titleLabel.text = titleText
        titleLabel.accessibilityIdentifier = "v03.group.\(group.id).title"
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let titleRow = LabUI.horizontalStack(spacing: 6, alignment: .center, views: [chevronView, titleLabel])

        countsLabel.translatesAutoresizingMaskIntoConstraints = false
        countsLabel.font = JGSTheme.Fonts.caption
        countsLabel.textColor = JGSTheme.textSecondary
        countsLabel.numberOfLines = 0
        countsLabel.text = countsText
        countsLabel.accessibilityIdentifier = "v03.group.\(group.id).counts"

        let headerContent = LabUI.verticalStack(spacing: 6, views: [titleRow, countsLabel, progressBar])

        let headerContainer = UIView()
        headerContainer.translatesAutoresizingMaskIntoConstraints = false
        headerContainer.addSubview(headerContent)
        headerButton.translatesAutoresizingMaskIntoConstraints = false
        headerButton.backgroundColor = .clear
        headerButton.accessibilityIdentifier = "v03.group.\(group.id)"
        headerButton.accessibilityLabel = titleText
        headerButton.accessibilityValue = countsText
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

        progressBar.update(total: group.total, segments: [
            LabProgressBarView.Segment(count: group.passed, color: JGSTheme.statePass),
            LabProgressBarView.Segment(count: group.failed, color: JGSTheme.stateFail),
            LabProgressBarView.Segment(count: group.skipped, color: JGSTheme.statePending.withAlphaComponent(0.45)),
            LabProgressBarView.Segment(count: group.pendingManual, color: JGSTheme.statePending),
        ])

        rowsContainer.translatesAutoresizingMaskIntoConstraints = false
        rowsContainer.axis = .vertical
        rowsContainer.spacing = 8
        rowsContainer.alignment = .fill
        rowsContainer.isHidden = true
        rowsContainer.accessibilityIdentifier = "v03.rows.\(group.id)"

        if group.results.isEmpty {
            rowsContainer.addArrangedSubview(LabUI.captionLabel(L10n.tr("report.md.group.empty")))
        } else {
            for (index, item) in group.results.enumerated() {
                let row = V03ReportCaseRowView(item: item)
                if expandedCaseIDs.contains(item.caseId) {
                    row.setExpanded(true)
                }
                let caseID = item.caseId
                row.toggleButton.addAction(UIAction { [weak self, weak row] _ in
                    guard let row else { return }
                    row.toggleExpanded()
                    self?.onRowToggle?(caseID, row.isExpanded)
                }, for: .touchUpInside)
                rowsContainer.addArrangedSubview(row)
                if index < group.results.count - 1 {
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
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func toggleExpanded() {
        setExpanded(!isExpanded)
    }

    func setExpanded(_ expanded: Bool) {
        isExpanded = expanded
        rowsContainer.isHidden = !expanded
        chevronView.image = UIImage(systemName: expanded ? "chevron.down" : "chevron.right")?.withRenderingMode(.alwaysTemplate)
        let stateText = L10n.tr(expanded ? "v01.group.expanded" : "v01.group.collapsed")
        headerButton.accessibilityValue = "\(countsText) · \(stateText)"
    }
}
