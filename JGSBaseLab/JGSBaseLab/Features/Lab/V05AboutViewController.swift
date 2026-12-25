//
//  V05AboutViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 00:30.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：V05 关于页，展示应用与 JGSourceBase 信息、许可、隐私、仓库链接与报告存储位置。
//

import UIKit
import JGSourceBase

/// V05 关于 — app icon / name / version, JGSourceBase version & build date, MIT license summary,
/// privacy statement, repository link and report storage location (PRD §5.5 V05, §9.1).
final class V05AboutViewController: JGSBasePageViewController {

    override func viewDidLoad() {
        super.viewDidLoad()

        contentStack.addArrangedSubview(LabHeaderFactory.makeHeaderCard(for: page))
        buildIdentityCard()
        buildVersionCard()
        buildLicenseCard()
        buildPrivacyCard()
        buildRepositoryCard()
        buildReportLocationCard()
        addFooterNote(L10n.tr("v05.footer"))
    }

    // MARK: - Build

    private func buildIdentityCard() {
        let iconContainer = UIView()
        iconContainer.translatesAutoresizingMaskIntoConstraints = false
        if let icon = Self.appIconImage() {
            let imageView = UIImageView(image: icon)
            imageView.translatesAutoresizingMaskIntoConstraints = false
            imageView.contentMode = .scaleAspectFill
            imageView.layer.cornerRadius = 15
            imageView.layer.cornerCurve = .continuous
            imageView.clipsToBounds = true
            imageView.layer.borderWidth = 0.5
            imageView.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
            imageView.accessibilityIdentifier = "v05.image.appIcon"
            iconContainer.addSubview(imageView)
            NSLayoutConstraint.activate([
                imageView.topAnchor.constraint(equalTo: iconContainer.topAnchor),
                imageView.bottomAnchor.constraint(equalTo: iconContainer.bottomAnchor),
                imageView.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
                imageView.widthAnchor.constraint(equalToConstant: 72),
                imageView.heightAnchor.constraint(equalToConstant: 72),
            ])
        } else {
            let tile = JGSIconTileView(symbolName: "flask.fill", side: 72, cornerRadius: 15)
            tile.accessibilityIdentifier = "v05.image.appIcon"
            iconContainer.addSubview(tile)
            NSLayoutConstraint.activate([
                tile.topAnchor.constraint(equalTo: iconContainer.topAnchor),
                tile.bottomAnchor.constraint(equalTo: iconContainer.bottomAnchor),
                tile.centerXAnchor.constraint(equalTo: iconContainer.centerXAnchor),
            ])
        }

        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = JGSTheme.Fonts.pageTitle
        nameLabel.textColor = JGSTheme.textPrimary
        nameLabel.numberOfLines = 0
        nameLabel.textAlignment = .center
        nameLabel.text = LabAppInfo.appName
        nameLabel.accessibilityIdentifier = "v05.label.appName"

        let taglineLabel = UILabel()
        taglineLabel.translatesAutoresizingMaskIntoConstraints = false
        taglineLabel.font = JGSTheme.Fonts.secondary
        taglineLabel.textColor = JGSTheme.textSecondary
        taglineLabel.numberOfLines = 0
        taglineLabel.textAlignment = .center
        taglineLabel.text = L10n.tr("v05.about.tagline")
        taglineLabel.accessibilityIdentifier = "v05.label.tagline"

        let versionBadge = JGSBadgeView(text: LabAppInfo.appVersionDisplay, color: JGSTheme.brandPrimary, monospacedDigits: true)
        versionBadge.textAccessibilityIdentifier = "v05.badge.version"
        let badgeContainer = UIView()
        badgeContainer.translatesAutoresizingMaskIntoConstraints = false
        badgeContainer.addSubview(versionBadge)
        NSLayoutConstraint.activate([
            versionBadge.topAnchor.constraint(equalTo: badgeContainer.topAnchor),
            versionBadge.bottomAnchor.constraint(equalTo: badgeContainer.bottomAnchor),
            versionBadge.centerXAnchor.constraint(equalTo: badgeContainer.centerXAnchor),
        ])

        let card = addCard(spacing: 8, views: [iconContainer, nameLabel, taglineLabel, badgeContainer])
        card.accessibilityIdentifier = "v05.card.identity"
    }

