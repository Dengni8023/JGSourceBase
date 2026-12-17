//
//  S03HashBase64LabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:35.
//  Modified by 梅继高 on 2026/12/17 00:35.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：S03 Hash 与 Base64 页，演示摘要计算与 Base64 编解码。
//

import UIKit
import JGSourceBase

/// S03 Hash 与 Base64（PRD §5.3 S03）.
final class S03HashBase64LabViewController: JGSBasePageViewController {

    private enum HashSource: Int {
        case text = 0
        case file = 1
    }

    private struct HashVector {
        let plaintext: String
        let expected: String
    }

    private static let vectors: [HashVector] = [
        HashVector(plaintext: "", expected: "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"),
        HashVector(plaintext: "abc", expected: "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"),
        HashVector(
            plaintext: "The quick brown fox jumps over the lazy dog",
            expected: "d7a8fbb307d7809469ca9abcb0082e4f8d5651e46d3cdb762d02d0bf37c9e592"
        ),
    ]

    private static let sampleFileName = "jgslab_s03_sample.txt"
    private static let sampleFileContent = "JGSourceBase SHA-256 file demo\nLine 2: 0123456789abcdef\n"

    // MARK: - Controls

    private lazy var hashSourceView = SecuritySegmentedView(
        title: L10n.tr("s03.label.hashSource"),
        items: [L10n.tr("s03.source.text"), L10n.tr("s03.source.file")],
        selectedIndex: 0,
        identifier: "s03.segmented.hashSource"
    )

    private lazy var hashInputField = SecurityInputFieldView(
        title: L10n.tr("s03.field.hashInput"),
        text: "abc",
        placeholder: L10n.tr("s03.placeholder.hashInput"),
        identifier: "s03.textField.hashInput",
        hint: L10n.tr("s03.hint.hashInput")
    )

    private let computeHashButton = JGSPrimaryButton(title: L10n.tr("s03.button.computeHash"), symbolName: "number")
    private let rebuildSampleButton = JGSSecondaryButton(title: L10n.tr("s03.button.rebuildSampleFile"), symbolName: "arrow.clockwise")

    private lazy var base64InputField = SecurityInputFieldView(
        title: L10n.tr("s03.field.base64Input"),
        text: L10n.tr("s03.default.base64Input"),
        placeholder: L10n.tr("s03.placeholder.base64Input"),
        identifier: "s03.textField.base64Input",
        hint: nil
    )

    private lazy var base64LayoutView = SecuritySegmentedView(
        title: L10n.tr("s03.label.base64Layout"),
        items: [L10n.tr("s03.layout.singleLine"), L10n.tr("s03.layout.standard")],
        selectedIndex: 0,
        identifier: "s03.segmented.base64Layout"
    )

    private let hashMessageLabel = SecurityUI.secondary("", id: "s03.label.hashMessage")
    private let base64HintLabel = SecurityUI.secondary(L10n.tr("s03.msg.base64Empty"), id: "s03.label.base64Hint")
    private let fileMatchBadge = SecurityUI.makeBadge(id: "s03.badge.fileMatch", style: .neutral, text: L10n.tr("s03.badge.notChecked"))
    private let base64Badge = SecurityUI.makeBadge(id: "s03.badge.base64RoundTrip", style: .neutral, text: L10n.tr("s03.badge.notChecked"))

    private var vectorBadges: [JGSStatusBadgeView] = []
    private var fileStack: UIStackView?
    private var sampleFileURL: URL?
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var copyValues: [String: String] = [:]

    private var currentSource: HashSource {
        HashSource(rawValue: hashSourceView.selectedIndex) ?? .text
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        contentStack.addArrangedSubview(SecurityHeroCardView(page: page))
        buildHashCard()
        buildBase64Card()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("s03.footer"))

