//
//  JGSComponents.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:16.
//  Modified by 梅继高 on 2026/12/17 21:22.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：通用 UI 组件库（卡片、徽章、键值行、开关行、分段行等页面复用控件）。
//

import UIKit

/// Card container used by every page (PRD §4.1).
final class JGSCardView: UIView {
    let stackView: UIStackView

    init(spacing: CGFloat = 12, arrangedSubviews: [UIView] = []) {
        stackView = UIStackView()
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgCard
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        layer.borderWidth = 0.5
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        directionalLayoutMargins = NSDirectionalEdgeInsets(
            top: JGSTheme.Metrics.cardPadding,
            leading: JGSTheme.Metrics.cardPadding,
            bottom: JGSTheme.Metrics.cardPadding,
            trailing: JGSTheme.Metrics.cardPadding
        )

        stackView.axis = .vertical
        stackView.spacing = spacing
        stackView.alignment = .fill
        stackView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stackView)
        NSLayoutConstraint.activate([
            stackView.topAnchor.constraint(equalTo: layoutMarginsGuide.topAnchor),
            stackView.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            stackView.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            stackView.bottomAnchor.constraint(equalTo: layoutMarginsGuide.bottomAnchor),
        ])
        arrangedSubviews.forEach { stackView.addArrangedSubview($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func addArrangedSubview(_ view: UIView) {
        stackView.addArrangedSubview(view)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
    }
}

/// Small pill badge with tinted background (used for page IDs, stage markers, statuses).
final class JGSBadgeView: UIView {
    private let label = UILabel()
    private let horizontalPadding: CGFloat = 8
    private let verticalPadding: CGFloat = 4

    init(text: String, color: UIColor, monospacedDigits: Bool = false) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        layer.cornerRadius = 6
        layer.cornerCurve = .continuous
        backgroundColor = color.withAlphaComponent(0.12)

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.badge
        label.textColor = color
        label.text = text
        label.numberOfLines = 1
        if monospacedDigits {
            label.font = UIFontMetrics(forTextStyle: .caption2).scaledFont(
                for: .monospacedSystemFont(ofSize: 11, weight: .semibold),
                maximumPointSize: 15
            )
        }
        addSubview(label)
        NSLayoutConstraint.activate([
            label.centerXAnchor.constraint(equalTo: centerXAnchor),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Forwards to the internal label so UI tests can locate the badge by identifier.
    var textAccessibilityIdentifier: String? {
        didSet { label.accessibilityIdentifier = textAccessibilityIdentifier }
    }

    func updateText(_ text: String) {
        label.text = text
        invalidateIntrinsicContentSize()
    }

    override var intrinsicContentSize: CGSize {
        let labelSize = label.intrinsicContentSize
        return CGSize(
            width: labelSize.width + horizontalPadding * 2,
            height: labelSize.height + verticalPadding * 2
        )
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height > 0 ? min(8, bounds.height / 2) : 6
    }
}

/// Two-line key/value row with optional copy action (PRD §4.1).
final class JGSKeyValueRowView: UIView {

    private let valueLabel = UILabel()
    private let copyButton: UIButton?
    private let onCopy: (() -> Void)?

    /// Identifier forwarded to the value label so UI tests can read the displayed value.
    var valueAccessibilityIdentifier: String? {
        didSet { valueLabel.accessibilityIdentifier = valueAccessibilityIdentifier }
    }

    var copyAccessibilityIdentifier: String? {
        didSet { copyButton?.accessibilityIdentifier = copyAccessibilityIdentifier }
    }

    init(key: String, value: String, monospaced: Bool = false, onCopy: (() -> Void)? = nil) {
        self.onCopy = onCopy

        let button: UIButton?
        if onCopy != nil {
            let copy = UIButton(type: .system)
            copy.translatesAutoresizingMaskIntoConstraints = false
            copy.setImage(
                UIImage(systemName: "doc.on.doc")?.withRenderingMode(.alwaysTemplate),
                for: .normal
            )
            copy.tintColor = JGSTheme.textTertiary
            copy.setPreferredSymbolConfiguration(
                UIImage.SymbolConfiguration(pointSize: 13, weight: .regular),
                forImageIn: .normal
            )
            copy.accessibilityLabel = L10n.tr("component.copy.value", [key])
            NSLayoutConstraint.activate([
                copy.widthAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
                copy.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
            ])
            copy.setContentHuggingPriority(.required, for: .horizontal)
            copy.setContentCompressionResistancePriority(.required, for: .horizontal)
            button = copy
        } else {
            button = nil
        }
        copyButton = button

        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        copyButton?.addAction(UIAction { [weak self] _ in self?.onCopy?() }, for: .touchUpInside)

        let keyLabel = UILabel()
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        keyLabel.font = JGSTheme.Fonts.caption
        keyLabel.textColor = JGSTheme.textTertiary
        keyLabel.text = key
        keyLabel.numberOfLines = 0

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.font = monospaced ? JGSTheme.Fonts.mono : JGSTheme.Fonts.body
        valueLabel.textColor = JGSTheme.textPrimary
        valueLabel.text = value
        valueLabel.numberOfLines = 0
        valueLabel.lineBreakMode = .byCharWrapping

        let textStack = UIStackView(arrangedSubviews: [keyLabel, valueLabel])
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .fill

        let contentStack = UIStackView(arrangedSubviews: [textStack])
        if let button { contentStack.addArrangedSubview(button) }
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        contentStack.axis = .horizontal
        contentStack.spacing = 8
        contentStack.alignment = .center
        addSubview(contentStack)

        NSLayoutConstraint.activate([
            contentStack.topAnchor.constraint(equalTo: topAnchor),
            contentStack.leadingAnchor.constraint(equalTo: leadingAnchor),
            contentStack.trailingAnchor.constraint(equalTo: trailingAnchor),
            contentStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func updateValue(_ value: String) {
        valueLabel.text = value
    }
}

/// Gradient icon tile (white SF Symbol on brand gradient).
final class JGSIconTileView: UIView {
    private let gradientLayer = CAGradientLayer()
    private let imageView = UIImageView()
    private let side: CGFloat
    private let tileCornerRadius: CGFloat

    init(symbolName: String, side: CGFloat, cornerRadius: CGFloat? = nil) {
        self.side = side
        self.tileCornerRadius = cornerRadius ?? side * 0.28
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isAccessibilityElement = false

        gradientLayer.colors = JGSTheme.brandGradientColors.map(\.cgColor)
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        gradientLayer.cornerCurve = .continuous
        gradientLayer.cornerRadius = tileCornerRadius
        layer.addSublayer(gradientLayer)

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.tintColor = .white
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            pointSize: side * 0.44,
            weight: .semibold
        )
        imageView.image = UIImage(systemName: symbolName) ?? UIImage(systemName: "circle")
        imageView.accessibilityIdentifier = nil
        addSubview(imageView)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: side),
            heightAnchor.constraint(equalToConstant: side),
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
        gradientLayer.cornerRadius = tileCornerRadius
    }
}

/// Circular pass-rate indicator. Used by the verification center (M3).
final class JGSPassRateRing: UIView {
    private let trackLayer = CAShapeLayer()
    private let progressLayer = CAShapeLayer()
    private let lineWidth: CGFloat = 10
    private(set) var progress: CGFloat = 0

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        isAccessibilityElement = false

        trackLayer.fillColor = UIColor.clear.cgColor
        trackLayer.strokeColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        trackLayer.lineWidth = lineWidth
        trackLayer.lineCap = .round
        layer.addSublayer(trackLayer)

        progressLayer.fillColor = UIColor.clear.cgColor
        progressLayer.strokeColor = JGSTheme.brandPrimary.resolvedColor(with: traitCollection).cgColor
        progressLayer.lineWidth = lineWidth
        progressLayer.lineCap = .round
        progressLayer.strokeEnd = 0
        layer.addSublayer(progressLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let radius = min(bounds.width, bounds.height) / 2 - lineWidth / 2
        guard radius > 0 else { return }
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        let path = UIBezierPath(
            arcCenter: center,
            radius: radius,
            startAngle: -.pi / 2,
            endAngle: 1.5 * .pi,
            clockwise: true
        )
        trackLayer.path = path.cgPath
        progressLayer.path = path.cgPath
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        trackLayer.strokeColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        progressLayer.strokeColor = JGSTheme.brandPrimary.resolvedColor(with: traitCollection).cgColor
    }

    func setProgress(_ value: CGFloat, animated: Bool) {
        let clamped = max(0, min(1, value))
        progress = clamped
        if animated {
            let animation = CABasicAnimation(keyPath: "strokeEnd")
            animation.fromValue = progressLayer.presentation()?.strokeEnd ?? progressLayer.strokeEnd
            animation.toValue = clamped
            animation.duration = 0.35
            animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
            progressLayer.add(animation, forKey: "strokeEnd")
        }
        progressLayer.strokeEnd = clamped
    }
}

/// Status pill with icon + text + color (PRD §7.3: never rely on color alone).
final class JGSStatusBadgeView: UIView {

    enum Style {
        case pass
        case fail
        case warning
        case running
        case neutral
    }

    private let iconView = UIImageView()
    private let label = UILabel()

    /// Identifier forwarded to the internal label so UI tests can read the status text.
    var textAccessibilityIdentifier: String? {
        didSet { label.accessibilityIdentifier = textAccessibilityIdentifier }
    }

    init(style: Style = .neutral, text: String = "") {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isAccessibilityElement = false

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.contentMode = .scaleAspectFit
        iconView.isAccessibilityElement = false
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)

        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.badge
        label.numberOfLines = 1
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)

        let stack = UIStackView(arrangedSubviews: [iconView, label])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.spacing = 4
        stack.alignment = .center
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 7),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -7),
            iconView.widthAnchor.constraint(equalToConstant: 11),
            iconView.heightAnchor.constraint(equalToConstant: 11),
        ])
        layer.cornerRadius = 6
        layer.cornerCurve = .continuous

