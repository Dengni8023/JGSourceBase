//
//  B01KeychainLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:33.
//  Modified by 梅继高 on 2026/12/17 00:33.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B01 Keychain 存取页，演示演示键的保存、读取、删除与列表清空。
//

import UIKit
import CoreFoundation
import JGSourceBase

/// B01 Keychain 存取 — save / read / delete / list demo keys (PRD §5.4 B01).
final class B01KeychainLabViewController: JGSBasePageViewController {

    // MARK: - Controls

    private let keyField = FoundationFormFieldView(
        title: L10n.tr("b01.field.key"),
        text: FoundationDemo.defaultKeychainKey,
        placeholder: L10n.tr("b01.field.key.placeholder"),
        identifier: "b01.textField.key",
        monospaced: true
    )

    private let valueField = FoundationFormFieldView(
        title: L10n.tr("b01.field.value"),
        text: "Hello, JGSourceBase!",
        placeholder: L10n.tr("b01.field.value.placeholder"),
        identifier: "b01.textField.value"
    )

    private let jsonSwitch = UISwitch()
    private let statusLabel = FoundationUI.makeStatusLabel(L10n.tr("b01.status.idle"), identifier: "b01.value.status")
    private let keyListLabel = FoundationMonoLabelBox(text: L10n.tr("b01.list.empty"), identifier: "b01.value.keyList")
    private var currentResultValue = "—"

    private lazy var resultRow: JGSKeyValueRowView = {
        let row = JGSKeyValueRowView(
            key: L10n.tr("b01.result.value"),
            value: "—",
            monospaced: true,
            onCopy: { [weak self] in self?.copyResultValue() }
        )
        row.valueAccessibilityIdentifier = "b01.value.result"
        row.copyAccessibilityIdentifier = "b01.copy.result"
        return row
    }()

    private lazy var typeRow: JGSKeyValueRowView = {
        let row = JGSKeyValueRowView(key: L10n.tr("b01.result.type"), value: "—", monospaced: true)
        row.valueAccessibilityIdentifier = "b01.value.type"
        return row
    }()

    private lazy var durationRow: JGSKeyValueRowView = {
        let row = JGSKeyValueRowView(key: L10n.tr("b01.result.duration"), value: "—", monospaced: true)
        row.valueAccessibilityIdentifier = "b01.value.duration"
        return row
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        buildHero()
        view.addGestureRecognizer(FoundationKeyboardDismissGesture(hostView: view))

        buildInputCard()
        buildActionCard()
        buildResultCard()
        buildKeyListCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("b01.footer"))

