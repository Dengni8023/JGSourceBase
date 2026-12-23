//
//  S04SecurityKeyboardViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:36.
//  Modified by 梅继高 on 2026/12/17 00:36.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：S04 安全键盘页，演示自定义安全键盘输入与校验。
//

import UIKit
import JGSourceBase

/// S04 安全键盘（PRD §5.3 S04）.
final class S04SecurityKeyboardViewController: JGSBasePageViewController {

    private enum KeyboardKind: Int {
        case general = 0
        case number = 1
        case idCard = 2
    }

    // MARK: - Controls

    private lazy var demoInputView = SecurityTextAreaView(
        title: L10n.tr("s04.field.demoInput"),
        text: "",
        placeholder: L10n.tr("s04.placeholder.demoInput"),
        identifier: "s04.textView.input",
        minHeight: 96,
        mono: false
    )

    private let clearButton = JGSSecondaryButton(title: L10n.tr("s04.button.clear"), symbolName: "xmark.circle")
    private let rebuildButton = JGSPrimaryButton(title: L10n.tr("s04.button.rebuildKeyboard"), symbolName: "keyboard")

    private lazy var keyboardKindView = SecuritySegmentedView(
        title: L10n.tr("s04.label.keyboardType"),
        items: [L10n.tr("s04.kind.general"), L10n.tr("s04.kind.number"), L10n.tr("s04.kind.idCard")],
        selectedIndex: 0,
        identifier: "s04.segmented.keyboardType"
    )

