//
//  V04SettingsViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 23:06.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：V04 设置页，管理外观、日志配置、运行偏好、导航开关、数据清理与关于入口。
//

import UIKit
import JGSourceBase

/// V04 设置 — appearance, shared log configuration (with B05), run preferences, data management
/// and the About entry (PRD §5.5 V04).
final class V04SettingsViewController: JGSBasePageViewController {

    // MARK: - Controls

    private let appearanceSegment = UISegmentedControl(items: [
        L10n.tr("v04.appearance.system"),
        L10n.tr("v04.appearance.light"),
        L10n.tr("v04.appearance.dark"),
    ])

    private let logEnabledSwitch = UISwitch()
    private let logModeSegment = UISegmentedControl(items: [
        L10n.tr("v04.log.mode.none"),
        L10n.tr("v04.log.mode.log"),
        L10n.tr("v04.log.mode.func"),
        L10n.tr("v04.log.mode.file"),
    ])
    private let logLevelSegment = UISegmentedControl(items: [
        L10n.tr("v04.log.level.debug"),
        L10n.tr("v04.log.level.info"),
        L10n.tr("v04.log.level.warn"),
        L10n.tr("v04.log.level.error"),
    ])
    private let logUseNSLogSwitch = UISwitch()
    private let logLengthField = UITextField()
    private let logTruncatingSegment = UISegmentedControl(items: [
        L10n.tr("v04.log.truncating.middle"),
        L10n.tr("v04.log.truncating.head"),
        L10n.tr("v04.log.truncating.tail"),
    ])

    private let autoObserveSwitch = UISwitch()
    private let includeManualHintSwitch = UISwitch()

    // Navigation & tab bar presentation (PRD §4.2, §4.3, §4.4, §5.5 V04)
    private let unifiedTopNavSwitch = UISwitch()
    private let fullWidthTabBarSwitch = UISwitch()
    private let duoPortraitSplitSwitch = UISwitch()
    private let fullScreenSecondarySwitch = UISwitch()

    private static let logModes: [JGSLogMode] = [.none, .log, .func, .file]
    private static let logLevels: [JGSLogLevel] = [.debug, .info, .warn, .error]
    private static let truncatingModes: [JGSLogTruncating] = [.middle, .head, .tail]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.keyboardDismissMode = .interactive

        contentStack.addArrangedSubview(LabHeaderFactory.makeHeaderCard(for: page))
        buildAppearanceCard()
        buildNavigationCard()
        buildLogCard()
        buildRunPreferencesCard()
        buildDataManagementCard()
        buildAboutCard()
        addFooterNote(L10n.tr("v04.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLogConfigChange(_:)),
            name: LabLogConfig.didChangeNotification,
            object: nil
        )
        refreshAllControls()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshAllControls()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        // Appearance setting may resolve differently after a system theme change; keep the
        // segmented control in sync without writing back to settings.
        refreshAppearanceSelection()
    }

    // MARK: - Build

    private func buildAppearanceCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.appearance"))
        title.accessibilityIdentifier = "v04.section.appearance"

        appearanceSegment.translatesAutoresizingMaskIntoConstraints = false
        appearanceSegment.accessibilityIdentifier = "v04.segment.appearance"
        appearanceSegment.selectedSegmentIndex = LabSettings.Appearance.allCases.firstIndex(of: LabSettings.shared.appearance) ?? 0
        appearanceSegment.addTarget(self, action: #selector(handleAppearanceChanged(_:)), for: .valueChanged)

        let hint = LabUI.captionLabel(L10n.tr("v04.appearance.hint"), color: JGSTheme.textSecondary)
        hint.accessibilityIdentifier = "v04.label.appearanceHint"

        let card = addCard(spacing: 10, views: [title, appearanceSegment, hint])
        card.accessibilityIdentifier = "v04.card.appearance"
    }

    private func buildNavigationCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.navigation"))
        title.accessibilityIdentifier = "v04.section.navigation"
        let hint = LabUI.captionLabel(L10n.tr("v04.navigation.hint"), color: JGSTheme.textSecondary)
        hint.accessibilityIdentifier = "v04.label.navigationHint"

