//
//  SecurityComponents.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:32.
//  Modified by 梅继高 on 2026/12/17 21:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：安全模块共享格式化辅助与通用 Hero 头部组件。
//

import UIKit

/// Formatting helpers shared by the Security tab pages and cases.
enum SecurityFormat {

    static let placeholder = "—"

    static func nowNanoseconds() -> UInt64 {
        DispatchTime.now().uptimeNanoseconds
    }

    static func milliseconds(from start: UInt64) -> Double {
        let end = DispatchTime.now().uptimeNanoseconds
        guard end >= start else { return 0 }
        return Double(end - start) / 1_000_000.0
    }

    static func millisecondsText(_ value: Double) -> String {
        String(format: "%.2f ms", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    static func boolText(_ value: Bool) -> String {
        L10n.tr(value ? "common.yes" : "common.no")
    }

    static func join(_ items: [String]) -> String {
        items.filter { !$0.isEmpty }.joined(separator: L10n.tr("common.listSeparator"))
    }

    static func shortHex(_ hex: String, prefix: Int = 16) -> String {
        guard hex.count > prefix else { return hex }
        return String(hex.prefix(prefix)) + "…"
    }
}

// MARK: - Hero Card

/// Compact brand hero card matching D01's top card (PRD §4.1).
final class SecurityHeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile: JGSIconTileView
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init(page: JGSFeaturePage) {
        let lowerID = page.id.lowercased()
        iconTile = JGSIconTileView(symbolName: page.symbolName, side: 44, cornerRadius: 12)
        idBadge = JGSBadgeView(text: page.id, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgHero
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true
        accessibilityIdentifier = "\(lowerID).hero"

        gradientLayer.colors = [JGSTheme.bgHero.cgColor, JGSTheme.heroGradientAccent.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.text = page.title
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityIdentifier = "\(lowerID).hero.title"
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "\(lowerID).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.text = page.moduleTag
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "\(lowerID).hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.text = page.subtitle
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "\(lowerID).hero.subtitle"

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

        let mainStack = UIStackView(arrangedSubviews: [topRow, subtitleLabel])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 10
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
}

// MARK: - Text Field

final class SecurityPaddedTextField: UITextField {

    var contentInsets = UIEdgeInsets(top: 0, left: 10, bottom: 0, right: 10)

    override func textRect(forBounds bounds: CGRect) -> CGRect {
        bounds.inset(by: contentInsets)
    }

    override func editingRect(forBounds bounds: CGRect) -> CGRect {
        bounds.inset(by: contentInsets)
    }
}

/// Title + bordered single-line text field + optional hint label.
final class SecurityInputFieldView: UIView {

    let textField = SecurityPaddedTextField()
    let hintLabel = UILabel()
    private let titleLabel = UILabel()
    private let stack = UIStackView()
    var onTextChange: ((String) -> Void)?

    init(
        title: String,
        text: String = "",
        placeholder: String = "",
        identifier: String,
        mono: Bool = false,
        hint: String? = nil
    ) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.caption
        titleLabel.textColor = JGSTheme.textTertiary
        titleLabel.text = title
        titleLabel.numberOfLines = 0

        textField.translatesAutoresizingMaskIntoConstraints = false
        textField.font = mono ? JGSTheme.Fonts.mono : JGSTheme.Fonts.body
        textField.textColor = JGSTheme.textPrimary
        textField.tintColor = JGSTheme.brandPrimary
        textField.backgroundColor = JGSTheme.bgElevated
        textField.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        textField.layer.cornerCurve = .continuous
        textField.layer.borderWidth = 0.5
        textField.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        textField.autocapitalizationType = .none
        textField.autocorrectionType = .no
        textField.spellCheckingType = .no
        textField.smartQuotesType = .no
        textField.smartDashesType = .no
        textField.smartInsertDeleteType = .no
        textField.enablesReturnKeyAutomatically = false
        textField.clearButtonMode = .never
        textField.returnKeyType = .done
        textField.text = text
        textField.placeholder = placeholder
        textField.accessibilityIdentifier = identifier
        textField.addTarget(self, action: #selector(handleEditingChanged), for: .editingChanged)
        textField.addTarget(textField, action: #selector(UIResponder.resignFirstResponder), for: .editingDidEndOnExit)
        textField.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        hintLabel.font = JGSTheme.Fonts.caption
        hintLabel.textColor = JGSTheme.textTertiary
        hintLabel.text = hint
        hintLabel.numberOfLines = 0
        hintLabel.isHidden = hint == nil

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        stack.addArrangedSubview(titleLabel)
        stack.addArrangedSubview(textField)
        stack.addArrangedSubview(hintLabel)
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        textField.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }

    var text: String {
        get { textField.text ?? "" }
        set { textField.text = newValue }
    }

    func setHint(_ text: String?, color: UIColor = JGSTheme.textTertiary) {
        hintLabel.text = text
        hintLabel.textColor = color
        hintLabel.isHidden = text == nil
    }

    @objc private func handleEditingChanged() {
        onTextChange?(textField.text ?? "")
    }
}

// MARK: - Text Area

/// Title + bordered multi-line text view with placeholder; used for PEM keys and the security keyboard demo input.
final class SecurityTextAreaView: UIView {

    let textView = UITextView()
    let titleLabel = UILabel()
    let placeholderLabel = UILabel()
    var onTextChange: ((String) -> Void)?
    private let stack = UIStackView()
    private let minHeight: CGFloat

    init(
        title: String,
        text: String = "",
        placeholder: String = "",
        identifier: String,
        minHeight: CGFloat = 88,
        mono: Bool = false
    ) {
        self.minHeight = minHeight
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.caption
        titleLabel.textColor = JGSTheme.textTertiary
        titleLabel.text = title
        titleLabel.numberOfLines = 0

        textView.translatesAutoresizingMaskIntoConstraints = false
        textView.font = mono ? JGSTheme.Fonts.mono : JGSTheme.Fonts.body
        textView.textColor = JGSTheme.textPrimary
        textView.tintColor = JGSTheme.brandPrimary
        textView.backgroundColor = JGSTheme.bgElevated
        textView.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        textView.layer.cornerCurve = .continuous
        textView.layer.borderWidth = 0.5
        textView.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        textView.autocapitalizationType = .none
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.textContainerInset = UIEdgeInsets(top: 10, left: 6, bottom: 10, right: 6)
        textView.textContainer.lineFragmentPadding = 0
        textView.isScrollEnabled = true
        textView.text = text
        textView.accessibilityIdentifier = identifier
        textView.heightAnchor.constraint(greaterThanOrEqualToConstant: max(JGSTheme.Metrics.minTapSize, minHeight)).isActive = true

        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false
        placeholderLabel.font = textView.font
        placeholderLabel.textColor = JGSTheme.textTertiary
        placeholderLabel.text = placeholder
        placeholderLabel.numberOfLines = 0
        placeholderLabel.isUserInteractionEnabled = false
        placeholderLabel.isHidden = !text.isEmpty
        textView.addSubview(placeholderLabel)

        NSLayoutConstraint.activate([
            placeholderLabel.topAnchor.constraint(equalTo: textView.topAnchor, constant: 10),
            placeholderLabel.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: 10),
            placeholderLabel.trailingAnchor.constraint(equalTo: textView.trailingAnchor, constant: -10),
        ])

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        if !title.isEmpty {
            stack.addArrangedSubview(titleLabel)
        }
        stack.addArrangedSubview(textView)
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTextDidChange),
            name: UITextView.textDidChangeNotification,
            object: textView
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        textView.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }

    var text: String {
        get { textView.text ?? "" }
        set {
            textView.text = newValue
            refreshPlaceholder()
        }
    }

    func refreshPlaceholder() {
        placeholderLabel.isHidden = !(textView.text ?? "").isEmpty
    }

    @objc private func handleTextDidChange() {
        refreshPlaceholder()
        onTextChange?(textView.text ?? "")
    }
}

// MARK: - Segmented Control

final class SecuritySegmentedView: UIView {

    let segmentedControl: UISegmentedControl
    private let titleLabel = UILabel()
    var onChange: ((Int) -> Void)?

    init(
        title: String?,
        items: [String],
        selectedIndex: Int = 0,
        identifier: String,
        onChange: ((Int) -> Void)? = nil
    ) {
        self.onChange = onChange
        segmentedControl = UISegmentedControl(items: items)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        segmentedControl.selectedSegmentIndex = selectedIndex
        segmentedControl.selectedSegmentTintColor = JGSTheme.brandPrimary
        segmentedControl.backgroundColor = JGSTheme.bgElevated
        let normalFont = UIFontMetrics(forTextStyle: .footnote).scaledFont(for: .systemFont(ofSize: 13, weight: .medium), maximumPointSize: 17)
        segmentedControl.setTitleTextAttributes([
            .foregroundColor: JGSTheme.textSecondary,
            .font: normalFont,
        ], for: .normal)
        segmentedControl.setTitleTextAttributes([
            .foregroundColor: JGSTheme.onPrimary,
            .font: normalFont,
        ], for: .selected)
        segmentedControl.accessibilityIdentifier = identifier
        segmentedControl.addTarget(self, action: #selector(handleChange), for: .valueChanged)
        segmentedControl.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.caption
        titleLabel.textColor = JGSTheme.textTertiary
        titleLabel.text = title
        titleLabel.numberOfLines = 0

        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        if let title, !title.isEmpty {
            stack.addArrangedSubview(titleLabel)
        }
        stack.addArrangedSubview(segmentedControl)
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var selectedIndex: Int {
        get { segmentedControl.selectedSegmentIndex }
        set { segmentedControl.selectedSegmentIndex = newValue }
    }

    @objc private func handleChange() {
        onChange?(segmentedControl.selectedSegmentIndex)
    }
}

// MARK: - Switch Row

final class SecuritySwitchView: UIView {

    let toggle = UISwitch()
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    var onChange: ((Bool) -> Void)?

    init(
        title: String,
        detail: String? = nil,
        isOn: Bool,
        identifier: String,
        onChange: ((Bool) -> Void)? = nil
    ) {
        self.onChange = onChange
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.body
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.text = title
        titleLabel.numberOfLines = 0

        detailLabel.translatesAutoresizingMaskIntoConstraints = false
        detailLabel.font = JGSTheme.Fonts.caption
        detailLabel.textColor = JGSTheme.textTertiary
        detailLabel.text = detail
        detailLabel.numberOfLines = 0
        detailLabel.isHidden = detail == nil

        let textStack = UIStackView(arrangedSubviews: [titleLabel, detailLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .fill

        toggle.translatesAutoresizingMaskIntoConstraints = false
        toggle.isOn = isOn
        toggle.onTintColor = JGSTheme.brandPrimary
        toggle.accessibilityIdentifier = identifier
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
        toggle.addTarget(self, action: #selector(handleToggle), for: .valueChanged)

        let row = UIStackView(arrangedSubviews: [textStack, toggle])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -2),
            row.leadingAnchor.constraint(equalTo: leadingAnchor),
            row.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var isOn: Bool {
        get { toggle.isOn }
        set { toggle.isOn = newValue }
    }

    var isEnabled: Bool {
        get { toggle.isEnabled }
        set {
            toggle.isEnabled = newValue
            alpha = newValue ? 1 : 0.5
        }
    }

    @objc private func handleToggle() {
        onChange?(toggle.isOn)
    }
}

// MARK: - Factory Helpers

enum SecurityUI {

    static func cardTitle(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.cardTitle
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func body(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.body
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func secondary(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.secondary
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func caption(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.caption
        label.textColor = JGSTheme.textTertiary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func warning(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.secondary
        label.textColor = JGSTheme.statePending
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func mono(_ text: String, id: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.lineBreakMode = .byCharWrapping
        label.text = text
        label.accessibilityIdentifier = id
        return label
    }

    static func makeBadge(id: String, style: JGSStatusBadgeView.Style = .neutral, text: String) -> JGSStatusBadgeView {
        let badge = JGSStatusBadgeView(style: style, text: text)
        badge.textAccessibilityIdentifier = id
        return badge
    }

    static func badgeRow(title: String, badge: JGSStatusBadgeView) -> UIStackView {
        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.body
        titleLabel.textColor = JGSTheme.textSecondary
        titleLabel.numberOfLines = 0
        titleLabel.text = title
        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let row = UIStackView(arrangedSubviews: [titleLabel, spacer, badge])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        return row
    }

    static func buttonRow(_ views: [UIView], vertical: Bool = false) -> UIStackView {
        let row = UIStackView(arrangedSubviews: views)
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = vertical ? .vertical : .horizontal
        row.spacing = 10
        row.alignment = .fill
        row.distribution = vertical ? .fill : .fillEqually
        return row
    }

    static func separator() -> UIView {
        let line = UIView()
        line.translatesAutoresizingMaskIntoConstraints = false
        line.backgroundColor = JGSTheme.separator
        line.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
        return line
    }
}
