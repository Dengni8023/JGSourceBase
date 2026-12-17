//
//  D01DeviceOverviewViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 23:36.
//  Modified by 梅继高 on 2026/12/16 23:41.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D01 设备概览页，展示应用、设备、屏幕与运行时信息并支持刷新与复制。
//

import UIKit
import JGSourceBase

/// D01 设备概览 — full runtime profile of the current device (PRD §5.1 D01).
final class D01DeviceOverviewViewController: JGSBasePageViewController {

    // MARK: - Types

    private struct FieldSpec {
        let key: String
        let id: String
        let monospaced: Bool
    }

    private enum FormKind {
        case standard
        case folded
        case expanded
        case foldable
    }

    private static let placeholder = "—"

    private static let appSpecs: [FieldSpec] = [
        FieldSpec(key: "bundleId", id: "bundleId", monospaced: true),
        FieldSpec(key: "appVersion", id: "appVersion", monospaced: false),
        FieldSpec(key: "buildNumber", id: "buildNumber", monospaced: true),
        FieldSpec(key: "sysUserAgent", id: "sysUserAgent", monospaced: false),
        FieldSpec(key: "appUserAgent", id: "appUserAgent", monospaced: false),
    ]

    private static let deviceSpecs: [FieldSpec] = [
        FieldSpec(key: "deviceName", id: "deviceName", monospaced: false),
        FieldSpec(key: "deviceMachine", id: "deviceMachine", monospaced: true),
        FieldSpec(key: "deviceMachineIdentifier", id: "deviceMachineIdentifier", monospaced: true),
        FieldSpec(key: "deviceModel", id: "deviceModel", monospaced: false),
        FieldSpec(key: "systemName", id: "systemName", monospaced: false),
        FieldSpec(key: "systemVersion", id: "systemVersion", monospaced: false),
        FieldSpec(key: "localizedModel", id: "localizedModel", monospaced: false),
        FieldSpec(key: "isSimulator", id: "isSimulator", monospaced: false),
        FieldSpec(key: "isFullScreen", id: "isFullScreen", monospaced: false),
        FieldSpec(key: "isFoldableDevice", id: "isFoldableDevice", monospaced: false),
        FieldSpec(key: "postureString", id: "postureString", monospaced: true),
    ]

    private static let screenSpecs: [FieldSpec] = [
        FieldSpec(key: "JGSWindowSize()", id: "windowSize", monospaced: true),
        FieldSpec(key: "JGSDisplayScale()", id: "displayScale", monospaced: true),
        FieldSpec(key: "JGSInterfaceOrientation()", id: "interfaceOrientation", monospaced: false),
        FieldSpec(key: "JGSDevice.safeAreaInsets", id: "safeAreaInsets", monospaced: false),
        FieldSpec(key: "JGSKeyWindow().bounds.size", id: "keyWindowSize", monospaced: true),
    ]

    private static let runtimeSpecs: [FieldSpec] = [
        FieldSpec(key: "JGSDevice.ipAddress(YES)", id: "ipAddressIPv4", monospaced: true),
        FieldSpec(key: "JGSDevice.ipAddress(NO)", id: "ipAddressIPv6", monospaced: true),
    ]

