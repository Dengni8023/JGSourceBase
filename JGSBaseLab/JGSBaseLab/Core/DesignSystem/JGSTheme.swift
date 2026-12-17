//
//  JGSTheme.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/16 22:15.
//  Modified by 梅继高 on 2026/12/17 21:59.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：全局设计令牌与主题管理（品牌色、背景、文字、圆角、间距及外观切换与深色适配）。
//

import UIKit

/// Design tokens shared by every page (PRD §4.1).
enum JGSTheme {

    // MARK: - Semantic Colors

    // Neon navy palette derived from the updated app icon
    // (deep navy #071026 canvas, cyan glow #7CE8FF circuit rings, magenta #D946EF traces).
    static let bgCanvas = dynamic(light: 0xF3F6FF, dark: 0x050A1E)
    static let bgCard = dynamic(light: 0xFFFFFF, dark: 0x0C1433)
    static let bgElevated = dynamic(light: 0xFFFFFF, dark: 0x141E4A)
    static let bgHero = UIColor(hex: 0x0A1238)

    static let brandPrimary = dynamic(light: 0x2563EB, dark: 0x38BDF8)
    static let brandSecondary = dynamic(light: 0x7C3AED, dark: 0xC084FC)
    /// Foreground used on top of `brandPrimary` fills (buttons, selected segments).
    static let onPrimary = dynamic(light: 0xFFFFFF, dark: 0x04101F)

    static let textPrimary = dynamic(light: 0x0B1638, dark: 0xEAF4FF)
    static let textSecondary = dynamic(light: 0x47597E, dark: 0xA9C4E8)
    static let textTertiary = dynamic(light: 0x8493B0, dark: 0x6E88B5)
    static let separator = dynamic(light: 0xDCE4F5, dark: 0x1D2B58)

    static let statePass = dynamic(light: 0x15803D, dark: 0x4ADE80)
    static let stateFail = dynamic(light: 0xDC2626, dark: 0xF87171)
    static let statePending = dynamic(light: 0xB45309, dark: 0xFBBF24)

    /// Fixed light-on-dark colors for brand hero cards (readable in both color schemes).
    static let heroTextPrimary = UIColor(hex: 0xEAF7FF)
    static let heroTextSecondary = UIColor(hex: 0xB9D8F8)
    static let heroTextTertiary = UIColor(hex: 0x8FB3DA)
    static let heroGradientAccent = UIColor(hex: 0x7C3AED, alpha: 0.62)

    /// Opaque navigation bar background (also used to fill the outer-screen status bar gap).
    static let navBackground = dynamic(light: 0xFFFFFF, dark: 0x071026)
    static let tabBarBackground = dynamic(light: 0xFFFFFF, dark: 0x0C1433)

    /// Neon cyan -> violet brand gradient (icon tile backgrounds, swatches).
    static let brandGradientColors: [UIColor] = [
        UIColor(hex: 0x22D3EE),
        UIColor(hex: 0x7C3AED),
    ]

    // MARK: - Metrics

    enum Metrics {
        static let horizontalMarginPhone: CGFloat = 16
        static let horizontalMarginPad: CGFloat = 24
        static let cardCornerRadius: CGFloat = 12
        static let controlCornerRadius: CGFloat = 10
        static let cardPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 16
        static let minTapSize: CGFloat = 44
        static let listRowSpacing: CGFloat = 8
        static let splitMinimumWidth: CGFloat = 600
        static let separatorWidth: CGFloat = 0.5
    }

    // MARK: - Typography

    enum Fonts {
        static let navTitle = scaled(size: 17, weight: .semibold, style: .headline)
        static let pageTitle = scaled(size: 22, weight: .bold, style: .title2)
        static let cardTitle = scaled(size: 16, weight: .semibold, style: .headline)
        static let rowTitle = scaled(size: 16, weight: .semibold, style: .headline)
        static let body = scaled(size: 15, weight: .regular, style: .body)
        static let secondary = scaled(size: 13, weight: .regular, style: .footnote)
        static let caption = scaled(size: 12, weight: .regular, style: .caption1)
        static let sectionHeader = scaled(size: 13, weight: .medium, style: .subheadline)
        static let badge = scaled(size: 11, weight: .semibold, style: .caption2)
        static let button = scaled(size: 15, weight: .semibold, style: .body)
        static let mono = UIFontMetrics(forTextStyle: .footnote).scaledFont(
            for: UIFont.monospacedSystemFont(ofSize: 12, weight: .regular),
            maximumPointSize: 17
        )
        static let tabTitle = scaled(size: 10, weight: .medium, style: .caption2)
    }