        keyField.textField.delegate = self
        valueField.textField.delegate = self
        reloadKeyList()
    }

    // MARK: - Build

    private func buildHero() {
        contentStack.addArrangedSubview(
            FoundationHeroCardView(
                pageID: page.id,
                title: page.title,
                subtitle: page.subtitle,
                moduleTag: page.moduleTag,
                symbolName: page.symbolName
            )
        )
    }

    private func buildInputCard() {
        jsonSwitch.translatesAutoresizingMaskIntoConstraints = false
        jsonSwitch.onTintColor = JGSTheme.brandPrimary
        jsonSwitch.accessibilityIdentifier = "b01.switch.json"
        jsonSwitch.accessibilityLabel = L10n.tr("b01.field.json")

        let jsonLabel = UILabel()
        jsonLabel.translatesAutoresizingMaskIntoConstraints = false
        jsonLabel.font = JGSTheme.Fonts.body
        jsonLabel.textColor = JGSTheme.textPrimary
        jsonLabel.text = L10n.tr("b01.field.json")
        jsonLabel.numberOfLines = 0

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let jsonRow = UIStackView(arrangedSubviews: [jsonLabel, spacer, jsonSwitch])
        jsonRow.axis = .horizontal
        jsonRow.spacing = 8
        jsonRow.alignment = .center
        jsonRow.isLayoutMarginsRelativeArrangement = true
        jsonRow.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0)

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b01.section.input")),
            keyField,
            valueField,
            jsonRow,
            FoundationUI.makeCaptionLabel(L10n.tr("b01.note.json")),
            FoundationUI.makeCaptionLabel(L10n.tr("b01.note.defaultConfig")),
        ])
        card.accessibilityIdentifier = "b01.card.input"
    }

    private func makeActionButton(_ title: String, symbol: String, identifier: String, primary: Bool, action: Selector) -> UIButton {
        let button: UIButton = primary
            ? JGSPrimaryButton(title: title, symbolName: symbol)
            : JGSSecondaryButton(title: title, symbolName: symbol)
        button.accessibilityIdentifier = identifier
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func buildActionCard() {
        let save = makeActionButton(L10n.tr("b01.action.save"), symbol: "square.and.arrow.down", identifier: "b01.button.save", primary: true, action: #selector(handleSave))
        let read = makeActionButton(L10n.tr("b01.action.read"), symbol: "eye", identifier: "b01.button.read", primary: false, action: #selector(handleRead))
        let delete = makeActionButton(L10n.tr("b01.action.delete"), symbol: "trash", identifier: "b01.button.delete", primary: false, action: #selector(handleDelete))
        let list = makeActionButton(L10n.tr("b01.action.list"), symbol: "list.bullet", identifier: "b01.button.list", primary: false, action: #selector(handleList))

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b01.section.actions")),
            FoundationUI.makeButtonGrid([save, read, delete, list], columns: 2),
        ])
        card.accessibilityIdentifier = "b01.card.actions"
    }

    private func buildResultCard() {
        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b01.section.result")),
            resultRow,
            typeRow,
            durationRow,
            statusLabel,
        ])
        card.accessibilityIdentifier = "b01.card.result"
    }

    private func buildKeyListCard() {
        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b01.section.keys")),
            FoundationUI.makeCaptionLabel(L10n.tr("b01.note.keys")),
            keyListLabel,
        ])
        card.accessibilityIdentifier = "b01.card.keys"
    }

    // MARK: - Actions

    @objc private func handleSave() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }
        let value = valueField.text
        if jsonSwitch.isOn {
            guard Self.isValidJSON(value) else {
                showError(L10n.tr("b01.error.invalidJSON"))
                return
            }
        }

        let start = DispatchTime.now().uptimeNanoseconds
        JGSKeychainUtils.save(toKeychain: value, forKey: key)
        let readBack = JGSKeychainUtils.read(fromKeychain: key) as? String
        let elapsed = Self.milliseconds(since: start)

        guard readBack == value else {
            let message = L10n.tr("b01.error.saveFailed")
            updateResult(value: L10n.tr("b01.result.none"), type: "nil", durationMs: elapsed, status: message, color: JGSTheme.stateFail)
            JGSToast.show(withMessage: message)
            return
        }

        recordDemoKey(key)
        reloadKeyList()
        updateResult(value: value, type: "String", durationMs: elapsed, status: L10n.tr("b01.status.saved"), color: JGSTheme.statePass)
        JGSToast.show(withMessage: L10n.tr("b01.toast.saved"))
    }

    @objc private func handleRead() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }

        let start = DispatchTime.now().uptimeNanoseconds
        let raw = JGSKeychainUtils.read(fromKeychain: key)
        let elapsed = Self.milliseconds(since: start)

        guard let raw else {
            updateResult(value: L10n.tr("b01.result.none"), type: "nil", durationMs: elapsed, status: L10n.tr("b01.status.notFound"), color: JGSTheme.textSecondary)
            JGSToast.show(withMessage: L10n.tr("b01.toast.notFound"))
            return
        }

        let described = Self.describe(raw)
        updateResult(value: described.text, type: described.type, durationMs: elapsed, status: L10n.tr("b01.status.read"), color: JGSTheme.statePass)
        JGSToast.show(withMessage: L10n.tr("b01.toast.read"))
    }

    @objc private func handleDelete() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }

        let start = DispatchTime.now().uptimeNanoseconds
        JGSKeychainUtils.remove(fromKeychain: key)
        let stillExists = JGSKeychainUtils.read(fromKeychain: key) != nil
        let elapsed = Self.milliseconds(since: start)

        if stillExists {
            let message = L10n.tr("b01.error.deleteFailed")
            updateResult(value: L10n.tr("b01.result.none"), type: "nil", durationMs: elapsed, status: message, color: JGSTheme.stateFail)
            JGSToast.show(withMessage: message)
            return
        }

        removeDemoKey(key)
        reloadKeyList()
        updateResult(value: L10n.tr("b01.result.none"), type: "nil", durationMs: elapsed, status: L10n.tr("b01.status.deleted"), color: JGSTheme.statePass)
        JGSToast.show(withMessage: L10n.tr("b01.toast.deleted"))
    }

    @objc private func handleList() {
        view.endEditing(true)
        let start = DispatchTime.now().uptimeNanoseconds
        let keys = demoKeys()
        let summary = keyListText(for: keys)
        let elapsed = Self.milliseconds(since: start)

        keyListLabel.setText(summary)
        let valueText = keys.isEmpty ? "—" : keys.joined(separator: L10n.tr("common.listSeparator"))
        updateResult(
            value: valueText,
            type: "Array<String>",
            durationMs: elapsed,
            status: L10n.tr("b01.status.listed", [keys.count]),
            color: keys.isEmpty ? JGSTheme.textSecondary : JGSTheme.statePass
        )
        JGSToast.show(withMessage: L10n.tr("b01.toast.listed", [keys.count]))
    }

    private func copyResultValue() {
        UIPasteboard.general.string = currentResultValue
        JGSToast.show(withMessage: L10n.tr("b01.toast.copied"))
    }

    // MARK: - Helpers

    private func validatedKey() -> String? {
        let key = keyField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            showError(L10n.tr("b01.error.keyEmpty"))
            return nil
        }
        guard key.hasPrefix(FoundationDemo.keychainKeyPrefix) else {
            showError(L10n.tr("b01.error.keyPrefix", [FoundationDemo.keychainKeyPrefix]))
            return nil
        }
        return key
    }

    private func showError(_ message: String) {
        statusLabel.text = message
        statusLabel.textColor = JGSTheme.stateFail
        JGSToast.show(withMessage: message)
    }

    private func updateResult(value: String, type: String, durationMs: Double, status: String, color: UIColor) {
        currentResultValue = value
        resultRow.updateValue(value)
        typeRow.updateValue(type)
        durationRow.updateValue(L10n.tr("b01.duration.value", [String(format: "%.3f", durationMs)]))
        statusLabel.text = status
        statusLabel.textColor = color
    }

    private func demoKeys() -> [String] {
        let stored = UserDefaults.standard.stringArray(forKey: FoundationDemo.keychainKeysDefaultsKey) ?? []
        return stored.filter { $0.hasPrefix(FoundationDemo.keychainKeyPrefix) }
    }

    private func recordDemoKey(_ key: String) {
        var keys = demoKeys()
        guard !keys.contains(key) else { return }
        keys.append(key)
        UserDefaults.standard.set(keys, forKey: FoundationDemo.keychainKeysDefaultsKey)
    }

    private func removeDemoKey(_ key: String) {
        let keys = demoKeys().filter { $0 != key }
        if keys.isEmpty {
            UserDefaults.standard.removeObject(forKey: FoundationDemo.keychainKeysDefaultsKey)
        } else {
            UserDefaults.standard.set(keys, forKey: FoundationDemo.keychainKeysDefaultsKey)
        }
    }

    private func reloadKeyList() {
        let keys = demoKeys()
        keyListLabel.setText(keyListText(for: keys))
    }

    private func keyListText(for keys: [String]) -> String {
        guard !keys.isEmpty else { return L10n.tr("b01.list.empty") }
        return keys.map { key -> String in
            if let raw = JGSKeychainUtils.read(fromKeychain: key) {
                return "\(key) = \(Self.describe(raw).text)"
            }
            return "\(key) = \(L10n.tr("b01.result.none"))"
        }.joined(separator: "\n")
    }

    private static func isValidJSON(_ string: String) -> Bool {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return false }
        return (try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])) != nil
    }

    private static func describe(_ value: Any) -> (text: String, type: String) {
        if let string = value as? String {
            return (string, "String")
        }
        if let number = value as? NSNumber {
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                return (number.boolValue ? "true" : "false", "Bool")
            }
            return (number.stringValue, "Number")
        }
        if let data = value as? Data {
            return (data.jg_base64EncodeString, "Data")
        }
        if let array = value as? [Any] {
            return (String(describing: array), "Array")
        }
        if let dict = value as? [String: Any] {
            return (String(describing: dict), "Dictionary")
        }
        return (String(describing: value), String(describing: type(of: value)))
    }

    private static func milliseconds(since start: UInt64) -> Double {
        let now = DispatchTime.now().uptimeNanoseconds
        return now >= start ? Double(now - start) / 1_000_000.0 : 0
    }
}

extension B01KeychainLabViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
