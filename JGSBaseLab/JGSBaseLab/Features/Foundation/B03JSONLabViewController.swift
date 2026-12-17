//
//  B03JSONLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:35.
//  Modified by 梅继高 on 2026/12/17 00:35.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B03 JSON 转换页，演示模型与 JSON 对象的互转及容错。
//

import UIKit
import JGSourceBase

/// B03 JSON 转换 — `jg_transform(from:)` / `jg_plainValue()` demos (PRD §5.4 B03).
final class B03JSONLabViewController: JGSBasePageViewController {

    // MARK: - Types

    private enum DemoModelKind: String, CaseIterable {
        case basic, nested, bridge, custom

        var id: String { "b03.model.\(rawValue)" }
        var titleKey: String { "b03.model.\(rawValue)" }

        var sampleJSON: String {
            switch self {
            case .basic: return JSONDemoSamples.basicJSON
            case .nested: return JSONDemoSamples.nestedJSON
            case .bridge: return JSONDemoSamples.bridgeJSON
            case .custom: return JSONDemoSamples.customJSON
            }
        }
    }

    // MARK: - State

    private var selectedModel: DemoModelKind = .basic

    // MARK: - Controls

    private let jsonInput = FoundationMonoInputTextView(
        text: JSONDemoSamples.basicJSON,
        identifier: "b03.textView.json",
        minHeight: 110
    )
    private let resultLabel = FoundationMonoLabelBox(text: "—", identifier: "b03.value.result")
    private let statusLabel = FoundationUI.makeStatusLabel(L10n.tr("b03.status.idle"), identifier: "b03.value.status")
    private let jsonResultLabel = FoundationMonoLabelBox(text: "—", identifier: "b03.value.json")
    private let jsonStatusLabel = FoundationUI.makeStatusLabel(L10n.tr("b03.status.idle"), identifier: "b03.value.jsonStatus")

