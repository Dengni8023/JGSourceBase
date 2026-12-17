//
//  LabComponents.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:24.
//  Modified by 梅继高 on 2026/12/17 00:25.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：实验室模块共享的展示辅助与小控件（验证结果样式、标签等）。
//

import UIKit

/// Shared presentation helpers and small UI pieces used by the Lab tab pages V01–V05.
/// Only `JGSTheme` tokens and existing `JGSComponents` are used; anything not provided there
/// lives in this file.

// MARK: - Presentation

enum LabStatusPresentation {

    static func style(for status: VerificationStatus) -> JGSStatusBadgeView.Style {
        switch status {
        case .notRun: return .neutral
        case .running: return .running
        case .passed: return .pass
        case .failed: return .fail
        case .skipped, .pendingManual: return .warning
        }
    }

    static func textKey(for status: VerificationStatus) -> String {
        switch status {
        case .notRun: return "verification.status.notRun"
        case .running: return "verification.status.running"
        case .passed: return "verification.status.passed"
        case .failed: return "verification.status.failed"
        case .skipped: return "verification.status.skipped"
        case .pendingManual: return "verification.status.pendingManual"
        }
    }

    static func text(for status: VerificationStatus) -> String {
        L10n.tr(textKey(for: status))
    }

    static func color(for status: VerificationStatus) -> UIColor {
        switch status {
        case .passed: return JGSTheme.statePass
        case .failed: return JGSTheme.stateFail
        case .skipped, .pendingManual: return JGSTheme.statePending
        case .running: return JGSTheme.brandPrimary
        case .notRun: return JGSTheme.textTertiary
        }
    }

    static func apply(_ status: VerificationStatus, to badge: JGSStatusBadgeView) {
        let text = self.text(for: status)
        badge.update(style: style(for: status), text: text, accessibilityLabel: text)
    }
}

enum LabCaseTypePresentation {

    static func text(for type: VerificationCaseType) -> String {
        switch type {
        case .automated: return L10n.tr("lab.caseType.automated")
        case .uiTest: return L10n.tr("lab.caseType.uiTest")
        case .manual: return L10n.tr("lab.caseType.manual")
        }
    }

    static func color(for type: VerificationCaseType) -> UIColor {
        switch type {
        case .automated: return JGSTheme.brandPrimary
        case .uiTest: return JGSTheme.brandSecondary
        case .manual: return JGSTheme.statePending
        }
    }
}

enum LabUI {

    static func sectionTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.cardTitle
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.text = text
        return label
    }

    static func bodyLabel(_ text: String, color: UIColor = JGSTheme.textSecondary) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.body
        label.textColor = color
        label.numberOfLines = 0
        label.text = text
        return label
    }

    static func captionLabel(_ text: String, color: UIColor = JGSTheme.textSecondary) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.caption
        label.textColor = color
        label.numberOfLines = 0
        label.text = text
        return label
    }

    static func monoLabel(_ text: String, color: UIColor = JGSTheme.textSecondary) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = color
        label.numberOfLines = 0
        label.lineBreakMode = .byCharWrapping
        label.text = text
        return label
    }

    static func separator() -> UIView {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = JGSTheme.separator
        view.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
        return view
    }

    static func spacer() -> UIView {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        return view
    }

    static func verticalStack(spacing: CGFloat, views: [UIView]) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = spacing
        stack.alignment = .fill
        return stack
    }

    static func horizontalStack(spacing: CGFloat, alignment: UIStackView.Alignment = .center, views: [UIView]) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: views)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.spacing = spacing
        stack.alignment = alignment
        return stack
    }
}

// MARK: - Page Header

enum LabHeaderFactory {

