//
//  U03StringURLLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 00:28.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U03 字符串与 URL 页，演示字符串操作与 URL 解析。
//

import UIKit
import JGSourceBase

/// U03 字符串与 URL — string operations and URL parsing (PRD §5.2 U03).
final class U03StringURLLabViewController: JGSBasePageViewController {

    // MARK: - Types

    private enum StringOperation {
        case substringRange
        case substringPrefix
        case substringSuffix
        case contains
        case hasPrefix
        case hasSuffix
        case replace
        case trim

        var titleKey: String {
            switch self {
            case .substringRange: return "u03.button.substringRange"
            case .substringPrefix: return "u03.button.substringPrefix"
            case .substringSuffix: return "u03.button.substringSuffix"
            case .contains: return "u03.button.contains"
            case .hasPrefix: return "u03.button.hasPrefix"
            case .hasSuffix: return "u03.button.hasSuffix"
            case .replace: return "u03.button.replace"
            case .trim: return "u03.button.trim"
            }
        }
    }

    private struct URLRowSpec {
        let id: String
        let key: String
        let monospaced: Bool
    }

    private static let urlRowSpecs: [URLRowSpec] = [
        URLRowSpec(id: "scheme", key: "u03.row.scheme", monospaced: true),
        URLRowSpec(id: "host", key: "u03.row.host", monospaced: true),
        URLRowSpec(id: "path", key: "u03.row.path", monospaced: true),
        URLRowSpec(id: "query", key: "u03.row.query", monospaced: true),
        URLRowSpec(id: "queryParams", key: "u03.row.queryParams", monospaced: true),
        URLRowSpec(id: "urlEncode", key: "u03.row.urlEncode", monospaced: true),
        URLRowSpec(id: "urlDecode", key: "u03.row.urlDecode", monospaced: true),
        URLRowSpec(id: "urlSanitized", key: "u03.row.urlSanitized", monospaced: true),
        URLRowSpec(id: "urlAppended", key: "u03.row.urlAppended", monospaced: true),
    ]

    // MARK: - State

    private var currentStringResultRaw = ""
    private var currentURLTexts: [String: String] = [:]
    private var appendedURLText: String = InterfaceUI.placeholder
    private var urlRows: [String: JGSKeyValueRowView] = [:]

    // MARK: - Controls

    private lazy var inputField: UITextField = {
        let field = InterfaceUI.makeTextField(
            placeholder: L10n.tr("u03.placeholder.input"),
            text: U03StringURLLab.presetEnglish,
            identifier: "u03.textField.input"
        )
        field.addTarget(self, action: #selector(handleStringInputChanged), for: .editingChanged)
        return field
    }()

    private lazy var keywordField: UITextField = InterfaceUI.makeTextField(
        placeholder: L10n.tr("u03.placeholder.keyword"),
        text: L10n.tr("u03.default.keyword"),
        identifier: "u03.textField.keyword"
    )

    private lazy var replacementField: UITextField = InterfaceUI.makeTextField(
        placeholder: L10n.tr("u03.placeholder.replacement"),
        text: L10n.tr("u03.default.replacement"),
        identifier: "u03.textField.replacement"
    )

    private lazy var urlField: UITextField = {
        let field = InterfaceUI.makeTextField(
            placeholder: L10n.tr("u03.placeholder.url"),
            text: U03StringURLLab.defaultURL,
            identifier: "u03.textField.url"
        )
        field.addTarget(self, action: #selector(handleURLChanged), for: .editingChanged)
        return field
    }()

    private let stringMessageLabel = InterfaceUI.makeMessageLabel(identifier: "u03.label.stringMessage")
    private let urlMessageLabel = InterfaceUI.makeMessageLabel(identifier: "u03.label.urlMessage")

    private lazy var operationRow = InterfaceUI.makeRow(
        key: L10n.tr("u03.row.operation"),
        value: InterfaceUI.placeholder,
        valueID: "u03.value.operation"
    )

    private lazy var resultRow: JGSKeyValueRowView = InterfaceUI.makeRow(
        key: L10n.tr("u03.row.result"),
        value: InterfaceUI.placeholder,
        monospaced: true,
        valueID: "u03.value.result",
        copyID: "u03.copy.result",
        onCopy: { [weak self] in
            guard let self else { return }
            self.copyText(self.currentStringResultRaw, toastKey: "u03.toast.copied")
        }
    )

    private lazy var resultTypeRow = InterfaceUI.makeRow(
        key: L10n.tr("u03.row.resultType"),
        value: InterfaceUI.placeholder,
        valueID: "u03.value.resultType"
    )

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.keyboardDismissMode = .onDrag
        contentStack.addArrangedSubview(InterfaceHeroCardView(page: page))
        buildStringCard()
        buildURLCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("u03.footer"))
        refreshURLResults()
    }