    // MARK: - Helpers

    static func dynamic(light: UInt32, dark: UInt32, alpha: CGFloat = 1) -> UIColor {
        UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light, alpha: alpha)
        }
    }

    static func scaled(size: CGFloat, weight: UIFont.Weight, style: UIFont.TextStyle, maximumScale: CGFloat = 1.35) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(
            for: UIFont.systemFont(ofSize: size, weight: weight),
            maximumPointSize: size * maximumScale
        )
    }

    static func pageHorizontalMargin(for traitCollection: UITraitCollection) -> CGFloat {
        traitCollection.horizontalSizeClass == .regular
            ? Metrics.horizontalMarginPad
            : Metrics.horizontalMarginPhone
    }

    /// Resolves `brandPrimary` with a custom alpha against the given traits.
    static func brandTint(_ alpha: CGFloat) -> UIColor {
        UIColor { traits in
            let hex: UInt32 = traits.userInterfaceStyle == .dark ? 0x38BDF8 : 0x2563EB
            return UIColor(hex: hex, alpha: alpha)
        }
    }

    /// Shared appearance for the system navigation bar and the split-mode column bars.
    static func makeNavigationBarAppearance() -> UINavigationBarAppearance {
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = navBackground
        navAppearance.shadowColor = separator
        navAppearance.titleTextAttributes = [
            .foregroundColor: textPrimary,
            .font: Fonts.navTitle,
        ]
        return navAppearance
    }

    /// Applies global bar appearance once at launch (PRD §4.3, §4.4).
    static func applyAppearance() {
        let navAppearance = makeNavigationBarAppearance()

        let navBar = UINavigationBar.appearance()
        navBar.standardAppearance = navAppearance
        navBar.scrollEdgeAppearance = navAppearance
        navBar.compactAppearance = navAppearance
        navBar.tintColor = brandPrimary
        navBar.isTranslucent = false

        let segmented = UISegmentedControl.appearance()
        segmented.selectedSegmentTintColor = brandPrimary
        segmented.setTitleTextAttributes([.foregroundColor: textPrimary], for: .normal)
        segmented.setTitleTextAttributes([.foregroundColor: onPrimary], for: .selected)
        UISwitch.appearance().onTintColor = brandPrimary

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = tabBarBackground
        tabAppearance.shadowColor = separator
        configureTabItemAppearance(tabAppearance.stackedLayoutAppearance)
        configureTabItemAppearance(tabAppearance.inlineLayoutAppearance)
        configureTabItemAppearance(tabAppearance.compactInlineLayoutAppearance)

        let tabBar = UITabBar.appearance()
        tabBar.standardAppearance = tabAppearance
        tabBar.scrollEdgeAppearance = tabAppearance
        tabBar.tintColor = brandPrimary
        tabBar.unselectedItemTintColor = textTertiary
        tabBar.isTranslucent = false
    }

    private static func configureTabItemAppearance(_ itemAppearance: UITabBarItemAppearance) {
        let normalAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: textTertiary,
            .font: Fonts.tabTitle,
        ]
        let selectedAttributes: [NSAttributedString.Key: Any] = [
            .foregroundColor: brandPrimary,
            .font: Fonts.tabTitle,
        ]
        itemAppearance.normal.iconColor = textTertiary
        itemAppearance.normal.titleTextAttributes = normalAttributes
        itemAppearance.selected.iconColor = brandPrimary
        itemAppearance.selected.titleTextAttributes = selectedAttributes
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        self.init(red: red, green: green, blue: blue, alpha: alpha)
    }
}
