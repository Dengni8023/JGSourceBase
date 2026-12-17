//
//  FoundationComponents.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:31.
//  Modified by 梅继高 on 2026/12/17 21:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：基础模块共享常量与通用 UI 组件（Keychain/UserDefaults 演示域、Hero 头部等）。
//

import UIKit
import JGSourceBase

/// Shared namespace constants for the Foundation demo pages (B01–B05) and verification cases.
enum FoundationDemo {

    /// Every key written by B01 uses this prefix so V04 can clear demo data safely.
    static let keychainKeyPrefix = "com.meijigao.jgsbaselab.demo."
    /// UserDefaults list recording demo keychain keys (used by B01 listing and V04 cleanup).
    static let keychainKeysDefaultsKey = "jgs.lab.demo.keychainKeys"
    /// Every key written by B02 uses this prefix so settings keys stay isolated.
    static let userDefaultsPrefix = "jgs.lab.demo."
    /// Caches sub-directory used by B05 file demos.
    static let demoDirectoryName = "JGSBaseLabDemo"
    /// Demo file name prefix inside `Caches/JGSBaseLabDemo` (V04 cleanup matches `jgs_lab_demo_*`).
    static let demoFilePrefix = "jgs_lab_demo_"
    /// Default Keychain key shown in B01.
    static let defaultKeychainKey = "com.meijigao.jgsbaselab.demo.token"
}

// MARK: - Hero Card

/// Brand hero header shared by all Foundation pages (PRD §4.1: title + subtitle + page badge + module tag).
final class FoundationHeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()

    init(pageID: String, title: String, subtitle: String, moduleTag: String, symbolName: String) {
        let prefix = pageID.lowercased()
        idBadge = JGSBadgeView(text: pageID, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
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

        let iconTile = JGSIconTileView(symbolName: symbolName, side: 44, cornerRadius: 12)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.text = title
        titleLabel.numberOfLines = 0
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        titleLabel.accessibilityIdentifier = "\(prefix).hero.title"

        idBadge.textAccessibilityIdentifier = "\(prefix).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.text = moduleTag
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "\(prefix).hero.module"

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

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.text = subtitle
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "\(prefix).hero.subtitle"

        let mainStack = UIStackView(arrangedSubviews: [topRow, subtitleLabel])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 8
        mainStack.setCustomSpacing(12, after: topRow)
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])

        accessibilityIdentifier = "\(prefix).hero"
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

// MARK: - Monospaced Output Box

/// Read-only monospaced output box (wrapping label, auto-growing height) for code/JSON/logs.
final class FoundationMonoLabelBox: UIView {

    private let label = UILabel()

    init(text: String = "", identifier: String? = nil) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        backgroundColor = JGSTheme.bgElevated
        layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.lineBreakMode = .byCharWrapping
        label.text = text
        label.adjustsFontForContentSizeCategory = true
        label.accessibilityIdentifier = identifier
        addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var text: String {
        get { label.text ?? "" }
        set { setText(newValue) }
    }

    func setText(_ value: String) {
        label.text = value
        label.invalidateIntrinsicContentSize()
        invalidateIntrinsicContentSize()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }
}

// MARK: - Monospaced Input TextView

/// Editable monospaced text view (non-scrolling, grows inside the page stack) for JSON input.
final class FoundationMonoInputTextView: UITextView {

    init(text: String = "", identifier: String? = nil, minHeight: CGFloat = 96) {
        super.init(frame: .zero, textContainer: nil)
        translatesAutoresizingMaskIntoConstraints = false
        isEditable = true
        isSelectable = true
        isScrollEnabled = false
        backgroundColor = JGSTheme.bgElevated
        font = JGSTheme.Fonts.mono
        textColor = JGSTheme.textPrimary
        textContainerInset = UIEdgeInsets(top: 10, left: 8, bottom: 10, right: 8)
        layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        autocorrectionType = .no
        autocapitalizationType = .none
        smartQuotesType = .no
        smartDashesType = .no
        smartInsertDeleteType = .no
        spellCheckingType = .no
        keyboardType = .asciiCapable
        adjustsFontForContentSizeCategory = true
        self.text = text
        accessibilityIdentifier = identifier

        heightAnchor.constraint(greaterThanOrEqualToConstant: minHeight).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }
}

