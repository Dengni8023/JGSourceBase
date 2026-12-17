//
//  U01HUDLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 21:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U01 HUD 实验室页，演示 Loading HUD 与 Toast 能力。
//

import UIKit
import JGSourceBase

/// U01 HUD 实验室 — Loading HUD and Toast capabilities (PRD §5.2 U01).
final class U01HUDLabViewController: JGSBasePageViewController {

    // MARK: - Types

    private enum HUDTypeOption: Int, CaseIterable {
        case spinningCircle
        case indicator
        case customView

        var hudType: JGSHUDType {
            switch self {
            case .spinningCircle: return .spinningCircle
            case .indicator: return .indicator
            case .customView: return .customView
            }
        }

        var titleKey: String {
            switch self {
            case .spinningCircle: return "u01.type.spinningCircle"
            case .indicator: return "u01.type.indicator"
            case .customView: return "u01.type.customView"
            }
        }
    }

    private static let autoHideDelay: TimeInterval = 2.0
    private static let holdDelay: TimeInterval = 3.0
    private static let burstSpacing: TimeInterval = 0.25

    // MARK: - State

    private var showCount = 0
    private var isShowingHUD = false
    private var lastActionText: String = "—"
    private var autoHideWork: DispatchWorkItem?
    private var burstWorks: [DispatchWorkItem] = []
    private var logEntries: [String] = []

    private let customHUDView = U01HUDLabViewController.makeCustomHUDView()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    // MARK: - Controls (Loading)

    private lazy var typeControl: UISegmentedControl = InterfaceUI.makeSegmented(
        items: HUDTypeOption.allCases.map { L10n.tr($0.titleKey) },
        identifier: "u01.segmented.type"
    )

    private lazy var messageField: UITextField = InterfaceUI.makeTextField(
        placeholder: L10n.tr("u01.placeholder.message"),
        identifier: "u01.textField.message"
    )

    private let containerSwitch: UISwitch = {
        let control = UISwitch()
        control.translatesAutoresizingMaskIntoConstraints = false
        control.onTintColor = JGSTheme.brandPrimary
        control.accessibilityIdentifier = "u01.switch.container"
        return control
    }()