    private lazy var modelChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: DemoModelKind.allCases.map { .init(id: $0.id, title: L10n.tr($0.titleKey)) },
            columns: 2,
            selectedID: selectedModel.id
        ) { [weak self] id in
            guard let self, let kind = DemoModelKind(rawValue: id.replacingOccurrences(of: "b03.model.", with: "")) else { return }
            self.selectModel(kind, fillSample: true)
        }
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

        jsonInput.delegate = self

        buildToModelCard()
        buildToJSONCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("b03.footer"))
    }

    // MARK: - Build

    private func buildToModelCard() {
        let convertButton = JGSPrimaryButton(title: L10n.tr("b03.action.convert"), symbolName: "arrow.right.doc.on.clipboard")
        convertButton.accessibilityIdentifier = "b03.button.convert"
        convertButton.addTarget(self, action: #selector(handleConvert), for: .touchUpInside)

        let fillButton = JGSSecondaryButton(title: L10n.tr("b03.action.fillExample"), symbolName: "doc.on.clipboard")
        fillButton.accessibilityIdentifier = "b03.button.fillExample"
        fillButton.addTarget(self, action: #selector(handleFillExample), for: .touchUpInside)

        let invalidButtons = [
            makeInvalidButton(titleKey: "b03.invalid.nonObject.title", sample: JSONDemoSamples.invalidNonObjectJSON, identifier: "b03.invalid.nonObject"),
            makeInvalidButton(titleKey: "b03.invalid.typeMismatch.title", sample: JSONDemoSamples.invalidTypeMismatchJSON, identifier: "b03.invalid.typeMismatch"),
            makeInvalidButton(titleKey: "b03.invalid.missingField.title", sample: JSONDemoSamples.invalidMissingFieldJSON, identifier: "b03.invalid.missingField"),
            makeInvalidButton(titleKey: "b03.invalid.nullValue.title", sample: JSONDemoSamples.invalidNullJSON, identifier: "b03.invalid.nullValue"),
        ]

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b03.section.toModel")),
            FoundationUI.makeCaptionLabel(L10n.tr("b03.field.model")),
            modelChoice,
            FoundationUI.makeCaptionLabel(L10n.tr("b03.field.json")),
            jsonInput,
            FoundationUI.makeButtonGrid([convertButton, fillButton], columns: 2),
            FoundationUI.makeCaptionLabel(L10n.tr("b03.field.invalid")),
            FoundationUI.makeButtonGrid(invalidButtons, columns: 2),
            FoundationUI.makeCaptionLabel(L10n.tr("b03.result.title")),
            resultLabel,
            statusLabel,
        ])
        card.accessibilityIdentifier = "b03.card.toModel"
    }

    private func buildToJSONCard() {
        let button = JGSPrimaryButton(title: L10n.tr("b03.action.toJSON"), symbolName: "curlybraces")
        button.accessibilityIdentifier = "b03.button.toJSON"
        button.addTarget(self, action: #selector(handleToJSON), for: .touchUpInside)

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b03.section.toJSON")),
            FoundationUI.makeCaptionLabel(L10n.tr("b03.note.toJSON")),
            button,
            jsonResultLabel,
            jsonStatusLabel,
        ])
        card.accessibilityIdentifier = "b03.card.toJSON"
    }

    private func makeInvalidButton(titleKey: String, sample: String, identifier: String) -> UIButton {
        let button = JGSSecondaryButton(title: L10n.tr(titleKey))
        button.accessibilityIdentifier = identifier
        button.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            self.selectModel(.basic, fillSample: false)
            self.setJSONText(sample)
            self.convertCurrentInput()
        }, for: .touchUpInside)
        return button
    }

    // MARK: - Actions

    @objc private func handleConvert() {
        view.endEditing(true)
        convertCurrentInput()
    }

    @objc private func handleFillExample() {
        view.endEditing(true)
        setJSONText(selectedModel.sampleJSON)
        resetResult()
        JGSToast.show(withMessage: L10n.tr("b03.toast.filled"))
    }

    @objc private func handleToJSON() {
        view.endEditing(true)
        let plain: Any
        switch selectedModel {
        case .basic: plain = JSONDemoSamples.basicModel.jg_plainValue() ?? [String: Any]()
        case .nested: plain = JSONDemoSamples.nestedModel.jg_plainValue() ?? [String: Any]()
        case .bridge: plain = JSONDemoSamples.bridgeModel.jg_plainValue() ?? [String: Any]()
        case .custom: plain = JSONDemoSamples.customModel.jg_plainValue() ?? [String: Any]()
        }

        guard let pretty = JSONDemoSupport.prettyJSONString(plain), JSONDemoSupport.isValidJSON(pretty) else {
            jsonResultLabel.setText("nil")
            jsonStatusLabel.text = L10n.tr("b03.jsonStatus.invalid")
            jsonStatusLabel.textColor = JGSTheme.stateFail
            JGSToast.show(withMessage: L10n.tr("b03.jsonStatus.invalid"))
            return
        }

        let keys: [String]
        if let dict = plain as? [String: Any] {
            keys = dict.keys.sorted()
        } else {
            keys = []
        }
        let header = L10n.tr("b03.json.plainKeys", [keys.joined(separator: ", ")])
        let body = L10n.tr("b03.json.plainValueLabel") + "\n" + pretty
        jsonResultLabel.setText(header + "\n" + body)
        jsonStatusLabel.text = L10n.tr("b03.jsonStatus.valid")
        jsonStatusLabel.textColor = JGSTheme.statePass
    }

    // MARK: - Conversion

    private func selectModel(_ kind: DemoModelKind, fillSample: Bool) {
        selectedModel = kind
        modelChoice.setSelected(kind.id)
        if fillSample {
            setJSONText(kind.sampleJSON)
            resetResult()
        }
    }

    private func setJSONText(_ string: String) {
        jsonInput.text = string
        jsonInput.invalidateIntrinsicContentSize()
    }

    private func resetResult() {
        resultLabel.setText("—")
        statusLabel.text = L10n.tr("b03.status.idle")
        statusLabel.textColor = JGSTheme.textSecondary
    }

    private func convertCurrentInput() {
        let json = jsonInput.text ?? ""
        var output = "nil"
        var succeeded = false

        switch selectedModel {
        case .basic:
            if let model = JSONBasicModel.jg_transform(from: json) {
                output = describeBasic(model)
                succeeded = true
            }
        case .nested:
            if let model = JSONNestedModel.jg_transform(from: json) {
                output = describeNested(model)
                succeeded = true
            }
        case .bridge:
            if let model = JSONBridgeModel.jg_transform(from: json) {
                output = describeBridge(model)
                succeeded = true
            }
        case .custom:
            if let model = JSONCustomModel.jg_transform(from: json) {
                output = describeCustom(model)
                succeeded = true
            }
        }

        resultLabel.setText(output)
        statusLabel.text = succeeded ? L10n.tr("b03.status.parsed") : L10n.tr("b03.status.nilResult")
        statusLabel.textColor = succeeded ? JGSTheme.statePass : JGSTheme.stateFail
    }

    private func describeBasic(_ model: JSONBasicModel) -> String {
        let separator = L10n.tr("common.listSeparator")
        let tags = "[" + model.tags.joined(separator: separator) + "]"
        let scores = JSONDemoSupport.sortedJSONString(model.scores) ?? "\(model.scores)"
        let note = model.note ?? "nil"
        let optionalCount = model.optionalCount.map(String.init) ?? "nil"
        return [
            "id = \(model.id)",
            "score = \(model.score)",
            "active = \(model.active)",
            "name = \(model.name)",
            "homepage = \(model.homepage.absoluteString)",
            "tags = \(tags)",
            "scores = \(scores)",
            "note = \(note)",
            "optionalCount = \(optionalCount)",
        ].joined(separator: "\n")
    }

    private func describeNested(_ model: JSONNestedModel) -> String {
        let separator = L10n.tr("common.listSeparator")
        var lines: [String] = [
            "title = \(model.title)",
            "author.id = \(model.author.id)",
            "author.name = \(model.author.name)",
            "author.email = \(model.author.email ?? "nil")",
            "items.count = \(model.items.count)",
        ]
        for (index, item) in model.items.enumerated() {
            lines.append("items[\(index)] = \(item.title), done=\(item.done), weight=\(item.weight)")
        }
        if let meta = model.meta {
            lines.append("meta = version=\(meta.version), labels=[\(meta.labels.joined(separator: separator))]")
        } else {
            lines.append("meta = nil")
        }
        return lines.joined(separator: "\n")
    }

    private func describeBridge(_ model: JSONBridgeModel) -> String {
        let arrayPlain = model.nsArray.jg_plainValue()
        let arrayText = arrayPlain.flatMap { JSONDemoSupport.sortedJSONString($0) } ?? "nil"
        let dictPlain = model.nsDictionary.jg_plainValue()
        let dictText = dictPlain.flatMap { JSONDemoSupport.sortedJSONString($0) } ?? "nil"
        return [
            "nsString = \(model.nsString) (NSString)",
            "nsNumber = \(model.nsNumber.stringValue) (NSNumber)",
            "nsArray = \(arrayText) (NSArray, count=\(model.nsArray.count))",
            "nsDictionary = \(dictText) (NSDictionary, count=\(model.nsDictionary.count))",
        ].joined(separator: "\n")
    }

    private func describeCustom(_ model: JSONCustomModel) -> String {
        let status = "\(L10n.tr(model.status.titleKey)) (raw=\(model.status.rawValue))"
        let fallback: String
        if let value = model.fallback {
            fallback = "\(L10n.tr(value.titleKey)) (raw=\(value.rawValue))"
        } else {
            fallback = "nil"
        }
        return [
            "status = \(status)",
            "tag = \(model.tag.raw) (JGSTransformable)",
            "fallback = \(fallback)",
        ].joined(separator: "\n")
    }
}

extension B03JSONLabViewController: UITextViewDelegate {

    func textViewDidChange(_ textView: UITextView) {
        textView.invalidateIntrinsicContentSize()
    }
}
