//
//  S02RSALabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:34.
//  Modified by 梅继高 on 2026/12/17 00:34.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：S02 RSA 加解密与签名页，演示非对称加解密与签名验签。
//

import UIKit
import JGSourceBase

/// S02 RSA 加解密与签名（PRD §5.3 S02）.
final class S02RSALabViewController: JGSBasePageViewController {

    // MARK: - Controls

    private lazy var keySourceView = SecuritySegmentedView(
        title: L10n.tr("s02.label.keySource"),
        items: [L10n.tr("s02.keySource.demo"), L10n.tr("s02.keySource.custom")],
        selectedIndex: 0,
        identifier: "s02.segmented.keySource"
    )

    private lazy var customPublicKeyView = SecurityTextAreaView(
        title: L10n.tr("s02.field.publicKey"),
        text: "",
        placeholder: L10n.tr("s02.placeholder.publicKey"),
        identifier: "s02.textView.publicKey",
        minHeight: 84,
        mono: true
    )

    private lazy var customPrivateKeyView = SecurityTextAreaView(
        title: L10n.tr("s02.field.privateKey"),
        text: "",
        placeholder: L10n.tr("s02.placeholder.privateKey"),
        identifier: "s02.textView.privateKey",
        minHeight: 84,
        mono: true
    )