// MARK: - Form Field

/// Bordered text field used by B01/B02/B05 forms.
final class FoundationTextField: UITextField {

    init(identifier: String, monospaced: Bool = false) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgElevated
        layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        font = monospaced ? JGSTheme.Fonts.mono : JGSTheme.Fonts.body
        textColor = JGSTheme.textPrimary
        tintColor = JGSTheme.brandPrimary
        borderStyle = .none
        clearButtonMode = .whileEditing
        autocorrectionType = .no
        autocapitalizationType = .none
        spellCheckingType = .no
        smartQuotesType = .no
        smartDashesType = .no
        translatesAutoresizingMaskIntoConstraints = false
        accessibilityIdentifier = identifier

        let spacer = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 1))
        leftView = spacer
        leftViewMode = .always
        let rightSpacer = UIView(frame: CGRect(x: 0, y: 0, width: 6, height: 1))
        rightView = rightSpacer
        rightViewMode = .unlessEditing

        heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func textRect(forBounds bounds: CGRect) -> CGRect {
        bounds.inset(by: UIEdgeInsets(top: 8, left: 10, bottom: 8, right: rightView == nil ? 10 : 28))
    }

    override func editingRect(forBounds bounds: CGRect) -> CGRect {
        bounds.inset(by: UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 28))
    }

    override func placeholderRect(forBounds bounds: CGRect) -> CGRect {
        bounds.inset(by: UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 28))
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }
}

/// Caption + bordered text field block.
final class FoundationFormFieldView: UIView {

    let textField: FoundationTextField
    private let captionLabel = UILabel()

    init(title: String, text: String = "", placeholder: String = "", identifier: String, monospaced: Bool = false, keyboardType: UIKeyboardType = .default) {
        textField = FoundationTextField(identifier: identifier, monospaced: monospaced)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        captionLabel.translatesAutoresizingMaskIntoConstraints = false
        captionLabel.font = JGSTheme.Fonts.caption
        captionLabel.textColor = JGSTheme.textSecondary
        captionLabel.numberOfLines = 0
        captionLabel.text = title

        textField.text = text
        textField.placeholder = placeholder
        textField.keyboardType = keyboardType
        textField.returnKeyType = .done

        let stack = UIStackView(arrangedSubviews: [captionLabel, textField])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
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

    var text: String {
        get { textField.text ?? "" }
        set { textField.text = newValue }
    }

    func setText(_ value: String) {
        textField.text = value
    }
}

// MARK: - Choice Chips

/// Single-selection chip group (2–4 columns) used for type/mode/level/model pickers.
final class FoundationChoiceView: UIView {

    struct Item {
        let id: String
        let title: String
    }

    private let items: [Item]
    private let columns: Int
    private let onSelect: (String) -> Void
    private var buttons: [String: UIButton] = [:]
    private(set) var selectedID: String?