    private static let allSpecs: [String: FieldSpec] = {
        var map: [String: FieldSpec] = [:]
        for spec in appSpecs + deviceSpecs + screenSpecs + runtimeSpecs {
            map[spec.id] = spec
        }
        return map
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    // MARK: - State

    private let heroView = D01HeroCardView()
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var currentValues: [String: String] = [:]
    private var pendingRefresh: DispatchWorkItem?
    private var lastLayoutSize: CGSize = .zero
    private var didScheduleUserAgentRefresh = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        buildHero()
        buildActionRow()
        buildInfoCards()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d01.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnvironmentChange(_:)),
            name: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnvironmentChange(_:)),
            name: UIDevice.orientationDidChangeNotification,
            object: nil
        )

        reloadAllFields(showToast: false)
    }

    deinit {
        pendingRefresh?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // `sysUserAgent` resolves through WKWebView asynchronously on first access; re-read once
        // shortly after appearing so the real system UA replaces the synchronous fallback.
        guard !didScheduleUserAgentRefresh else { return }
        didScheduleUserAgentRefresh = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, self.viewIfLoaded?.window != nil else { return }
            self.reloadAllFields(showToast: false)
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        scheduleRefresh()
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.scheduleRefresh()
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass
            || previousTraitCollection?.verticalSizeClass != traitCollection.verticalSizeClass {
            scheduleRefresh()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = view.bounds.size
        guard size.width > 0, size.height > 0 else { return }
        if lastLayoutSize != .zero,
           abs(size.width - lastLayoutSize.width) > 0.5 || abs(size.height - lastLayoutSize.height) > 0.5 {
            scheduleRefresh()
        }
        lastLayoutSize = size
    }

    // MARK: - Build

    private func buildHero() {
        heroView.configure(pageID: page.id, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)
    }

    private func buildActionRow() {
        let refreshButton = JGSSecondaryButton(title: L10n.tr("d01.action.refresh"), symbolName: "arrow.clockwise")
        refreshButton.accessibilityIdentifier = "d01.refresh"
        refreshButton.addTarget(self, action: #selector(handleRefresh), for: .touchUpInside)

        let copyAllButton = JGSPrimaryButton(title: L10n.tr("d01.action.copyAll"), symbolName: "doc.on.doc")
        copyAllButton.accessibilityIdentifier = "d01.copyAll"
        copyAllButton.addTarget(self, action: #selector(handleCopyAll), for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [refreshButton, copyAllButton])
        row.axis = .horizontal
        row.spacing = 12
        row.distribution = .fillEqually
        row.alignment = .fill
        contentStack.addArrangedSubview(row)
    }

    private func buildInfoCards() {
        addSectionCard(title: L10n.tr("d01.section.app"), identifier: "app", specs: Self.appSpecs)
        addSectionCard(title: L10n.tr("d01.section.device"), identifier: "device", specs: Self.deviceSpecs)
        addSectionCard(title: L10n.tr("d01.section.screen"), identifier: "screen", specs: Self.screenSpecs)
        addSectionCard(title: L10n.tr("d01.section.runtime"), identifier: "runtime", specs: Self.runtimeSpecs)
    }

    private func addSectionCard(title: String, identifier: String, specs: [FieldSpec]) {
        let heading = UILabel()
        heading.translatesAutoresizingMaskIntoConstraints = false
        heading.font = JGSTheme.Fonts.cardTitle
        heading.textColor = JGSTheme.textPrimary
        heading.numberOfLines = 0
        heading.text = title
        heading.accessibilityIdentifier = "d01.section.\(identifier)"

        let stack = UIStackView(arrangedSubviews: [heading])
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        stack.setCustomSpacing(10, after: heading)

        for (index, spec) in specs.enumerated() {
            let row = JGSKeyValueRowView(
                key: spec.key,
                value: Self.placeholder,
                monospaced: spec.monospaced,
                onCopy: { [weak self] in self?.copyField(spec) }
            )
            row.accessibilityIdentifier = "d01.row.\(spec.id)"
            row.valueAccessibilityIdentifier = "d01.value.\(spec.id)"
            row.copyAccessibilityIdentifier = "d01.copy.\(spec.id)"
            rows[spec.id] = row
            stack.addArrangedSubview(row)

            if index < specs.count - 1 {
                let separator = UIView()
                separator.translatesAutoresizingMaskIntoConstraints = false
                separator.backgroundColor = JGSTheme.separator
                separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                stack.addArrangedSubview(separator)
            }
        }

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d01.card.\(identifier)"
    }

    // MARK: - Data Collection

    private func reloadAllFields(showToast: Bool) {
        let collected = collectValues()
        currentValues = collected.values
        for (id, row) in rows {
            if let value = collected.values[id] {
                row.updateValue(value)
            }
        }

        let systemLine = "\(collected.values["systemName"] ?? Self.placeholder) \(collected.values["systemVersion"] ?? Self.placeholder)"
        heroView.update(
            model: collected.values["deviceModel"] ?? Self.placeholder,
            meta: L10n.tr("d01.hero.meta", [systemLine, collected.values["postureString"] ?? Self.placeholder]),
            formText: formBadgeText(for: collected.formKind),
            environmentText: collected.isSimulator ? L10n.tr("d01.badge.simulator") : L10n.tr("d01.badge.realDevice"),
            updatedText: L10n.tr("d01.hero.updated", [Self.timeFormatter.string(from: Date())])
        )

        if showToast {
            presentToast(L10n.tr("d01.toast.refreshed"))
        }
    }

    private func collectValues() -> (values: [String: String], formKind: FormKind, isSimulator: Bool) {
        let appInfo = JGSDevice.appInfo()
        let systemUserAgent = JGSDevice.sysUserAgent()
        let appUserAgent = JGSDevice.appUserAgent()

        let deviceName = JGSDevice.deviceName()
        let deviceMachine = JGSDevice.deviceMachine()
        let deviceIdentifier = JGSDevice.deviceMachineIdentifier()
        let deviceModel = JGSDevice.deviceModel()
        let systemName = JGSDevice.systemName()
        let systemVersion = JGSDevice.systemVersion()
        let localizedModel = JGSDevice.localizedModel()
        let isSimulator = JGSDevice.isSimulator()
        let isFullScreen = JGSDevice.isFullScreen()
        let isFoldable = JGSDevice.isFoldableDevice()
        let posture = JGSDevice.postureString()

        let windowSize = JGSWindowSize()
        let displayScale = JGSDisplayScale()
        let orientation = JGSInterfaceOrientation()
        let insets = JGSDevice.safeAreaInsets()
        let keyWindowSize = JGSKeyWindow()?.bounds.size

        let ipv4 = JGSDevice.ipAddress(true)
        let ipv6 = JGSDevice.ipAddress(false)

        let emptyIP = L10n.tr("common.unavailable.ip")
        let values: [String: String] = [
            // Application
            "bundleId": Self.nonEmpty(appInfo["bundleId"] as? String),
            "appVersion": Self.nonEmpty(appInfo["appVersion"] as? String),
            "buildNumber": Self.nonEmpty(appInfo["buildNumber"] as? String),
            "sysUserAgent": Self.nonEmpty(systemUserAgent),
            "appUserAgent": Self.nonEmpty(appUserAgent),
            // Device
            "deviceName": Self.nonEmpty(deviceName),
            "deviceMachine": Self.nonEmpty(deviceMachine),
            "deviceMachineIdentifier": Self.nonEmpty(deviceIdentifier),
            "deviceModel": Self.nonEmpty(deviceModel),
            "systemName": Self.nonEmpty(systemName),
            "systemVersion": Self.nonEmpty(systemVersion),
            "localizedModel": Self.nonEmpty(localizedModel),
            "isSimulator": Self.boolText(isSimulator),
            "isFullScreen": Self.boolText(isFullScreen),
            "isFoldableDevice": Self.boolText(isFoldable),
            "postureString": Self.nonEmpty(posture),
            // Screen & safe area
            "windowSize": Self.format(size: windowSize),
            "displayScale": String(format: "%.2f", displayScale),
            "interfaceOrientation": Self.format(orientation: orientation),
            "safeAreaInsets": L10n.tr("d01.safeArea.value", [
                Self.format(value: insets.top),
                Self.format(value: insets.left),
                Self.format(value: insets.bottom),
                Self.format(value: insets.right),
            ]),
            "keyWindowSize": keyWindowSize.map { Self.format(size: $0) } ?? Self.placeholder,
            // Runtime environment
            "ipAddressIPv4": Self.nonEmpty(ipv4, fallback: emptyIP),
            "ipAddressIPv6": Self.nonEmpty(ipv6, fallback: emptyIP),
        ]

        return (values, currentFormKind(), isSimulator)
    }

    private func currentFormKind() -> FormKind {
        guard JGSDevice.isFoldableDevice() else { return .standard }
        switch JGSDevice.currentPosture() {
        case .folded:
            return .folded
        case .expandedPortrait, .expandedLandscape:
            return .expanded
        default:
            return .foldable
        }
    }

    private func formBadgeText(for kind: FormKind) -> String {
        switch kind {
        case .standard:
            return L10n.tr("d01.badge.normal")
        case .folded:
            return L10n.tr("d01.badge.folded")
        case .expanded:
            return L10n.tr("d01.badge.expanded")
        case .foldable:
            return L10n.tr("d01.badge.foldable")
        }
    }

    // MARK: - Actions

    @objc private func handleRefresh() {
        reloadAllFields(showToast: true)
    }

    @objc private func handleCopyAll() {
        UIPasteboard.general.string = copyAllText()
        presentToast(L10n.tr("d01.toast.copiedAll"))
    }

    private func copyField(_ spec: FieldSpec) {
        UIPasteboard.general.string = currentValues[spec.id] ?? Self.placeholder
        presentToast(L10n.tr("d01.toast.copiedField", [spec.key]))
    }

    private func copyAllText() -> String {
        var lines: [String] = ["[JGSBase Lab] \(page.title) (\(page.id)) - \(page.moduleTag)"]
        let sections: [(String, [FieldSpec])] = [
            (L10n.tr("d01.section.app"), Self.appSpecs),
            (L10n.tr("d01.section.device"), Self.deviceSpecs),
            (L10n.tr("d01.section.screen"), Self.screenSpecs),
            (L10n.tr("d01.section.runtime"), Self.runtimeSpecs),
        ]
        for (title, specs) in sections {
            lines.append("")
            lines.append("# \(title)")
            for spec in specs {
                lines.append("\(spec.key): \(currentValues[spec.id] ?? Self.placeholder)")
            }
        }
        return lines.joined(separator: "\n")
    }

    private func presentToast(_ message: String) {
        JGSToast.show(withMessage: message)
    }

    // MARK: - Live Refresh (PRD D01 acceptance: refresh within 500ms)

    @objc private func handleEnvironmentChange(_ notification: Notification) {
        scheduleRefresh()
    }

    private func scheduleRefresh() {
        pendingRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.viewIfLoaded?.window != nil else { return }
            self.reloadAllFields(showToast: false)
        }
        pendingRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    // MARK: - Formatting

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

    private static func format(value: CGFloat) -> String {
        String(format: "%.1f", value)
    }

    private static func format(size: CGSize) -> String {
        String(format: "%.1f × %.1f pt", size.width, size.height)
    }

    private static func format(orientation: UIInterfaceOrientation) -> String {
        let nameKey: String
        let raw: String
        switch orientation {
        case .portrait:
            nameKey = "d01.orientation.portrait"
            raw = "portrait"
        case .portraitUpsideDown:
            nameKey = "d01.orientation.portraitUpsideDown"
            raw = "portraitUpsideDown"
        case .landscapeLeft:
            nameKey = "d01.orientation.landscapeLeft"
            raw = "landscapeLeft"
        case .landscapeRight:
            nameKey = "d01.orientation.landscapeRight"
            raw = "landscapeRight"
        case .unknown:
            nameKey = "d01.orientation.unknown"
            raw = "unknown"
        @unknown default:
            nameKey = "d01.orientation.unknown"
            raw = "unknown"
        }
        return L10n.tr("d01.orientation.value", [L10n.tr(nameKey), raw])
    }
}

// MARK: - Hero Card

/// Brand hero card shown at the top of D01: device model, system version and form-factor badges.
private final class D01HeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile = JGSIconTileView(symbolName: "iphone", side: 44, cornerRadius: 12)
    private let titleLabel = UILabel()
    private let idBadge = JGSBadgeView(text: "D01", color: JGSTheme.heroTextPrimary, monospacedDigits: true)
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let modelLabel = UILabel()
    private let metaLabel = UILabel()
    private let formBadge = JGSBadgeView(text: "—", color: JGSTheme.heroTextPrimary)
    private let environmentBadge = JGSBadgeView(text: "—", color: JGSTheme.heroTextPrimary)
    private let updatedLabel = UILabel()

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

        configureLabels()
        configureLayout()
        accessibilityIdentifier = "d01.hero"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func configureLabels() {
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.text = L10n.tr("page.D01.title")
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityIdentifier = "d01.hero.title"
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "d01.hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "d01.hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "d01.hero.subtitle"

        modelLabel.translatesAutoresizingMaskIntoConstraints = false
        modelLabel.font = JGSTheme.Fonts.pageTitle
        modelLabel.textColor = JGSTheme.heroTextPrimary
        modelLabel.numberOfLines = 0
        modelLabel.accessibilityIdentifier = "d01.hero.model"

        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        metaLabel.font = JGSTheme.Fonts.secondary
        metaLabel.textColor = JGSTheme.heroTextSecondary
        metaLabel.numberOfLines = 0
        metaLabel.accessibilityIdentifier = "d01.hero.meta"

        updatedLabel.translatesAutoresizingMaskIntoConstraints = false
        updatedLabel.font = JGSTheme.Fonts.caption
        updatedLabel.textColor = JGSTheme.heroTextTertiary
        updatedLabel.numberOfLines = 0
        updatedLabel.accessibilityIdentifier = "d01.updatedAt"

        formBadge.textAccessibilityIdentifier = "d01.hero.formBadge"
        environmentBadge.textAccessibilityIdentifier = "d01.hero.environmentBadge"
    }

    private func configureLayout() {
        let titleSpacer = UIView()
        titleSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, idBadge, titleSpacer])
        titleRow.axis = .horizontal
        titleRow.spacing = 6
        titleRow.alignment = .center

        let headerTextStack = UIStackView(arrangedSubviews: [titleRow, moduleLabel])
        headerTextStack.axis = .vertical
        headerTextStack.spacing = 3
        headerTextStack.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [iconTile, headerTextStack])
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .center

        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [formBadge, environmentBadge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let mainStack = UIStackView(arrangedSubviews: [
            topRow,
            subtitleLabel,
            modelLabel,
            metaLabel,
            badgeRow,
            updatedLabel,
        ])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 8
        mainStack.setCustomSpacing(12, after: topRow)
        mainStack.setCustomSpacing(4, after: modelLabel)
        mainStack.setCustomSpacing(10, after: metaLabel)
        mainStack.setCustomSpacing(6, after: badgeRow)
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

    func configure(pageID: String, moduleTag: String, subtitle: String) {
        idBadge.updateText(pageID)
        moduleLabel.text = moduleTag
        subtitleLabel.text = subtitle
    }

    func update(model: String, meta: String, formText: String, environmentText: String, updatedText: String) {
        modelLabel.text = model
        metaLabel.text = meta
        formBadge.updateText(formText)
        environmentBadge.updateText(environmentText)
        updatedLabel.text = updatedText
    }
}
