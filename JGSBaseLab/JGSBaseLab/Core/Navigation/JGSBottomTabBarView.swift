//
//  JGSBottomTabBarView.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:30.
//  Modified by 梅继高 on 2026/12/17 21:38.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：自定义底部 TabBar 视图，展示五个固定 Tab 的选中态并回调点击事件。
//

import UIKit

protocol JGSBottomTabBarViewDelegate: AnyObject {
    func bottomTabBar(_ tabBar: JGSBottomTabBarView, didSelect index: Int)
}

/// Custom bottom tab bar pinned to the bottom edge on every device (PRD §4.3).
///
/// iPadOS 18+/27 keeps the system `UITabBar` at the top even in `.tabBar` mode, so the app
/// hides the system tab bar and draws this fixed bottom bar while `UITabBarController`
/// continues to own the five child navigation stacks.
final class JGSBottomTabBarView: UIView {

    static let contentHeight: CGFloat = 56

    weak var delegate: JGSBottomTabBarViewDelegate?

    private let itemStack = UIStackView()
    private let topSeparator = UIView()
    private let trailingSeparator = UIView()
    private var itemViews: [JGSBottomTabItemView] = []
    private(set) var selectedIndex: Int = 0

    init(tabs: [JGSTabDescriptor], selectedIndex: Int) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.tabBarBackground
        accessibilityIdentifier = "main.tabBar"
        isAccessibilityElement = false

        topSeparator.translatesAutoresizingMaskIntoConstraints = false
        topSeparator.backgroundColor = JGSTheme.separator
        topSeparator.isAccessibilityElement = false
        addSubview(topSeparator)

        trailingSeparator.translatesAutoresizingMaskIntoConstraints = false
        trailingSeparator.backgroundColor = JGSTheme.separator
        trailingSeparator.isAccessibilityElement = false
        trailingSeparator.isHidden = true
        addSubview(trailingSeparator)

        itemStack.translatesAutoresizingMaskIntoConstraints = false
        itemStack.axis = .horizontal
        itemStack.spacing = 0
        itemStack.distribution = .fillEqually
        itemStack.alignment = .fill
        addSubview(itemStack)

        for tab in tabs {
            let item = JGSBottomTabItemView(tab: tab)
            item.addTarget(self, action: #selector(handleItemTap(_:)), for: .touchUpInside)
            itemViews.append(item)
            itemStack.addArrangedSubview(item)
        }

        NSLayoutConstraint.activate([
            topSeparator.topAnchor.constraint(equalTo: topAnchor),
            topSeparator.leadingAnchor.constraint(equalTo: leadingAnchor),
            topSeparator.trailingAnchor.constraint(equalTo: trailingAnchor),
            topSeparator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth),

            trailingSeparator.topAnchor.constraint(equalTo: topAnchor),
            trailingSeparator.bottomAnchor.constraint(equalTo: bottomAnchor),
            trailingSeparator.trailingAnchor.constraint(equalTo: trailingAnchor),
            trailingSeparator.widthAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth),

            itemStack.topAnchor.constraint(equalTo: topAnchor),
            itemStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            itemStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            itemStack.heightAnchor.constraint(equalToConstant: JGSBottomTabBarView.contentHeight),
        ])

        setSelectedIndex(selectedIndex)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Shows the trailing divider when the bar only spans the left column (PRD §4.3).
    func setLeftOnlyStyle(_ leftOnly: Bool) {
        if trailingSeparator.isHidden == leftOnly {
            trailingSeparator.isHidden = !leftOnly
        }
    }

    func setSelectedIndex(_ index: Int) {
        guard itemViews.indices.contains(index) else { return }
        selectedIndex = index
        for (itemIndex, item) in itemViews.enumerated() {
            item.setSelected(itemIndex == index)
        }
    }

    @objc private func handleItemTap(_ sender: JGSBottomTabItemView) {
        guard let index = itemViews.firstIndex(of: sender), index != selectedIndex else { return }
        setSelectedIndex(index)
        delegate?.bottomTabBar(self, didSelect: index)
    }
}

/// Single tab item of the custom bottom bar.
final class JGSBottomTabItemView: UIControl {

    private let tabID: String
    private let iconBackground = UIView()
    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let normalFont = JGSTheme.scaled(size: 10, weight: .medium, style: .caption2, maximumScale: 1.2)
    private let selectedFont = JGSTheme.scaled(size: 10, weight: .semibold, style: .caption2, maximumScale: 1.2)
    private var isSelectedItem = false

    init(tab: JGSTabDescriptor) {
        self.tabID = tab.id
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        isAccessibilityElement = true
        accessibilityIdentifier = "tab.\(tab.id)"
        accessibilityLabel = tab.title
        accessibilityTraits = .button

        iconBackground.translatesAutoresizingMaskIntoConstraints = false
        iconBackground.layer.cornerRadius = 10
        iconBackground.layer.cornerCurve = .continuous
        iconBackground.isUserInteractionEnabled = false
        iconBackground.isAccessibilityElement = false

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .center
        imageView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 19, weight: .medium)
        imageView.image = UIImage(systemName: tab.symbolName) ?? UIImage(systemName: "square")
        imageView.isAccessibilityElement = false
        iconBackground.addSubview(imageView)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = normalFont
        titleLabel.textAlignment = .center
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.8
        titleLabel.text = tab.title
        titleLabel.isAccessibilityElement = false

        let stack = UIStackView(arrangedSubviews: [iconBackground, titleLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 2
        stack.isUserInteractionEnabled = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            iconBackground.widthAnchor.constraint(equalToConstant: 36),
            iconBackground.heightAnchor.constraint(equalToConstant: 36),
            imageView.centerXAnchor.constraint(equalTo: iconBackground.centerXAnchor),
            imageView.centerYAnchor.constraint(equalTo: iconBackground.centerYAnchor),
            imageView.widthAnchor.constraint(equalToConstant: 24),
            imageView.heightAnchor.constraint(equalToConstant: 24),

            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor, constant: 1),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -4),
        ])

        applyAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isHighlighted: Bool {
        didSet {
            alpha = isHighlighted ? 0.6 : 1
        }
    }

    func setSelected(_ selected: Bool) {
        isSelectedItem = selected
        applyAppearance()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        applyAppearance()
    }

    private func applyAppearance() {
        iconBackground.backgroundColor = isSelectedItem ? JGSTheme.brandTint(0.14) : .clear
        imageView.tintColor = isSelectedItem ? JGSTheme.brandPrimary : JGSTheme.textTertiary
        titleLabel.textColor = isSelectedItem ? JGSTheme.brandPrimary : JGSTheme.textTertiary
        titleLabel.font = isSelectedItem ? selectedFont : normalFont
        accessibilityTraits = isSelectedItem ? [.button, .selected] : [.button]
    }
}