    // MARK: - Build UI

    private func buildStringCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u03.section.string"), identifier: "u03.section.string")
        let note = InterfaceUI.makeCaption(L10n.tr("u03.note.string"), identifier: "u03.note.string")

        let inputLabel = InterfaceUI.makeFieldLabel(L10n.tr("u03.label.input"))
        let keywordLabel = InterfaceUI.makeFieldLabel(L10n.tr("u03.label.keyword"))
        let replacementLabel = InterfaceUI.makeFieldLabel(L10n.tr("u03.label.replacement"))

        let preset1 = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.english"),
            identifier: "u03.button.preset1"
        ) { [weak self] in self?.applyStringPreset(U03StringURLLab.presetEnglish) }
        let preset2 = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.chinese"),
            identifier: "u03.button.preset2"
        ) { [weak self] in self?.applyStringPreset(U03StringURLLab.presetChinese) }
        let preset3 = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.whitespace"),
            identifier: "u03.button.preset3"
        ) { [weak self] in self?.applyStringPreset(U03StringURLLab.presetWhitespace) }
        let presetRow = InterfaceChipRow(chips: [preset1, preset2, preset3])

        let operations: [(StringOperation, String)] = [
            (.substringRange, "u03.button.substringRange"),
            (.substringPrefix, "u03.button.substringPrefix"),
            (.substringSuffix, "u03.button.substringSuffix"),
            (.contains, "u03.button.contains"),
            (.hasPrefix, "u03.button.hasPrefix"),
            (.hasSuffix, "u03.button.hasSuffix"),
            (.replace, "u03.button.replace"),
            (.trim, "u03.button.trim"),
        ]
        var operationButtons: [UIButton] = []
        for (operation, identifier) in operations {
            let button = JGSSecondaryButton(title: L10n.tr(operation.titleKey))
            button.accessibilityIdentifier = identifier
            button.addAction(UIAction { [weak self] _ in
                self?.handleStringOperation(operation)
            }, for: .touchUpInside)
            operationButtons.append(button)
        }
        let operationRows: [UIView] = stride(from: 0, to: operationButtons.count, by: 2).map { index in
            let slice = Array(operationButtons[index..<min(index + 2, operationButtons.count)])
            return InterfaceUI.makeButtonRow(slice)
        }

        let resultLabel = InterfaceUI.makeFieldLabel(L10n.tr("u03.label.result"))

        addCard(spacing: 10, views: [
            heading,
            note,
            inputLabel,
            inputField,
            keywordLabel,
            keywordField,
            replacementLabel,
            replacementField,
            presetRow,
            resultLabel,
            stringMessageLabel,
        ] + operationRows + [
            operationRow,
            resultRow,
            resultTypeRow,
        ]).accessibilityIdentifier = "u03.card.string"
    }

    private func buildURLCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u03.section.url"), identifier: "u03.section.url")
        let note = InterfaceUI.makeCaption(L10n.tr("u03.note.url"), identifier: "u03.note.url")
        let inputLabel = InterfaceUI.makeFieldLabel(L10n.tr("u03.label.url"))

        let standardChip = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.urlStandard"),
            identifier: "u03.button.urlPresetStandard"
        ) { [weak self] in self?.applyURLPreset(U03StringURLLab.defaultURL) }
        let chineseChip = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.urlChinese"),
            identifier: "u03.button.urlPresetChinese"
        ) { [weak self] in self?.applyURLPreset(U03StringURLLab.chineseURL) }
        let invalidChip = InterfaceUI.makeChip(
            title: L10n.tr("u03.preset.urlInvalid"),
            identifier: "u03.button.urlPresetInvalid"
        ) { [weak self] in self?.applyURLPreset(U03StringURLLab.invalidURL) }
        let presetRow = InterfaceChipRow(chips: [standardChip, chineseChip, invalidChip])

        let parseButton = JGSPrimaryButton(title: L10n.tr("u03.button.parseURL"), symbolName: "magnifyingglass")
        parseButton.accessibilityIdentifier = "u03.button.parseURL"
        parseButton.addTarget(self, action: #selector(handleParseURL), for: .touchUpInside)

        let appendButton = JGSSecondaryButton(title: L10n.tr("u03.button.appendQuery"), symbolName: "plus.circle")
        appendButton.accessibilityIdentifier = "u03.button.appendQuery"
        appendButton.addTarget(self, action: #selector(handleAppendQuery), for: .touchUpInside)

        let rowsStack = UIStackView()
        rowsStack.translatesAutoresizingMaskIntoConstraints = false
        rowsStack.axis = .vertical
        rowsStack.spacing = 6
        rowsStack.alignment = .fill

        for (index, spec) in Self.urlRowSpecs.enumerated() {
            let isAppended = spec.id == "urlAppended"
            let row = InterfaceUI.makeRow(
                key: L10n.tr(spec.key),
                value: InterfaceUI.placeholder,
                monospaced: spec.monospaced,
                valueID: "u03.value.\(spec.id)",
                copyID: isAppended ? "u03.copy.urlAppended" : nil,
                onCopy: isAppended ? { [weak self] in
                    guard let self else { return }
                    self.copyText(self.currentURLTexts[spec.id] ?? InterfaceUI.placeholder, toastKey: "u03.toast.copiedURL")
                } : nil
            )
            urlRows[spec.id] = row
            rowsStack.addArrangedSubview(row)
            if index < Self.urlRowSpecs.count - 1 {
                let separator = UIView()
                separator.translatesAutoresizingMaskIntoConstraints = false
                separator.backgroundColor = JGSTheme.separator
                separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                rowsStack.addArrangedSubview(separator)
            }
        }

        addCard(spacing: 10, views: [
            heading,
            note,
            inputLabel,
            urlField,
            presetRow,
            InterfaceUI.makeButtonRow([parseButton, appendButton]),
            urlMessageLabel,
            rowsStack,
        ]).accessibilityIdentifier = "u03.card.url"
    }

    // MARK: - String Actions

    private func applyStringPreset(_ text: String) {
        inputField.text = text
        InterfaceUI.showMessage(stringMessageLabel, text: nil, isError: false)
    }

    @objc private func handleStringInputChanged() {
        InterfaceUI.showMessage(stringMessageLabel, text: nil, isError: false)
    }

    private func handleStringOperation(_ operation: StringOperation) {
        let input = inputField.text ?? ""
        let keyword = keywordField.text ?? ""
        let replacement = replacementField.text ?? ""

        let resultText: String
        let typeText: String
        switch operation {
        case .substringRange:
            resultText = U03StringURLLab.substring(input, range: 1..<5)
            typeText = "String"
        case .substringPrefix:
            resultText = U03StringURLLab.prefix(input, length: 4)
            typeText = "String"
        case .substringSuffix:
            resultText = U03StringURLLab.suffix(input, length: 4)
            typeText = "String"
        case .contains:
            resultText = String(input.contains(keyword))
            typeText = "Bool"
        case .hasPrefix:
            resultText = String(input.hasPrefix(keyword))
            typeText = "Bool"
        case .hasSuffix:
            resultText = String(input.hasSuffix(keyword))
            typeText = "Bool"
        case .replace:
            guard !keyword.isEmpty else {
                InterfaceUI.showMessage(stringMessageLabel, text: L10n.tr("u03.error.keywordEmpty"), isError: true)
                return
            }
            resultText = input.replacingOccurrences(of: keyword, with: replacement)
            typeText = "String"
        case .trim:
            resultText = U03StringURLLab.trim(input)
            typeText = "String"
        }

        InterfaceUI.showMessage(stringMessageLabel, text: nil, isError: false)
        currentStringResultRaw = resultText
        operationRow.updateValue(L10n.tr(operation.titleKey))
        let displayText = resultText.isEmpty ? L10n.tr("u03.value.emptyString") : resultText
        resultRow.updateValue(displayText)
        resultTypeRow.updateValue(typeText)
    }

    // MARK: - URL Actions

    private func applyURLPreset(_ text: String) {
        urlField.text = text
        refreshURLResults()
    }

    @objc private func handleURLChanged() {
        refreshURLResults()
    }

    @objc private func handleParseURL() {
        refreshURLResults()
    }

    @objc private func handleAppendQuery() {
        let raw = urlField.text ?? ""
        let analysis = U03StringURLLab.analyzeURL(raw)
        guard let info = analysis.info else {
            appendedURLText = InterfaceUI.placeholder
            refreshURLResults(preserveAppended: true)
            return
        }
        let appended = U03StringURLLab.appendingQuery(to: info.input, params: U03StringURLLab.demoAppendParams)
        appendedURLText = appended ?? InterfaceUI.placeholder
        refreshURLResults(preserveAppended: true)
        if appended != nil {
            if analysis.messageKey == nil {
                InterfaceUI.showMessage(urlMessageLabel, text: L10n.tr("u03.info.appended"), isError: false)
            }
        } else {
            InterfaceUI.showMessage(urlMessageLabel, text: L10n.tr("u03.error.urlInvalid"), isError: true)
        }
    }

    private func refreshURLResults(preserveAppended: Bool = false) {
        guard isViewLoaded else { return }
        if !preserveAppended {
            appendedURLText = InterfaceUI.placeholder
        }

        let analysis = U03StringURLLab.analyzeURL(urlField.text ?? "")
        if let info = analysis.info {
            applyURLInfo(info)
        } else {
            clearURLRows()
        }

        if let messageKey = analysis.messageKey {
            InterfaceUI.showMessage(urlMessageLabel, text: L10n.tr(messageKey), isError: analysis.isError)
        } else {
            InterfaceUI.showMessage(urlMessageLabel, text: nil, isError: false)
        }
    }

    private func applyURLInfo(_ info: U03StringURLLab.URLInfo) {
        let values: [String: String] = [
            "scheme": valueOrPlaceholder(info.scheme),
            "host": valueOrPlaceholder(info.host),
            "path": valueOrPlaceholder(info.path),
            "query": valueOrPlaceholder(info.query),
            "queryParams": valueOrPlaceholder(U03StringURLLab.queryParamsText(info.queryParams)),
            "urlEncode": valueOrPlaceholder(info.encoded),
            "urlDecode": valueOrPlaceholder(info.decoded),
            "urlSanitized": valueOrPlaceholder(info.sanitized),
            "urlAppended": valueOrPlaceholder(appendedURLText),
        ]
        for spec in Self.urlRowSpecs {
            let text = values[spec.id] ?? InterfaceUI.placeholder
            currentURLTexts[spec.id] = text
            urlRows[spec.id]?.updateValue(text)
        }
    }

    private func clearURLRows() {
        for spec in Self.urlRowSpecs {
            let text = spec.id == "urlAppended" ? valueOrPlaceholder(appendedURLText) : InterfaceUI.placeholder
            currentURLTexts[spec.id] = text
            urlRows[spec.id]?.updateValue(text)
        }
    }

    private func valueOrPlaceholder(_ value: String?) -> String {
        guard let value, !value.isEmpty else { return InterfaceUI.placeholder }
        return value
    }

    // MARK: - Helpers

    private func copyText(_ text: String, toastKey: String) {
        UIPasteboard.general.string = text
        JGSToast.show(
            withMessage: L10n.tr(toastKey),
            in: nil,
            position: .center,
            completion: nil
        )
    }
}