    /// Standard explanation area required on every page (PRD §4.1): title, page badge, module tag
    /// and one-line subtitle inside a compact card.
    static func makeHeaderCard(for page: JGSFeaturePage) -> JGSCardView {
        let prefix = page.id.lowercased()

        let iconTile = JGSIconTileView(symbolName: page.symbolName, side: 40, cornerRadius: 11)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = page.title
        titleLabel.accessibilityIdentifier = "\(prefix).header.title"
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let idBadge = JGSBadgeView(text: page.id, color: JGSTheme.brandPrimary, monospacedDigits: true)
        idBadge.textAccessibilityIdentifier = "\(prefix).header.idBadge"
        idBadge.setContentHuggingPriority(.required, for: .horizontal)

        let moduleLabel = UILabel()
        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.textTertiary
        moduleLabel.numberOfLines = 0
        moduleLabel.text = page.moduleTag
        moduleLabel.accessibilityIdentifier = "\(prefix).header.module"

        let titleRow = LabUI.horizontalStack(spacing: 8, alignment: .center, views: [titleLabel, idBadge, LabUI.spacer()])
        let textStack = LabUI.verticalStack(spacing: 3, views: [titleRow, moduleLabel])
        let topRow = LabUI.horizontalStack(spacing: 12, alignment: .center, views: [iconTile, textStack])

        let subtitleLabel = UILabel()
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.textSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.text = page.subtitle
        subtitleLabel.accessibilityIdentifier = "\(prefix).header.subtitle"

        let card = JGSCardView(spacing: 10, arrangedSubviews: [topRow, subtitleLabel])
        card.accessibilityIdentifier = "\(prefix).header"
        return card
    }
}

// MARK: - Tappable Container

/// Transparent button overlay pattern: the visual content defines the height while a clean
/// `UIButton` on top owns interaction + accessibility (so rows and nested buttons stay
/// individually reachable by XCUITest).
final class LabTappableContainerView: UIView {

    let button = UIButton(type: .custom)

    init(content: UIView, accessibilityIdentifier: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)

        button.translatesAutoresizingMaskIntoConstraints = false
        button.backgroundColor = .clear
        button.accessibilityIdentifier = accessibilityIdentifier
        addSubview(button)

        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor),
            content.leadingAnchor.constraint(equalTo: leadingAnchor),
            content.trailingAnchor.constraint(equalTo: trailingAnchor),
            content.bottomAnchor.constraint(equalTo: bottomAnchor),
            button.topAnchor.constraint(equalTo: topAnchor),
            button.leadingAnchor.constraint(equalTo: leadingAnchor),
            button.trailingAnchor.constraint(equalTo: trailingAnchor),
            button.bottomAnchor.constraint(equalTo: bottomAnchor),
            heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - Progress Bar

/// Segmented progress bar used for verification group statistics: passed (green), failed (red),
/// skipped (amber) and pending manual (amber, lighter), remaining track (`separator`).
final class LabProgressBarView: UIView {

    struct Segment {
        let count: Int
        let color: UIColor
    }

    private var segmentViews: [UIView] = []
    private(set) var total: Int = 0
    private(set) var segments: [Segment] = []

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.separator
        layer.cornerRadius = 3
        layer.cornerCurve = .continuous
        clipsToBounds = true
        isAccessibilityElement = false
        heightAnchor.constraint(equalToConstant: 6).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(total: Int, segments: [Segment]) {
        self.total = max(0, total)
        self.segments = segments
        segmentViews.forEach { $0.removeFromSuperview() }
        var views: [UIView] = []
        for segment in segments where segment.count > 0 {
            let view = UIView()
            view.backgroundColor = segment.color
            view.isUserInteractionEnabled = false
            addSubview(view)
            views.append(view)
        }
        segmentViews = views
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard total > 0, bounds.width > 0, bounds.height > 0 else { return }
        let unit = bounds.width / CGFloat(total)
        var x: CGFloat = 0
        for (index, segment) in segments.enumerated() where segment.count > 0 {
            guard index < segmentViews.count else { break }
            let width = unit * CGFloat(segment.count)
            let clampedWidth = min(width, bounds.width - x)
            segmentViews[index].frame = CGRect(x: x, y: 0, width: max(0, clampedWidth), height: bounds.height)
            x += width
        }
    }
}

// MARK: - Banner

/// Inline notice banner (info / warning / error) with icon + text.
final class LabBannerView: UIView {

    enum Style {
        case info
        case warning
        case error
        case pass

        var color: UIColor {
            switch self {
            case .info: return JGSTheme.brandPrimary
            case .warning: return JGSTheme.statePending
            case .error: return JGSTheme.stateFail
            case .pass: return JGSTheme.statePass
            }
        }

        var symbolName: String {
            switch self {
            case .info: return "info.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error: return "xmark.octagon.fill"
            case .pass: return "checkmark.circle.fill"
            }
        }
    }

    private let iconView = UIImageView()
    private let label = UILabel()

    var textAccessibilityIdentifier: String? {
        didSet { label.accessibilityIdentifier = textAccessibilityIdentifier }
    }

