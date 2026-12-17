//
//  S01AESLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:34.
//  Modified by 梅继高 on 2026/12/17 00:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：S01 AES 加解密页，演示 AES 文本与文件加解密。
//

import UIKit
import JGSourceBase

/// S01 AES 加解密（PRD §5.3 S01）.
final class S01AESLabViewController: JGSBasePageViewController {

    private enum Target: Int {
        case string = 0
        case data = 1
        case file = 2
    }

    private static let defaultKey128 = "JGSAESKey16Chars"
    private static let defaultKey256 = "JGSAESKey16Chars0123456789ABCDEF"
    private static let defaultIV = "1234567890123456"

    // MARK: - Controls

    private lazy var algorithmView = SecuritySegmentedView(
        title: L10n.tr("s01.label.algorithm"),
        items: ["AES-128", "AES-256"],
        selectedIndex: 0,
        identifier: "s01.segmented.algorithm"
    )

    private lazy var targetView = SecuritySegmentedView(
        title: L10n.tr("s01.label.target"),
        items: [L10n.tr("s01.target.string"), L10n.tr("s01.target.data"), L10n.tr("s01.target.file")],
        selectedIndex: 0,
        identifier: "s01.segmented.target"
    )

    private lazy var plaintextField = SecurityInputFieldView(
        title: L10n.tr("s01.field.plaintext"),
        text: L10n.tr("s01.default.plaintext"),
        placeholder: L10n.tr("s01.placeholder.plaintext"),
        identifier: "s01.textField.plaintext",
        hint: L10n.tr("s01.hint.plaintextString", [String(Self.defaultPlaintextByteCount)])
    )

    private lazy var keyField = SecurityInputFieldView(
        title: L10n.tr("s01.field.key"),
        text: Self.defaultKey128,
        placeholder: L10n.tr("s01.placeholder.key"),
        identifier: "s01.textField.key",
        mono: true,
        hint: L10n.tr("s01.hint.keyValid", ["AES-128", "16", "16"])
    )

    private lazy var ivField = SecurityInputFieldView(
        title: L10n.tr("s01.field.iv"),
        text: Self.defaultIV,
        placeholder: L10n.tr("s01.placeholder.iv"),
        identifier: "s01.textField.iv",
        mono: true,
        hint: L10n.tr("s01.hint.ivValid", ["16"])
    )

    private lazy var cipherField = SecurityInputFieldView(
        title: L10n.tr("s01.field.ciphertext"),
        text: "",
        placeholder: L10n.tr("s01.placeholder.ciphertext"),
        identifier: "s01.textField.ciphertext",
        mono: true,
        hint: L10n.tr("s01.hint.ciphertext")
    )

    private let encryptButton = JGSPrimaryButton(title: L10n.tr("s01.button.encrypt"), symbolName: "lock.fill")
    private let decryptButton = JGSSecondaryButton(title: L10n.tr("s01.button.decrypt"), symbolName: "lock.open.fill")
    private let roundTripBadge = SecurityUI.makeBadge(
        id: "s01.badge.roundTrip",
        style: .neutral,
        text: L10n.tr("s01.badge.notChecked")
    )
    private let fileCleanupBadge = SecurityUI.makeBadge(
        id: "s01.badge.fileCleanup",
        style: .neutral,
        text: L10n.tr("s01.badge.notChecked")
    )
    private let validationLabel = SecurityUI.secondary(L10n.tr("s01.msg.ready"), id: "s01.label.validation")
    private let fileStepsLabel = SecurityUI.mono(SecurityFormat.placeholder, id: "s01.value.fileSteps")
    private var fileInfoStack: UIStackView?

    private var rows: [String: JGSKeyValueRowView] = [:]
    private var copyValues: [String: String] = [:]

    private var currentVariant: SecurityAESVariant {
        SecurityAESVariant(rawValue: algorithmView.selectedIndex) ?? .aes128
    }

    private var currentTarget: Target {
        Target(rawValue: targetView.selectedIndex) ?? .string
    }

