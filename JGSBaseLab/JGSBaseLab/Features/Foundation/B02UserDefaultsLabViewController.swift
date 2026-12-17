//
//  B02UserDefaultsLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:34.
//  Modified by 梅继高 on 2026/12/17 00:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B02 UserDefaults 页，在演示域内进行类型化读写与删除。
//

import UIKit
import CoreFoundation
import JGSourceBase

/// B02 UserDefaults — typed read/write/delete in the `jgs.lab.demo.` domain (PRD §5.4 B02).
final class B02UserDefaultsLabViewController: JGSBasePageViewController {

    // MARK: - Types

    private enum B02ValueType: String, CaseIterable {
        case string, int, double, bool, array, dictionary, data

        var chipID: String { "b02.type.\(rawValue)" }
        var titleKey: String { "b02.type.\(rawValue)" }
        var hintKey: String { "b02.hint.\(rawValue)" }
    }

    private enum ValueParseError: Error {
        case message(String)
    }

    // MARK: - State

    private let defaults = JGSUserDefaults()
    private var selectedType: B02ValueType = .string
    private var currentResultValue = "—"

    // MARK: - Controls

    private let keyField = FoundationFormFieldView(
        title: L10n.tr("b02.field.key"),
        text: "jgs.lab.demo.nickname",
        placeholder: L10n.tr("b02.field.key.placeholder"),
        identifier: "b02.textField.key",
        monospaced: true
    )

    private let valueField = FoundationFormFieldView(
        title: L10n.tr("b02.field.value"),
        text: "JGSBaseLab",
        placeholder: L10n.tr("b02.field.value.placeholder"),
        identifier: "b02.textField.value"
    )

    private let hintLabel = FoundationUI.makeCaptionLabel(L10n.tr("b02.hint.string"), identifier: "b02.value.valueHint")
    private let statusLabel = FoundationUI.makeStatusLabel(L10n.tr("b02.status.idle"), identifier: "b02.value.status")
    private let listLabel = FoundationMonoLabelBox(text: L10n.tr("b02.list.empty"), identifier: "b02.list.keys")
    private let listStack = UIStackView()