        unifiedTopNavSwitch.translatesAutoresizingMaskIntoConstraints = false
        unifiedTopNavSwitch.accessibilityIdentifier = "v04.switch.unifiedTopNavigation"
        unifiedTopNavSwitch.addTarget(self, action: #selector(handleUnifiedTopNavigationChanged(_:)), for: .valueChanged)
        let unifiedRow = makeSwitchRow(title: L10n.tr("v04.nav.unifiedTop"), toggle: unifiedTopNavSwitch)
        let unifiedHint = LabUI.captionLabel(L10n.tr("v04.nav.unifiedTop.hint"), color: JGSTheme.textTertiary)
        unifiedHint.accessibilityIdentifier = "v04.label.unifiedTopHint"

        fullWidthTabBarSwitch.translatesAutoresizingMaskIntoConstraints = false
        fullWidthTabBarSwitch.accessibilityIdentifier = "v04.switch.fullWidthTabBar"
        fullWidthTabBarSwitch.addTarget(self, action: #selector(handleFullWidthTabBarChanged(_:)), for: .valueChanged)
        let fullWidthRow = makeSwitchRow(title: L10n.tr("v04.nav.fullWidthTabBar"), toggle: fullWidthTabBarSwitch)
        let fullWidthHint = LabUI.captionLabel(L10n.tr("v04.nav.fullWidthTabBar.hint"), color: JGSTheme.textTertiary)
        fullWidthHint.accessibilityIdentifier = "v04.label.fullWidthTabBarHint"

        let visibilityHint = LabUI.captionLabel(L10n.tr("v04.nav.tabBarVisibilityHint"), color: JGSTheme.textTertiary)
        visibilityHint.accessibilityIdentifier = "v04.label.tabBarVisibilityHint"

        duoPortraitSplitSwitch.translatesAutoresizingMaskIntoConstraints = false
        duoPortraitSplitSwitch.accessibilityIdentifier = "v04.switch.duoPortraitSplit"
        duoPortraitSplitSwitch.addTarget(self, action: #selector(handleDuoPortraitSplitChanged(_:)), for: .valueChanged)
        let duoRow = makeSwitchRow(title: L10n.tr("v04.nav.duoPortraitSplit"), toggle: duoPortraitSplitSwitch)
        let duoHint = LabUI.captionLabel(L10n.tr("v04.nav.duoPortraitSplit.hint"), color: JGSTheme.textTertiary)
        duoHint.accessibilityIdentifier = "v04.label.duoPortraitSplitHint"

        fullScreenSecondarySwitch.translatesAutoresizingMaskIntoConstraints = false
        fullScreenSecondarySwitch.accessibilityIdentifier = "v04.switch.fullScreenSecondary"
        fullScreenSecondarySwitch.addTarget(self, action: #selector(handleFullScreenSecondaryChanged(_:)), for: .valueChanged)
        let fullScreenRow = makeSwitchRow(title: L10n.tr("v04.nav.fullScreenSecondary"), toggle: fullScreenSecondarySwitch)
        let fullScreenHint = LabUI.captionLabel(L10n.tr("v04.nav.fullScreenSecondary.hint"), color: JGSTheme.textTertiary)
        fullScreenHint.accessibilityIdentifier = "v04.label.fullScreenSecondaryHint"

        let card = addCard(spacing: 10, views: [
            title,
            hint,
            unifiedRow,
            unifiedHint,
            LabUI.separator(),
            fullWidthRow,
            fullWidthHint,
            visibilityHint,
            LabUI.separator(),
            duoRow,
            duoHint,
            LabUI.separator(),
            fullScreenRow,
            fullScreenHint,
        ])
        card.accessibilityIdentifier = "v04.card.navigation"
    }

    private func buildLogCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.log"))
        title.accessibilityIdentifier = "v04.section.log"
        let hint = LabUI.captionLabel(L10n.tr("v04.log.hint"), color: JGSTheme.textSecondary)
        hint.accessibilityIdentifier = "v04.label.logHint"

        // Master switch
        logEnabledSwitch.translatesAutoresizingMaskIntoConstraints = false
        logEnabledSwitch.accessibilityIdentifier = "v04.switch.logEnabled"
        logEnabledSwitch.addTarget(self, action: #selector(handleLogEnabledChanged(_:)), for: .valueChanged)
        let enabledRow = makeSwitchRow(title: L10n.tr("v04.log.enabled"), toggle: logEnabledSwitch)

        // Mode
        let modeTitle = makeFieldTitle(L10n.tr("v04.log.mode"), identifier: "v04.label.logMode")
        logModeSegment.translatesAutoresizingMaskIntoConstraints = false
        logModeSegment.accessibilityIdentifier = "v04.segment.logMode"
        logModeSegment.addTarget(self, action: #selector(handleLogModeChanged(_:)), for: .valueChanged)

        // Level
        let levelTitle = makeFieldTitle(L10n.tr("v04.log.level"), identifier: "v04.label.logLevel")
        logLevelSegment.translatesAutoresizingMaskIntoConstraints = false
        logLevelSegment.accessibilityIdentifier = "v04.segment.logLevel"
        logLevelSegment.addTarget(self, action: #selector(handleLogLevelChanged(_:)), for: .valueChanged)

        // NSLog
        logUseNSLogSwitch.translatesAutoresizingMaskIntoConstraints = false
        logUseNSLogSwitch.accessibilityIdentifier = "v04.switch.logUseNSLog"
        logUseNSLogSwitch.addTarget(self, action: #selector(handleLogUseNSLogChanged(_:)), for: .valueChanged)
        let nslogRow = makeSwitchRow(title: L10n.tr("v04.log.useNSLog"), toggle: logUseNSLogSwitch)
        let nslogHint = LabUI.captionLabel(L10n.tr("v04.log.useNSLog.hint"), color: JGSTheme.textTertiary)

        // Length limit
        let lengthTitle = makeFieldTitle(L10n.tr("v04.log.lengthLimit"), identifier: "v04.label.lengthLimit")
        configureLengthField()
        let lengthHint = LabUI.captionLabel(L10n.tr("v04.log.lengthLimit.hint"), color: JGSTheme.textTertiary)

        // Truncating
        let truncatingTitle = makeFieldTitle(L10n.tr("v04.log.truncating"), identifier: "v04.label.logTruncating")
        logTruncatingSegment.translatesAutoresizingMaskIntoConstraints = false
        logTruncatingSegment.accessibilityIdentifier = "v04.segment.logTruncating"
        logTruncatingSegment.addTarget(self, action: #selector(handleLogTruncatingChanged(_:)), for: .valueChanged)

        let card = addCard(spacing: 10, views: [
            title,
            hint,
            enabledRow,
            LabUI.separator(),
            modeTitle,
            logModeSegment,
            levelTitle,
            logLevelSegment,
            LabUI.separator(),
            nslogRow,
            nslogHint,
            LabUI.separator(),
            lengthTitle,
            logLengthField,
            lengthHint,
            truncatingTitle,
            logTruncatingSegment,
        ])
        card.accessibilityIdentifier = "v04.card.log"
    }

    private func buildRunPreferencesCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.runPrefs"))
        title.accessibilityIdentifier = "v04.section.runPrefs"

        autoObserveSwitch.translatesAutoresizingMaskIntoConstraints = false
        autoObserveSwitch.accessibilityIdentifier = "v04.switch.autoObservePosture"
        autoObserveSwitch.addTarget(self, action: #selector(handleAutoObserveChanged(_:)), for: .valueChanged)
        let autoObserveRow = makeSwitchRow(title: L10n.tr("v04.pref.autoObservePosture"), toggle: autoObserveSwitch)
        let autoObserveHint = LabUI.captionLabel(L10n.tr("v04.pref.autoObservePosture.hint"), color: JGSTheme.textTertiary)

        includeManualHintSwitch.translatesAutoresizingMaskIntoConstraints = false
        includeManualHintSwitch.accessibilityIdentifier = "v04.switch.includeManualHint"
        includeManualHintSwitch.addTarget(self, action: #selector(handleIncludeManualHintChanged(_:)), for: .valueChanged)
        let manualRow = makeSwitchRow(title: L10n.tr("v04.pref.includeManualHint"), toggle: includeManualHintSwitch)
        let manualHint = LabUI.captionLabel(L10n.tr("v04.pref.includeManualHint.hint"), color: JGSTheme.textTertiary)

        let card = addCard(spacing: 10, views: [
            title,
            autoObserveRow,
            autoObserveHint,
            LabUI.separator(),
            manualRow,
            manualHint,
        ])
        card.accessibilityIdentifier = "v04.card.runPrefs"
    }

    private func buildDataManagementCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.data"))
        title.accessibilityIdentifier = "v04.section.data"
        let hint = LabUI.captionLabel(L10n.tr("v04.data.hint"), color: JGSTheme.textSecondary)
        hint.accessibilityIdentifier = "v04.label.dataHint"

        let clearHistoryButton = LabDangerButton(title: L10n.tr("v04.action.clearHistory"), symbolName: "clock.arrow.circlepath")
        clearHistoryButton.accessibilityIdentifier = "v04.button.clearHistory"
        clearHistoryButton.addTarget(self, action: #selector(handleClearHistory), for: .touchUpInside)

        let clearDemoButton = LabDangerButton(title: L10n.tr("v04.action.clearDemoData"), symbolName: "trash")
        clearDemoButton.accessibilityIdentifier = "v04.button.clearDemoData"
        clearDemoButton.addTarget(self, action: #selector(handleClearDemoData), for: .touchUpInside)

        let clearPageCacheButton = LabDangerButton(title: L10n.tr("v04.action.clearPageCache"), symbolName: "square.stack.3d.up.slash")
        clearPageCacheButton.accessibilityIdentifier = "v04.button.clearPageCache"
        clearPageCacheButton.addTarget(self, action: #selector(handleClearPageCache), for: .touchUpInside)

        let card = addCard(spacing: 10, views: [title, hint, clearHistoryButton, clearDemoButton, clearPageCacheButton])
        card.accessibilityIdentifier = "v04.card.data"
    }

    private func buildAboutCard() {
        let title = LabUI.sectionTitle(L10n.tr("v04.section.about"))
        title.accessibilityIdentifier = "v04.section.about"

        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = JGSTheme.Fonts.body
        nameLabel.textColor = JGSTheme.textPrimary
        nameLabel.text = L10n.tr("v04.about.entry")
        nameLabel.numberOfLines = 0

        let versionLabel = LabUI.captionLabel(
            L10n.tr("v04.about.subtitle", [LabAppInfo.appName, LabAppInfo.appVersionDisplay]),
            color: JGSTheme.textSecondary
        )

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right")?.withRenderingMode(.alwaysTemplate))
        chevron.translatesAutoresizingMaskIntoConstraints = false
        chevron.tintColor = JGSTheme.textTertiary
        chevron.contentMode = .scaleAspectFit
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let textStack = LabUI.verticalStack(spacing: 2, views: [nameLabel, versionLabel])
        let content = LabUI.horizontalStack(spacing: 10, alignment: .center, views: [textStack, LabUI.spacer(), chevron])

        let tappable = LabTappableContainerView(content: content, accessibilityIdentifier: "v04.button.about")
        tappable.button.accessibilityLabel = L10n.tr("v04.about.entry")
        tappable.button.accessibilityValue = LabAppInfo.appVersionDisplay
        tappable.button.addTarget(self, action: #selector(handleOpenAbout), for: .touchUpInside)

        let card = addCard(spacing: 10, views: [title, tappable])
        card.accessibilityIdentifier = "v04.card.about"
    }

    private func makeSwitchRow(title: String, toggle: UISwitch) -> UIView {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.body
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.text = title
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let row = LabUI.horizontalStack(spacing: 10, alignment: .center, views: [label, toggle])
        row.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        return row
    }

    private func makeFieldTitle(_ text: String, identifier: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.sectionHeader
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = identifier
        return label
    }

    private func configureLengthField() {
        logLengthField.translatesAutoresizingMaskIntoConstraints = false
        logLengthField.accessibilityIdentifier = "v04.textField.logLengthLimit"
        logLengthField.font = JGSTheme.Fonts.body
        logLengthField.textColor = JGSTheme.textPrimary
        logLengthField.backgroundColor = JGSTheme.bgElevated
        logLengthField.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        logLengthField.layer.cornerCurve = .continuous
        logLengthField.layer.borderWidth = 0.5
        logLengthField.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        logLengthField.keyboardType = .numberPad
        logLengthField.placeholder = L10n.tr("v04.log.lengthLimit.placeholder")
        logLengthField.addTarget(self, action: #selector(handleLengthFieldEndEditing(_:)), for: .editingDidEnd)
        logLengthField.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        let padding = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        logLengthField.leftView = padding
        logLengthField.leftViewMode = .always

        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        toolbar.items = [
            UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil),
            UIBarButtonItem(title: L10n.tr("v04.keyboard.done"), style: .done, target: self, action: #selector(handleDismissKeyboard)),
        ]
        toolbar.sizeToFit()
        logLengthField.inputAccessoryView = toolbar
    }

    // MARK: - Refresh Controls

    private func refreshAllControls() {
        refreshAppearanceSelection()
        refreshNavigationControls()
        refreshLogControls()
        refreshRunPreferenceControls()
    }

    private func refreshNavigationControls() {
        unifiedTopNavSwitch.isOn = LabSettings.shared.unifiedTopNavigation
        fullWidthTabBarSwitch.isOn = LabSettings.shared.fullWidthTabBar
        duoPortraitSplitSwitch.isOn = LabSettings.shared.duoPortraitSplit
        fullScreenSecondarySwitch.isOn = LabSettings.shared.fullScreenSecondary
    }

    private func refreshAppearanceSelection() {
        let style = LabSettings.shared.appearance
        let index = LabSettings.Appearance.allCases.firstIndex(of: style) ?? 0
        if appearanceSegment.selectedSegmentIndex != index {
            appearanceSegment.selectedSegmentIndex = index
        }
    }

    @objc private func handleLogConfigChange(_ notification: Notification) {
        DispatchQueue.main.async { [weak self] in
            self?.refreshLogControls()
        }
    }

    private func refreshLogControls() {
        let config = LabLogConfig.shared
        logEnabledSwitch.isOn = config.isEnabled
        if let index = Self.logModes.firstIndex(of: config.mode) {
            logModeSegment.selectedSegmentIndex = index
        }
        if let index = Self.logLevels.firstIndex(of: config.level) {
            logLevelSegment.selectedSegmentIndex = index
        }
        logUseNSLogSwitch.isOn = config.useNSLog
        if let index = Self.truncatingModes.firstIndex(of: config.truncating) {
            logTruncatingSegment.selectedSegmentIndex = index
        }
        if !logLengthField.isFirstResponder {
            logLengthField.text = "\(config.lengthLimit)"
        }
    }

    private func refreshRunPreferenceControls() {
        autoObserveSwitch.isOn = LabSettings.shared.autoObservePosture
        includeManualHintSwitch.isOn = LabSettings.shared.includeManualHint
    }

    // MARK: - Actions: Appearance

    @objc private func handleAppearanceChanged(_ sender: UISegmentedControl) {
        let all = LabSettings.Appearance.allCases
        guard all.indices.contains(sender.selectedSegmentIndex) else { return }
        LabSettings.shared.appearance = all[sender.selectedSegmentIndex]
    }

    // MARK: - Actions: Navigation & Tab Bar

    @objc private func handleUnifiedTopNavigationChanged(_ sender: UISwitch) {
        LabSettings.shared.unifiedTopNavigation = sender.isOn
    }

    @objc private func handleFullWidthTabBarChanged(_ sender: UISwitch) {
        LabSettings.shared.fullWidthTabBar = sender.isOn
    }

    @objc private func handleDuoPortraitSplitChanged(_ sender: UISwitch) {
        LabSettings.shared.duoPortraitSplit = sender.isOn
    }

    @objc private func handleFullScreenSecondaryChanged(_ sender: UISwitch) {
        LabSettings.shared.fullScreenSecondary = sender.isOn
    }

    // MARK: - Actions: Log Config

    @objc private func handleLogEnabledChanged(_ sender: UISwitch) {
        LabLogConfig.shared.isEnabled = sender.isOn
    }

    @objc private func handleLogModeChanged(_ sender: UISegmentedControl) {
        guard Self.logModes.indices.contains(sender.selectedSegmentIndex) else { return }
        LabLogConfig.shared.mode = Self.logModes[sender.selectedSegmentIndex]
    }

    @objc private func handleLogLevelChanged(_ sender: UISegmentedControl) {
        guard Self.logLevels.indices.contains(sender.selectedSegmentIndex) else { return }
        LabLogConfig.shared.level = Self.logLevels[sender.selectedSegmentIndex]
    }

    @objc private func handleLogUseNSLogChanged(_ sender: UISwitch) {
        LabLogConfig.shared.useNSLog = sender.isOn
    }

    @objc private func handleLogTruncatingChanged(_ sender: UISegmentedControl) {
        guard Self.truncatingModes.indices.contains(sender.selectedSegmentIndex) else { return }
        LabLogConfig.shared.truncating = Self.truncatingModes[sender.selectedSegmentIndex]
    }

    @objc private func handleLengthFieldEndEditing(_ sender: UITextField) {
        let raw = (sender.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(raw), value >= 0, value <= 1_000_000 else {
            sender.text = "\(LabLogConfig.shared.lengthLimit)"
            JGSToast.show(withMessage: L10n.tr("v04.toast.invalidLength"))
            return
        }
        LabLogConfig.shared.lengthLimit = value
        sender.text = "\(LabLogConfig.shared.lengthLimit)"
    }

    @objc private func handleDismissKeyboard() {
        view.endEditing(true)
    }

    // MARK: - Actions: Run Preferences

    @objc private func handleAutoObserveChanged(_ sender: UISwitch) {
        let enabled = sender.isOn
        LabSettings.shared.autoObservePosture = enabled
        if enabled {
            JGSDevice.startObservingPostureChanges()
        } else {
            JGSDevice.stopObservingPostureChanges()
        }
        refreshRunPreferenceControls()
    }

    @objc private func handleIncludeManualHintChanged(_ sender: UISwitch) {
        LabSettings.shared.includeManualHint = sender.isOn
    }

    // MARK: - Actions: Data Management

    @objc private func handleClearHistory() {
        guard !VerificationCenter.shared.isRunning else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.busy"))
            return
        }
        presentConfirmation(
            title: L10n.tr("v04.confirm.clearHistory.title"),
            message: L10n.tr("v04.confirm.clearHistory.message"),
            confirmTitle: L10n.tr("v04.alert.confirm")
        ) { [weak self] in
            ReportStore.shared.clearHistory()
            VerificationCenter.shared.handleReportsCleared()
            JGSToast.show(withMessage: L10n.tr("v04.toast.clearedHistory"))
            self?.refreshAllControls()
        }
    }

    @objc private func handleClearDemoData() {
        presentConfirmation(
            title: L10n.tr("v04.confirm.clearDemo.title"),
            message: L10n.tr("v04.confirm.clearDemo.message"),
            confirmTitle: L10n.tr("v04.alert.confirm")
        ) { [weak self] in
            let result = LabDemoDataCleaner.clearAll()
            if result.failedItems.isEmpty {
                JGSToast.show(withMessage: L10n.tr("v04.toast.clearedDemo", [result.userDefaultsRemoved, result.keychainRemoved]))
            } else {
                let failed = result.failedItems.joined(separator: L10n.tr("common.listSeparator"))
                JGSToast.show(withMessage: L10n.tr("v04.toast.clearedDemoPartial", [failed]))
            }
            self?.refreshAllControls()
        }
    }

    @objc private func handleClearPageCache() {
        presentConfirmation(
            title: L10n.tr("v04.confirm.clearPageCache.title"),
            message: L10n.tr("v04.confirm.clearPageCache.message"),
            confirmTitle: L10n.tr("v04.alert.confirm")
        ) { [weak self] in
            PageStateStore.shared.removeAll()
            JGSToast.show(withMessage: L10n.tr("v04.toast.clearedPageCache"))
            self?.refreshAllControls()
        }
    }

    private func presentConfirmation(title: String, message: String, confirmTitle: String, onConfirm: @escaping () -> Void) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: L10n.tr("v04.alert.cancel"), style: .cancel, handler: nil))
        alert.addAction(UIAlertAction(title: confirmTitle, style: .destructive) { _ in
            onConfirm()
        })
        present(alert, animated: true)
    }

    // MARK: - Actions: About

    @objc private func handleOpenAbout() {
        guard let v05Page = LabPages.page(withID: "V05") else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.pageUnavailable"))
            return
        }
        let controller = V05AboutViewController(page: v05Page)
        navigationController?.pushViewController(controller, animated: true)
    }
}

// MARK: - Demo Data Cleaner

/// Clears all demo artifacts created by the Device / Interface / Security / Foundation demo pages
/// (PRD V04, §5.4 B01/B02/B05, §7.5):
/// - `UserDefaults.standard` keys prefixed with `jgs.lab.demo.` (including the Keychain key index)
/// - Keychain items tracked in `jgs.lab.demo.keychainKeys` plus the default B01 demo key
///   (`com.meijigao.jgsbaselab.demo.token`)
/// - temporary files under `Caches/JGSBaseLabDemo/`
///
/// Settings (`jgs.lab.settings.*`), log config (`jgs.lab.log.*`), report history (`jgs.lab.reports.*`)
/// and exported report files are never touched.
enum LabDemoDataCleaner {

    static let userDefaultsPrefix = "jgs.lab.demo."
    static let keychainIndexKey = "jgs.lab.demo.keychainKeys"
    static let defaultKeychainKeys = ["com.meijigao.jgsbaselab.demo.token"]

    struct ClearResult {
        var userDefaultsRemoved: Int
        var keychainRemoved: Int
        var failedItems: [String]
    }

    static func demoCacheDirectoryURL() -> URL? {
        guard let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first else {
            return nil
        }
        return caches.appendingPathComponent("JGSBaseLabDemo", isDirectory: true)
    }

    @discardableResult
    static func clearAll() -> ClearResult {
        let defaults = UserDefaults.standard
        var failedItems: [String] = []

        // Keychain: tracked keys + defaults.
        var keychainKeys = Set(defaultKeychainKeys)
        if let tracked = defaults.stringArray(forKey: keychainIndexKey) {
            tracked.forEach { keychainKeys.insert($0) }
        }
        var keychainRemoved = 0
        for key in keychainKeys where !key.isEmpty {
            JGSKeychainUtils.remove(fromKeychain: key)
            if JGSKeychainUtils.read(fromKeychain: key) == nil {
                keychainRemoved += 1
            } else {
                failedItems.append(key)
            }
        }

        // UserDefaults: every `jgs.lab.demo.` key.
        var userDefaultsRemoved = 0
        let demoKeys = defaults.dictionaryRepresentation().keys.filter { $0.hasPrefix(userDefaultsPrefix) }
        for key in demoKeys {
            defaults.removeObject(forKey: key)
            if defaults.object(forKey: key) == nil {
                userDefaultsRemoved += 1
            } else {
                failedItems.append(key)
            }
        }

        // Temporary demo files.
        if let directory = demoCacheDirectoryURL(), FileManager.default.fileExists(atPath: directory.path) {
            do {
                try FileManager.default.removeItem(at: directory)
            } catch {
                failedItems.append(directory.lastPathComponent)
            }
        }

        return ClearResult(userDefaultsRemoved: userDefaultsRemoved, keychainRemoved: keychainRemoved, failedItems: failedItems)
    }
}