    private static var defaultPlaintextByteCount: Int {
        L10n.tr("s01.default.plaintext").utf8.count
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(SecurityHeroCardView(page: page))
        buildInputCard()
        buildOutputCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("s01.footer"))

        bindEvents()
        updateTargetModeUI()
        refreshHints()
    }

    // MARK: - Build

    private func buildInputCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s01.card.input"), id: "s01.card.input")
        let privacy = SecurityUI.caption(L10n.tr("s01.note.localOnly"), id: "s01.label.privacy")

        encryptButton.accessibilityIdentifier = "s01.button.encrypt"
        encryptButton.addTarget(self, action: #selector(handleEncrypt), for: .touchUpInside)
        decryptButton.accessibilityIdentifier = "s01.button.decrypt"
        decryptButton.addTarget(self, action: #selector(handleDecrypt), for: .touchUpInside)

        addCard(spacing: 12, views: [
            heading,
            privacy,
            algorithmView,
            targetView,
            plaintextField,
            keyField,
            ivField,
            cipherField,
            SecurityUI.buttonRow([encryptButton, decryptButton]),
            validationLabel,
        ])
    }

    private func buildOutputCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s01.card.output"), id: "s01.card.output")
        let cipherRow = makeValueRow(id: "s01.value.ciphertext", key: L10n.tr("s01.field.ciphertext"), mono: true)
        let cipherHexRow = makeValueRow(id: "s01.value.ciphertextHex", key: L10n.tr("s01.field.ciphertextHex"), mono: true)
        let decryptedRow = makeValueRow(id: "s01.value.decrypted", key: L10n.tr("s01.field.decrypted"), mono: false)
        let elapsedRow = makeValueRow(id: "s01.value.elapsed", key: L10n.tr("s01.field.elapsed"), mono: true)

        let badgeRow = SecurityUI.badgeRow(title: L10n.tr("s01.badge.roundTripTitle"), badge: roundTripBadge)

        let cleanupBadgeRow = SecurityUI.badgeRow(title: L10n.tr("s01.badge.fileCleanupTitle"), badge: fileCleanupBadge)
        let stepsTitle = SecurityUI.caption(L10n.tr("s01.file.stepsTitle"))
        let bytesTitle = SecurityUI.caption(L10n.tr("s01.file.bytesTitle"))
        let bytesLabel = SecurityUI.mono(SecurityFormat.placeholder, id: "s01.value.fileBytes")
        let fileStack = UIStackView(arrangedSubviews: [stepsTitle, fileStepsLabel, bytesTitle, bytesLabel, cleanupBadgeRow])
        fileStack.translatesAutoresizingMaskIntoConstraints = false
        fileStack.axis = .vertical
        fileStack.spacing = 6
        fileStack.alignment = .fill
        fileStack.isHidden = true
        fileInfoStack = fileStack

        addCard(spacing: 12, views: [heading, badgeRow, cipherRow, cipherHexRow, decryptedRow, elapsedRow, fileStack])
    }

    private func makeValueRow(id: String, key: String, mono: Bool) -> JGSKeyValueRowView {
        let copyID = id.replacingOccurrences(of: ".value.", with: ".copy.")
        let row = JGSKeyValueRowView(key: key, value: SecurityFormat.placeholder, monospaced: mono, onCopy: { [weak self] in
            self?.copyValue(for: id)
        })
        row.valueAccessibilityIdentifier = id
        row.copyAccessibilityIdentifier = copyID
        rows[id] = row
        copyValues[id] = SecurityFormat.placeholder
        return row
    }

    private func bindEvents() {
        algorithmView.onChange = { [weak self] _ in
            self?.handleAlgorithmChange()
        }
        targetView.onChange = { [weak self] _ in
            self?.resetOutputs()
            self?.updateTargetModeUI()
            self?.refreshHints()
        }
        plaintextField.onTextChange = { [weak self] _ in
            self?.refreshHints()
        }
        keyField.onTextChange = { [weak self] _ in
            self?.refreshHints()
        }
        ivField.onTextChange = { [weak self] _ in
            self?.refreshHints()
        }
    }

    // MARK: - Hints & Messages

    private func handleAlgorithmChange() {
        if keyField.text == Self.defaultKey128 {
            keyField.text = Self.defaultKey256
        } else if keyField.text == Self.defaultKey256 {
            keyField.text = Self.defaultKey128
        }
        refreshHints()
    }

    private func refreshHints() {
        let variant = currentVariant
        let key = keyField.text
        if SecurityAESCrypto.isValidKey(key, variant: variant) {
            keyField.setHint(
                L10n.tr("s01.hint.keyValid", [variant.displayName, String(variant.keyLength), String(key.count)]),
                color: JGSTheme.statePass
            )
        } else {
            keyField.setHint(
                L10n.tr("s01.hint.keyInvalid", [
                    variant.displayName,
                    String(variant.keyLength),
                    String(key.count),
                    String(key.utf8.count),
                ]),
                color: JGSTheme.statePending
            )
        }

        let iv = ivField.text
        if iv.isEmpty {
            ivField.setHint(L10n.tr("s01.hint.ivEmpty"), color: JGSTheme.textTertiary)
        } else if iv.count == 16 && iv.utf8.count == 16 {
            ivField.setHint(L10n.tr("s01.hint.ivValid", [String(iv.count)]), color: JGSTheme.statePass)
        } else {
            ivField.setHint(L10n.tr("s01.hint.ivInvalid", [String(iv.count), String(iv.utf8.count)]), color: JGSTheme.statePending)
        }

        let byteCount = plaintextField.text.utf8.count
        switch currentTarget {
        case .string:
            plaintextField.setHint(L10n.tr("s01.hint.plaintextString", [String(byteCount)]))
            cipherField.setHint(L10n.tr("s01.hint.ciphertext"))
        case .data:
            plaintextField.setHint(L10n.tr("s01.hint.plaintextData", [String(byteCount)]))
            cipherField.setHint(L10n.tr("s01.hint.ciphertext"))
        case .file:
            plaintextField.setHint(L10n.tr("s01.hint.plaintextFile", [String(byteCount)]))
        }
    }

    private func updateTargetModeUI() {
        let target = currentTarget
        cipherField.isHidden = target == .file
        fileInfoStack?.isHidden = target != .file
        decryptButton.isHidden = target == .file
        encryptButton.updateTitle(L10n.tr(target == .file ? "s01.button.fileRun" : "s01.button.encrypt"))
        if target == .file {
            roundTripBadge.update(style: .neutral, text: L10n.tr("s01.badge.notChecked"))
            fileCleanupBadge.update(style: .neutral, text: L10n.tr("s01.badge.notChecked"))
            fileStepsLabel.text = SecurityFormat.placeholder
            setValue(SecurityFormat.placeholder, for: "s01.value.fileBytes")
        }
        showMessage(L10n.tr("s01.msg.ready"), color: JGSTheme.textSecondary)
    }

    private func showMessage(_ text: String, color: UIColor) {
        validationLabel.text = text
        validationLabel.textColor = color
    }

    private func failValidation(_ message: String) {
        showMessage(message, color: JGSTheme.stateFail)
        JGSToast.show(withMessage: message)
    }

    private func validate(requirePlaintext: Bool, requireCiphertext: Bool) -> String? {
        let variant = currentVariant
        if !SecurityAESCrypto.isValidKey(keyField.text, variant: variant) {
            return L10n.tr("s01.msg.keyInvalid", [variant.displayName, String(variant.keyLength)])
        }
        if !SecurityAESCrypto.isValidIV(ivField.text) {
            return L10n.tr("s01.msg.ivInvalid")
        }
        if requirePlaintext && plaintextField.text.isEmpty {
            return L10n.tr("s01.msg.plainEmpty")
        }
        if requireCiphertext && cipherField.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return L10n.tr("s01.msg.cipherEmpty")
        }
        return nil
    }

    // MARK: - Output Helpers

    private func setValue(_ value: String, for id: String) {
        copyValues[id] = value
        rows[id]?.updateValue(value)
    }

    private func copyValue(for id: String) {
        let value = copyValues[id] ?? ""
        guard !value.isEmpty, value != SecurityFormat.placeholder else {
            JGSToast.show(withMessage: L10n.tr("s01.toast.copyEmpty"))
            return
        }
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("s01.toast.copied"))
    }

    private func updateRoundTripBadge(matched: Bool?, ok: Bool) {
        guard matched == true else {
            roundTripBadge.update(style: .neutral, text: L10n.tr("s01.badge.notChecked"))
            return
        }
        roundTripBadge.update(
            style: ok ? .pass : .fail,
            text: L10n.tr(ok ? "s01.badge.match" : "s01.badge.mismatch")
        )
    }

    private func resetOutputs() {
        cipherField.text = ""
        for id in ["s01.value.ciphertext", "s01.value.ciphertextHex", "s01.value.decrypted", "s01.value.elapsed"] {
            setValue(SecurityFormat.placeholder, for: id)
        }
        updateRoundTripBadge(matched: nil, ok: false)
    }

    private func hexString(fromBase64 base64: String) -> String? {
        Data(base64.trimmingCharacters(in: .whitespacesAndNewlines).utf8).jg_base64DecodeData?.jg_hex
    }

    // MARK: - Actions

    @objc private func handleEncrypt() {
        if currentTarget == .file {
            handleFileRoundTrip()
            return
        }
        if let error = validate(requirePlaintext: true, requireCiphertext: false) {
            failValidation(error)
            return
        }

        let variant = currentVariant
        let plaintext = plaintextField.text
        let key = keyField.text
        let iv = ivField.text
        let start = SecurityFormat.nowNanoseconds()

        switch currentTarget {
        case .string:
            guard let cipher = SecurityAESCrypto.encryptString(plaintext, variant: variant, key: key, iv: iv), !cipher.isEmpty else {
                failValidation(L10n.tr("s01.msg.encryptFailed"))
                return
            }
            let decrypted = SecurityAESCrypto.decryptString(cipher, variant: variant, key: key, iv: iv)
            let elapsed = SecurityFormat.milliseconds(from: start)

            cipherField.text = cipher
            setValue(cipher, for: "s01.value.ciphertext")
            setValue(hexString(fromBase64: cipher) ?? SecurityFormat.placeholder, for: "s01.value.ciphertextHex")
            setValue(decrypted ?? L10n.tr("s01.msg.decryptFailedShort"), for: "s01.value.decrypted")
            setValue(SecurityFormat.millisecondsText(elapsed), for: "s01.value.elapsed")

            let matched = decrypted != nil
            let ok = matched && decrypted == plaintext && cipher != plaintext
            updateRoundTripBadge(matched: matched, ok: ok)
            if ok {
                showMessage(L10n.tr("s01.msg.encryptSuccess"), color: JGSTheme.statePass)
                JGSToast.show(withMessage: L10n.tr("s01.toast.encryptSuccess"))
            } else {
                showMessage(L10n.tr("s01.msg.roundTripMismatch"), color: JGSTheme.stateFail)
                JGSToast.show(withMessage: L10n.tr("s01.msg.roundTripMismatch"))
            }

        case .data:
            let inputData = Data(plaintext.utf8)
            guard let cipherData = SecurityAESCrypto.encryptData(inputData, variant: variant, key: key, iv: iv), !cipherData.isEmpty else {
                failValidation(L10n.tr("s01.msg.encryptFailed"))
                return
            }
            let decryptedData = SecurityAESCrypto.decryptData(cipherData, variant: variant, key: key, iv: iv)
            let elapsed = SecurityFormat.milliseconds(from: start)

            let cipherBase64 = cipherData.jg_base64EncodeString
            cipherField.text = cipherBase64
            setValue(cipherBase64, for: "s01.value.ciphertext")
            setValue(cipherData.jg_hex, for: "s01.value.ciphertextHex")
            if let decryptedData {
                let display = String(data: decryptedData, encoding: .utf8) ?? decryptedData.jg_hex
                setValue(display, for: "s01.value.decrypted")
            } else {
                setValue(L10n.tr("s01.msg.decryptFailedShort"), for: "s01.value.decrypted")
            }
            setValue(SecurityFormat.millisecondsText(elapsed), for: "s01.value.elapsed")

            let matched = decryptedData != nil
            let ok = matched && decryptedData == inputData
            updateRoundTripBadge(matched: matched, ok: ok)
            if ok {
                showMessage(L10n.tr("s01.msg.encryptDataSuccess", [String(inputData.count), String(cipherData.count)]), color: JGSTheme.statePass)
                JGSToast.show(withMessage: L10n.tr("s01.toast.encryptSuccess"))
            } else {
                showMessage(L10n.tr("s01.msg.roundTripMismatch"), color: JGSTheme.stateFail)
                JGSToast.show(withMessage: L10n.tr("s01.msg.roundTripMismatch"))
            }

        case .file:
            break
        }
    }

    @objc private func handleDecrypt() {
        if currentTarget == .file {
            handleFileRoundTrip()
            return
        }
        if let error = validate(requirePlaintext: false, requireCiphertext: true) {
            failValidation(error)
            return
        }

        let variant = currentVariant
        let key = keyField.text
        let iv = ivField.text
        let cipher = cipherField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let plaintext = plaintextField.text
        let start = SecurityFormat.nowNanoseconds()

        switch currentTarget {
        case .string:
            let decrypted = SecurityAESCrypto.decryptString(cipher, variant: variant, key: key, iv: iv)
            let elapsed = SecurityFormat.milliseconds(from: start)
            setValue(SecurityFormat.millisecondsText(elapsed), for: "s01.value.elapsed")

            guard let decrypted else {
                setValue(L10n.tr("s01.msg.decryptFailed"), for: "s01.value.decrypted")
                updateRoundTripBadge(matched: true, ok: false)
                failValidation(L10n.tr("s01.msg.decryptFailed"))
                return
            }
            setValue(decrypted, for: "s01.value.decrypted")
            if plaintext.isEmpty {
                updateRoundTripBadge(matched: nil, ok: false)
                showMessage(L10n.tr("s01.msg.decryptNoCompare"), color: JGSTheme.statePending)
            } else {
                let ok = decrypted == plaintext
                updateRoundTripBadge(matched: true, ok: ok)
                if ok {
                    showMessage(L10n.tr("s01.msg.decryptSuccess"), color: JGSTheme.statePass)
                    JGSToast.show(withMessage: L10n.tr("s01.toast.decryptSuccess"))
                } else {
                    showMessage(L10n.tr("s01.msg.decryptMismatch"), color: JGSTheme.stateFail)
                    JGSToast.show(withMessage: L10n.tr("s01.msg.decryptMismatch"))
                }
            }

        case .data:
            guard let cipherData = Data(cipher.utf8).jg_base64DecodeData, !cipherData.isEmpty else {
                failValidation(L10n.tr("s01.msg.cipherInvalidBase64"))
                return
            }
            let decryptedData = SecurityAESCrypto.decryptData(cipherData, variant: variant, key: key, iv: iv)
            let elapsed = SecurityFormat.milliseconds(from: start)
            setValue(SecurityFormat.millisecondsText(elapsed), for: "s01.value.elapsed")
            setValue(cipherData.jg_hex, for: "s01.value.ciphertextHex")

            guard let decryptedData else {
                setValue(L10n.tr("s01.msg.decryptFailed"), for: "s01.value.decrypted")
                updateRoundTripBadge(matched: true, ok: false)
                failValidation(L10n.tr("s01.msg.decryptFailed"))
                return
            }
            let display = String(data: decryptedData, encoding: .utf8) ?? decryptedData.jg_hex
            setValue(display, for: "s01.value.decrypted")
            if plaintext.isEmpty {
                updateRoundTripBadge(matched: nil, ok: false)
                showMessage(L10n.tr("s01.msg.decryptNoCompare"), color: JGSTheme.statePending)
            } else {
                let expected = Data(plaintext.utf8)
                let ok = decryptedData == expected
                updateRoundTripBadge(matched: true, ok: ok)
                if ok {
                    showMessage(L10n.tr("s01.msg.decryptSuccess"), color: JGSTheme.statePass)
                    JGSToast.show(withMessage: L10n.tr("s01.toast.decryptSuccess"))
                } else {
                    showMessage(L10n.tr("s01.msg.decryptMismatch"), color: JGSTheme.stateFail)
                    JGSToast.show(withMessage: L10n.tr("s01.msg.decryptMismatch"))
                }
            }

        case .file:
            break
        }
    }

    private func handleFileRoundTrip() {
        if let error = validate(requirePlaintext: true, requireCiphertext: false) {
            failValidation(error)
            return
        }
        let variant = currentVariant
        let start = SecurityFormat.nowNanoseconds()
        let result = SecurityAESFileProcessor.roundTrip(
            plaintext: plaintextField.text,
            variant: variant,
            key: keyField.text,
            iv: ivField.text
        )
        let elapsed = SecurityFormat.milliseconds(from: start)

        if let base64 = result.encryptedBase64, !base64.isEmpty {
            cipherField.text = base64
            setValue(base64, for: "s01.value.ciphertext")
        } else {
            setValue(SecurityFormat.placeholder, for: "s01.value.ciphertext")
        }
        setValue(result.encryptedHex ?? SecurityFormat.placeholder, for: "s01.value.ciphertextHex")
        setValue(result.decryptedText ?? L10n.tr("s01.msg.decryptFailedShort"), for: "s01.value.decrypted")
        setValue(SecurityFormat.millisecondsText(elapsed), for: "s01.value.elapsed")

        let steps: [String] = [
            L10n.tr("s01.file.step.plain", [result.plaintextFileName, String(result.plaintextBytes)]),
            result.didEncrypt
                ? L10n.tr("s01.file.step.encrypt", [result.ciphertextFileName, String(result.ciphertextBytes)])
                : L10n.tr("s01.file.step.encryptFailed"),
            result.didDecrypt
                ? L10n.tr("s01.file.step.decrypt", [result.decryptedFileName, String(result.decryptedBytes)])
                : L10n.tr("s01.file.step.decryptFailed"),
            result.contentMatches ? L10n.tr("s01.file.step.match") : L10n.tr("s01.file.step.mismatch"),
            result.allTemporaryFilesRemoved ? L10n.tr("s01.file.step.cleaned") : L10n.tr("s01.file.step.cleanupFailed"),
        ]
        fileStepsLabel.text = steps.joined(separator: "\n")
        setValue(
            L10n.tr("s01.file.bytesValue", [String(result.plaintextBytes), String(result.ciphertextBytes), String(result.decryptedBytes)]),
            for: "s01.value.fileBytes"
        )
        fileCleanupBadge.update(
            style: result.allTemporaryFilesRemoved ? .pass : .fail,
            text: L10n.tr(result.allTemporaryFilesRemoved ? "s01.badge.cleaned" : "s01.badge.notCleaned")
        )

        let matched = result.didEncrypt && result.didDecrypt
        let ok = matched && result.contentMatches && result.allTemporaryFilesRemoved
        updateRoundTripBadge(matched: true, ok: result.contentMatches)

        if ok {
            showMessage(L10n.tr("s01.msg.fileSuccess"), color: JGSTheme.statePass)
            JGSToast.show(withMessage: L10n.tr("s01.toast.fileSuccess"))
        } else if !result.didEncrypt || !result.didDecrypt {
            failValidation(L10n.tr("s01.msg.fileFailed"))
        } else if !result.contentMatches {
            failValidation(L10n.tr("s01.msg.fileMismatch"))
        } else {
            failValidation(L10n.tr("s01.msg.fileCleanupFailed"))
        }
    }
}