        setContentHuggingPriority(.required, for: .horizontal)
        setContentCompressionResistancePriority(.required, for: .horizontal)
        update(style: style, text: text, accessibilityLabel: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height > 0 ? min(8, bounds.height / 2) : 6
    }

    func update(style: Style, text: String, accessibilityLabel: String? = nil) {
        let color: UIColor
        let symbolName: String
        switch style {
        case .pass:
            color = JGSTheme.statePass
            symbolName = "checkmark.circle.fill"
        case .fail:
            color = JGSTheme.stateFail
            symbolName = "xmark.circle.fill"
        case .warning:
            color = JGSTheme.statePending
            symbolName = "exclamationmark.circle.fill"
        case .running:
            color = JGSTheme.brandPrimary
            symbolName = "arrow.triangle.2.circlepath"
        case .neutral:
            color = JGSTheme.textSecondary
            symbolName = "circle"
        }
        iconView.image = UIImage(systemName: symbolName)?.withRenderingMode(.alwaysTemplate)
        iconView.tintColor = color
        label.textColor = color
        label.text = text
        label.accessibilityLabel = accessibilityLabel ?? text
        backgroundColor = color.withAlphaComponent(0.12)
    }
}

/// Base class for brand-tinted action buttons with a 44pt minimum tap target.
class JGSButton: UIButton {

    enum Style {
        case primary
        case secondary
    }

    init(title: String, symbolName: String? = nil, style: Style) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        var config = style == .primary ? UIButton.Configuration.filled() : UIButton.Configuration.tinted()
        config.baseBackgroundColor = JGSTheme.brandPrimary
        config.baseForegroundColor = style == .primary ? JGSTheme.onPrimary : JGSTheme.brandPrimary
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

final class JGSPrimaryButton: JGSButton {
    init(title: String, symbolName: String? = nil) {
        super.init(title: title, symbolName: symbolName, style: .primary)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class JGSSecondaryButton: JGSButton {
    init(title: String, symbolName: String? = nil) {
        super.init(title: title, symbolName: symbolName, style: .secondary)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}