    private lazy var typeChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: B02ValueType.allCases.map { .init(id: $0.chipID, title: L10n.tr($0.titleKey)) },
            columns: 4,
            selectedID: selectedType.chipID
        ) { [weak self] id in
            self?.handleTypeChange(id)
        }
    }()

    private lazy var resultRow: JGSKeyValueRowView = {
        let row = JGSKeyValueRowView(
            key: L10n.tr("b02.result.value"),
            value: "—",
            monospaced: true,
            onCopy: { [weak self] in self?.copyResultValue() }
        )
        row.valueAccessibilityIdentifier = "b02.value.result"
        row.copyAccessibilityIdentifier = "b02.copy.result"
        return row
    }()

    private lazy var typeRow: JGSKeyValueRowView = {
        let row = JGSKeyValueRowView(key: L10n.tr("b02.result.type"), value: "—", monospaced: true)
        row.valueAccessibilityIdentifier = "b02.value.type"
        return row
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(
            FoundationHeroCardView(
                pageID: page.id,
                title: page.title,
                subtitle: page.subtitle,
                moduleTag: page.moduleTag,
                symbolName: page.symbolName
            )
        )
        view.addGestureRecognizer(FoundationKeyboardDismissGesture(hostView: view))

        buildInputCard()
        buildActionCard()
        buildResultCard()
        buildListCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("b02.footer"))

        keyField.textField.delegate = self
        valueField.textField.delegate = self
        updateHint()
        reloadList()
    }

    // MARK: - Build

    private func buildInputCard() {
        let typeCaption = FoundationUI.makeCaptionLabel(L10n.tr("b02.field.type"))
        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b02.section.input")),
            keyField,
            valueField,
            typeCaption,
            typeChoice,
            hintLabel,
            FoundationUI.makeCaptionLabel(L10n.tr("b02.note.domain")),
        ])
        card.accessibilityIdentifier = "b02.card.input"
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
        let save = makeActionButton(L10n.tr("b02.action.save"), symbol: "square.and.arrow.down", identifier: "b02.button.save", primary: true, action: #selector(handleSave))
        let read = makeActionButton(L10n.tr("b02.action.read"), symbol: "eye", identifier: "b02.button.read", primary: false, action: #selector(handleRead))
        let delete = makeActionButton(L10n.tr("b02.action.delete"), symbol: "trash", identifier: "b02.button.delete", primary: false, action: #selector(handleDelete))
        let refresh = makeActionButton(L10n.tr("b02.action.refresh"), symbol: "arrow.clockwise", identifier: "b02.button.refresh", primary: false, action: #selector(handleRefresh))

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b02.section.actions")),
            FoundationUI.makeButtonGrid([save, read, delete, refresh], columns: 2),
        ])
        card.accessibilityIdentifier = "b02.card.actions"
    }

    private func buildResultCard() {
        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b02.section.result")),
            resultRow,
            typeRow,
            statusLabel,
        ])
        card.accessibilityIdentifier = "b02.card.result"
    }

    private func buildListCard() {
        listStack.translatesAutoresizingMaskIntoConstraints = false
        listStack.axis = .vertical
        listStack.spacing = 10
        listStack.alignment = .fill

        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b02.section.list")),
            FoundationUI.makeCaptionLabel(L10n.tr("b02.note.list")),
            listLabel,
            listStack,
        ])
        card.accessibilityIdentifier = "b02.card.list"
    }

    // MARK: - Actions

    @objc private func handleSave() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }

        let parsed: Any
        do {
            parsed = try parseValue(type: selectedType, raw: valueField.text)
        } catch let ValueParseError.message(message) {
            showError(message)
            return
        } catch {
            showError(L10n.tr("b02.error.invalidValue"))
            return
        }

        let start = DispatchTime.now().uptimeNanoseconds
        defaults.set(parsed, forKey: key)
        let readBack = defaults.object(forKey: key)
        let elapsed = Self.milliseconds(since: start)

        guard let readBack else {
            let message = L10n.tr("b02.error.saveFailed")
            updateResult(value: L10n.tr("b02.result.none"), type: "nil", durationMs: elapsed, status: message, color: JGSTheme.stateFail)
            JGSToast.show(withMessage: message)
            return
        }

        reloadList()
        updateResult(
            value: Self.summary(of: readBack),
            type: Self.typeName(of: readBack),
            durationMs: elapsed,
            status: L10n.tr("b02.status.saved"),
            color: JGSTheme.statePass
        )
        JGSToast.show(withMessage: L10n.tr("b02.toast.saved"))
    }

    @objc private func handleRead() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }

        let start = DispatchTime.now().uptimeNanoseconds
        let value = defaults.object(forKey: key)
        let elapsed = Self.milliseconds(since: start)

        guard let value else {
            updateResult(
                value: L10n.tr("b02.result.none"),
                type: "nil",
                durationMs: elapsed,
                status: L10n.tr("b02.status.notFound"),
                color: JGSTheme.textSecondary
            )
            JGSToast.show(withMessage: L10n.tr("b02.toast.notFound"))
            return
        }

        updateResult(
            value: Self.summary(of: value),
            type: Self.typeName(of: value),
            durationMs: elapsed,
            status: L10n.tr("b02.status.read"),
            color: JGSTheme.statePass
        )
        JGSToast.show(withMessage: L10n.tr("b02.toast.read"))
    }

    @objc private func handleDelete() {
        view.endEditing(true)
        guard let key = validatedKey() else { return }
        deleteKey(key)
    }

    @objc private func handleRefresh() {
        view.endEditing(true)
        reloadList()
        statusLabel.text = L10n.tr("b02.status.refreshed")
        statusLabel.textColor = JGSTheme.textSecondary
        JGSToast.show(withMessage: L10n.tr("b02.toast.refreshed"))
    }

    private func handleTypeChange(_ id: String) {
        guard let type = B02ValueType.allCases.first(where: { $0.chipID == id }) else { return }
        selectedType = type
        updateHint()
    }

    private func deleteKey(_ key: String) {
        let start = DispatchTime.now().uptimeNanoseconds
        defaults.removeObject(forKey: key)
        let stillThere = defaults.object(forKey: key) != nil
        let elapsed = Self.milliseconds(since: start)

        if stillThere {
            let message = L10n.tr("b02.error.deleteFailed")
            updateResult(value: L10n.tr("b02.result.none"), type: "nil", durationMs: elapsed, status: message, color: JGSTheme.stateFail)
            JGSToast.show(withMessage: message)
            return
        }

        reloadList()
        updateResult(
            value: L10n.tr("b02.result.none"),
            type: "nil",
            durationMs: elapsed,
            status: L10n.tr("b02.status.deleted"),
            color: JGSTheme.statePass
        )
        JGSToast.show(withMessage: L10n.tr("b02.toast.deleted"))
    }

    private func copyResultValue() {
        UIPasteboard.general.string = currentResultValue
        JGSToast.show(withMessage: L10n.tr("b02.toast.copied"))
    }

    // MARK: - Helpers

    private func validatedKey() -> String? {
        let key = keyField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            showError(L10n.tr("b02.error.keyEmpty"))
            return nil
        }
        guard key.hasPrefix(FoundationDemo.userDefaultsPrefix) else {
            showError(L10n.tr("b02.error.keyPrefix", [FoundationDemo.userDefaultsPrefix]))
            return nil
        }
        guard key != FoundationDemo.keychainKeysDefaultsKey else {
            showError(L10n.tr("b02.error.keyReserved"))
            return nil
        }
        return key
    }

    private func showError(_ message: String) {
        statusLabel.text = message
        statusLabel.textColor = JGSTheme.stateFail
        JGSToast.show(withMessage: message)
    }

    private func updateHint() {
        hintLabel.text = L10n.tr(selectedType.hintKey)
    }

    private func updateResult(value: String, type: String, durationMs: Double, status: String, color: UIColor) {
        currentResultValue = value
        resultRow.updateValue(value)
        typeRow.updateValue(type)
        statusLabel.text = status
        statusLabel.textColor = color
        _ = durationMs
    }

    private func demoKeys() -> [String] {
        let keys = defaults.dictionaryRepresentation().keys
        return keys.filter {
            $0.hasPrefix(FoundationDemo.userDefaultsPrefix) && $0 != FoundationDemo.keychainKeysDefaultsKey
        }.sorted()
    }

    private func reloadList() {
        let keys = demoKeys()
        listLabel.setText(keys.isEmpty ? L10n.tr("b02.list.empty") : keys.joined(separator: "\n"))

        listStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        guard !keys.isEmpty else { return }
        for key in keys {
            if let value = defaults.object(forKey: key) {
                listStack.addArrangedSubview(makeListRow(key: key, value: value))
            }
        }
    }

    private func makeListRow(key: String, value: Any) -> UIView {
        let nameLabel = UILabel()
        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.font = JGSTheme.Fonts.mono
        nameLabel.textColor = JGSTheme.textPrimary
        nameLabel.numberOfLines = 0
        nameLabel.lineBreakMode = .byCharWrapping
        nameLabel.text = key
        nameLabel.accessibilityIdentifier = "b02.list.key.\(key)"

        let summaryLabel = UILabel()
        summaryLabel.translatesAutoresizingMaskIntoConstraints = false
        summaryLabel.font = JGSTheme.Fonts.caption
        summaryLabel.textColor = JGSTheme.textSecondary
        summaryLabel.numberOfLines = 0
        summaryLabel.lineBreakMode = .byCharWrapping
        summaryLabel.text = "\(Self.typeName(of: value)) · \(Self.summary(of: value))"
        summaryLabel.accessibilityIdentifier = "b02.list.summary.\(key)"

        let textStack = UIStackView(arrangedSubviews: [nameLabel, summaryLabel])
        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .fill

        let deleteButton = UIButton(type: .system)
        deleteButton.translatesAutoresizingMaskIntoConstraints = false
        deleteButton.setImage(UIImage(systemName: "trash")?.withRenderingMode(.alwaysTemplate), for: .normal)
        deleteButton.tintColor = JGSTheme.stateFail
        deleteButton.accessibilityIdentifier = "b02.button.delete.\(key)"
        deleteButton.accessibilityLabel = L10n.tr("b02.action.deleteItem", [key])
        deleteButton.addAction(UIAction { [weak self] _ in self?.deleteKey(key) }, for: .touchUpInside)

        let row = UIStackView(arrangedSubviews: [textStack, deleteButton])
        row.translatesAutoresizingMaskIntoConstraints = false
        row.axis = .horizontal
        row.spacing = 8
        row.alignment = .center
        row.accessibilityIdentifier = "b02.list.row.\(key)"

        let separator = UIView()
        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.backgroundColor = JGSTheme.separator
        separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true

        let container = UIStackView(arrangedSubviews: [row, separator])
        container.axis = .vertical
        container.spacing = 6
        container.alignment = .fill

        NSLayoutConstraint.activate([
            deleteButton.widthAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
            deleteButton.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize),
        ])
        return container
    }

    private func parseValue(type: B02ValueType, raw: String) throws -> Any {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch type {
        case .string:
            return raw
        case .int:
            guard let value = Int(trimmed) else {
                throw ValueParseError.message(L10n.tr("b02.error.invalidInt"))
            }
            return value
        case .double:
            guard let value = Double(trimmed), value.isFinite else {
                throw ValueParseError.message(L10n.tr("b02.error.invalidDouble"))
            }
            return value
        case .bool:
            switch trimmed.lowercased() {
            case "true", "1", "yes":
                return true
            case "false", "0", "no":
                return false
            default:
                throw ValueParseError.message(L10n.tr("b02.error.invalidBool"))
            }
        case .array:
            guard let object = Self.parseJSON(trimmed),
                  let array = object as? [Any],
                  Self.isPlistSafe(array) else {
                throw ValueParseError.message(L10n.tr("b02.error.invalidArray"))
            }
            return array
        case .dictionary:
            guard let object = Self.parseJSON(trimmed),
                  let dict = object as? [String: Any],
                  Self.isPlistSafe(dict) else {
                throw ValueParseError.message(L10n.tr("b02.error.invalidDictionary"))
            }
            return dict
        case .data:
            guard let data = raw.data(using: .utf8) else {
                throw ValueParseError.message(L10n.tr("b02.error.invalidData"))
            }
            return data
        }
    }

    private static func parseJSON(_ string: String) -> Any? {
        guard !string.isEmpty, let data = string.data(using: .utf8) else { return nil }
        return try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
    }

    private static func isPlistSafe(_ value: Any) -> Bool {
        if value is NSNull { return false }
        if value is String || value is NSString { return true }
        if value is Data || value is NSData { return true }
        if value is Date || value is NSDate { return true }
        if value is NSNumber { return true }
        if let array = value as? [Any] {
            return array.allSatisfy { isPlistSafe($0) }
        }
        if let dict = value as? [String: Any] {
            return dict.values.allSatisfy { isPlistSafe($0) }
        }
        return false
    }

    private static func isBooleanNumber(_ number: NSNumber) -> Bool {
        return CFGetTypeID(number) == CFBooleanGetTypeID()
    }

    private static func typeName(of value: Any) -> String {
        if let number = value as? NSNumber {
            if isBooleanNumber(number) { return "Bool" }
            let objCType = String(cString: number.objCType)
            if objCType == "d" || objCType == "f" { return "Double" }
            return "Int"
        }
        if value is String { return "String" }
        if value is Data { return "Data" }
        if value is [Any] { return "Array" }
        if value is [String: Any] { return "Dictionary" }
        return String(describing: type(of: value))
    }

    private static func summary(of value: Any) -> String {
        if let number = value as? NSNumber {
            if isBooleanNumber(number) {
                return number.boolValue ? "true" : "false"
            }
            return number.stringValue
        }
        if let string = value as? String {
            return "\"\(string)\""
        }
        if let data = value as? Data {
            return "\(data.jg_base64EncodeString) (\(data.count) B)"
        }
        if JSONSerialization.isValidJSONObject(value),
           let data = try? JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .withoutEscapingSlashes]),
           let string = String(data: data, encoding: .utf8) {
            return string
        }
        return String(describing: value)
    }

    private static func milliseconds(since start: UInt64) -> Double {
        let now = DispatchTime.now().uptimeNanoseconds
        return now >= start ? Double(now - start) / 1_000_000.0 : 0
    }
}

extension B02UserDefaultsLabViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