    init(style: Style, text: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous
        backgroundColor = style.color.withAlphaComponent(0.12)

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.image = UIImage(systemName: style.symbolName)?.withRenderingMode(.alwaysTemplate)
        iconView.tintColor = style.color
        iconView.contentMode = .scaleAspectFit
        iconView.setContentHuggingPriority(.required, for: .horizontal)

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.secondary
        label.textColor = style.color
        label.numberOfLines = 0
        label.text = text

        let stack = UIStackView(arrangedSubviews: [iconView, label])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .top
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            iconView.widthAnchor.constraint(equalToConstant: 16),
            iconView.heightAnchor.constraint(equalToConstant: 16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(style: Style, text: String) {
        iconView.image = UIImage(systemName: style.symbolName)?.withRenderingMode(.alwaysTemplate)
        iconView.tintColor = style.color
        label.textColor = style.color
        label.text = text
        backgroundColor = style.color.withAlphaComponent(0.12)
    }
}

// MARK: - Stat Tile

/// Small value + caption tile used by the report summary grid (V03).
final class LabStatTileView: UIView {

    private let valueLabel = UILabel()
    private let captionLabel = UILabel()

    init(caption: String, valueIdentifier: String, valueColor: UIColor = JGSTheme.textPrimary) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgElevated
        layer.cornerRadius = 8
        layer.cornerCurve = .continuous

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.font = JGSTheme.Fonts.cardTitle
        valueLabel.textColor = valueColor
        valueLabel.numberOfLines = 1
        valueLabel.adjustsFontSizeToFitWidth = true
        valueLabel.minimumScaleFactor = 0.7
        valueLabel.textAlignment = .center
        valueLabel.text = "—"
        valueLabel.accessibilityIdentifier = valueIdentifier

        captionLabel.translatesAutoresizingMaskIntoConstraints = false
        captionLabel.font = JGSTheme.Fonts.caption
        captionLabel.textColor = JGSTheme.textSecondary
        captionLabel.numberOfLines = 1
        captionLabel.adjustsFontSizeToFitWidth = true
        captionLabel.minimumScaleFactor = 0.75
        captionLabel.textAlignment = .center
        captionLabel.text = caption

        let stack = LabUI.verticalStack(spacing: 2, views: [valueLabel, captionLabel])
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -8),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setValue(_ value: String) {
        valueLabel.text = value
    }
}

// MARK: - Destructive Button

/// Destructive-tinted action button for data management in V04 (uses `stateFail` token).
final class LabDangerButton: UIButton {

    init(title: String, symbolName: String? = nil) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        var config = UIButton.Configuration.tinted()
        config.baseBackgroundColor = JGSTheme.stateFail
        config.baseForegroundColor = JGSTheme.stateFail
        config.background.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        config.contentInsets = NSDirectionalEdgeInsets(top: 11, leading: 14, bottom: 11, trailing: 14)
        config.title = title
        config.image = symbolName.flatMap { UIImage(systemName: $0)?.withRenderingMode(.alwaysTemplate) }
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
        config.imagePadding = 6
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = JGSTheme.Fonts.button
            return outgoing
        }
        configuration = config
        titleLabel?.numberOfLines = 1
        titleLabel?.adjustsFontSizeToFitWidth = true
        titleLabel?.minimumScaleFactor = 0.85
        heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateTitle(_ title: String) {
        configuration?.title = title
    }
}

// MARK: - Case Rows

/// Case row used inside V01 group lists: left tappable info area (opens V02) + right run button.
final class V01CaseRowView: UIView {

    let rowButton = UIButton(type: .custom)
    let runButton = JGSSecondaryButton(title: L10n.tr("v01.action.run"), symbolName: "play.fill")

    private let statusBadge = JGSStatusBadgeView(style: .neutral, text: "")
    private let durationLabel = UILabel()

    init(testCase: VerificationCase) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let idBadge = JGSBadgeView(text: testCase.id, color: JGSTheme.brandPrimary, monospacedDigits: true)
        idBadge.textAccessibilityIdentifier = "v01.case.id.\(testCase.id)"

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.body
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = testCase.title
        titleLabel.accessibilityIdentifier = "v01.title.\(testCase.id)"
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        var topViews: [UIView] = [idBadge, titleLabel]
        if testCase.type == .manual {
            let manualBadge = JGSBadgeView(text: L10n.tr("lab.caseType.manual"), color: JGSTheme.statePending)
            manualBadge.textAccessibilityIdentifier = "v01.manualBadge.\(testCase.id)"
            manualBadge.setContentHuggingPriority(.required, for: .horizontal)
            manualBadge.setContentCompressionResistancePriority(.required, for: .horizontal)
            topViews.append(manualBadge)
        }
        let topRow = LabUI.horizontalStack(spacing: 6, alignment: .center, views: topViews)