    private let demoContainer: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = JGSTheme.bgCanvas
        view.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        view.layer.borderWidth = 1
        view.layer.borderColor = JGSTheme.separator.resolvedColor(with: UITraitCollection.current).cgColor
        view.clipsToBounds = true
        view.accessibilityIdentifier = "u01.container.demo"
        view.heightAnchor.constraint(equalToConstant: 132).isActive = true
        return view
    }()

    private lazy var statusStateRow = InterfaceUI.makeRow(
        key: L10n.tr("u01.status.key.state"),
        value: L10n.tr("u01.status.hidden"),
        valueID: "u01.status.loading"
    )

    private lazy var statusCountRow = InterfaceUI.makeRow(
        key: L10n.tr("u01.status.key.count"),
        value: "0",
        valueID: "u01.status.count"
    )

    private lazy var statusLastRow = InterfaceUI.makeRow(
        key: L10n.tr("u01.status.key.last"),
        value: "—",
        valueID: "u01.status.last"
    )

    // MARK: - Controls (Toast)

    private lazy var toastField: UITextField = InterfaceUI.makeTextField(
        placeholder: L10n.tr("u01.placeholder.toast"),
        text: L10n.tr("u01.toast.defaultMessage"),
        identifier: "u01.textField.toast"
    )

    private lazy var styleControl: UISegmentedControl = InterfaceUI.makeSegmented(
        items: [L10n.tr("u01.style.info"), L10n.tr("u01.style.success"), L10n.tr("u01.style.failure")],
        identifier: "u01.segmented.style"
    )

    private lazy var positionControl: UISegmentedControl = InterfaceUI.makeSegmented(
        items: [L10n.tr("u01.position.center"), L10n.tr("u01.position.bottom")],
        identifier: "u01.segmented.position"
    )

    private lazy var durationControl: UISegmentedControl = InterfaceUI.makeSegmented(
        items: [L10n.tr("u01.duration.1s"), L10n.tr("u01.duration.2s"), L10n.tr("u01.duration.3s")],
        identifier: "u01.segmented.duration",
        selectedIndex: 1
    )

    private let toastMessageLabel = InterfaceUI.makeMessageLabel(identifier: "u01.label.toastMessage")

    private let logLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.textAlignment = .left
        label.accessibilityIdentifier = "u01.log.list"
        return label
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.keyboardDismissMode = .onDrag
        JGSLoadingHUDStyle.shared().customView = customHUDView

        contentStack.addArrangedSubview(InterfaceHeroCardView(page: page))
        buildLoadingCard()
        buildToastCard()
        buildLogCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("u01.footer"))

        updateLoadingStatus()
        updateLog()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        cancelAutoHide()
        burstWorks.forEach { $0.cancel() }
        burstWorks.removeAll()
        JGSLoadingHUD.hideAllLoading()
        JGSToast.hideAllToast()
        isShowingHUD = false
        updateLoadingStatus()
    }

    deinit {
        autoHideWork?.cancel()
        burstWorks.forEach { $0.cancel() }
        JGSLoadingHUD.hideAllLoading()
        JGSToast.hideAllToast()
        JGSToastStyle.shared().duration = 1.2
        if JGSLoadingHUDStyle.shared().customView === customHUDView {
            JGSLoadingHUDStyle.shared().customView = nil
        }
    }

    // MARK: - Build UI

    private func buildLoadingCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u01.section.loading"), identifier: "u01.section.loading")
        let note = InterfaceUI.makeCaption(L10n.tr("u01.note.loading"), identifier: "u01.note.loading")

        let typeLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.type"))
        let messageLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.message"))

        let containerLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.container"))
        let containerSpacer = UIView()
        containerSpacer.setContentHuggingPriority(UILayoutPriority(1), for: .horizontal)
        let containerRow = UIStackView(arrangedSubviews: [containerLabel, containerSpacer, containerSwitch])
        containerRow.axis = .horizontal
        containerRow.spacing = 12
        containerRow.alignment = .center

        let demoCaption = InterfaceUI.makeCaption(
            L10n.tr("u01.label.demoContainer"),
            color: JGSTheme.textTertiary,
            identifier: "u01.label.demoContainer"
        )
        demoCaption.textAlignment = .center
        demoContainer.addSubview(demoCaption)
        NSLayoutConstraint.activate([
            demoCaption.centerXAnchor.constraint(equalTo: demoContainer.centerXAnchor),
            demoCaption.centerYAnchor.constraint(equalTo: demoContainer.centerYAnchor),
            demoCaption.leadingAnchor.constraint(greaterThanOrEqualTo: demoContainer.leadingAnchor, constant: 12),
            demoCaption.trailingAnchor.constraint(lessThanOrEqualTo: demoContainer.trailingAnchor, constant: -12),
        ])

        let showButton = JGSPrimaryButton(title: L10n.tr("u01.button.showLoading"), symbolName: "play.fill")
        showButton.accessibilityIdentifier = "u01.button.showLoading"
        showButton.addTarget(self, action: #selector(handleShowAutoHide), for: .touchUpInside)

        let holdButton = JGSSecondaryButton(title: L10n.tr("u01.button.showHold"), symbolName: "hand.raised.fill")
        holdButton.accessibilityIdentifier = "u01.button.showHold"
        holdButton.addTarget(self, action: #selector(handleShowHold), for: .touchUpInside)

        let hideCurrentButton = JGSSecondaryButton(title: L10n.tr("u01.button.hideCurrent"), symbolName: "xmark")
        hideCurrentButton.accessibilityIdentifier = "u01.button.hideCurrent"
        hideCurrentButton.addTarget(self, action: #selector(handleHideCurrent), for: .touchUpInside)

        let hideAllButton = JGSSecondaryButton(title: L10n.tr("u01.button.hideAll"), symbolName: "xmark.circle")
        hideAllButton.accessibilityIdentifier = "u01.button.hideAll"
        hideAllButton.addTarget(self, action: #selector(handleHideAll), for: .touchUpInside)

        let hintLabel = InterfaceUI.makeCaption(L10n.tr("u01.label.timingHint"), identifier: "u01.label.timingHint")

        let statusTitle = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.status"))

        addCard(spacing: 10, views: [
            heading,
            note,
            typeLabel,
            typeControl,
            messageLabel,
            messageField,
            containerRow,
            demoContainer,
            InterfaceUI.makeButtonRow([showButton, holdButton]),
            InterfaceUI.makeButtonRow([hideCurrentButton, hideAllButton]),
            hintLabel,
            statusTitle,
            statusStateRow,
            statusCountRow,
            statusLastRow,
        ]).accessibilityIdentifier = "u01.card.loading"
    }

    private func buildToastCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u01.section.toast"), identifier: "u01.section.toast")
        let note = InterfaceUI.makeCaption(L10n.tr("u01.note.toast"), identifier: "u01.note.toast")

        let messageLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.toastMessage"))
        let styleLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.toastStyle"))
        let positionLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.toastPosition"))
        let durationLabel = InterfaceUI.makeFieldLabel(L10n.tr("u01.label.toastDuration"))

        let showToastButton = JGSPrimaryButton(title: L10n.tr("u01.button.showToast"), symbolName: "message.fill")
        showToastButton.accessibilityIdentifier = "u01.button.showToast"
        showToastButton.addTarget(self, action: #selector(handleShowToast), for: .touchUpInside)

        let burstButton = JGSSecondaryButton(title: L10n.tr("u01.button.toastBurst"), symbolName: "square.stack.3d.up.fill")
        burstButton.accessibilityIdentifier = "u01.button.toastBurst"
        burstButton.addTarget(self, action: #selector(handleToastBurst), for: .touchUpInside)

        addCard(spacing: 10, views: [
            heading,
            note,
            messageLabel,
            toastField,
            toastMessageLabel,
            styleLabel,
            styleControl,
            positionLabel,
            positionControl,
            durationLabel,
            durationControl,
            InterfaceUI.makeButtonRow([showToastButton, burstButton]),
        ]).accessibilityIdentifier = "u01.card.toast"
    }

    private func buildLogCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u01.section.log"), identifier: "u01.section.log")

        let clearButton = JGSSecondaryButton(title: L10n.tr("u01.button.clearLog"), symbolName: "trash")
        clearButton.accessibilityIdentifier = "u01.button.clearLog"
        clearButton.addTarget(self, action: #selector(handleClearLog), for: .touchUpInside)

        let logContainer = UIView()
        logContainer.translatesAutoresizingMaskIntoConstraints = false
        logContainer.backgroundColor = JGSTheme.bgCanvas
        logContainer.layer.cornerRadius = 8
        logContainer.layer.borderWidth = 0.5
        logContainer.layer.borderColor = JGSTheme.separator.resolvedColor(with: UITraitCollection.current).cgColor
        logContainer.addSubview(logLabel)
        NSLayoutConstraint.activate([
            logLabel.topAnchor.constraint(equalTo: logContainer.topAnchor, constant: 10),
            logLabel.leadingAnchor.constraint(equalTo: logContainer.leadingAnchor, constant: 10),
            logLabel.trailingAnchor.constraint(equalTo: logContainer.trailingAnchor, constant: -10),
            logLabel.bottomAnchor.constraint(equalTo: logContainer.bottomAnchor, constant: -10),
            logContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 84),
        ])

        addCard(spacing: 10, views: [heading, logContainer, clearButton])
            .accessibilityIdentifier = "u01.card.log"
    }

    // MARK: - Loading Actions

    @objc private func handleShowAutoHide() {
        showLoading(autoHideAfter: Self.autoHideDelay)
    }

    @objc private func handleShowHold() {
        showLoading(autoHideAfter: Self.holdDelay)
    }

    private func showLoading(autoHideAfter delay: TimeInterval) {
        cancelAutoHide()
        let option = HUDTypeOption(rawValue: typeControl.selectedSegmentIndex) ?? .spinningCircle
        let message = trimmedText(messageField.text)
        let useContainer = containerSwitch.isOn
        let targetTitle = targetTitleText(useContainer: useContainer)

        JGSLoadingHUD.show(option.hudType, message: message, in: useContainer ? demoContainer : nil)

        isShowingHUD = true
        showCount += 1
        let entry = L10n.tr("u01.log.loading.show", [
            timeText(),
            L10n.tr(option.titleKey),
            targetTitle,
            showCount,
        ])
        lastActionText = entry
        appendLog(entry)
        updateLoadingStatus()

        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.autoHideWork = nil
            guard self.isShowingHUD else { return }
            JGSLoadingHUD.hideLoading()
            self.isShowingHUD = false
            let autoEntry = L10n.tr("u01.log.loading.autoHide", [self.timeText(), Int(delay)])
            self.lastActionText = autoEntry
            self.appendLog(autoEntry)
            self.updateLoadingStatus()
        }
        autoHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    @objc private func handleHideCurrent() {
        cancelAutoHide()
        JGSLoadingHUD.hideLoading()
        isShowingHUD = false
        let entry = L10n.tr("u01.log.loading.hideCurrent", [timeText()])
        lastActionText = entry
        appendLog(entry)
        updateLoadingStatus()
    }

    @objc private func handleHideAll() {
        cancelAutoHide()
        JGSLoadingHUD.hideAllLoading()
        isShowingHUD = false
        let entry = L10n.tr("u01.log.loading.hideAll", [timeText()])
        lastActionText = entry
        appendLog(entry)
        updateLoadingStatus()
    }

    private func cancelAutoHide() {
        autoHideWork?.cancel()
        autoHideWork = nil
    }

    private func updateLoadingStatus() {
        guard isViewLoaded else { return }
        statusStateRow.updateValue(L10n.tr(isShowingHUD ? "u01.status.showing" : "u01.status.hidden"))
        statusCountRow.updateValue(String(showCount))
        statusLastRow.updateValue(lastActionText)
    }

    // MARK: - Toast Actions

    @objc private func handleShowToast() {
        let message = trimmedText(toastField.text)
        guard !message.isEmpty else {
            InterfaceUI.showMessage(toastMessageLabel, text: L10n.tr("u01.error.toastEmpty"), isError: true)
            return
        }
        InterfaceUI.showMessage(toastMessageLabel, text: nil, isError: false)
        burstWorks.forEach { $0.cancel() }
        burstWorks.removeAll()
        presentToast(message: message, burstIndex: nil)
    }

    @objc private func handleToastBurst() {
        let message = trimmedText(toastField.text)
        guard !message.isEmpty else {
            InterfaceUI.showMessage(toastMessageLabel, text: L10n.tr("u01.error.toastEmpty"), isError: true)
            return
        }
        InterfaceUI.showMessage(toastMessageLabel, text: nil, isError: false)
        burstWorks.forEach { $0.cancel() }
        burstWorks.removeAll()
        for index in 1...3 {
            let work = DispatchWorkItem { [weak self] in
                guard let self, self.viewIfLoaded?.window != nil else { return }
                self.presentToast(message: message, burstIndex: index)
            }
            burstWorks.append(work)
            DispatchQueue.main.asyncAfter(
                deadline: .now() + Double(index - 1) * Self.burstSpacing,
                execute: work
            )
        }
    }

    private func presentToast(message: String, burstIndex: Int?) {
        let styleIndex = styleControl.selectedSegmentIndex
        let positionIndex = positionControl.selectedSegmentIndex
        let position: JGSToastPosition = positionIndex == 1 ? .bottom : .center
        let duration = selectedDuration()
        let useContainer = containerSwitch.isOn
        let targetView: UIView? = useContainer ? demoContainer : nil
        let styleTitle = toastStyleTitle(index: styleIndex)
        let positionTitle = L10n.tr(positionIndex == 1 ? "u01.position.bottom" : "u01.position.center")
        let targetTitle = targetTitleText(useContainer: useContainer)

        let previousDuration = JGSToastStyle.shared().duration
        JGSToastStyle.shared().duration = CGFloat(duration)
        JGSToast.show(
            withIcon: toastIcon(styleIndex: styleIndex),
            message: message,
            in: targetView,
            position: position,
            completion: nil
        )
        JGSToastStyle.shared().duration = previousDuration

        let entry: String
        if let burstIndex {
            entry = L10n.tr("u01.log.toast.burst", [
                timeText(),
                burstIndex,
                message,
                styleTitle,
                positionTitle,
                Int(duration),
            ])
        } else {
            entry = L10n.tr("u01.log.toast.show", [
                timeText(),
                message,
                styleTitle,
                positionTitle,
                Int(duration),
                targetTitle,
            ])
        }
        lastActionText = entry
        appendLog(entry)
        updateLoadingStatus()
    }

    @objc private func handleClearLog() {
        logEntries.removeAll()
        updateLog()
    }

    private func updateLog() {
        if logEntries.isEmpty {
            logLabel.text = L10n.tr("u01.log.empty")
            logLabel.textColor = JGSTheme.textTertiary
        } else {
            logLabel.text = logEntries.joined(separator: "\n")
            logLabel.textColor = JGSTheme.textPrimary
        }
    }

    private func appendLog(_ entry: String) {
        logEntries.append(entry)
        if logEntries.count > 8 {
            logEntries.removeFirst(logEntries.count - 8)
        }
        updateLog()
    }

    // MARK: - Helpers

    private func selectedDuration() -> Double {
        switch durationControl.selectedSegmentIndex {
        case 0: return 1.0
        case 2: return 3.0
        default: return 2.0
        }
    }

    private func toastStyleTitle(index: Int) -> String {
        switch index {
        case 1: return L10n.tr("u01.style.success")
        case 2: return L10n.tr("u01.style.failure")
        default: return L10n.tr("u01.style.info")
        }
    }

    private func toastIcon(styleIndex: Int) -> UIImage? {
        let symbolName: String
        switch styleIndex {
        case 1: symbolName = "checkmark.circle.fill"
        case 2: symbolName = "xmark.circle.fill"
        default: symbolName = "info.circle.fill"
        }
        let configuration = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        return UIImage(systemName: symbolName, withConfiguration: configuration)?
            .withTintColor(.white, renderingMode: .alwaysOriginal)
    }

    private func targetTitleText(useContainer: Bool) -> String {
        L10n.tr(useContainer ? "u01.target.container" : "u01.target.window")
    }

    private func trimmedText(_ text: String?) -> String {
        (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func timeText() -> String {
        Self.timeFormatter.string(from: Date())
    }

    private static func makeCustomHUDView() -> UIView {
        let container = UIView()
        container.translatesAutoresizingMaskIntoConstraints = false
        let configuration = UIImage.SymbolConfiguration(pointSize: 26, weight: .semibold)
        let imageView = UIImageView(image: UIImage(systemName: "sparkles", withConfiguration: configuration))
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.tintColor = .white
        imageView.contentMode = .scaleAspectFit
        container.addSubview(imageView)
        NSLayoutConstraint.activate([
            container.widthAnchor.constraint(equalToConstant: 40),
            container.heightAnchor.constraint(equalToConstant: 40),
            imageView.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: container.centerYAnchor),
        ])
        return container
    }
}

// MARK: - Shared Interface UI Helpers

/// Hero card used at the top of U01 ~ U04 pages (PRD §4.1 top description area):
/// icon tile, page title + ID badge, module tag and one-line subtitle.
final class InterfaceHeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile: JGSIconTileView
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init(page: JGSFeaturePage) {
        let prefix = page.id.lowercased()
        iconTile = JGSIconTileView(symbolName: page.symbolName, side: 48, cornerRadius: 13)
        idBadge = JGSBadgeView(text: page.id, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgHero
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true
        accessibilityIdentifier = "\(prefix).hero"

        gradientLayer.colors = [JGSTheme.bgHero.cgColor, JGSTheme.heroGradientAccent.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.pageTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = page.title
        titleLabel.accessibilityIdentifier = "\(prefix).hero.title"
        titleLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "\(prefix).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.numberOfLines = 0
        moduleLabel.text = page.moduleTag
        moduleLabel.accessibilityIdentifier = "\(prefix).hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.text = page.subtitle
        subtitleLabel.accessibilityIdentifier = "\(prefix).hero.subtitle"

        let titleSpacer = UIView()
        titleSpacer.setContentHuggingPriority(UILayoutPriority(1), for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, idBadge, titleSpacer])
        titleRow.axis = .horizontal
        titleRow.spacing = 8
        titleRow.alignment = .center

        let textStack = UIStackView(arrangedSubviews: [titleRow, moduleLabel, subtitleLabel])
        textStack.axis = .vertical
        textStack.spacing = 4
        textStack.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [iconTile, textStack])
        topRow.translatesAutoresizingMaskIntoConstraints = false
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .top
        addSubview(topRow)

        NSLayoutConstraint.activate([
            topRow.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            topRow.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            topRow.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            topRow.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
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
}

/// Factory helpers for controls shared by the Interface tab pages (tokens + 44pt tap targets).
enum InterfaceUI {

    static let placeholder = "—"

    static func makeHeading(_ text: String, identifier: String? = nil) -> UILabel {
        let label = JGSBasePageViewController.makeHeadingLabel(text)
        label.accessibilityIdentifier = identifier
        return label
    }

    static func makeCaption(_ text: String, color: UIColor = JGSTheme.textSecondary, identifier: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.secondary
        label.textColor = color
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = identifier
        return label
    }

    static func makeFieldLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.sectionHeader
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        return label
    }

    static func makeSegmented(items: [String], identifier: String, selectedIndex: Int = 0) -> UISegmentedControl {
        let control = UISegmentedControl(items: items)
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentIndex = selectedIndex
        control.selectedSegmentTintColor = JGSTheme.brandPrimary
        control.backgroundColor = JGSTheme.bgCanvas
        control.setTitleTextAttributes([
            .foregroundColor: JGSTheme.textSecondary,
            .font: JGSTheme.Fonts.secondary,
        ], for: .normal)
        control.setTitleTextAttributes([
            .foregroundColor: JGSTheme.onPrimary,
            .font: JGSTheme.Fonts.button,
        ], for: .selected)
        control.accessibilityIdentifier = identifier
        control.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        return control
    }

    static func makeTextField(
        placeholder: String,
        text: String = "",
        identifier: String,
        capitalization: UITextAutocapitalizationType = .none
    ) -> UITextField {
        let field = UITextField()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.font = JGSTheme.Fonts.body
        field.textColor = JGSTheme.textPrimary
        field.tintColor = JGSTheme.brandPrimary
        field.backgroundColor = JGSTheme.bgElevated
        field.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        field.layer.borderWidth = 0.5
        field.layer.borderColor = JGSTheme.separator.resolvedColor(with: UITraitCollection.current).cgColor
        field.attributedPlaceholder = NSAttributedString(
            string: placeholder,
            attributes: [.foregroundColor: JGSTheme.textTertiary]
        )
        let leftPadding = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftView = leftPadding
        field.leftViewMode = .always
        field.text = text
        field.autocorrectionType = .no
        field.autocapitalizationType = capitalization
        field.spellCheckingType = .no
        field.returnKeyType = .done
        field.clearButtonMode = .whileEditing
        field.accessibilityIdentifier = identifier
        field.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        field.addAction(UIAction { [weak field] _ in
            field?.resignFirstResponder()
        }, for: .editingDidEndOnExit)
        return field
    }

    static func makeChip(
        title: String,
        symbolName: String? = nil,
        image: UIImage? = nil,
        identifier: String,
        action: @escaping () -> Void
    ) -> UIButton {
        var config = UIButton.Configuration.tinted()
        config.baseBackgroundColor = JGSTheme.brandPrimary
        config.baseForegroundColor = JGSTheme.brandPrimary
        config.background.cornerRadius = JGSTheme.Metrics.minTapSize / 2
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        config.title = title
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = JGSTheme.Fonts.secondary
            return outgoing
        }
        if let image {
            config.image = image
            config.imagePlacement = .leading
            config.imagePadding = 6
        } else if let symbolName {
            config.image = UIImage(systemName: symbolName)?.withRenderingMode(.alwaysTemplate)
            config.imagePlacement = .leading
            config.imagePadding = 4
            config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 12, weight: .semibold)
        }
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityIdentifier = identifier
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
        return button
    }

    static func makeButtonRow(_ buttons: [UIView]) -> UIStackView {
        let row = UIStackView(arrangedSubviews: buttons)
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.spacing = 8
        row.distribution = .fillEqually
        row.alignment = .fill
        return row
    }

    static func makeMessageLabel(identifier: String) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.caption
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.isHidden = true
        label.accessibilityIdentifier = identifier
        return label
    }

    static func showMessage(_ label: UILabel, text: String?, isError: Bool) {
        guard let text, !text.isEmpty else {
            label.text = nil
            label.isHidden = true
            return
        }
        label.text = text
        label.textColor = isError ? JGSTheme.stateFail : JGSTheme.textSecondary
        label.isHidden = false
    }

    static func makeRow(
        key: String,
        value: String = placeholder,
        monospaced: Bool = false,
        valueID: String,
        copyID: String? = nil,
        onCopy: (() -> Void)? = nil
    ) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: value, monospaced: monospaced, onCopy: onCopy)
        row.valueAccessibilityIdentifier = valueID
        if let copyID, onCopy != nil {
            row.copyAccessibilityIdentifier = copyID
        }
        return row
    }
}

/// Horizontally scrollable row of pill buttons / chips (wraps safely on narrow widths).
final class InterfaceChipRow: UIView {

    private let scrollView = UIScrollView()
    private let stack = UIStackView()

    init(chips: [UIButton]) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.alwaysBounceHorizontal = false
        scrollView.contentInsetAdjustmentBehavior = .never
        addSubview(scrollView)

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .center
        scrollView.addSubview(stack)

        for chip in chips {
            stack.addArrangedSubview(chip)
        }

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: bottomAnchor),
            scrollView.heightAnchor.constraint(equalTo: stack.heightAnchor),
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            stack.heightAnchor.constraint(equalTo: scrollView.frameLayoutGuide.heightAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
