//
//  U02AlertLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:25.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U02 弹窗实验室页，演示 UIAlertController 封装能力。
//

import UIKit
import JGSourceBase

/// U02 弹窗实验室 — UIAlertController wrapper capabilities (PRD §5.2 U02).
final class U02AlertLabViewController: JGSBasePageViewController {

    // MARK: - State

    private var logEntries: [String] = []
    private var didPresentLibraryAlert = false

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private let logLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = JGSTheme.textPrimary
        label.numberOfLines = 0
        label.textAlignment = .left
        label.accessibilityIdentifier = "u02.log.list"
        return label
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(InterfaceHeroCardView(page: page))
        buildDemoCard()
        buildLogCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("u02.footer"))
        updateLog()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        hideLibraryAlertsIfNeeded()
    }

    deinit {
        if didPresentLibraryAlert {
            _ = UIAlertController.jg_hideAllAlert(false)
        }
        if presentedViewController != nil {
            presentedViewController?.dismiss(animated: false)
        }
    }

    // MARK: - Build UI

    private func buildDemoCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u02.section.demo"), identifier: "u02.section.demo")
        let note = InterfaceUI.makeCaption(L10n.tr("u02.note.demo"), identifier: "u02.note.demo")

        let basicButton = JGSPrimaryButton(title: L10n.tr("u02.button.showAlert"), symbolName: "info.circle")
        basicButton.accessibilityIdentifier = "u02.button.showAlert"
        basicButton.addTarget(self, action: #selector(handleBasicAlert), for: .touchUpInside)

        let confirmButton = JGSPrimaryButton(title: L10n.tr("u02.button.showConfirm"), symbolName: "checkmark.circle")
        confirmButton.accessibilityIdentifier = "u02.button.showConfirm"
        confirmButton.addTarget(self, action: #selector(handleConfirmAlert), for: .touchUpInside)

        let destructiveButton = JGSSecondaryButton(title: L10n.tr("u02.button.showDestructive"), symbolName: "exclamationmark.triangle")
        destructiveButton.accessibilityIdentifier = "u02.button.showDestructive"
        destructiveButton.addTarget(self, action: #selector(handleDestructiveAlert), for: .touchUpInside)

        let inputButton = JGSPrimaryButton(title: L10n.tr("u02.button.showInput"), symbolName: "square.and.pencil")
        inputButton.accessibilityIdentifier = "u02.button.showInput"
        inputButton.addTarget(self, action: #selector(handleInputAlert), for: .touchUpInside)

        let sheetButton = JGSPrimaryButton(title: L10n.tr("u02.button.showActionSheet"), symbolName: "list.bullet.rectangle")
        sheetButton.accessibilityIdentifier = "u02.button.showActionSheet"
        sheetButton.addTarget(self, action: #selector(handleActionSheet), for: .touchUpInside)

        let hideAllButton = JGSSecondaryButton(title: L10n.tr("u02.button.hideAll"), symbolName: "xmark.circle")
        hideAllButton.accessibilityIdentifier = "u02.button.hideAll"
        hideAllButton.addTarget(self, action: #selector(handleHideAll), for: .touchUpInside)

        addCard(spacing: 10, views: [
            heading,
            note,
            basicButton,
            confirmButton,
            destructiveButton,
            inputButton,
            sheetButton,
            hideAllButton,
        ]).accessibilityIdentifier = "u02.card.demo"
    }

    private func buildLogCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u02.section.log"), identifier: "u02.section.log")
        let note = InterfaceUI.makeCaption(L10n.tr("u02.note.log"), identifier: "u02.note.log")

        let clearButton = JGSSecondaryButton(title: L10n.tr("u02.button.clearLog"), symbolName: "trash")
        clearButton.accessibilityIdentifier = "u02.button.clearLog"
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
            logContainer.heightAnchor.constraint(greaterThanOrEqualToConstant: 96),
        ])

        addCard(spacing: 10, views: [heading, note, logContainer, clearButton])
            .accessibilityIdentifier = "u02.card.log"
    }

    // MARK: - Alert Actions

    @objc private func handleBasicAlert() {
        let title = L10n.tr("u02.alert.basic.title")
        let message = L10n.tr("u02.alert.basic.message")
        let ok = L10n.tr("u02.action.ok")
        didPresentLibraryAlert = true
        _ = UIAlertController.jg_alert(withTitle: title, message: message, cancel: ok) { [weak self] alert, index in
            let button = self?.buttonTitle(index: index, alert: alert, cancel: ok, destructive: nil, others: []) ?? ok
            self?.recordCallback(scenarioKey: "u02.log.title.alert", title: button)
        }
    }

    @objc private func handleConfirmAlert() {
        let title = L10n.tr("u02.alert.confirm.title")
        let message = L10n.tr("u02.alert.confirm.message")
        let cancel = L10n.tr("u02.action.cancel")
        let confirm = L10n.tr("u02.action.confirm")
        didPresentLibraryAlert = true
        _ = UIAlertController.jg_alert(
            withTitle: title,
            message: message,
            cancel: cancel,
            other: confirm
        ) { [weak self] alert, index in
            let button = self?.buttonTitle(index: index, alert: alert, cancel: cancel, destructive: nil, others: [confirm]) ?? confirm
            self?.recordCallback(scenarioKey: "u02.log.title.confirm", title: button)
        }
    }

    @objc private func handleDestructiveAlert() {
        let title = L10n.tr("u02.alert.destructive.title")
        let message = L10n.tr("u02.alert.destructive.message")
        let cancel = L10n.tr("u02.action.cancel")
        let delete = L10n.tr("u02.action.delete")
        didPresentLibraryAlert = true
        _ = UIAlertController.jg_alert(
            withTitle: title,
            message: message,
            cancel: cancel,
            destructive: delete
        ) { [weak self] alert, index in
            let button = self?.buttonTitle(index: index, alert: alert, cancel: cancel, destructive: delete, others: []) ?? delete
            self?.recordCallback(scenarioKey: "u02.log.title.destructive", title: button)
        }
    }

    @objc private func handleInputAlert() {
        guard presentedViewController == nil else { return }
        let cancelTitle = L10n.tr("u02.action.cancel")
        let submitTitle = L10n.tr("u02.action.submit")
        let alert = UIAlertController(
            title: L10n.tr("u02.alert.input.title"),
            message: L10n.tr("u02.alert.input.message"),
            preferredStyle: .alert
        )
        alert.addTextField { field in
            field.placeholder = L10n.tr("u02.alert.input.placeholder")
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
            field.clearButtonMode = .whileEditing
            field.accessibilityIdentifier = "u02.textField.alertInput"
        }
        alert.addAction(UIAlertAction(title: cancelTitle, style: .cancel) { [weak self] _ in
            self?.recordCallback(scenarioKey: "u02.log.title.input", title: cancelTitle)
        })
        alert.addAction(UIAlertAction(title: submitTitle, style: .default) { [weak self, weak alert] _ in
            let raw = alert?.textFields?.first?.text ?? ""
            let content = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            let contentText = content.isEmpty ? L10n.tr("u02.log.inputEmpty") : content
            let actionText = L10n.tr("u02.log.inputAction", [submitTitle, contentText])
            self?.recordCallback(scenarioKey: "u02.log.title.input", title: actionText)
        })
        present(alert, animated: true)
    }

    @objc private func handleActionSheet() {
        let title = L10n.tr("u02.alert.sheet.title")
        let message = L10n.tr("u02.alert.sheet.message")
        let cancel = L10n.tr("u02.action.cancel")
        let delete = L10n.tr("u02.action.delete")
        let others = [L10n.tr("u02.action.optionA"), L10n.tr("u02.action.optionB")]
        didPresentLibraryAlert = true
        _ = UIAlertController.jg_actionSheet(
            withTitle: title,
            message: message,
            cancel: cancel,
            destructive: delete,
            others: others
        ) { [weak self] alert, index in
            let button = self?.buttonTitle(index: index, alert: alert, cancel: cancel, destructive: delete, others: others) ?? cancel
            self?.recordCallback(scenarioKey: "u02.log.title.actionsheet", title: button)
        }
    }

    @objc private func handleHideAll() {
        hideLibraryAlertsIfNeeded()
        if presentedViewController != nil {
            presentedViewController?.dismiss(animated: true)
        }
        recordCallback(scenarioKey: "u02.log.title.hideAll", title: L10n.tr("u02.action.hideAllDone"))
    }

    @objc private func handleClearLog() {
        logEntries.removeAll()
        updateLog()
    }

    // MARK: - Helpers

    private func buttonTitle(
        index: Int,
        alert: UIAlertController,
        cancel: String?,
        destructive: String?,
        others: [String]
    ) -> String {
        if index == alert.jg_cancelIdx, let cancel {
            return cancel
        }
        if index == alert.jg_destructiveIdx, let destructive {
            return destructive
        }
        let otherIndex = index - alert.jg_firstOtherIdx
        if otherIndex >= 0, otherIndex < others.count {
            return others[otherIndex]
        }
        return L10n.tr("u02.log.buttonIndex", [index])
    }

    private func hideLibraryAlertsIfNeeded() {
        guard didPresentLibraryAlert else { return }
        didPresentLibraryAlert = false
        _ = UIAlertController.jg_hideAllAlert(false)
    }

    private func recordCallback(scenarioKey: String, title: String) {
        let entry = L10n.tr("u02.log.entry", [
            Self.timeFormatter.string(from: Date()),
            L10n.tr(scenarioKey),
            title,
        ])
        logEntries.append(entry)
        if logEntries.count > 12 {
            logEntries.removeFirst(logEntries.count - 12)
        }
        updateLog()
    }

    private func updateLog() {
        if logEntries.isEmpty {
            logLabel.text = L10n.tr("u02.log.empty")
            logLabel.textColor = JGSTheme.textTertiary
        } else {
            logLabel.text = logEntries.joined(separator: "\n")
            logLabel.textColor = JGSTheme.textPrimary
        }
    }
}