        statusBadge.textAccessibilityIdentifier = "v01.status.\(testCase.id)"
        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = JGSTheme.Fonts.caption
        durationLabel.textColor = JGSTheme.textTertiary
        durationLabel.text = nil
        durationLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let bottomRow = LabUI.horizontalStack(spacing: 8, alignment: .center, views: [statusBadge, durationLabel, LabUI.spacer()])
        let infoStack = LabUI.verticalStack(spacing: 5, views: [topRow, bottomRow])

        let infoContainer = UIView()
        infoContainer.translatesAutoresizingMaskIntoConstraints = false
        infoContainer.addSubview(infoStack)
        rowButton.translatesAutoresizingMaskIntoConstraints = false
        rowButton.backgroundColor = .clear
        infoContainer.addSubview(rowButton)
        NSLayoutConstraint.activate([
            infoStack.topAnchor.constraint(equalTo: infoContainer.topAnchor, constant: 4),
            infoStack.bottomAnchor.constraint(equalTo: infoContainer.bottomAnchor, constant: -4),
            infoStack.leadingAnchor.constraint(equalTo: infoContainer.leadingAnchor),
            infoStack.trailingAnchor.constraint(equalTo: infoContainer.trailingAnchor, constant: -4),
            rowButton.topAnchor.constraint(equalTo: infoContainer.topAnchor),
            rowButton.bottomAnchor.constraint(equalTo: infoContainer.bottomAnchor),
            rowButton.leadingAnchor.constraint(equalTo: infoContainer.leadingAnchor),
            rowButton.trailingAnchor.constraint(equalTo: infoContainer.trailingAnchor),
        ])
        rowButton.accessibilityIdentifier = "v01.row.\(testCase.id)"
        rowButton.accessibilityLabel = "\(testCase.id) \(testCase.title)"

        runButton.accessibilityIdentifier = "v01.run.\(testCase.id)"
        runButton.setContentHuggingPriority(.required, for: .horizontal)
        runButton.setContentCompressionResistancePriority(.required, for: .horizontal)

        let row = LabUI.horizontalStack(spacing: 8, alignment: .center, views: [infoContainer, runButton])
        addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor),
            row.bottomAnchor.constraint(equalTo: bottomAnchor),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
            heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
        ])
        accessibilityIdentifier = "v01.caseRow.\(testCase.id)"
        update(status: .notRun, durationMs: nil, message: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(status: VerificationStatus, durationMs: Int?, message: String?) {
        LabStatusPresentation.apply(status, to: statusBadge)
        if let durationMs {
            durationLabel.text = ReportExporter.durationText(durationMs)
        } else {
            durationLabel.text = nil
        }
        var valueParts: [String] = [LabStatusPresentation.text(for: status)]
        if let message, !message.isEmpty {
            valueParts.append(message)
        }
        if let durationMs {
            valueParts.append(ReportExporter.durationText(durationMs))
        }
        rowButton.accessibilityValue = valueParts.joined(separator: " · ")
    }
}

/// Case row used inside V03 group tables: header (id, title, status, duration, message summary)
/// toggles the expanded "actual output" area.
final class V03ReportCaseRowView: UIView {

    let toggleButton = UIButton(type: .custom)
    private let statusBadge = JGSStatusBadgeView(style: .neutral, text: "")
    private let durationLabel = UILabel()
    private let messageLabel = UILabel()
    private let detailContainer = UIStackView()
    private let actualLabel = UILabel()
    private let noteLabel = UILabel()
    private(set) var isExpanded = false

    init(item: VerificationReportCaseResult) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let idBadge = JGSBadgeView(text: item.caseId, color: JGSTheme.brandPrimary, monospacedDigits: true)
        idBadge.setContentHuggingPriority(.required, for: .horizontal)

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.body
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = item.title
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let titleRow = LabUI.horizontalStack(spacing: 6, alignment: .center, views: [idBadge, titleLabel])