        bindEvents()
        updateSourceUI()
        updateVectors()
        computeHash(showToast: false)
        computeBase64()
    }

    deinit {
        if let url = sampleFileURL {
            try? FileManager.default.removeItem(at: url)
        }
    }

    // MARK: - Build

    private func buildHashCard() {
        let heading = SecurityUI.cardTitle(L10n.tr("s03.card.hash"), id: "s03.card.hash")
        let formula = SecurityUI.caption(L10n.tr("s03.note.sha256"), id: "s03.label.hashAlgo")
        let shaRow = makeValueRow(id: "s03.value.sha256", key: L10n.tr("s03.field.sha256"), mono: true)
        let bytesRow = JGSKeyValueRowView(
            key: L10n.tr("s03.field.inputBytes"),
            value: SecurityFormat.placeholder,
            monospaced: true
        )
        bytesRow.valueAccessibilityIdentifier = "s03.value.hashInputBytes"
        rows["s03.value.hashInputBytes"] = bytesRow

        computeHashButton.accessibilityIdentifier = "s03.button.computeHash"
        computeHashButton.addTarget(self, action: #selector(handleComputeHashButton), for: .touchUpInside)
        rebuildSampleButton.accessibilityIdentifier = "s03.button.rebuildSampleFile"
        rebuildSampleButton.addTarget(self, action: #selector(handleRebuildSampleFile), for: .touchUpInside)

        let filePathRow = makeValueRow(id: "s03.value.filePath", key: L10n.tr("s03.field.filePath"), mono: true)
        let fileSizeRow = JGSKeyValueRowView(
            key: L10n.tr("s03.field.fileSize"),
            value: SecurityFormat.placeholder,
            monospaced: true
        )
        fileSizeRow.valueAccessibilityIdentifier = "s03.value.fileSize"
        rows["s03.value.fileSize"] = fileSizeRow
        let fileShaRow = makeValueRow(id: "s03.value.fileSha", key: L10n.tr("s03.field.fileSha"), mono: true)
        let fileDataShaRow = makeValueRow(id: "s03.value.fileDataSha", key: L10n.tr("s03.field.fileDataSha"), mono: true)

        let fileBadgeRow = SecurityUI.badgeRow(title: L10n.tr("s03.badge.fileMatchTitle"), badge: fileMatchBadge)
        let fileStack = UIStackView(arrangedSubviews: [
            filePathRow,
            fileSizeRow,
            fileShaRow,
            fileDataShaRow,
            fileBadgeRow,
            rebuildSampleButton,
        ])
        fileStack.translatesAutoresizingMaskIntoConstraints = false
        fileStack.axis = .vertical
        fileStack.spacing = 10
        fileStack.alignment = .fill
        fileStack.isHidden = true
        self.fileStack = fileStack

        let vectorHeading = SecurityUI.cardTitle(L10n.tr("s03.card.vectors"), id: "s03.card.vectors")
        let vectorNote = SecurityUI.caption(L10n.tr("s03.note.vectors"), id: "s03.label.vectorsNote")
        var vectorViews: [UIView] = [SecurityUI.separator(), vectorHeading, vectorNote]
        for (index, vector) in Self.vectors.enumerated() {
            let number = index + 1
            let plainText = vector.plaintext.isEmpty ? L10n.tr("s03.vector.emptyText") : vector.plaintext
            let plainLabel = SecurityUI.body(L10n.tr("s03.vector.plaintext", [plainText]), id: "s03.label.vector\(number).plaintext")
            let expectedRow = JGSKeyValueRowView(
                key: L10n.tr("s03.vector.expected"),
                value: vector.expected,
                monospaced: true
            )
            expectedRow.valueAccessibilityIdentifier = "s03.value.vector\(number).expected"
            let computedRow = JGSKeyValueRowView(
                key: L10n.tr("s03.vector.computed"),
                value: SecurityFormat.placeholder,
                monospaced: true
            )
            computedRow.valueAccessibilityIdentifier = "s03.value.vector\(number).computed"
            rows["s03.value.vector\(number).computed"] = computedRow
            let badge = SecurityUI.makeBadge(
                id: "s03.badge.vector\(number)",
                style: .neutral,
                text: L10n.tr("s03.badge.notChecked")
            )
            vectorBadges.append(badge)
            let badgeRow = SecurityUI.badgeRow(title: L10n.tr("s03.vector.matchTitle"), badge: badge)
            vectorViews.append(plainLabel)
            vectorViews.append(expectedRow)
            vectorViews.append(computedRow)
            vectorViews.append(badgeRow)
            if index < Self.vectors.count - 1 {
                vectorViews.append(SecurityUI.separator())
            }
        }

        var views: [UIView] = [
            heading,
            formula,
            hashSourceView,
            hashInputField,
            computeHashButton,
        ]
        views.append(fileStack)
        views.append(contentsOf: [
            shaRow,
            bytesRow,
            hashMessageLabel,
        ])
        views.append(contentsOf: vectorViews)
        addCard(spacing: 12, views: views)
    }

    private func buildBase64Card() {
        let heading = SecurityUI.cardTitle(L10n.tr("s03.card.base64"), id: "s03.card.base64")
        let note = SecurityUI.caption(L10n.tr("s03.note.base64"), id: "s03.label.base64Note")
        let stringRow = makeValueRow(id: "s03.value.base64String", key: L10n.tr("s03.field.base64String"), mono: true)
        let dataStringRow = makeValueRow(id: "s03.value.base64DataString", key: L10n.tr("s03.field.base64DataString"), mono: true)
        let encodedDataRow = makeValueRow(id: "s03.value.base64EncodedData", key: L10n.tr("s03.field.base64EncodedData"), mono: true)
        let decodedStringRow = makeValueRow(id: "s03.value.base64DecodedString", key: L10n.tr("s03.field.base64DecodedString"), mono: false)
        let decodedDataStringRow = makeValueRow(id: "s03.value.base64DecodedDataString", key: L10n.tr("s03.field.base64DecodedDataString"), mono: false)
        let badgeRow = SecurityUI.badgeRow(title: L10n.tr("s03.badge.base64RoundTripTitle"), badge: base64Badge)

        addCard(spacing: 12, views: [
            heading,
            note,
            base64InputField,
            base64LayoutView,
            base64HintLabel,
            badgeRow,
            stringRow,
            dataStringRow,
            encodedDataRow,
            decodedStringRow,
            decodedDataStringRow,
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
        hashSourceView.onChange = { [weak self] _ in
            self?.updateSourceUI()
            self?.computeHash(showToast: false)
        }
        hashInputField.onTextChange = { [weak self] _ in
            self?.computeHash(showToast: false)
        }
        base64InputField.onTextChange = { [weak self] _ in
            self?.computeBase64()
        }
        base64LayoutView.onChange = { [weak self] _ in
            self?.computeBase64()
        }
    }

    // MARK: - Helpers

    private func setValue(_ value: String, for id: String) {
        copyValues[id] = value
        rows[id]?.updateValue(value)
    }

    private func copyValue(for id: String) {
        let value = copyValues[id] ?? ""
        guard !value.isEmpty, value != SecurityFormat.placeholder else {
            JGSToast.show(withMessage: L10n.tr("s03.toast.copyEmpty"))
            return
        }
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("s03.toast.copied"))
    }

    private func updateSourceUI() {
        let isFile = currentSource == .file
        hashInputField.isHidden = isFile
        computeHashButton.isHidden = isFile
        fileStack?.isHidden = !isFile
        if isFile {
            ensureSampleFile()
        }
    }

    @discardableResult
    private func ensureSampleFile() -> URL? {
        let url = sampleFileURL ?? FileManager.default.temporaryDirectory.appendingPathComponent(Self.sampleFileName)
        if !FileManager.default.fileExists(atPath: url.path) {
            try? Data(Self.sampleFileContent.utf8).write(to: url, options: .atomic)
        }
        if FileManager.default.fileExists(atPath: url.path) {
            sampleFileURL = url
            return url
        }
        return nil
    }

    // MARK: - Hash

    private func updateVectors() {
        for (index, vector) in Self.vectors.enumerated() {
            let number = index + 1
            let computed = Data(vector.plaintext.utf8).jg_sha256.lowercased()
            let expected = vector.expected.lowercased()
            setValue(computed, for: "s03.value.vector\(number).computed")
            if index < vectorBadges.count {
                let matched = computed == expected
                vectorBadges[index].update(
                    style: matched ? .pass : .fail,
                    text: L10n.tr(matched ? "s03.badge.match" : "s03.badge.mismatch")
                )
            }
        }
    }

    @objc private func handleComputeHashButton() {
        computeHash(showToast: true)
    }

    @objc private func handleRebuildSampleFile() {
        let url = sampleFileURL ?? FileManager.default.temporaryDirectory.appendingPathComponent(Self.sampleFileName)
        try? Data(Self.sampleFileContent.utf8).write(to: url, options: .atomic)
        if FileManager.default.fileExists(atPath: url.path) {
            sampleFileURL = url
        }
        computeHash(showToast: true)
    }

    private func computeHash(showToast: Bool) {
        switch currentSource {
        case .text:
            let text = hashInputField.text
            let data = Data(text.utf8)
            let digest = data.jg_sha256
            setValue(digest, for: "s03.value.sha256")
            setValue(L10n.tr("s03.value.bytes", [String(data.count)]), for: "s03.value.hashInputBytes")
            if text.isEmpty {
                hashMessageLabel.text = L10n.tr("s03.msg.hashEmpty")
                hashMessageLabel.textColor = JGSTheme.textTertiary
            } else {
                hashMessageLabel.text = L10n.tr("s03.msg.hashDone", [String(data.count)])
                hashMessageLabel.textColor = JGSTheme.statePass
            }
            if showToast {
                JGSToast.show(withMessage: L10n.tr("s03.toast.hashComputed"))
            }

        case .file:
            guard let url = ensureSampleFile() else {
                for id in ["s03.value.sha256", "s03.value.filePath", "s03.value.fileSha", "s03.value.fileDataSha"] {
                    setValue(SecurityFormat.placeholder, for: id)
                }
                setValue(SecurityFormat.placeholder, for: "s03.value.fileSize")
                setValue(SecurityFormat.placeholder, for: "s03.value.hashInputBytes")
                fileMatchBadge.update(style: .fail, text: L10n.tr("s03.badge.fileMissing"))
                hashMessageLabel.text = L10n.tr("s03.msg.fileMissing")
                hashMessageLabel.textColor = JGSTheme.stateFail
                if showToast { JGSToast.show(withMessage: L10n.tr("s03.msg.fileMissing")) }
                return
            }
            let path = url.path
            setValue(path, for: "s03.value.filePath")
            guard let data = try? Data(contentsOf: url) else {
                fileMatchBadge.update(style: .fail, text: L10n.tr("s03.badge.fileMissing"))
                hashMessageLabel.text = L10n.tr("s03.msg.fileReadFailed")
                hashMessageLabel.textColor = JGSTheme.stateFail
                return
            }
            let dataDigest = data.jg_sha256
            let fileDigest = (JGSEncryption.sha256(withFile: path) ?? "").lowercased()
            setValue(fileDigest.isEmpty ? SecurityFormat.placeholder : fileDigest, for: "s03.value.fileSha")
            setValue(dataDigest, for: "s03.value.fileDataSha")
            setValue(L10n.tr("s03.value.bytes", [String(data.count)]), for: "s03.value.fileSize")
            setValue(fileDigest.isEmpty ? SecurityFormat.placeholder : fileDigest, for: "s03.value.sha256")
            setValue(L10n.tr("s03.value.bytes", [String(data.count)]), for: "s03.value.hashInputBytes")
            let matched = !fileDigest.isEmpty && fileDigest == dataDigest.lowercased()
            fileMatchBadge.update(
                style: matched ? .pass : .fail,
                text: L10n.tr(matched ? "s03.badge.match" : "s03.badge.mismatch")
            )
            hashMessageLabel.text = L10n.tr(matched ? "s03.msg.fileHashMatched" : "s03.msg.fileHashMismatch")
            hashMessageLabel.textColor = matched ? JGSTheme.statePass : JGSTheme.stateFail
            if showToast {
                JGSToast.show(withMessage: L10n.tr(matched ? "s03.toast.hashComputed" : "s03.msg.fileHashMismatch"))
            }
        }
    }

    // MARK: - Base64

    private func computeBase64() {
        let input = base64InputField.text
        guard !input.isEmpty else {
            for id in [
                "s03.value.base64String",
                "s03.value.base64DataString",
                "s03.value.base64EncodedData",
                "s03.value.base64DecodedString",
                "s03.value.base64DecodedDataString",
            ] {
                setValue(SecurityFormat.placeholder, for: id)
            }
            base64HintLabel.text = L10n.tr("s03.msg.base64Empty")
            base64HintLabel.textColor = JGSTheme.statePending
            base64HintLabel.isHidden = false
            base64Badge.update(style: .neutral, text: L10n.tr("s03.badge.notChecked"))
            return
        }

        base64HintLabel.isHidden = true
        let inputData = Data(input.utf8)
        let stringAPI = input.jg_base64EncodeString ?? ""
        let options: Data.Base64EncodingOptions = base64LayoutView.selectedIndex == 1
            ? [.lineLength64Characters]
            : []
        let dataAPIString = inputData.jg_base64EncodeString(options)
        let encodedData = inputData.jg_base64EncodeData(options)
        let encodedDataString = encodedData.jg_utf8String ?? ""
        let decodedString = stringAPI.jg_base64DecodeString
        let decodedFromData = Data(stringAPI.utf8).jg_base64DecodeData?.jg_utf8String

        setValue(stringAPI, for: "s03.value.base64String")
        setValue(dataAPIString, for: "s03.value.base64DataString")
        setValue(encodedDataString, for: "s03.value.base64EncodedData")
        let decodedDisplay = decodedString ?? L10n.tr("s03.msg.base64DecodeFailed")
        setValue(decodedDisplay, for: "s03.value.base64DecodedString")
        setValue(decodedFromData ?? L10n.tr("s03.msg.base64DecodeFailed"), for: "s03.value.base64DecodedDataString")

        let roundTripOK = decodedString == input && decodedFromData == input
        base64Badge.update(
            style: roundTripOK ? .pass : .fail,
            text: L10n.tr(roundTripOK ? "s03.badge.match" : "s03.badge.mismatch")
        )
    }
}