    private func buildVersionCard() {
        let title = LabUI.sectionTitle(L10n.tr("v05.section.version"))
        title.accessibilityIdentifier = "v05.section.version"

        let libraryValue = L10n.tr("v05.value.library", [LabAppInfo.libraryName, LabAppInfo.libraryVersion, LabAppInfo.libraryBuild])
        let rows: [(key: String, value: String, mono: Bool, rowID: String, valueID: String, copy: Bool)] = [
            (L10n.tr("v05.row.appName"), LabAppInfo.appName, false, "v05.row.appName", "v05.value.appName", false),
            (L10n.tr("v05.row.version"), LabAppInfo.appVersionDisplay, true, "v05.row.version", "v05.label.version", true),
            (L10n.tr("v05.row.bundleId"), LabAppInfo.bundleId, true, "v05.row.bundleId", "v05.value.bundleId", true),
            (L10n.tr("v05.row.libraryVersion"), libraryValue, false, "v05.row.libraryVersion", "v05.label.libraryVersion", false),
            (L10n.tr("v05.row.dependencyMode"), LabAppInfo.dependencyModeDisplay, false, "v05.row.dependencyMode", "v05.value.dependencyMode", false),
            (L10n.tr("v05.row.appBuildDate"), LabAppInfo.appBuildDateDisplay, true, "v05.row.appBuildDate", "v05.value.appBuildDate", false),
            (L10n.tr("v05.row.libraryBuildDate"), LabAppInfo.libraryBuild, true, "v05.row.libraryBuildDate", "v05.value.libraryBuildDate", false),
            (L10n.tr("v05.row.copyright"), LabAppInfo.copyrightText, false, "v05.row.copyright", "v05.value.copyright", false),
        ]

        var views: [UIView] = [title]
        for (index, spec) in rows.enumerated() {
            let row = JGSKeyValueRowView(
                key: spec.key,
                value: spec.value,
                monospaced: spec.mono,
                onCopy: spec.copy ? { [weak self] in self?.copyValue(spec.value, label: spec.key) } : nil
            )
            row.accessibilityIdentifier = spec.rowID
            row.valueAccessibilityIdentifier = spec.valueID
            if spec.copy {
                row.copyAccessibilityIdentifier = "v05.copy.\(spec.valueID)"
            }
            views.append(row)
            if index < rows.count - 1 {
                views.append(LabUI.separator())
            }
        }
        let buildHint = LabUI.captionLabel(L10n.tr("v05.buildDate.hint"), color: JGSTheme.textTertiary)
        buildHint.accessibilityIdentifier = "v05.label.buildDateHint"
        views.append(buildHint)

        let card = addCard(spacing: 8, views: views)
        card.accessibilityIdentifier = "v05.card.version"
    }

