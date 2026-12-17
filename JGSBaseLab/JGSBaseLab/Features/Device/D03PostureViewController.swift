//
//  D03PostureViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:24.
//  Modified by 梅继高 on 2026/12/17 00:28.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D03 姿态与折叠页，展示折叠设备姿态、铰链数据及变化监听。
//

import UIKit
import JGSourceBase

/// D03 姿态与折叠 — foldable posture, hinge data and change timeline (PRD §5.1 D03).
final class D03PostureViewController: JGSBasePageViewController {

    private static let observeDefaultsKey = "jgs.lab.device.d03.observe"
    private static let maxTimelineCount = 50
    private static let placeholder = "—"

    private enum TriggerSource {
        case fold
        case unfold
        case rotate
        case resize
        case other

        var titleKey: String {
            switch self {
            case .fold: return "d03.source.fold"
            case .unfold: return "d03.source.unfold"
            case .rotate: return "d03.source.rotate"
            case .resize: return "d03.source.resize"
            case .other: return "d03.source.other"
            }
        }
    }

    private struct TimelineEntry {
        let time: Date
        let source: TriggerSource
        let posture: JGSDevicePosture
        let hingeStatus: JGSDeviceHingeStatus
        let hingeAngle: CGFloat
    }

    private struct Snapshot: Equatable {
        let posture: JGSDevicePosture
        let orientation: UIInterfaceOrientation
        let windowSize: CGSize
    }

    private struct NotificationPayload {
        let posture: String
        let hingeStatus: String
        let hingeAngle: String
    }

    private let heroView = D03HeroCardView(pageID: "D03", symbolName: "rectangle.split.2x1")
    private var rows: [String: JGSKeyValueRowView] = [:]
    private let nonFoldableHintLabel = UILabel()
    private let observeSwitch = UISwitch()
    private let observeBadge = JGSStatusBadgeView(style: .pass, text: "—")
    private let timelineStack = UIStackView()
    private let timelineCountLabel = UILabel()
    private var clearButton: JGSSecondaryButton?

    private var isObserveEnabled = true
    private var timeline: [TimelineEntry] = []
    private var lastSnapshot: Snapshot?
    private var lastNotificationPayload: NotificationPayload?
    private var pendingRefresh: DispatchWorkItem?

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        readObserveSetting()

        heroView.configure(title: page.title, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)