    private lazy var charByCharSwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.charByChar"),
        detail: L10n.tr("s04.switch.charByChar.detail"),
        isOn: false,
        identifier: "s04.switch.charByChar"
    )

    private lazy var cipherDisplaySwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.cipherDisplay"),
        detail: L10n.tr("s04.switch.cipherDisplay.detail"),
        isOn: true,
        identifier: "s04.switch.cipherDisplay"
    )

    private lazy var randomPadSwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.randomPad"),
        detail: L10n.tr("s04.switch.randomPad.detail"),
        isOn: false,
        identifier: "s04.switch.randomPad"
    )

    private lazy var randomNumPadSwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.randomNumPad"),
        detail: L10n.tr("s04.switch.randomNumPad.detail"),
        isOn: true,
        identifier: "s04.switch.randomNumPad"
    )

    private lazy var fullAngleSwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.fullAngle"),
        detail: L10n.tr("s04.switch.fullAngle.detail"),
        isOn: false,
        identifier: "s04.switch.fullAngle"
    )

    private lazy var highlightSwitch = SecuritySwitchView(
        title: L10n.tr("s04.switch.highlight"),
        detail: L10n.tr("s04.switch.highlight.detail"),
        isOn: true,
        identifier: "s04.switch.highlight"
    )

    private var preferredCharByChar = false
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var copyValues: [String: String] = [:]
    private var keyboard: JGSSecurityKeyboard?
    private weak var demoTextView: UITextView?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(SecurityHeroCardView(page: page))
        buildDemoCard()
        buildConfigCard()
        buildInteractionCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("s04.footer"))

        bindEvents()
        observeInputChanges()
        configureTextViewForSecurityKeyboard()
        rebuildKeyboard(showToast: false)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
        demoTextView?.inputView = nil
        demoTextView?.inputAccessoryView = nil
        keyboard = nil
    }

    // MARK: - Build

    private func buildDemoCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s04.card.demo"), id: "s04.card.demo")
        let note = SecurityUI.caption(L10n.tr("s04.note.demo"), id: "s04.label.demoNote")

        clearButton.accessibilityIdentifier = "s04.button.clear"
        clearButton.addTarget(self, action: #selector(handleClear), for: .touchUpInside)

        let charRow = makeReadOnlyRow(id: "s04.value.charCount", key: L10n.tr("s04.field.charCount"))
        let byteRow = makeReadOnlyRow(id: "s04.value.byteLength", key: L10n.tr("s04.field.byteLength"))
        let cipherRow = makeReadOnlyRow(id: "s04.value.cipherLength", key: L10n.tr("s04.field.cipherLength"))
        let modeRow = makeReadOnlyRow(id: "s04.value.storageMode", key: L10n.tr("s04.field.storageMode"), mono: false)
        let keyboardTypeRow = makeReadOnlyRow(id: "s04.value.keyboardType", key: L10n.tr("s04.field.keyboardType"), mono: false)
        let summaryRow = makeReadOnlyRow(id: "s04.value.keyboardSummary", key: L10n.tr("s04.field.keyboardSummary"), mono: false)

        addCard(spacing: 12, views: [
            heading,
            note,
            demoInputView,
            clearButton,
            charRow,
            byteRow,
            cipherRow,
            modeRow,
            keyboardTypeRow,
            summaryRow,
        ])
    }

    private func buildConfigCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s04.card.config"), id: "s04.card.config")
        let kindNote = SecurityUI.caption(L10n.tr("s04.note.keyboardType"), id: "s04.label.keyboardTypeNote")
        let switchNote = SecurityUI.caption(L10n.tr("s04.note.switches"), id: "s04.label.switchNote")

        rebuildButton.accessibilityIdentifier = "s04.button.rebuildKeyboard"
        rebuildButton.addTarget(self, action: #selector(handleRebuildButton), for: .touchUpInside)

        addCard(spacing: 10, views: [
            heading,
            keyboardKindView,
            kindNote,
            SecurityUI.separator(),
            cipherDisplaySwitch,
            charByCharSwitch,
            randomPadSwitch,
            randomNumPadSwitch,
            fullAngleSwitch,
            highlightSwitch,
            switchNote,
            rebuildButton,
        ])
    }

    private func buildInteractionCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s04.card.interaction"), id: "s04.card.interaction")
        let body = SecurityUI.body(L10n.tr("s04.note.interaction"), id: "s04.label.interaction")
        addCard(spacing: 10, views: [heading, body])
    }

    private func makeReadOnlyRow(id: String, key: String, mono: Bool = true) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: SecurityFormat.placeholder, monospaced: mono)
        row.valueAccessibilityIdentifier = id
        rows[id] = row
        return row
    }

    private func setRowValue(_ value: String, for id: String) {
        copyValues[id] = value
        rows[id]?.updateValue(value)
    }

    // MARK: - Setup

    private func configureTextViewForSecurityKeyboard() {
        let textView = demoInputView.textView
        demoTextView = textView
        textView.isSecureTextEntry = cipherDisplaySwitch.isOn
        applyCipherDisplayState()
        textView.inputAccessoryView = nil
        textView.inputAssistantItem.leadingBarButtonGroups = []
        textView.inputAssistantItem.trailingBarButtonGroups = []
        textView.autocorrectionType = .no
        textView.spellCheckingType = .no
        textView.autocapitalizationType = .none
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
    }

    private func observeInputChanges() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleTextDidChange),
            name: UITextView.textDidChangeNotification,
            object: demoInputView.textView
        )
    }

    private func bindEvents() {
        keyboardKindView.onChange = { [weak self] _ in
            self?.rebuildKeyboard(showToast: false)
        }
        cipherDisplaySwitch.onChange = { [weak self] _ in
            self?.handleCipherDisplayChange()
        }
        charByCharSwitch.onChange = { [weak self] _ in
            guard let self else { return }
            self.preferredCharByChar = self.charByCharSwitch.isOn
            self.rebuildKeyboard(showToast: false)
        }
        randomPadSwitch.onChange = { [weak self] _ in
            self?.rebuildKeyboard(showToast: false)
        }
        randomNumPadSwitch.onChange = { [weak self] _ in
            self?.rebuildKeyboard(showToast: false)
        }
        fullAngleSwitch.onChange = { [weak self] _ in
            self?.rebuildKeyboard(showToast: false)
        }
        highlightSwitch.onChange = { [weak self] _ in
            self?.rebuildKeyboard(showToast: false)
        }
    }

    // MARK: - Keyboard

    private func currentKind() -> KeyboardKind {
        KeyboardKind(rawValue: keyboardKindView.selectedIndex) ?? .general
    }

    private func applyCipherDisplayState() {
        if cipherDisplaySwitch.isOn {
            charByCharSwitch.isOn = preferredCharByChar
            charByCharSwitch.isEnabled = true
        } else {
            if charByCharSwitch.isEnabled {
                preferredCharByChar = charByCharSwitch.isOn
            }
            charByCharSwitch.isOn = false
            charByCharSwitch.isEnabled = false
        }
    }

    private func handleCipherDisplayChange() {
        let isCipher = cipherDisplaySwitch.isOn
        applyCipherDisplayState()
        // 逐字符加密仅在密文展示时生效；明文展示时按系统键盘明文效果呈现
        rebuildKeyboard(showToast: false)
        demoInputView.textView.isSecureTextEntry = isCipher
        demoInputView.refreshPlaceholder()
        updateInputMetrics()
    }

    private func rebuildKeyboard(showToast: Bool) {
        let textView = demoInputView.textView
        let title = L10n.tr("s04.keyboard.title")
        let kind = currentKind()
        let newCharByChar = cipherDisplaySwitch.isOn && charByCharSwitch.isOn
        // 重建键盘过程中系统可能重置输入框内容，重建后按新加密配置重新写入原始内容
        let origin = textView.jg_securityOriginText ?? ""

        let newKeyboard: JGSSecurityKeyboard
        switch kind {
        case .general:
            newKeyboard = JGSSecurityKeyboard(textInput: textView, title: title)
        case .number:
            newKeyboard = JGSSecurityKeyboard.number(with: textView, title: title)
        case .idCard:
            newKeyboard = JGSSecurityKeyboard.idCardKeyboard(with: textView, title: title)
        }

        newKeyboard.aesEncryptInputCharByChar = newCharByChar
        newKeyboard.randomPad = randomPadSwitch.isOn
        newKeyboard.randomNumPad = randomNumPadSwitch.isOn
        newKeyboard.enableFullAngle = fullAngleSwitch.isOn
        newKeyboard.enableHighlightedWhenTap = highlightSwitch.isOn

        textView.inputAccessoryView = nil
        textView.inputAssistantItem.leadingBarButtonGroups = []
        textView.inputAssistantItem.trailingBarButtonGroups = []
        textView.inputView = newKeyboard
        keyboard = newKeyboard

        textView.jg_securityOriginText = origin
        textView.text = origin
        demoInputView.refreshPlaceholder()
        if textView.isFirstResponder {
            textView.reloadInputViews()
        }

        updateKeyboardSummary(kind: kind, keyboard: newKeyboard)
        updateInputMetrics()

        if showToast {
            JGSToast.show(withMessage: L10n.tr("s04.toast.rebuilt"))
        }
    }

    private func updateKeyboardSummary(kind: KeyboardKind, keyboard: JGSSecurityKeyboard) {
        let kindKey: String
        switch kind {
        case .general:
            kindKey = "s04.kind.general"
        case .number:
            kindKey = "s04.kind.number"
        case .idCard:
            kindKey = "s04.kind.idCard"
        }

        let parts: [String] = [
            L10n.tr(kindKey),
            L10n.tr(keyboard.aesEncryptInputCharByChar ? "s04.summary.charByChar" : "s04.summary.whole"),
            L10n.tr(keyboard.randomPad ? "s04.summary.randomPadOn" : "s04.summary.randomPadOff"),
            L10n.tr(keyboard.randomNumPad ? "s04.summary.randomNumPadOn" : "s04.summary.randomNumPadOff"),
            L10n.tr(keyboard.enableFullAngle ? "s04.summary.fullAngleOn" : "s04.summary.fullAngleOff"),
            L10n.tr(keyboard.enableHighlightedWhenTap ? "s04.summary.highlightOn" : "s04.summary.highlightOff"),
        ]
        setRowValue(L10n.tr(kindKey), for: "s04.value.keyboardType")
        setRowValue(parts.joined(separator: " · "), for: "s04.value.keyboardSummary")
    }

    private func updateInputMetrics() {
        let text = demoInputView.textView.text ?? ""
        let charCount = text.count
        let byteCount = text.utf8.count
        let charByChar = cipherDisplaySwitch.isOn && (keyboard?.aesEncryptInputCharByChar ?? charByCharSwitch.isOn)
        let units: Int
        if charCount == 0 {
            units = 0
        } else {
            units = charByChar ? charCount : 1
        }

        setRowValue(L10n.tr("s04.value.characters", [String(charCount)]), for: "s04.value.charCount")
        setRowValue(L10n.tr("s04.value.bytes", [String(byteCount)]), for: "s04.value.byteLength")
        setRowValue(L10n.tr("s04.value.cipherUnits", [String(units)]), for: "s04.value.cipherLength")
        setRowValue(
            L10n.tr(charByChar ? "s04.mode.charByChar" : "s04.mode.whole"),
            for: "s04.value.storageMode"
        )
    }

    // MARK: - Actions

    @objc private func handleTextDidChange() {
        updateInputMetrics()
    }

    @objc private func handleRebuildButton() {
        rebuildKeyboard(showToast: true)
    }

    @objc private func handleClear() {
        demoInputView.textView.text = ""
        demoInputView.refreshPlaceholder()
        updateInputMetrics()
        JGSToast.show(withMessage: L10n.tr("s04.toast.cleared"))
    }
}