        LabStatusPresentation.apply(item.status, to: statusBadge)
        statusBadge.textAccessibilityIdentifier = "v03.status.\(item.caseId)"

        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = JGSTheme.Fonts.caption
        durationLabel.textColor = JGSTheme.textTertiary
        durationLabel.text = ReportExporter.durationText(item.durationMs)
        durationLabel.setContentTight()

        let statusRow = LabUI.horizontalStack(spacing: 8, alignment: .center, views: [statusBadge, durationLabel, LabUI.spacer()])

        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.font = JGSTheme.Fonts.caption
        messageLabel.textColor = item.status == .failed ? JGSTheme.stateFail : JGSTheme.textSecondary
        messageLabel.numberOfLines = 3
        messageLabel.text = item.message
        messageLabel.accessibilityIdentifier = "v03.message.\(item.caseId)"

        let summaryStack = LabUI.verticalStack(spacing: 5, views: [titleRow, statusRow, messageLabel])

        let summaryContainer = UIView()
        summaryContainer.translatesAutoresizingMaskIntoConstraints = false
        summaryContainer.addSubview(summaryStack)
        toggleButton.translatesAutoresizingMaskIntoConstraints = false
        toggleButton.backgroundColor = .clear
        summaryContainer.addSubview(toggleButton)
        NSLayoutConstraint.activate([
            summaryStack.topAnchor.constraint(equalTo: summaryContainer.topAnchor, constant: 4),
            summaryStack.bottomAnchor.constraint(equalTo: summaryContainer.bottomAnchor, constant: -4),
            summaryStack.leadingAnchor.constraint(equalTo: summaryContainer.leadingAnchor),
            summaryStack.trailingAnchor.constraint(equalTo: summaryContainer.trailingAnchor),
            toggleButton.topAnchor.constraint(equalTo: summaryContainer.topAnchor),
            toggleButton.bottomAnchor.constraint(equalTo: summaryContainer.bottomAnchor),
            toggleButton.leadingAnchor.constraint(equalTo: summaryContainer.leadingAnchor),
            toggleButton.trailingAnchor.constraint(equalTo: summaryContainer.trailingAnchor),
        ])
        toggleButton.accessibilityIdentifier = "v03.row.\(item.caseId)"
        toggleButton.accessibilityLabel = "\(item.caseId) \(item.title) \(LabStatusPresentation.text(for: item.status))"
        toggleButton.accessibilityValue = L10n.tr("v03.row.hint") + " · " + item.message

        actualLabel.translatesAutoresizingMaskIntoConstraints = false
        actualLabel.font = JGSTheme.Fonts.mono
        actualLabel.textColor = JGSTheme.textPrimary
        actualLabel.numberOfLines = 0
        actualLabel.lineBreakMode = .byCharWrapping
        actualLabel.accessibilityIdentifier = "v03.actual.\(item.caseId)"
        let actualText = (item.actual?.isEmpty == false) ? (item.actual ?? "") : L10n.tr("v03.actual.empty")
        actualLabel.text = L10n.tr("v03.actual.label", [actualText])

        noteLabel.translatesAutoresizingMaskIntoConstraints = false
        noteLabel.font = JGSTheme.Fonts.caption
        noteLabel.textColor = JGSTheme.textSecondary
        noteLabel.numberOfLines = 0
        noteLabel.accessibilityIdentifier = "v03.note.\(item.caseId)"
        if let note = item.manualNote, !note.isEmpty {
            noteLabel.text = L10n.tr("v03.note.label", [note])
            noteLabel.isHidden = false
        } else {
            noteLabel.isHidden = true
        }

        detailContainer.translatesAutoresizingMaskIntoConstraints = false
        detailContainer.axis = .vertical
        detailContainer.spacing = 6
        detailContainer.alignment = .fill
        detailContainer.addArrangedSubview(LabUI.separator())
        detailContainer.addArrangedSubview(actualLabel)
        detailContainer.addArrangedSubview(noteLabel)
        detailContainer.isHidden = true

        let mainStack = LabUI.verticalStack(spacing: 8, views: [summaryContainer, detailContainer])
        addSubview(mainStack)
        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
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
        detailContainer.isHidden = !expanded
        toggleButton.accessibilityValue = L10n.tr(expanded ? "v03.row.collapseHint" : "v03.row.hint")
    }
}

private extension UILabel {
    func setContentTight() {
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
    }
}