        buildStateCard()
        buildObserveCard()
        buildTimelineCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d03.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePostureDidChange(_:)),
            name: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAuxiliaryChange(_:)),
            name: UIDevice.orientationDidChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAuxiliaryChange(_:)),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )

        observeSwitch.isOn = isObserveEnabled
        updateObserveUI()
        refreshStateCard()
        reloadTimeline()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshStateCard()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // `startObservingPostureChanges` requires a key window, so start only after the page is on screen.
        if isObserveEnabled {
            JGSDevice.startObservingPostureChanges()
        }
        if lastSnapshot == nil {
            lastSnapshot = currentSnapshot()
        }
        refreshStateCard()
    }

    deinit {
        pendingRefresh?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Build

    private func buildStateCard() {
        let heading = makeHeading(L10n.tr("d03.section.state"), id: "d03.section.state")

        nonFoldableHintLabel.translatesAutoresizingMaskIntoConstraints = false
        nonFoldableHintLabel.font = JGSTheme.Fonts.secondary
        nonFoldableHintLabel.textColor = JGSTheme.statePending
        nonFoldableHintLabel.numberOfLines = 0
        nonFoldableHintLabel.text = L10n.tr("d03.nonFoldable.hint")
        nonFoldableHintLabel.accessibilityIdentifier = "d03.label.nonFoldable"

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(nonFoldableHintLabel)
        appendRows([
            makeRow(key: "isFoldableDevice", id: "isFoldableDevice", monospaced: false),
            makeRow(key: "isHingeAvailable", id: "isHingeAvailable", monospaced: false),
            makeRow(key: "currentPosture", id: "currentPosture", monospaced: false),
            makeRow(key: "postureString", id: "postureString", monospaced: true),
            makeRow(key: "currentHingeStatus", id: "currentHingeStatus", monospaced: false),
            makeRow(key: "currentHingeAngle", id: "currentHingeAngle", monospaced: true),
            makeRow(key: L10n.tr("d03.row.lastNotification"), id: "lastNotification", monospaced: true),
        ], to: stack)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d03.card.state"
    }

    private func buildObserveCard() {
        let heading = makeHeading(L10n.tr("d03.section.observe"), id: "d03.section.observe")

        let toggleLabel = UILabel()
        toggleLabel.translatesAutoresizingMaskIntoConstraints = false
        toggleLabel.font = JGSTheme.Fonts.body
        toggleLabel.textColor = JGSTheme.textPrimary
        toggleLabel.numberOfLines = 0
        toggleLabel.text = L10n.tr("d03.observe.toggle")
        toggleLabel.accessibilityIdentifier = "d03.label.observeToggle"

        observeSwitch.translatesAutoresizingMaskIntoConstraints = false
        observeSwitch.accessibilityIdentifier = "d03.switch.observe"
        observeSwitch.onTintColor = JGSTheme.brandPrimary
        observeSwitch.addTarget(self, action: #selector(handleObserveSwitchChanged(_:)), for: .valueChanged)
        observeSwitch.setContentHuggingPriority(.required, for: .horizontal)
        observeSwitch.setContentCompressionResistancePriority(.required, for: .horizontal)

        let toggleSpacer = UIView()
        toggleSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let toggleRow = UIStackView(arrangedSubviews: [toggleLabel, toggleSpacer, observeSwitch])
        toggleRow.axis = .horizontal
        toggleRow.spacing = 8
        toggleRow.alignment = .center
        toggleRow.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        observeBadge.textAccessibilityIdentifier = "d03.badge.observeStatus"
        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [observeBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let caption = UILabel()
        caption.translatesAutoresizingMaskIntoConstraints = false
        caption.font = JGSTheme.Fonts.caption
        caption.textColor = JGSTheme.textTertiary
        caption.numberOfLines = 0
        caption.text = L10n.tr("d03.observe.caption")
        caption.accessibilityIdentifier = "d03.observe.caption"

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(toggleRow)
        stack.addArrangedSubview(badgeRow)
        stack.addArrangedSubview(caption)
        stack.setCustomSpacing(10, after: toggleRow)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d03.card.observe"
    }

    private func buildTimelineCard() {
        let heading = makeHeading(L10n.tr("d03.section.timeline"), id: "d03.section.timeline")
        heading.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let clear = JGSSecondaryButton(title: L10n.tr("d03.action.clear"), symbolName: "trash")
        clear.accessibilityIdentifier = "d03.button.clearTimeline"
        clear.addTarget(self, action: #selector(handleClearTimeline), for: .touchUpInside)
        clear.setContentHuggingPriority(.required, for: .horizontal)
        clear.setContentCompressionResistancePriority(.required, for: .horizontal)
        clearButton = clear

        let headerSpacer = UIView()
        headerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let headerRow = UIStackView(arrangedSubviews: [heading, headerSpacer, clear])
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center

        timelineCountLabel.translatesAutoresizingMaskIntoConstraints = false
        timelineCountLabel.font = JGSTheme.Fonts.caption
        timelineCountLabel.textColor = JGSTheme.textTertiary
        timelineCountLabel.numberOfLines = 0
        timelineCountLabel.accessibilityIdentifier = "d03.timeline.count"

        timelineStack.translatesAutoresizingMaskIntoConstraints = false
        timelineStack.axis = .vertical
        timelineStack.spacing = 10
        timelineStack.alignment = .fill
        timelineStack.accessibilityIdentifier = "d03.timeline"

        let stack = UIStackView(arrangedSubviews: [headerRow, timelineCountLabel, timelineStack])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .fill
        stack.setCustomSpacing(10, after: timelineCountLabel)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d03.card.timeline"
    }

    private func makeHeading(_ title: String, id: String) -> UILabel {
        let heading = UILabel()
        heading.translatesAutoresizingMaskIntoConstraints = false
        heading.font = JGSTheme.Fonts.cardTitle
        heading.textColor = JGSTheme.textPrimary
        heading.numberOfLines = 0
        heading.text = title
        heading.accessibilityIdentifier = id
        return heading
    }

    private func makeSectionStack(heading: UILabel) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [heading])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        stack.setCustomSpacing(10, after: heading)
        return stack
    }

    private func appendRows(_ newRows: [JGSKeyValueRowView], to stack: UIStackView) {
        for (index, row) in newRows.enumerated() {
            stack.addArrangedSubview(row)
            if index < newRows.count - 1 {
                let separator = UIView()
                separator.translatesAutoresizingMaskIntoConstraints = false
                separator.backgroundColor = JGSTheme.separator
                separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                stack.addArrangedSubview(separator)
            }
        }
    }

    private func makeRow(key: String, id: String, monospaced: Bool) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: Self.placeholder, monospaced: monospaced)
        row.accessibilityIdentifier = "d03.row.\(id)"
        row.valueAccessibilityIdentifier = "d03.value.\(id)"
        rows[id] = row
        return row
    }

    // MARK: - Observations

    private func readObserveSetting() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Self.observeDefaultsKey) != nil {
            isObserveEnabled = defaults.bool(forKey: Self.observeDefaultsKey)
        } else {
            isObserveEnabled = true
        }
    }

    @objc private func handleObserveSwitchChanged(_ sender: UISwitch) {
        isObserveEnabled = sender.isOn
        UserDefaults.standard.set(sender.isOn, forKey: Self.observeDefaultsKey)

        let apply = { [weak self] in
            guard let self else { return }
            if self.isObserveEnabled {
                JGSDevice.startObservingPostureChanges()
            } else {
                JGSDevice.stopObservingPostureChanges()
            }
            self.updateObserveUI()
            self.refreshStateCard()
            self.scheduleFollowUpRefresh()
        }
        if Thread.isMainThread {
            apply()
        } else {
            DispatchQueue.main.async(execute: apply)
        }
    }

    @objc private func handlePostureDidChange(_ notification: Notification) {
        let apply: () -> Void = { [weak self] in
            guard let self else { return }
            self.processPostureChange(notification)
        }
        if Thread.isMainThread {
            apply()
        } else {
            DispatchQueue.main.async(execute: apply)
        }
    }

    @objc private func handleAuxiliaryChange(_ notification: Notification) {
        let apply = { [weak self] in
            guard let self else { return }
            self.refreshStateCard()
            self.scheduleFollowUpRefresh()
        }
        if Thread.isMainThread {
            apply()
        } else {
            DispatchQueue.main.async(execute: apply)
        }
    }

    private func processPostureChange(_ notification: Notification) {
        guard isObserveEnabled else { return }

        let userInfo = notification.userInfo
        let notifiedPosture = (userInfo?["posture"] as? NSNumber).flatMap { JGSDevicePosture(rawValue: $0.intValue) }

        if let postureNumber = userInfo?["posture"] as? NSNumber {
            let hingeText = (userInfo?["hingeStatus"] as? NSNumber).map { String($0.intValue) } ?? Self.placeholder
            let angleText = (userInfo?["hingeAngle"] as? NSNumber).map { String(format: "%.2f", $0.doubleValue) } ?? Self.placeholder
            lastNotificationPayload = NotificationPayload(
                posture: String(postureNumber.intValue),
                hingeStatus: hingeText,
                hingeAngle: angleText
            )
        }
        let livePosture = JGSDevice.currentPosture()
        let liveHinge = JGSDevice.currentHingeStatus()
        let liveAngle = JGSDevice.currentHingeAngle()

        // Prefer the notification payload for posture change detection, then read live API values.
        let snapshot = Snapshot(
            posture: notifiedPosture ?? livePosture,
            orientation: JGSInterfaceOrientation(),
            windowSize: JGSWindowSize()
        )

        if let last = lastSnapshot, last == snapshot {
            // Posture / orientation / window size unchanged: never append duplicate entries.
            refreshStateCard()
            return
        }

        let source = resolveSource(for: snapshot)
        lastSnapshot = snapshot

        let entry = TimelineEntry(
            time: Date(),
            source: source,
            posture: livePosture,
            hingeStatus: liveHinge,
            hingeAngle: liveAngle
        )
        timeline.insert(entry, at: 0)
        if timeline.count > Self.maxTimelineCount {
            timeline.removeLast(timeline.count - Self.maxTimelineCount)
        }
        reloadTimeline()
        refreshStateCard()
        scheduleFollowUpRefresh()
    }

    private func resolveSource(for snapshot: Snapshot) -> TriggerSource {
        guard let last = lastSnapshot else { return .other }
        if last.posture != snapshot.posture {
            switch snapshot.posture {
            case .folded:
                return .fold
            case .expandedPortrait, .expandedLandscape:
                return .unfold
            default:
                return .other
            }
        }
        if last.orientation != snapshot.orientation {
            return .rotate
        }
        if last.windowSize != snapshot.windowSize {
            return .resize
        }
        return .other
    }

    private func currentSnapshot() -> Snapshot {
        Snapshot(posture: JGSDevice.currentPosture(), orientation: JGSInterfaceOrientation(), windowSize: JGSWindowSize())
    }

    /// Debounced follow-up refresh so geometry settling after folds / rotations lands within 500ms.
    private func scheduleFollowUpRefresh() {
        pendingRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in
            self?.refreshStateCard()
        }
        pendingRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    // MARK: - UI Updates

    private func updateObserveUI() {
        observeSwitch.isOn = isObserveEnabled
        observeBadge.update(
            style: isObserveEnabled ? .pass : .neutral,
            text: L10n.tr(isObserveEnabled ? "d03.observe.on" : "d03.observe.off")
        )
    }

    private func refreshStateCard() {
        guard isViewLoaded else { return }
        let isFoldable = JGSDevice.isFoldableDevice()
        let isHingeAvailable = JGSDevice.isHingeAvailable()
        let posture = JGSDevice.currentPosture()
        let postureString = JGSDevice.postureString()
        let hingeStatus = JGSDevice.currentHingeStatus()
        let angle = JGSDevice.currentHingeAngle()

        setValue(Self.boolText(isFoldable), for: "isFoldableDevice")
        setValue(Self.boolText(isHingeAvailable), for: "isHingeAvailable")
        setValue(postureDisplay(posture), for: "currentPosture")
        setValue(Self.nonEmpty(postureString), for: "postureString")
        setValue(hingeDisplay(hingeStatus), for: "currentHingeStatus")
        setValue(angleText(angle), for: "currentHingeAngle")
        if let payload = lastNotificationPayload {
            setValue(
                L10n.tr("d03.notification.value", [payload.posture, payload.hingeStatus, payload.hingeAngle]),
                for: "lastNotification"
            )
        } else {
            setValue(Self.placeholder, for: "lastNotification")
        }

        nonFoldableHintLabel.isHidden = isFoldable

        heroView.update(
            highlight: Self.nonEmpty(postureString),
            meta: L10n.tr("d03.hero.meta", [hingeLocalizedName(hingeStatus), angleText(angle)]),
            badgeText: L10n.tr(isObserveEnabled ? "d03.observe.on" : "d03.observe.off")
        )
    }

    private func setValue(_ value: String, for id: String) {
        rows[id]?.updateValue(value)
    }

    private func reloadTimeline() {
        timelineCountLabel.text = L10n.tr("d03.timeline.count", [timeline.count, Self.maxTimelineCount])
        clearButton?.isEnabled = !timeline.isEmpty

        timelineStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if timeline.isEmpty {
            let emptyLabel = UILabel()
            emptyLabel.translatesAutoresizingMaskIntoConstraints = false
            emptyLabel.font = JGSTheme.Fonts.secondary
            emptyLabel.textColor = JGSTheme.textTertiary
            emptyLabel.numberOfLines = 0
            emptyLabel.text = L10n.tr("d03.timeline.empty")
            emptyLabel.accessibilityIdentifier = "d03.timeline.empty"
            timelineStack.addArrangedSubview(emptyLabel)
            return
        }

        for (index, entry) in timeline.enumerated() {
            timelineStack.addArrangedSubview(makeTimelineRow(index: index, entry: entry))
        }
    }

    private func makeTimelineRow(index: Int, entry: TimelineEntry) -> UIView {
        let container = UIStackView()
        container.translatesAutoresizingMaskIntoConstraints = false
        container.axis = .vertical
        container.spacing = 3
        container.alignment = .fill
        container.accessibilityIdentifier = "d03.timeline.entry.\(index)"

        let timeLabel = UILabel()
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        timeLabel.font = JGSTheme.Fonts.mono
        timeLabel.textColor = JGSTheme.textPrimary
        timeLabel.text = Self.timeFormatter.string(from: entry.time)
        timeLabel.accessibilityIdentifier = "d03.timeline.entry.time.\(index)"

        let sourceBadge = JGSBadgeView(text: L10n.tr(entry.source.titleKey), color: JGSTheme.brandPrimary)
        sourceBadge.textAccessibilityIdentifier = "d03.timeline.entry.source.\(index)"

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let topRow = UIStackView(arrangedSubviews: [timeLabel, sourceBadge, spacer])
        topRow.axis = .horizontal
        topRow.spacing = 8
        topRow.alignment = .center

        let detailLabel = UILabel()
        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.font = JGSTheme.Fonts.caption
        detailLabel.textColor = JGSTheme.textSecondary
        detailLabel.numberOfLines = 0
        detailLabel.text = L10n.tr("d03.timeline.detail", [
            postureDisplay(entry.posture),
            hingeDisplay(entry.hingeStatus),
            angleText(entry.hingeAngle),
        ])
        detailLabel.accessibilityIdentifier = "d03.timeline.entry.detail.\(index)"

        container.addArrangedSubview(topRow)
        container.addArrangedSubview(detailLabel)
        return container
    }

    // MARK: - Actions

    @objc private func handleClearTimeline() {
        timeline.removeAll()
        lastSnapshot = currentSnapshot()
        reloadTimeline()
    }

    // MARK: - Formatting

    private func postureRawName(_ posture: JGSDevicePosture) -> String {
        switch posture {
        case .unknown: return "Unknown"
        case .folded: return "Folded"
        case .expandedPortrait: return "ExpandedPortrait"
        case .expandedLandscape: return "ExpandedLandscape"
        @unknown default: return "Unknown"
        }
    }

    private func postureLocalizedName(_ posture: JGSDevicePosture) -> String {
        switch posture {
        case .unknown: return L10n.tr("d03.posture.unknown")
        case .folded: return L10n.tr("d03.posture.folded")
        case .expandedPortrait: return L10n.tr("d03.posture.expandedPortrait")
        case .expandedLandscape: return L10n.tr("d03.posture.expandedLandscape")
        @unknown default: return L10n.tr("d03.posture.unknown")
        }
    }

    private func postureDisplay(_ posture: JGSDevicePosture) -> String {
        L10n.tr("d03.enum.value", [postureRawName(posture), String(posture.rawValue), postureLocalizedName(posture)])
    }

    private func hingeRawName(_ status: JGSDeviceHingeStatus) -> String {
        switch status {
        case .unknown: return "Unknown"
        case .closed: return "Closed"
        case .partiallyOpen: return "PartiallyOpen"
        case .fullyOpen: return "FullyOpen"
        @unknown default: return "Unknown"
        }
    }

    private func hingeLocalizedName(_ status: JGSDeviceHingeStatus) -> String {
        switch status {
        case .unknown: return L10n.tr("d03.hinge.unknown")
        case .closed: return L10n.tr("d03.hinge.closed")
        case .partiallyOpen: return L10n.tr("d03.hinge.partiallyOpen")
        case .fullyOpen: return L10n.tr("d03.hinge.fullyOpen")
        @unknown default: return L10n.tr("d03.hinge.unknown")
        }
    }

    private func hingeDisplay(_ status: JGSDeviceHingeStatus) -> String {
        L10n.tr("d03.enum.value", [hingeRawName(status), String(status.rawValue), hingeLocalizedName(status)])
    }

    private func angleText(_ radians: CGFloat) -> String {
        let degrees = Double(radians) * 180.0 / Double.pi
        return L10n.tr("d03.angle.value", [
            String(format: "%.2f", Double(radians)),
            String(format: "%.2f", degrees),
        ])
    }

    private static func nonEmpty(_ value: String?, fallback: String = placeholder) -> String {
        guard let value else { return fallback }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "(null)" || trimmed == "null" || trimmed == "nil" {
            return fallback
        }
        return trimmed
    }

    private static func boolText(_ value: Bool) -> String {
        L10n.tr(value ? "common.yes" : "common.no")
    }
}

