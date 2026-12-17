//
//  B05LogFileLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:36.
//  Modified by 梅继高 on 2026/12/17 00:36.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：B05 日志与文件页，配置日志参数、查看镜像日志并演示文件操作。
//

import UIKit
import JGSourceBase

/// B05 日志与文件 — logger configuration, mirrored log viewer and file operations (PRD §5.4 B05).
final class B05LogFileLabViewController: JGSBasePageViewController {

    // MARK: - Static

    private static let modeOptions: [(id: String, titleKey: String)] = [
        ("b05.mode.none", "b05.mode.none.title"),
        ("b05.mode.log", "b05.mode.log.title"),
        ("b05.mode.func", "b05.mode.func.title"),
        ("b05.mode.file", "b05.mode.file.title"),
    ]

    private static let levelOptions: [(id: String, titleKey: String)] = [
        ("b05.level.debug", "b05.level.debug"),
        ("b05.level.info", "b05.level.info"),
        ("b05.level.warn", "b05.level.warn"),
        ("b05.level.error", "b05.level.error"),
    ]

    private static let writeLevelOptions: [(id: String, titleKey: String)] = [
        ("b05.logLevel.debug", "b05.level.debug"),
        ("b05.logLevel.info", "b05.level.info"),
        ("b05.logLevel.warn", "b05.level.warn"),
        ("b05.logLevel.error", "b05.level.error"),
    ]

    private static let truncatingOptions: [(id: String, titleKey: String)] = [
        ("b05.truncating.middle", "b05.truncating.middle.title"),
        ("b05.truncating.head", "b05.truncating.head.title"),
        ("b05.truncating.tail", "b05.truncating.tail.title"),
    ]

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    // MARK: - State

    private var isReloadingConfig = false
    private var selectedWriteLevel: JGSLogLevel = .info
    private var logCounter = 0

    // MARK: - Controls

    private let enabledSwitch = UISwitch()
    private let lengthField = FoundationFormFieldView(
        title: L10n.tr("b05.config.lengthLimit"),
        text: "0",
        placeholder: "0",
        identifier: "b05.textField.lengthLimit",
        keyboardType: .numberPad
    )
    private let lengthHintLabel = FoundationUI.makeCaptionLabel(L10n.tr("b05.config.lengthHint.unlimited"), identifier: "b05.value.lengthHint")
    private let configErrorLabel = FoundationUI.makeStatusLabel("", identifier: "b05.value.configError")
    private let loggerStatusLabel = FoundationMonoLabelBox(text: "—", identifier: "b05.value.loggerConfig")
    private let useNSLogRow = JGSKeyValueRowView(key: L10n.tr("b05.config.useNSLog"), value: "—")

    private let viewerLabel = FoundationMonoLabelBox(text: L10n.tr("b05.log.bufferEmpty"), identifier: "b05.value.logBuffer")
    private let bufferCountLabel = FoundationUI.makeCaptionLabel("", identifier: "b05.value.logBufferCount")

    private let fileDirectoryRow = JGSKeyValueRowView(
        key: L10n.tr("b05.file.directory"),
        value: FoundationFileSupport.demoDirectoryURL.path,
        monospaced: true
    )
    private let filePathRow = JGSKeyValueRowView(
        key: L10n.tr("b05.file.path"),
        value: FoundationFileSupport.demoFileURL.path,
        monospaced: true
    )
    private let fileResultLabel = FoundationMonoLabelBox(text: L10n.tr("b04.result.placeholder"), identifier: "b05.value.fileResult")