    private lazy var customKeyStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [customPublicKeyView, customPrivateKeyView])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .fill
        stack.isHidden = true
        return stack
    }()

    private lazy var plaintextField = SecurityInputFieldView(
        title: L10n.tr("s02.field.plaintext"),
        text: L10n.tr("s02.default.plaintext"),
        placeholder: L10n.tr("s02.placeholder.plaintext"),
        identifier: "s02.textField.plaintext",
        hint: nil
    )

    private lazy var cipherField = SecurityInputFieldView(
        title: L10n.tr("s02.field.ciphertext"),
        text: "",
        placeholder: L10n.tr("s02.placeholder.ciphertext"),
        identifier: "s02.textField.ciphertext",
        mono: true,
        hint: L10n.tr("s02.hint.ciphertext")
    )

    private lazy var signTextArea = SecurityTextAreaView(
        title: L10n.tr("s02.field.signText"),
        text: L10n.tr("s02.default.signText"),
        placeholder: L10n.tr("s02.placeholder.signText"),
        identifier: "s02.textField.signText",
        minHeight: 64,
        mono: false
    )

    private lazy var signatureField = SecurityInputFieldView(
        title: L10n.tr("s02.field.signature"),
        text: "",
        placeholder: L10n.tr("s02.placeholder.signature"),
        identifier: "s02.textField.signature",
        mono: true,
        hint: L10n.tr("s02.hint.signature")
    )

    private lazy var digestView = SecuritySegmentedView(
        title: L10n.tr("s02.label.digest"),
        items: [L10n.tr("s02.digest.raw"), L10n.tr("s02.digest.sha256"), L10n.tr("s02.digest.md5")],
        selectedIndex: 1,
        identifier: "s02.segmented.digest"
    )

    private lazy var algorithmView = SecuritySegmentedView(
        title: L10n.tr("s02.label.algorithm"),
        items: [L10n.tr("s02.alg.sha256"), L10n.tr("s02.alg.sha384"), L10n.tr("s02.alg.sha512"), L10n.tr("s02.alg.sha1")],
        selectedIndex: 0,
        identifier: "s02.segmented.algorithm"
    )

    private let encryptButton = JGSPrimaryButton(title: L10n.tr("s02.button.encrypt"), symbolName: "lock.fill")
    private let decryptButton = JGSSecondaryButton(title: L10n.tr("s02.button.decrypt"), symbolName: "lock.open.fill")
    private let signButton = JGSPrimaryButton(title: L10n.tr("s02.button.sign"), symbolName: "signature")
    private let verifyButton = JGSSecondaryButton(title: L10n.tr("s02.button.verify"), symbolName: "checkmark.seal")
    private let verifyTamperedButton = JGSSecondaryButton(title: L10n.tr("s02.button.verifyTampered"), symbolName: "exclamationmark.triangle")

    private let encryptBadge = SecurityUI.makeBadge(id: "s02.badge.encryptRoundTrip", style: .neutral, text: L10n.tr("s02.badge.notChecked"))
    private let verifyBadge = SecurityUI.makeBadge(id: "s02.badge.verify", style: .neutral, text: L10n.tr("s02.badge.notChecked"))
    private let tamperBadge = SecurityUI.makeBadge(id: "s02.badge.tamper", style: .neutral, text: L10n.tr("s02.badge.notChecked"))

    private let encryptMessageLabel = SecurityUI.secondary(L10n.tr("s02.msg.ready"), id: "s02.label.encryptMessage")
    private let signMessageLabel = SecurityUI.secondary(L10n.tr("s02.msg.ready"), id: "s02.label.signMessage")
    private let verifyDetailLabel = SecurityUI.secondary("", id: "s02.value.verifyDetail")
    private let tamperDetailLabel = SecurityUI.secondary("", id: "s02.value.tamperDetail")

    private var rows: [String: JGSKeyValueRowView] = [:]
    private var copyValues: [String: String] = [:]

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(SecurityHeroCardView(page: page))
        buildKeyCard()
        buildEncryptCard()
        buildSignCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("s02.footer"))

        bindEvents()
        updateKeySourceUI()
        updatePlainSizeHint()
    }

    // MARK: - Build

    private func buildKeyCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s02.card.keys"), id: "s02.card.keys")
        let warning = SecurityUI.warning(L10n.tr("s02.warning.demoKey"), id: "s02.label.demoWarning")
        let strengthRow = JGSKeyValueRowView(
            key: L10n.tr("s02.field.keyStrength"),
            value: L10n.tr("s02.value.rsa2048"),
            monospaced: true
        )
        strengthRow.valueAccessibilityIdentifier = "s02.value.keyStrength"

        let fingerprintRow = makeValueRow(id: "s02.value.publicKeyFingerprint", key: L10n.tr("s02.field.fingerprint"), mono: true)
        let note = SecurityUI.caption(L10n.tr("s02.note.demoKeyOrigin"), id: "s02.label.demoKeyNote")

        addCard(spacing: 12, views: [
            heading,
            warning,
            keySourceView,
            customKeyStack,
            strengthRow,
            fingerprintRow,
            note,
        ])
    }

    private func buildEncryptCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s02.card.encrypt"), id: "s02.card.encrypt")
        let limit = SecurityUI.caption(L10n.tr("s02.note.plainLimit", [String(SecurityDemoKeys.rsaMaxPlaintextBytes)]), id: "s02.label.limit")

        encryptButton.accessibilityIdentifier = "s02.button.encrypt"
        encryptButton.addTarget(self, action: #selector(handleEncrypt), for: .touchUpInside)
        decryptButton.accessibilityIdentifier = "s02.button.decrypt"
        decryptButton.addTarget(self, action: #selector(handleDecrypt), for: .touchUpInside)

        let cipherRow = makeValueRow(id: "s02.value.ciphertext", key: L10n.tr("s02.field.ciphertext"), mono: true)
        let cipherHexRow = makeValueRow(id: "s02.value.ciphertextHex", key: L10n.tr("s02.field.ciphertextHex"), mono: true)
        let decryptedRow = makeValueRow(id: "s02.value.decrypted", key: L10n.tr("s02.field.decrypted"), mono: false)
        let elapsedRow = makeValueRow(id: "s02.value.encryptElapsed", key: L10n.tr("s02.field.elapsed"), mono: true)
        let badgeRow = SecurityUI.badgeRow(title: L10n.tr("s02.badge.roundTripTitle"), badge: encryptBadge)

        addCard(spacing: 12, views: [
            heading,
            limit,
            plaintextField,
            SecurityUI.buttonRow([encryptButton, decryptButton]),
            cipherField,
            badgeRow,
            cipherRow,
            cipherHexRow,
            decryptedRow,
            elapsedRow,
            encryptMessageLabel,
        ])
    }

    private func buildSignCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s02.card.sign"), id: "s02.card.sign")
        let digestNote = SecurityUI.caption(L10n.tr("s02.note.digest"), id: "s02.label.digestNote")

        signButton.accessibilityIdentifier = "s02.button.sign"
        signButton.addTarget(self, action: #selector(handleSign), for: .touchUpInside)
        verifyButton.accessibilityIdentifier = "s02.button.verify"
        verifyButton.addTarget(self, action: #selector(handleVerify), for: .touchUpInside)
        verifyTamperedButton.accessibilityIdentifier = "s02.button.verifyTampered"
        verifyTamperedButton.addTarget(self, action: #selector(handleVerifyTampered), for: .touchUpInside)

        let signatureRow = makeValueRow(id: "s02.value.signature", key: L10n.tr("s02.field.signature"), mono: true)
        let signatureHexRow = makeValueRow(id: "s02.value.signatureHex", key: L10n.tr("s02.field.signatureHex"), mono: true)
        let verifyBadgeRow = SecurityUI.badgeRow(title: L10n.tr("s02.badge.verifyTitle"), badge: verifyBadge)
        let tamperBadgeRow = SecurityUI.badgeRow(title: L10n.tr("s02.badge.tamperTitle"), badge: tamperBadge)

        addCard(spacing: 12, views: [
            heading,
            signTextArea,
            digestView,
            algorithmView,
            digestNote,
            SecurityUI.buttonRow([signButton, verifyButton]),
            verifyTamperedButton,
            signatureField,
            verifyBadgeRow,
            verifyDetailLabel,
            tamperBadgeRow,
            tamperDetailLabel,
            signatureRow,
            signatureHexRow,
            signMessageLabel,
        ])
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
        keySourceView.onChange = { [weak self] _ in
            self?.updateKeySourceUI()
        }
        plaintextField.onTextChange = { [weak self] _ in
            self?.updatePlainSizeHint()
        }
        customPublicKeyView.onTextChange = { [weak self] _ in
            self?.updateKeySourceUI(refreshMessage: false)
        }
        digestView.onChange = { [weak self] index in
            self?.handleDigestChange(index: index)
        }
    }

    // MARK: - State Helpers

    private var usingDemoKeys: Bool { keySourceView.selectedIndex == 0 }

    private var activePublicKey: String {
        if usingDemoKeys { return SecurityDemoKeys.rsaPublicKeyPEM }
        return customPublicKeyView.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var activePrivateKey: String {
        if usingDemoKeys { return SecurityDemoKeys.rsaPrivateKeyPEM }
        return customPrivateKeyView.text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var activeDigest: JGSRSASignatureDigest {
        switch digestView.selectedIndex {
        case 0:
            return .raw
        case 2:
            // Raw value 2 is the deprecated `JGSRSASignatureDigestMD5`; constructed via rawValue to keep build warning-free.
            return JGSRSASignatureDigest(rawValue: 2) ?? .raw
        default:
            return .SHA256
        }
    }

    private var activeAlgorithm: SecKeyAlgorithm {
        switch algorithmView.selectedIndex {
        case 1:
            return .rsaSignatureMessagePKCS1v15SHA384
        case 2:
            return .rsaSignatureMessagePKCS1v15SHA512
        case 3:
            return .rsaSignatureMessagePKCS1v15SHA1
        default:
            return .rsaSignatureMessagePKCS1v15SHA256
        }
    }

    private func updateKeySourceUI(refreshMessage: Bool = true) {
        let isCustom = !usingDemoKeys
        customKeyStack.isHidden = !isCustom
        let publicKey = activePublicKey
        let fingerprint: String
        if publicKey.isEmpty {
            fingerprint = SecurityFormat.placeholder
        } else {
            fingerprint = Data(publicKey.utf8).jg_sha256
        }
        setValue(fingerprint, for: "s02.value.publicKeyFingerprint")
        if refreshMessage {
            setEncryptMessage(L10n.tr("s02.msg.ready"), color: JGSTheme.textSecondary)
            setSignMessage(L10n.tr("s02.msg.ready"), color: JGSTheme.textSecondary)
        }
    }

    private func updatePlainSizeHint() {
        let bytes = plaintextField.text.utf8.count
        let maxBytes = SecurityDemoKeys.rsaMaxPlaintextBytes
        if bytes > maxBytes {
            plaintextField.setHint(
                L10n.tr("s02.hint.plainTooLong", [String(bytes), String(maxBytes)]),
                color: JGSTheme.stateFail
            )
        } else {
            plaintextField.setHint(
                L10n.tr("s02.hint.plainSize", [String(bytes), String(maxBytes)]),
                color: JGSTheme.textTertiary
            )
        }
    }

    private func handleDigestChange(index: Int) {
        if index == 2 {
            signMessageLabel.text = L10n.tr("s02.msg.md5Weak")
            signMessageLabel.textColor = JGSTheme.statePending
        } else if signMessageLabel.text == L10n.tr("s02.msg.md5Weak") {
            signMessageLabel.text = L10n.tr("s02.msg.ready")
            signMessageLabel.textColor = JGSTheme.textSecondary
        }
    }

    private func setEncryptMessage(_ text: String, color: UIColor) {
        encryptMessageLabel.text = text
        encryptMessageLabel.textColor = color
    }

    private func setSignMessage(_ text: String, color: UIColor) {
        signMessageLabel.text = text
        signMessageLabel.textColor = color
    }

    private func setValue(_ value: String, for id: String) {
        copyValues[id] = value
        rows[id]?.updateValue(value)
    }

    private func copyValue(for id: String) {
        let value = copyValues[id] ?? ""
        guard !value.isEmpty, value != SecurityFormat.placeholder else {
            JGSToast.show(withMessage: L10n.tr("s02.toast.copyEmpty"))
            return
        }
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("s02.toast.copied"))
    }

    private func updateBadge(_ badge: JGSStatusBadgeView, ok: Bool?, passKey: String, failKey: String) {
        guard let ok else {
            badge.update(style: .neutral, text: L10n.tr("s02.badge.notChecked"))
            return
        }
        badge.update(style: ok ? .pass : .fail, text: L10n.tr(ok ? passKey : failKey))
    }

    private func hexString(fromBase64 base64: String) -> String? {
        Data(base64.trimmingCharacters(in: .whitespacesAndNewlines).utf8).jg_base64DecodeData?.jg_hex
    }

    private func failEncrypt(_ message: String) {
        setEncryptMessage(message, color: JGSTheme.stateFail)
        JGSToast.show(withMessage: message)
    }

    private func failSign(_ message: String) {
        setSignMessage(message, color: JGSTheme.stateFail)
        JGSToast.show(withMessage: message)
    }

    // MARK: - Encryption Actions

    @objc private func handleEncrypt() {
        let plaintext = plaintextField.text
        guard !plaintext.isEmpty else {
            failEncrypt(L10n.tr("s02.msg.plainEmpty"))
            return
        }
        let maxBytes = SecurityDemoKeys.rsaMaxPlaintextBytes
        let byteCount = plaintext.utf8.count
        guard byteCount <= maxBytes else {
            failEncrypt(L10n.tr("s02.msg.plainTooLong", [String(byteCount), String(maxBytes)]))
            return
        }
        let publicKey = activePublicKey
        guard !publicKey.isEmpty else {
            failEncrypt(L10n.tr("s02.msg.publicKeyEmpty"))
            return
        }

        let start = SecurityFormat.nowNanoseconds()
        let cipher = SecurityRSASupport.encrypt(plaintext, publicKey: publicKey)
        let elapsed = SecurityFormat.milliseconds(from: start)
        guard !cipher.isEmpty else {
            updateBadge(encryptBadge, ok: false, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            setValue(SecurityFormat.placeholder, for: "s02.value.ciphertext")
            setValue(SecurityFormat.placeholder, for: "s02.value.ciphertextHex")
            setValue(SecurityFormat.placeholder, for: "s02.value.decrypted")
            setValue(SecurityFormat.millisecondsText(elapsed), for: "s02.value.encryptElapsed")
            failEncrypt(L10n.tr("s02.msg.encryptFailed"))
            return
        }

        cipherField.text = cipher
        setValue(cipher, for: "s02.value.ciphertext")
        setValue(hexString(fromBase64: cipher) ?? SecurityFormat.placeholder, for: "s02.value.ciphertextHex")
        setValue(SecurityFormat.millisecondsText(elapsed), for: "s02.value.encryptElapsed")

        let privateKey = activePrivateKey
        guard !privateKey.isEmpty else {
            setValue(SecurityFormat.placeholder, for: "s02.value.decrypted")
            updateBadge(encryptBadge, ok: nil, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            setEncryptMessage(L10n.tr("s02.msg.encryptedNoPrivateKey"), color: JGSTheme.statePending)
            return
        }

        let decrypted = SecurityRSASupport.decrypt(cipher, privateKey: privateKey)
        if decrypted.isEmpty {
            setValue(L10n.tr("s02.msg.decryptFailedShort"), for: "s02.value.decrypted")
            updateBadge(encryptBadge, ok: false, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            failEncrypt(L10n.tr("s02.msg.decryptFailed"))
            return
        }

        setValue(decrypted, for: "s02.value.decrypted")
        let ok = decrypted == plaintext
        updateBadge(encryptBadge, ok: ok, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
        if ok {
            setEncryptMessage(L10n.tr("s02.msg.encryptSuccess", [String(byteCount), String(cipher.utf8.count)]), color: JGSTheme.statePass)
            JGSToast.show(withMessage: L10n.tr("s02.toast.encryptSuccess"))
        } else {
            failEncrypt(L10n.tr("s02.msg.roundTripMismatch"))
        }
    }

    @objc private func handleDecrypt() {
        let cipher = cipherField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cipher.isEmpty else {
            failEncrypt(L10n.tr("s02.msg.cipherEmpty"))
            return
        }
        let privateKey = activePrivateKey
        guard !privateKey.isEmpty else {
            failEncrypt(L10n.tr("s02.msg.privateKeyEmpty"))
            return
        }

        let start = SecurityFormat.nowNanoseconds()
        let decrypted = SecurityRSASupport.decrypt(cipher, privateKey: privateKey)
        let elapsed = SecurityFormat.milliseconds(from: start)
        setValue(SecurityFormat.millisecondsText(elapsed), for: "s02.value.encryptElapsed")
        setValue(hexString(fromBase64: cipher) ?? SecurityFormat.placeholder, for: "s02.value.ciphertextHex")

        guard !decrypted.isEmpty else {
            setValue(L10n.tr("s02.msg.decryptFailed"), for: "s02.value.decrypted")
            updateBadge(encryptBadge, ok: false, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            failEncrypt(L10n.tr("s02.msg.decryptFailed"))
            return
        }

        setValue(decrypted, for: "s02.value.decrypted")
        let plaintext = plaintextField.text
        if plaintext.isEmpty {
            updateBadge(encryptBadge, ok: nil, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            setEncryptMessage(L10n.tr("s02.msg.decryptNoCompare"), color: JGSTheme.statePending)
        } else {
            let ok = decrypted == plaintext
            updateBadge(encryptBadge, ok: ok, passKey: "s02.badge.match", failKey: "s02.badge.mismatch")
            if ok {
                setEncryptMessage(L10n.tr("s02.msg.decryptSuccess"), color: JGSTheme.statePass)
                JGSToast.show(withMessage: L10n.tr("s02.toast.decryptSuccess"))
            } else {
                failEncrypt(L10n.tr("s02.msg.decryptMismatch"))
            }
        }
    }

    // MARK: - Signature Actions

    @objc private func handleSign() {
        let text = signTextArea.text
        guard !text.isEmpty else {
            failSign(L10n.tr("s02.msg.signTextEmpty"))
            return
        }
        let privateKey = activePrivateKey
        guard !privateKey.isEmpty else {
            failSign(L10n.tr("s02.msg.privateKeyEmpty"))
            return
        }

        let start = SecurityFormat.nowNanoseconds()
        let signature = SecurityRSASupport.sign(text, privateKey: privateKey, digest: activeDigest, algorithm: activeAlgorithm)
        let elapsed = SecurityFormat.milliseconds(from: start)
        setValue(SecurityFormat.millisecondsText(elapsed), for: "s02.value.signElapsed")
        guard !signature.isEmpty else {
            setValue(SecurityFormat.placeholder, for: "s02.value.signature")
            setValue(SecurityFormat.placeholder, for: "s02.value.signatureHex")
            updateBadge(verifyBadge, ok: false, passKey: "s02.badge.verifyPass", failKey: "s02.badge.verifyFail")
            verifyDetailLabel.text = L10n.tr("s02.msg.signFailedDetail")
            failSign(L10n.tr("s02.msg.signFailed"))
            return
        }

        signatureField.text = signature
        setValue(signature, for: "s02.value.signature")
        setValue(hexString(fromBase64: signature) ?? SecurityFormat.placeholder, for: "s02.value.signatureHex")
        tamperDetailLabel.text = ""
        updateBadge(tamperBadge, ok: nil, passKey: "s02.badge.tamperPass", failKey: "s02.badge.tamperFail")

        let publicKey = activePublicKey
        guard !publicKey.isEmpty else {
            updateBadge(verifyBadge, ok: nil, passKey: "s02.badge.verifyPass", failKey: "s02.badge.verifyFail")
            verifyDetailLabel.text = L10n.tr("s02.msg.verifySkipped")
            setSignMessage(L10n.tr("s02.msg.signSuccessNoVerify"), color: JGSTheme.statePending)
            return
        }

        let verified = SecurityRSASupport.verify(
            signature: signature,
            origin: text,
            publicKey: publicKey,
            digest: activeDigest,
            algorithm: activeAlgorithm
        )
        updateBadge(verifyBadge, ok: verified, passKey: "s02.badge.verifyPass", failKey: "s02.badge.verifyFail")
        verifyDetailLabel.text = L10n.tr(verified ? "s02.msg.verifyPassDetail" : "s02.msg.verifyFailDetail")
        if verified {
            setSignMessage(L10n.tr("s02.msg.signAndVerifySuccess"), color: JGSTheme.statePass)
            JGSToast.show(withMessage: L10n.tr("s02.toast.signSuccess"))
        } else {
            failSign(L10n.tr("s02.msg.signVerifyFailed"))
        }
    }

    @objc private func handleVerify() {
        let text = signTextArea.text
        let signature = signatureField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            failSign(L10n.tr("s02.msg.signTextEmpty"))
            return
        }
        guard !signature.isEmpty else {
            failSign(L10n.tr("s02.msg.signatureEmpty"))
            return
        }
        let publicKey = activePublicKey
        guard !publicKey.isEmpty else {
            failSign(L10n.tr("s02.msg.publicKeyEmpty"))
            return
        }

        let verified = SecurityRSASupport.verify(
            signature: signature,
            origin: text,
            publicKey: publicKey,
            digest: activeDigest,
            algorithm: activeAlgorithm
        )
        updateBadge(verifyBadge, ok: verified, passKey: "s02.badge.verifyPass", failKey: "s02.badge.verifyFail")
        verifyDetailLabel.text = L10n.tr(verified ? "s02.msg.verifyPassDetail" : "s02.msg.verifyFailDetail")
        if verified {
            setSignMessage(L10n.tr("s02.msg.verifyPass"), color: JGSTheme.statePass)
            JGSToast.show(withMessage: L10n.tr("s02.toast.verifyPass"))
        } else {
            failSign(L10n.tr("s02.msg.verifyFail"))
        }
    }

    @objc private func handleVerifyTampered() {
        let text = signTextArea.text
        let signature = signatureField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            failSign(L10n.tr("s02.msg.signTextEmpty"))
            return
        }
        guard !signature.isEmpty else {
            failSign(L10n.tr("s02.msg.signatureEmpty"))
            return
        }
        let publicKey = activePublicKey
        guard !publicKey.isEmpty else {
            failSign(L10n.tr("s02.msg.publicKeyEmpty"))
            return
        }

        let digest = activeDigest
        let algorithm = activeAlgorithm
        let originalVerified = SecurityRSASupport.verify(
            signature: signature,
            origin: text,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
        let tamperedText = SecurityRSASupport.tamperedText(text)
        let textTamperedVerified = SecurityRSASupport.verify(
            signature: signature,
            origin: tamperedText,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
        let tamperedSignature = SecurityRSASupport.tamperedSignature(signature)
        let signatureTamperedVerified = SecurityRSASupport.verify(
            signature: tamperedSignature,
            origin: text,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )

        let ok = originalVerified && !textTamperedVerified && !signatureTamperedVerified
        updateBadge(tamperBadge, ok: ok, passKey: "s02.badge.tamperPass", failKey: "s02.badge.tamperFail")
        let lines = [
            L10n.tr(originalVerified ? "s02.tamper.originalPass" : "s02.tamper.originalFail"),
            L10n.tr(textTamperedVerified ? "s02.tamper.textUnexpectedPass" : "s02.tamper.textRejected"),
            L10n.tr(signatureTamperedVerified ? "s02.tamper.signatureUnexpectedPass" : "s02.tamper.signatureRejected"),
        ]
        tamperDetailLabel.text = lines.joined(separator: "\n")

        if ok {
            setSignMessage(L10n.tr("s02.msg.tamperPass"), color: JGSTheme.statePass)
            JGSToast.show(withMessage: L10n.tr("s02.toast.tamperPass"))
        } else {
            failSign(originalVerified ? L10n.tr("s02.msg.tamperFail") : L10n.tr("s02.msg.originalVerifyFailed"))
        }
    }
}