// MARK: - Hero Card

/// Compact brand hero card shared in style across D02–D06.
private final class D03HeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile: JGSIconTileView
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let highlightLabel = UILabel()
    private let metaLabel = UILabel()
    private let badge: JGSBadgeView

    init(pageID: String, symbolName: String) {
        iconTile = JGSIconTileView(symbolName: symbolName, side: 40, cornerRadius: 11)
        idBadge = JGSBadgeView(text: pageID, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
        badge = JGSBadgeView(text: "—", color: JGSTheme.heroTextPrimary)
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

        let pid = pageID.lowercased()
        accessibilityIdentifier = "\(pid).hero"

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityIdentifier = "\(pid).hero.title"
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "\(pid).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "\(pid).hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "\(pid).hero.subtitle"

        highlightLabel.translatesAutoresizingMaskIntoConstraints = false
        highlightLabel.font = JGSTheme.Fonts.pageTitle
        highlightLabel.textColor = JGSTheme.heroTextPrimary
        highlightLabel.numberOfLines = 0
        highlightLabel.accessibilityIdentifier = "\(pid).hero.highlight"

        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        metaLabel.font = JGSTheme.Fonts.secondary
        metaLabel.textColor = JGSTheme.heroTextSecondary
        metaLabel.numberOfLines = 0
        metaLabel.accessibilityIdentifier = "\(pid).hero.meta"

        badge.textAccessibilityIdentifier = "\(pid).hero.badge"

        let titleSpacer = UIView()
        titleSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, idBadge, titleSpacer])
        titleRow.axis = .horizontal
        titleRow.spacing = 6
        titleRow.alignment = .center

        let headerText = UIStackView(arrangedSubviews: [titleRow, moduleLabel])
        headerText.axis = .vertical
        headerText.spacing = 3
        headerText.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [iconTile, headerText])
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .center

        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [badge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let mainStack = UIStackView(arrangedSubviews: [
            topRow, subtitleLabel, highlightLabel, metaLabel, badgeRow,
        ])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 8
        mainStack.setCustomSpacing(12, after: topRow)
        mainStack.setCustomSpacing(4, after: highlightLabel)
        mainStack.setCustomSpacing(10, after: metaLabel)
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    func configure(title: String, moduleTag: String, subtitle: String) {
        titleLabel.text = title
        moduleLabel.text = moduleTag
        subtitleLabel.text = subtitle
    }

    func update(highlight: String, meta: String, badgeText: String) {
        highlightLabel.text = highlight
        metaLabel.text = meta
        badge.updateText(badgeText)
    }
}