    init(items: [Item], columns: Int = 2, selectedID: String? = nil, onSelect: @escaping (String) -> Void) {
        self.items = items
        self.columns = max(1, columns)
        self.onSelect = onSelect
        self.selectedID = selectedID
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false

        let rowStack = UIStackView()
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        rowStack.axis = .vertical
        rowStack.spacing = 8
        rowStack.alignment = .fill

        var index = 0
        while index < items.count {
            let rowButtons = (0..<columns).compactMap { offset -> UIButton? in
                let itemIndex = index + offset
                guard itemIndex < items.count else { return nil }
                return makeButton(for: items[itemIndex])
            }
            let padded = rowButtons + (0..<max(0, columns - rowButtons.count)).map { _ in UIView() }
            let row = UIStackView(arrangedSubviews: padded)
            row.axis = .horizontal
            row.spacing = 8
            row.distribution = .fillEqually
            row.alignment = .fill
            rowStack.addArrangedSubview(row)
            index += columns
        }

        addSubview(rowStack)
        NSLayoutConstraint.activate([
            rowStack.topAnchor.constraint(equalTo: topAnchor),
            rowStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            rowStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
        refreshStyles()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func makeButton(for item: Item) -> UIButton {
        var config = UIButton.Configuration.tinted()
        config.title = item.title
        config.baseBackgroundColor = JGSTheme.brandPrimary
        config.baseForegroundColor = JGSTheme.brandPrimary
        config.background.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 6, bottom: 8, trailing: 6)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = JGSTheme.Fonts.secondary
            return outgoing
        }
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityIdentifier = item.id
        button.accessibilityLabel = item.title
        button.titleLabel?.numberOfLines = 1
        button.titleLabel?.adjustsFontSizeToFitWidth = true
        button.titleLabel?.minimumScaleFactor = 0.8
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        button.addAction(UIAction { [weak self] _ in
            self?.handleTap(item.id)
        }, for: .touchUpInside)
        buttons[item.id] = button
        return button
    }

    private func handleTap(_ id: String) {
        guard selectedID != id else { return }
        selectedID = id
        refreshStyles()
        onSelect(id)
    }

    /// Updates selection visuals without invoking the callback (safe for notification-driven refreshes).
    func setSelected(_ id: String?) {
        selectedID = id
        refreshStyles()
    }

    private func refreshStyles() {
        for item in items {
            guard let button = buttons[item.id] else { continue }
            let isSelected = item.id == selectedID
            var config = button.configuration
            config?.baseBackgroundColor = JGSTheme.brandPrimary
            config?.baseForegroundColor = isSelected ? JGSTheme.onPrimary : JGSTheme.brandPrimary
            config?.background.backgroundColorTransformer = UIConfigurationColorTransformer { _ in
                isSelected ? JGSTheme.brandPrimary : JGSTheme.brandPrimary.withAlphaComponent(0.12)
            }
            button.configuration = config
        }
    }
}

// MARK: - Helpers

enum FoundationUI {

    /// Builds a fixed-column button grid (2 columns by default) from buttons.
    static func makeButtonGrid(_ buttons: [UIButton], columns: Int = 2, spacing: CGFloat = 8) -> UIStackView {
        let grid = UIStackView()
        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.axis = .vertical
        grid.spacing = spacing
        grid.alignment = .fill

        var index = 0
        while index < buttons.count {
            let slice = Array(buttons[index..<min(index + columns, buttons.count)])
            let padded: [UIView] = slice + (0..<max(0, columns - slice.count)).map { _ in UIView() }
            let row = UIStackView(arrangedSubviews: padded)
            row.axis = .horizontal
            row.spacing = spacing
            row.distribution = .fillEqually
            row.alignment = .fill
            grid.addArrangedSubview(row)
            index += columns
        }
        return grid
    }

    /// Small caption label for inline hints or status.
    static func makeCaptionLabel(_ text: String, color: UIColor = JGSTheme.textSecondary, identifier: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.caption
        label.textColor = color
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = identifier
        return label
    }

    /// Inline status label used for operation feedback.
    static func makeStatusLabel(_ text: String = "—", identifier: String? = nil) -> UILabel {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.secondary
        label.textColor = JGSTheme.textSecondary
        label.numberOfLines = 0
        label.text = text
        label.accessibilityIdentifier = identifier
        return label
    }
}

/// Tap gesture that dismisses the keyboard without blocking controls/text inputs.
final class FoundationKeyboardDismissGesture: UITapGestureRecognizer, UIGestureRecognizerDelegate {

    private weak var hostView: UIView?

    init(hostView: UIView) {
        self.hostView = hostView
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delegate = self
        addTarget(self, action: #selector(handleTap))
    }

    @objc private func handleTap() {
        hostView?.endEditing(true)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is UIControl || current is UITextView || current is UITextField {
                return false
            }
            view = current.superview
        }
        return true
    }
}