    private func buildLicenseCard() {
        let title = LabUI.sectionTitle(L10n.tr("v05.section.license"))
        title.accessibilityIdentifier = "v05.section.license"
        let body = LabUI.bodyLabel(L10n.tr("v05.license.summary"))
        body.accessibilityIdentifier = "v05.label.license"

        let button = JGSSecondaryButton(title: L10n.tr("v05.action.showLicense"), symbolName: "doc.text")
        button.accessibilityIdentifier = "v05.button.showLicense"
        button.addTarget(self, action: #selector(handleShowLicense), for: .touchUpInside)

        let card = addCard(spacing: 10, views: [title, body, button])
        card.accessibilityIdentifier = "v05.card.license"
    }

    private func buildPrivacyCard() {
        let title = LabUI.sectionTitle(L10n.tr("v05.section.privacy"))
        title.accessibilityIdentifier = "v05.section.privacy"
        let body = LabUI.bodyLabel(L10n.tr("v05.privacy.summary"))
        body.accessibilityIdentifier = "v05.label.privacy"

        let card = addCard(spacing: 8, views: [title, body])
        card.accessibilityIdentifier = "v05.card.privacy"
    }

    private func buildRepositoryCard() {
        let title = LabUI.sectionTitle(L10n.tr("v05.section.repository"))
        title.accessibilityIdentifier = "v05.section.repository"
        let desc = LabUI.bodyLabel(L10n.tr("v05.repository.desc"))
        desc.accessibilityIdentifier = "v05.label.repositoryDesc"

        let urlLabel = LabUI.monoLabel(LabAppInfo.repositoryURLString, color: JGSTheme.brandPrimary)
        urlLabel.accessibilityIdentifier = "v05.label.repositoryURL"

        let button = JGSPrimaryButton(title: L10n.tr("v05.action.openRepository"), symbolName: "safari")
        button.accessibilityIdentifier = "v05.button.openRepository"
        button.addTarget(self, action: #selector(handleOpenRepository), for: .touchUpInside)

        let card = addCard(spacing: 10, views: [title, desc, urlLabel, button])
        card.accessibilityIdentifier = "v05.card.repository"
    }

    private func buildReportLocationCard() {
        let title = LabUI.sectionTitle(L10n.tr("v05.section.reportLocation"))
        title.accessibilityIdentifier = "v05.section.reportLocation"
        let desc = LabUI.bodyLabel(L10n.tr("v05.reportLocation.desc"))
        desc.accessibilityIdentifier = "v05.label.reportLocationDesc"

        let path = ReportStore.shared.storageDirectoryPath
        let pathLabel = LabUI.monoLabel(path, color: JGSTheme.textPrimary)
        pathLabel.accessibilityIdentifier = "v05.label.reportPath"
        pathLabel.backgroundColor = JGSTheme.bgElevated
        pathLabel.layer.cornerRadius = 8
        pathLabel.layer.cornerCurve = .continuous
        pathLabel.layer.masksToBounds = true
        pathLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let copyButton = JGSSecondaryButton(title: L10n.tr("v05.action.copyPath"), symbolName: "doc.on.doc")
        copyButton.accessibilityIdentifier = "v05.button.copyReportPath"
        copyButton.addTarget(self, action: #selector(handleCopyReportPath), for: .touchUpInside)

        let card = addCard(spacing: 10, views: [title, desc, pathLabel, copyButton])
        card.accessibilityIdentifier = "v05.card.reportLocation"
    }

    // MARK: - Actions

    @objc private func handleShowLicense() {
        let alert = UIAlertController(
            title: L10n.tr("v05.license.alert.title"),
            message: L10n.tr("v05.license.full"),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: L10n.tr("v03.alert.ok"), style: .default, handler: nil))
        present(alert, animated: true)
    }

    @objc private func handleOpenRepository() {
        guard let url = URL(string: LabAppInfo.repositoryURLString),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http",
              url.host != nil else {
            JGSToast.show(withMessage: L10n.tr("v05.toast.invalidURL"))
            return
        }
        UIApplication.shared.open(url, options: [:]) { success in
            guard !success else { return }
            DispatchQueue.main.async {
                JGSToast.show(withMessage: L10n.tr("v05.toast.openFailed"))
            }
        }
    }

    @objc private func handleCopyReportPath() {
        let path = ReportStore.shared.storageDirectoryPath
        UIPasteboard.general.string = path
        JGSToast.show(withMessage: L10n.tr("v05.toast.pathCopied"))
    }

    private func copyValue(_ value: String, label: String) {
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("v02.toast.copied", [label]))
    }

    // MARK: - App Icon

    /// 当前引入方式对应的资源名称后缀（Framework / Pod / SPM / Source）。
    private static var dependencyModeSuffix: String? {
        let mode = LabAppInfo.dependencyMode
        return mode.isEmpty || mode == "Unknown" ? nil : mode
    }

    /// `UIImage(named: "AppIcon-<mode>")` is available on most builds; otherwise fall back to the bundle
    /// icon files declared in Info.plist and finally to the bundled `LaunchLogo-<mode>` asset.
    static func appIconImage() -> UIImage? {
        if let mode = dependencyModeSuffix, let icon = UIImage(named: "AppIcon-\(mode)") {
            return icon
        }
        if let icon = UIImage(named: "AppIcon") {
            return icon
        }
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String] {
            for name in files.reversed() {
                if let image = UIImage(named: name) {
                    return image
                }
            }
        }
        if let icons = Bundle.main.infoDictionary?["CFBundleIcons~ipad"] as? [String: Any],
           let primary = icons["CFBundlePrimaryIcon"] as? [String: Any],
           let files = primary["CFBundleIconFiles"] as? [String] {
            for name in files.reversed() {
                if let image = UIImage(named: name) {
                    return image
                }
            }
        }
        if let mode = dependencyModeSuffix, let logo = UIImage(named: "LaunchLogo-\(mode)") {
            return logo
        }
        return UIImage(named: "LaunchLogo")
    }
}