    private lazy var modeChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: Self.modeOptions.map { .init(id: $0.id, title: L10n.tr($0.titleKey)) },
            columns: 4,
            selectedID: nil
        ) { [weak self] id in
            guard let self, !self.isReloadingConfig else { return }
            LabLogConfig.shared.mode = Self.mode(from: id)
        }
    }()

    private lazy var levelChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: Self.levelOptions.map { .init(id: $0.id, title: L10n.tr($0.titleKey)) },
            columns: 4,
            selectedID: nil
        ) { [weak self] id in
            guard let self, !self.isReloadingConfig else { return }
            LabLogConfig.shared.level = Self.level(from: id)
        }
    }()

    private lazy var truncatingChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: Self.truncatingOptions.map { .init(id: $0.id, title: L10n.tr($0.titleKey)) },
            columns: 3,
            selectedID: nil
        ) { [weak self] id in
            guard let self, !self.isReloadingConfig else { return }
            LabLogConfig.shared.truncating = Self.truncating(from: id)
        }
    }()

    private lazy var writeLevelChoice: FoundationChoiceView = {
        FoundationChoiceView(
            items: Self.writeLevelOptions.map { .init(id: $0.id, title: L10n.tr($0.titleKey)) },
            columns: 4,
            selectedID: "b05.logLevel.info"
        ) { [weak self] id in
            self?.selectedWriteLevel = Self.level(from: id)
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

        buildConfigCard()
        buildLogCard()
        buildFileCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("b05.footer"))

        useNSLogRow.valueAccessibilityIdentifier = "b05.value.useNSLog"
        fileDirectoryRow.valueAccessibilityIdentifier = "b05.value.fileDirectory"
        filePathRow.valueAccessibilityIdentifier = "b05.value.filePath"
        lengthField.textField.delegate = self

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLogConfigChange(_:)),
            name: LabLogConfig.didChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleLogBufferChange(_:)),
            name: LabLogBuffer.didChangeNotification,
            object: nil
        )

        reloadConfigUI()
        refreshLogViewer()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Build

    private func buildConfigCard() {
        enabledSwitch.translatesAutoresizingMaskIntoConstraints = false
        enabledSwitch.onTintColor = JGSTheme.brandPrimary
        enabledSwitch.accessibilityIdentifier = "b05.switch.enabled"
        enabledSwitch.accessibilityLabel = L10n.tr("b05.config.enabled")
        enabledSwitch.addAction(UIAction { [weak self] _ in
            guard let self, !self.isReloadingConfig else { return }
            LabLogConfig.shared.isEnabled = self.enabledSwitch.isOn
        }, for: .valueChanged)

        let enabledLabel = UILabel()
        enabledLabel.translatesAutoresizingMaskIntoConstraints = false
        enabledLabel.font = JGSTheme.Fonts.body
        enabledLabel.textColor = JGSTheme.textPrimary
        enabledLabel.text = L10n.tr("b05.config.enabled")
        enabledLabel.numberOfLines = 0

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let enabledRow = UIStackView(arrangedSubviews: [enabledLabel, spacer, enabledSwitch])
        enabledRow.axis = .horizontal
        enabledRow.spacing = 8
        enabledRow.alignment = .center

        let applyButton = JGSSecondaryButton(title: L10n.tr("b05.action.applyLength"), symbolName: "checkmark")
        applyButton.accessibilityIdentifier = "b05.button.applyConfig"
        applyButton.addTarget(self, action: #selector(handleApplyLength), for: .touchUpInside)

        configErrorLabel.text = ""

        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b05.section.config")),
            enabledRow,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.config.mode")),
            modeChoice,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.config.level")),
            levelChoice,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.config.truncating")),
            truncatingChoice,
            useNSLogRow,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.config.useNSLogNote")),
            lengthField,
            lengthHintLabel,
            applyButton,
            configErrorLabel,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.config.syncNote")),
            loggerStatusLabel,
        ])
        card.accessibilityIdentifier = "b05.card.config"
    }

    private func buildLogCard() {
        let writeButton = JGSPrimaryButton(title: L10n.tr("b05.action.writeLog"), symbolName: "square.and.pencil")
        writeButton.accessibilityIdentifier = "b05.button.writeLog"
        writeButton.addTarget(self, action: #selector(handleWriteLog), for: .touchUpInside)

        let longButton = JGSSecondaryButton(title: L10n.tr("b05.action.writeLongLog"), symbolName: "text.append")
        longButton.accessibilityIdentifier = "b05.button.writeLongLog"
        longButton.addTarget(self, action: #selector(handleWriteLongLog), for: .touchUpInside)

        let clearButton = JGSSecondaryButton(title: L10n.tr("b05.action.clearBuffer"), symbolName: "trash")
        clearButton.accessibilityIdentifier = "b05.button.clearBuffer"
        clearButton.addTarget(self, action: #selector(handleClearBuffer), for: .touchUpInside)

        let viewerHeading = JGSBasePageViewController.makeHeadingLabel(L10n.tr("b05.section.viewer"))
        viewerHeading.font = JGSTheme.Fonts.rowTitle
        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let viewerHeader = UIStackView(arrangedSubviews: [viewerHeading, spacer, bufferCountLabel])
        viewerHeader.axis = .horizontal
        viewerHeader.spacing = 8
        viewerHeader.alignment = .center

        let card = addCard(spacing: 12, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b05.section.log")),
            FoundationUI.makeCaptionLabel(L10n.tr("b05.note.consoleBuffer")),
            FoundationUI.makeCaptionLabel(L10n.tr("b05.field.writeLevel")),
            writeLevelChoice,
            writeButton,
            FoundationUI.makeButtonGrid([longButton, clearButton], columns: 2),
            viewerHeader,
            viewerLabel,
        ])
        card.accessibilityIdentifier = "b05.card.log"
    }

    private func makeFileButton(titleKey: String, symbol: String, identifier: String, action: Selector) -> UIButton {
        let button = JGSSecondaryButton(title: L10n.tr(titleKey), symbolName: symbol)
        button.accessibilityIdentifier = identifier
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }

    private func buildFileCard() {
        let buttons = [
            makeFileButton(titleKey: "b05.action.fileWrite", symbol: "square.and.pencil", identifier: "b05.button.fileWrite", action: #selector(handleFileWrite)),
            makeFileButton(titleKey: "b05.action.fileRead", symbol: "doc.text", identifier: "b05.button.fileRead", action: #selector(handleFileRead)),
            makeFileButton(titleKey: "b05.action.fileAppend", symbol: "plus.circle", identifier: "b05.button.fileAppend", action: #selector(handleFileAppend)),
            makeFileButton(titleKey: "b05.action.fileExists", symbol: "questionmark.folder", identifier: "b05.button.fileExists", action: #selector(handleFileExists)),
            makeFileButton(titleKey: "b05.action.fileSize", symbol: "ruler", identifier: "b05.button.fileSize", action: #selector(handleFileSize)),
            makeFileButton(titleKey: "b05.action.fileList", symbol: "list.bullet", identifier: "b05.button.fileList", action: #selector(handleFileList)),
            makeFileButton(titleKey: "b05.action.fileDelete", symbol: "trash", identifier: "b05.button.fileDelete", action: #selector(handleFileDelete)),
        ]

        let card = addCard(spacing: 10, views: [
            JGSBasePageViewController.makeHeadingLabel(L10n.tr("b05.section.file")),
            fileDirectoryRow,
            filePathRow,
            FoundationUI.makeCaptionLabel(L10n.tr("b05.note.fileUtils")),
            FoundationUI.makeButtonGrid(buttons, columns: 2),
            fileResultLabel,
        ])
        card.accessibilityIdentifier = "b05.card.file"
    }

    // MARK: - Config Actions

    @objc private func handleApplyLength() {
        view.endEditing(true)
        let trimmed = lengthField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Int(trimmed), value >= 0, value <= 1_000_000 else {
            let message = L10n.tr("b05.error.invalidLength")
            configErrorLabel.text = message
            configErrorLabel.textColor = JGSTheme.stateFail
            JGSToast.show(withMessage: message)
            return
        }
        configErrorLabel.text = ""
        LabLogConfig.shared.lengthLimit = value
        JGSToast.show(withMessage: L10n.tr("b05.toast.lengthApplied", [value]))
    }

    @objc private func handleLogConfigChange(_ notification: Notification) {
        reloadConfigUI()
    }

    @objc private func handleLogBufferChange(_ notification: Notification) {
        refreshLogViewer()
    }

    // MARK: - Log Actions

    @objc private func handleWriteLog() {
        view.endEditing(true)
        logCounter += 1
        let level = selectedWriteLevel
        let message = L10n.tr("b05.log.sampleMessage", [logCounter, L10n.tr(Self.levelTitleKey(level))])
        let before = LabLogBuffer.shared.entries.count
        LabLogBuffer.shared.log(level: level, message: message)
        let appended = LabLogBuffer.shared.entries.count > before
        refreshLogViewer()
        JGSToast.show(withMessage: appended ? L10n.tr("b05.toast.logWritten") : L10n.tr("b05.toast.logFiltered"))
    }

    @objc private func handleWriteLongLog() {
        view.endEditing(true)
        let message = Self.longLogMessage()
        let before = LabLogBuffer.shared.entries.count
        LabLogBuffer.shared.log(level: selectedWriteLevel, message: message)
        let appended = LabLogBuffer.shared.entries.count > before
        let lastEntry = appended ? LabLogBuffer.shared.entries.last : nil
        refreshLogViewer()
        if let lastEntry, lastEntry.truncated {
            JGSToast.show(withMessage: L10n.tr("b05.toast.longTruncated", [message.count, JGSLogger.lengthLimit]))
        } else if appended {
            JGSToast.show(withMessage: L10n.tr("b05.toast.longWritten", [message.count]))
        } else {
            JGSToast.show(withMessage: L10n.tr("b05.toast.logFiltered"))
        }
    }

    @objc private func handleClearBuffer() {
        view.endEditing(true)
        LabLogBuffer.shared.clear()
        refreshLogViewer()
        JGSToast.show(withMessage: L10n.tr("b05.toast.bufferCleared"))
    }

    // MARK: - File Actions

    private func demoFileURL() -> URL {
        FoundationFileSupport.demoDirectoryURL.appendingPathComponent(FoundationDemo.demoFilePrefix + "sample.txt")
    }

    @objc private func handleFileWrite() {
        view.endEditing(true)
        let url = demoFileURL()
        do {
            let directory = try FoundationFileSupport.ensureDemoDirectory()
            let target = directory.appendingPathComponent(url.lastPathComponent)
            let content = FoundationFileSupport.demoInitialContent
            try FoundationFileSupport.writeText(content, to: target)
            let size = FoundationFileSupport.fileSize(target) ?? 0
            setFileResult(L10n.tr("b05.file.result.write", [content.count, "\(size)", target.path]))
            JGSToast.show(withMessage: L10n.tr("b05.toast.fileWritten"))
        } catch {
            setFileError(error, url: url)
        }
    }

    @objc private func handleFileRead() {
        view.endEditing(true)
        let url = demoFileURL()
        guard let content = FoundationFileSupport.readText(at: url) else {
            setFileResult(L10n.tr("b05.file.result.missing", [url.path]))
            JGSToast.show(withMessage: L10n.tr("b05.toast.fileFailed"))
            return
        }
        setFileResult(L10n.tr("b05.file.result.read", [content.count, content, url.path]))
        JGSToast.show(withMessage: L10n.tr("b05.toast.fileRead"))
    }

    @objc private func handleFileAppend() {
        view.endEditing(true)
        let url = demoFileURL()
        do {
            let directory = try FoundationFileSupport.ensureDemoDirectory()
            let target = directory.appendingPathComponent(url.lastPathComponent)
            try FoundationFileSupport.appendText(FoundationFileSupport.demoAppendContent, to: target)
            let size = FoundationFileSupport.fileSize(target) ?? 0
            let content = FoundationFileSupport.readText(at: target) ?? ""
            setFileResult(L10n.tr("b05.file.result.append", [content.count, "\(size)", content, target.path]))
            JGSToast.show(withMessage: L10n.tr("b05.toast.fileAppended"))
        } catch {
            setFileError(error, url: url)
        }
    }

    @objc private func handleFileExists() {
        view.endEditing(true)
        let url = demoFileURL()
        let exists = FoundationFileSupport.fileExists(url)
        let mime = exists ? (JGSFileUtils.getMIMEType(ofFile: url.path) ?? "nil") : "nil"
        let existsText = L10n.tr(exists ? "common.yes" : "common.no")
        setFileResult(L10n.tr("b05.file.result.exists", [existsText, mime, url.path]))
    }

    @objc private func handleFileSize() {
        view.endEditing(true)
        let url = demoFileURL()
        guard let size = FoundationFileSupport.fileSize(url) else {
            setFileResult(L10n.tr("b05.file.result.missing", [url.path]))
            return
        }
        setFileResult(L10n.tr("b05.file.result.size", ["\(size)", url.path]))
    }

    @objc private func handleFileList() {
        view.endEditing(true)
        let directory = FoundationFileSupport.demoDirectoryURL
        guard let names = FoundationFileSupport.listDirectory(directory) else {
            setFileResult(L10n.tr("b05.file.result.listMissing", [directory.path]))
            return
        }
        let joined = names.isEmpty ? "—" : names.joined(separator: ", ")
        setFileResult(L10n.tr("b05.file.result.list", [names.count, joined, directory.path]))
    }

    @objc private func handleFileDelete() {
        view.endEditing(true)
        let url = demoFileURL()
        let removed = FoundationFileSupport.remove(url)
        let existsAfter = FoundationFileSupport.fileExists(url)
        let existsText = L10n.tr(existsAfter ? "common.yes" : "common.no")
        setFileResult(L10n.tr("b05.file.result.delete", [existsText, url.path]))
        JGSToast.show(withMessage: removed ? L10n.tr("b05.toast.fileDeleted") : L10n.tr("b05.toast.fileFailed"))
    }

    private func setFileResult(_ text: String) {
        fileResultLabel.setText(text)
    }

    private func setFileError(_ error: Error, url: URL) {
        setFileResult(L10n.tr("b05.file.result.error", [error.localizedDescription, url.path]))
        JGSToast.show(withMessage: L10n.tr("b05.toast.fileFailed"))
    }

    // MARK: - Refresh

    private func reloadConfigUI() {
        let config = LabLogConfig.shared
        isReloadingConfig = true
        defer { isReloadingConfig = false }

        enabledSwitch.setOn(config.isEnabled, animated: false)
        modeChoice.setSelected(Self.modeID(config.mode))
        levelChoice.setSelected("b05.level." + Self.levelName(config.level))
        truncatingChoice.setSelected(Self.truncatingID(config.truncating))
        if !lengthField.textField.isFirstResponder {
            lengthField.setText("\(config.lengthLimit)")
        }
        configErrorLabel.text = ""
        let yesNo = L10n.tr(config.useNSLog ? "common.yes" : "common.no")
        useNSLogRow.updateValue(L10n.tr("b05.config.useNSLogValue", [yesNo]))

        updateLengthHint()
        updateLoggerStatus()
    }

    private func updateLengthHint() {
        let effective = JGSLogger.lengthLimit
        if effective > 0 {
            let truncTitle = L10n.tr(Self.truncatingTitleKey(JGSLogger.truncating))
            lengthHintLabel.text = L10n.tr("b05.config.lengthHint.limited", [effective, truncTitle])
        } else {
            lengthHintLabel.text = L10n.tr("b05.config.lengthHint.unlimited")
        }
    }

    private func updateLoggerStatus() {
        let yesNo = L10n.tr(JGSLogger.useNSLog ? "common.yes" : "common.no")
        let text = L10n.tr("b05.log.status", [
            Self.modeName(JGSLogger.mode),
            Self.levelName(JGSLogger.level),
            "\(JGSLogger.lengthLimit)",
            Self.truncatingName(JGSLogger.truncating),
            yesNo,
        ])
        loggerStatusLabel.setText(text)
    }

    private func refreshLogViewer() {
        let entries = LabLogBuffer.shared.entries
        bufferCountLabel.text = L10n.tr("b05.log.bufferCount", [entries.count])
        guard !entries.isEmpty else {
            viewerLabel.setText(L10n.tr("b05.log.bufferEmpty"))
            return
        }
        let shown = entries.suffix(40).map { entry -> String in
            let time = Self.timeFormatter.string(from: entry.date)
            return "\(time) [\(Self.levelTag(entry.level))] \(entry.file):\(entry.line) \(entry.message)"
        }
        viewerLabel.setText(shown.joined(separator: "\n"))
    }

    // MARK: - Option Mapping

    private static func mode(from id: String) -> JGSLogMode {
        switch id {
        case "b05.mode.log": return .log
        case "b05.mode.func": return .func
        case "b05.mode.file": return .file
        default: return .none
        }
    }

    private static func modeID(_ mode: JGSLogMode) -> String {
        switch mode {
        case .log: return "b05.mode.log"
        case .func: return "b05.mode.func"
        case .file: return "b05.mode.file"
        default: return "b05.mode.none"
        }
    }

    private static func modeName(_ mode: JGSLogMode) -> String {
        switch mode {
        case .log: return "log"
        case .func: return "func"
        case .file: return "file"
        case .none: return "none"
        default: return "none"
        }
    }

    private static func level(from id: String) -> JGSLogLevel {
        switch id {
        case "b05.level.debug", "b05.logLevel.debug": return .debug
        case "b05.level.info", "b05.logLevel.info": return .info
        case "b05.level.warn", "b05.logLevel.warn": return .warn
        case "b05.level.error", "b05.logLevel.error": return .error
        default: return .debug
        }
    }

    private static func levelName(_ level: JGSLogLevel) -> String {
        switch level {
        case .debug: return "debug"
        case .info: return "info"
        case .warn: return "warn"
        case .error: return "error"
        @unknown default: return "debug"
        }
    }

    private static func levelTitleKey(_ level: JGSLogLevel) -> String {
        switch level {
        case .debug: return "b05.level.debug"
        case .info: return "b05.level.info"
        case .warn: return "b05.level.warn"
        case .error: return "b05.level.error"
        @unknown default: return "b05.level.debug"
        }
    }

    private static func levelTag(_ level: JGSLogLevel) -> String {
        switch level {
        case .debug: return "DEBUG"
        case .info: return "INFO"
        case .warn: return "WARN"
        case .error: return "ERROR"
        @unknown default: return "LOG"
        }
    }

    private static func truncating(from id: String) -> JGSLogTruncating {
        switch id {
        case "b05.truncating.head": return .head
        case "b05.truncating.tail": return .tail
        default: return .middle
        }
    }

    private static func truncatingID(_ truncating: JGSLogTruncating) -> String {
        switch truncating {
        case .head: return "b05.truncating.head"
        case .tail: return "b05.truncating.tail"
        default: return "b05.truncating.middle"
        }
    }

    private static func truncatingName(_ truncating: JGSLogTruncating) -> String {
        switch truncating {
        case .head: return "head"
        case .tail: return "tail"
        case .middle: return "middle"
        @unknown default: return "middle"
        }
    }

    private static func truncatingTitleKey(_ truncating: JGSLogTruncating) -> String {
        switch truncating {
        case .head: return "b05.truncating.head.title"
        case .tail: return "b05.truncating.tail.title"
        default: return "b05.truncating.middle.title"
        }
    }

    /// Deterministic 500-character payload (6 + 490 + 4 = 500) with distinguishable head & tail.
    private static func longLogMessage() -> String {
        return "BEGIN-" + String(repeating: "0123456789", count: 49) + "-END"
    }
}

extension B05LogFileLabViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
