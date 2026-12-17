//
//  V02CaseDetailViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:29.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：V02 用例详情页，展示用例元信息、步骤预期、最新结果并支持运行与手动标记。
//

import UIKit
import JGSourceBase

/// V02 用例详情 — case metadata, purpose, precondition, steps, expected result, latest result and
/// run / manual-mark actions (PRD §5.5 V02).
///
/// Context: set `V02CaseDetailViewController.selectedCaseID` before pushing. When opened directly
/// from the Lab page list the last selected case (or the first registered case) is shown, and the
/// "选择用例" button lets the user switch to any other registered case.
final class V02CaseDetailViewController: JGSBasePageViewController {

    /// Set by V01 (or the picker) before pushing; nil falls back to the first registered case.
    static var selectedCaseID: String?

    private var currentCase: VerificationCase?
    private var noteDrafts: [String: String] = [:]

    // Dynamic views refreshed without rebuilding the page (keeps the note field / keyboard alive).
    private let statusBadge = JGSStatusBadgeView(style: .neutral, text: L10n.tr("verification.status.notRun"))
    private let durationLabel = UILabel()
    private let messageLabel = UILabel()
    private let actualLabel = UILabel()
    private let manualNoteLabel = UILabel()
    private let noteField = UITextField()
    private var runButton: JGSPrimaryButton?
    private var markButtons: [UIButton] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.keyboardDismissMode = .interactive

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCenterUpdate(_:)),
            name: VerificationCenter.didUpdateNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillChange(_:)),
            name: UIResponder.keyboardWillChangeFrameNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleKeyboardWillHide(_:)),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
        renderPage()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshResult()
    }

    // MARK: - Render

    private func resolveInitialCase() -> VerificationCase? {
        if let id = Self.selectedCaseID, let match = CaseRegistry.testCase(for: id) {
            return match
        }
        return CaseRegistry.allCases.first
    }

    private func renderPage() {
        contentStack.arrangedSubviews.forEach {
            contentStack.removeArrangedSubview($0)
            $0.removeFromSuperview()
        }
        runButton = nil
        markButtons = []

        contentStack.addArrangedSubview(LabHeaderFactory.makeHeaderCard(for: page))

        let testCase = resolveInitialCase()
        currentCase = testCase
        if let testCase {
            Self.selectedCaseID = testCase.id
        }

        let pickButton = JGSSecondaryButton(title: L10n.tr("v02.action.chooseCase"), symbolName: "list.bullet")
        pickButton.accessibilityIdentifier = "v02.button.chooseCase"
        pickButton.addTarget(self, action: #selector(handleChooseCase), for: .touchUpInside)
        contentStack.addArrangedSubview(pickButton)

        guard let testCase else {
            let emptyCard = addCard(spacing: 8, views: [LabUI.bodyLabel(L10n.tr("v02.empty"))])
            emptyCard.accessibilityIdentifier = "v02.emptyCard"
            addFooterNote(L10n.tr("v02.footer"))
            return
        }

        buildCaseCard(testCase)
        buildDescriptionCards(testCase)
        buildResultCard(testCase)
        buildActionCard(testCase)
        addFooterNote(L10n.tr("v02.footer"))
        refreshResult()
    }

    private func buildCaseCard(_ testCase: VerificationCase) {
        let idBadge = JGSBadgeView(text: testCase.id, color: JGSTheme.brandPrimary, monospacedDigits: true)
        idBadge.textAccessibilityIdentifier = "v02.label.caseID"

        let typeBadge = JGSBadgeView(
            text: LabCaseTypePresentation.text(for: testCase.type),
            color: LabCaseTypePresentation.color(for: testCase.type)
        )
        typeBadge.textAccessibilityIdentifier = "v02.badge.type"

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = testCase.title
        titleLabel.accessibilityIdentifier = "v02.label.title"

        let badgeRow = LabUI.horizontalStack(spacing: 6, alignment: .center, views: [idBadge, typeBadge, LabUI.spacer()])

        let relatedPage = testCase.pageID.flatMap { LabPages.page(withID: $0) }
        let moduleValue = relatedPage?.moduleTag ?? L10n.tr("v02.value.moduleFallback")
        let moduleRow = JGSKeyValueRowView(
            key: L10n.tr("v02.row.module"),
            value: moduleValue,
            monospaced: relatedPage != nil,
            onCopy: { [weak self] in self?.copyValue(moduleValue) }
        )
        moduleRow.accessibilityIdentifier = "v02.row.module"
        moduleRow.valueAccessibilityIdentifier = "v02.value.module"

        let pageValue: String
        if let pageID = testCase.pageID {
            if let relatedPage {
                pageValue = "\(pageID) · \(relatedPage.title)"
            } else {
                pageValue = pageID
            }
        } else {
            pageValue = L10n.tr("v02.value.none")
        }
        let pageRow = JGSKeyValueRowView(
            key: L10n.tr("v02.row.page"),
            value: pageValue,
            monospaced: testCase.pageID != nil,
            onCopy: testCase.pageID == nil ? nil : { [weak self] in self?.copyValue(pageValue) }
        )
        pageRow.accessibilityIdentifier = "v02.row.page"
        pageRow.valueAccessibilityIdentifier = "v02.value.page"

        let pageHint = LabUI.captionLabel(L10n.tr("v02.page.hint"), color: JGSTheme.textTertiary)
        pageHint.accessibilityIdentifier = "v02.label.pageHint"

        var views: [UIView] = [badgeRow, titleLabel, LabUI.separator(), moduleRow, pageRow, pageHint]
        if testCase.type == .manual {
            let typeNote = LabUI.captionLabel(L10n.tr("v02.type.manualNote"), color: JGSTheme.statePending)
            typeNote.accessibilityIdentifier = "v02.label.typeNote"
            views.append(typeNote)
        } else if testCase.type == .uiTest {
            let typeNote = LabUI.captionLabel(L10n.tr("v02.type.uiTestNote"), color: JGSTheme.textSecondary)
            typeNote.accessibilityIdentifier = "v02.label.typeNote"
            views.append(typeNote)
        }

        let card = addCard(spacing: 10, views: views)
        card.accessibilityIdentifier = "v02.card.case"
    }

    private func buildDescriptionCards(_ testCase: VerificationCase) {
        let purposeTitle = LabUI.sectionTitle(L10n.tr("v02.section.purpose"))
        purposeTitle.accessibilityIdentifier = "v02.section.purpose"
        let purposeLabel = LabUI.bodyLabel(testCase.purpose)
        purposeLabel.accessibilityIdentifier = "v02.label.purpose"
        let purposeCard = addCard(spacing: 8, views: [purposeTitle, purposeLabel])
        purposeCard.accessibilityIdentifier = "v02.card.purpose"

        let preconditionTitle = LabUI.sectionTitle(L10n.tr("v02.section.precondition"))
        preconditionTitle.accessibilityIdentifier = "v02.section.precondition"
        let preconditionKey: String
        switch testCase.type {
        case .automated: preconditionKey = "v02.precondition.automated"
        case .uiTest: preconditionKey = "v02.precondition.uiTest"
        case .manual: preconditionKey = "v02.precondition.manual"
        }
        let preconditionLabel = LabUI.bodyLabel(L10n.tr(preconditionKey))
        preconditionLabel.accessibilityIdentifier = "v02.label.precondition"
        let preconditionCard = addCard(spacing: 8, views: [preconditionTitle, preconditionLabel])
        preconditionCard.accessibilityIdentifier = "v02.card.precondition"

        let stepsTitle = LabUI.sectionTitle(L10n.tr("v02.section.steps"))
        stepsTitle.accessibilityIdentifier = "v02.section.steps"
        var stepViews: [UIView] = [stepsTitle]
        let steps = stepsFor(testCase)
        for (index, step) in steps.enumerated() {
            let label = LabUI.bodyLabel("\(index + 1). \(step)")
            label.accessibilityIdentifier = "v02.step.\(index + 1)"
            stepViews.append(label)
        }
        let stepsCard = addCard(spacing: 8, views: stepViews)
        stepsCard.accessibilityIdentifier = "v02.card.steps"

        let expectedTitle = LabUI.sectionTitle(L10n.tr("v02.section.expected"))
        expectedTitle.accessibilityIdentifier = "v02.section.expected"
        let expectedLabel = LabUI.bodyLabel(testCase.expected)
        expectedLabel.accessibilityIdentifier = "v02.label.expected"
        let expectedCard = addCard(spacing: 8, views: [expectedTitle, expectedLabel])
        expectedCard.accessibilityIdentifier = "v02.card.expected"
    }

    private func stepsFor(_ testCase: VerificationCase) -> [String] {
        switch testCase.type {
        case .automated:
            return [
                L10n.tr("v02.step.automated.1", [testCase.id]),
                L10n.tr("v02.step.automated.2"),
                L10n.tr("v02.step.automated.3"),
            ]
        case .uiTest:
            return [
                L10n.tr("v02.step.uiTest.1"),
                L10n.tr("v02.step.uiTest.2", [testCase.id]),
                L10n.tr("v02.step.uiTest.3"),
            ]
        case .manual:
            return [
                L10n.tr("v02.step.manual.1"),
                L10n.tr("v02.step.manual.2"),
                L10n.tr("v02.step.manual.3"),
            ]
        }
    }

    private func buildResultCard(_ testCase: VerificationCase) {
        let title = LabUI.sectionTitle(L10n.tr("v02.section.result"))
        title.accessibilityIdentifier = "v02.section.result"

        statusBadge.textAccessibilityIdentifier = "v02.badge.status"
        let topRow = LabUI.horizontalStack(spacing: 8, alignment: .center, views: [title, LabUI.spacer(), statusBadge])

        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.font = JGSTheme.Fonts.caption
        durationLabel.textColor = JGSTheme.textTertiary
        durationLabel.numberOfLines = 0
        durationLabel.accessibilityIdentifier = "v02.label.duration"

        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        messageLabel.font = JGSTheme.Fonts.body
        messageLabel.textColor = JGSTheme.textPrimary
        messageLabel.numberOfLines = 0
        messageLabel.accessibilityIdentifier = "v02.label.message"

        actualLabel.translatesAutoresizingMaskIntoConstraints = false
        actualLabel.font = JGSTheme.Fonts.mono
        actualLabel.textColor = JGSTheme.textSecondary
        actualLabel.numberOfLines = 0
        actualLabel.lineBreakMode = .byCharWrapping
        actualLabel.accessibilityIdentifier = "v02.label.actual"

        manualNoteLabel.translatesAutoresizingMaskIntoConstraints = false
        manualNoteLabel.font = JGSTheme.Fonts.secondary
        manualNoteLabel.textColor = JGSTheme.textSecondary
        manualNoteLabel.numberOfLines = 0
        manualNoteLabel.accessibilityIdentifier = "v02.label.manualNote"
        manualNoteLabel.isHidden = true

        let card = addCard(spacing: 8, views: [topRow, durationLabel, messageLabel, LabUI.separator(), actualLabel, manualNoteLabel])
        card.accessibilityIdentifier = "v02.card.result"
    }

    private func buildActionCard(_ testCase: VerificationCase) {
        var views: [UIView] = []

        switch testCase.type {
        case .automated, .uiTest:
            let button = JGSPrimaryButton(title: L10n.tr("v02.action.run"), symbolName: "play.fill")
            button.accessibilityIdentifier = "v02.button.runCase"
            button.addTarget(self, action: #selector(handleRunCase), for: .touchUpInside)
            runButton = button
            views.append(button)
        case .manual:
            let hint = LabUI.captionLabel(L10n.tr("v02.note.hint"))
            hint.accessibilityIdentifier = "v02.label.noteHint"
            views.append(hint)

            configureNoteField()
            views.append(noteField)

            let passedButton = JGSPrimaryButton(title: L10n.tr("v02.action.markPassed"), symbolName: "checkmark.circle.fill")
            passedButton.accessibilityIdentifier = "v02.button.markPassed"
            passedButton.addTarget(self, action: #selector(handleMarkPassed), for: .touchUpInside)

            let failedButton = LabDangerButton(title: L10n.tr("v02.action.markFailed"), symbolName: "xmark.circle.fill")
            failedButton.accessibilityIdentifier = "v02.button.markFailed"
            failedButton.addTarget(self, action: #selector(handleMarkFailed), for: .touchUpInside)

            let pendingButton = JGSSecondaryButton(title: L10n.tr("v02.action.markPending"), symbolName: "questionmark.circle.fill")
            pendingButton.accessibilityIdentifier = "v02.button.markPending"
            pendingButton.addTarget(self, action: #selector(handleMarkPending), for: .touchUpInside)

            markButtons = [passedButton, failedButton, pendingButton]
            let buttonRow = LabUI.horizontalStack(spacing: 8, alignment: .fill, views: [passedButton, failedButton, pendingButton])
            buttonRow.distribution = .fillEqually
            views.append(buttonRow)
        }

        let card = addCard(spacing: 10, views: views)
        card.accessibilityIdentifier = "v02.card.action"
    }

    private func configureNoteField() {
        noteField.translatesAutoresizingMaskIntoConstraints = false
        noteField.accessibilityIdentifier = "v02.textField.note"
        noteField.placeholder = L10n.tr("v02.note.placeholder")
        noteField.font = JGSTheme.Fonts.body
        noteField.textColor = JGSTheme.textPrimary
        noteField.backgroundColor = JGSTheme.bgElevated
        noteField.layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        noteField.layer.cornerCurve = .continuous
        noteField.layer.borderWidth = 0.5
        noteField.layer.borderColor = JGSTheme.separator.resolvedColor(with: traitCollection).cgColor
        noteField.returnKeyType = .done
        noteField.delegate = self
        noteField.clearButtonMode = .whileEditing
        noteField.addTarget(self, action: #selector(handleNoteChanged(_:)), for: .editingChanged)
        noteField.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true

        let padding = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        noteField.leftView = padding
        noteField.leftViewMode = .always

        if let testCase = currentCase {
            let existing = ReportStore.shared.recentReport?.caseResult(for: testCase.id)?.manualNote
            noteField.text = noteDrafts[testCase.id] ?? existing ?? ""
        }
    }

    // MARK: - Dynamic State

    @objc private func handleCenterUpdate(_ notification: Notification) {
        refreshResult()
    }

    private var resultSnapshot: (status: VerificationStatus, result: VerificationResult?) {
        guard let testCase = currentCase else { return (.notRun, nil) }
        let center = VerificationCenter.shared
        if center.isCaseRunning(testCase.id) {
            return (.running, nil)
        }
        if let inMemory = center.result(for: testCase.id) {
            return (inMemory.status, inMemory)
        }
        if let persisted = ReportStore.shared.recentReport?.caseResult(for: testCase.id) {
            return (persisted.status, persisted.asVerificationResult())
        }
        return (.notRun, nil)
    }

    private func refreshResult() {
        guard let testCase = currentCase else { return }
        let center = VerificationCenter.shared
        let snapshot = resultSnapshot
        let status = snapshot.status
        let result = snapshot.result

        LabStatusPresentation.apply(status, to: statusBadge)

        if status == .running {
            durationLabel.text = L10n.tr("v02.result.duration", ["—"])
            messageLabel.text = L10n.tr("verification.status.running")
            messageLabel.textColor = JGSTheme.brandPrimary
            actualLabel.text = L10n.tr("v02.result.actual", ["—"])
            manualNoteLabel.isHidden = true
        } else if let result {
            durationLabel.text = L10n.tr("v02.result.duration", [ReportExporter.durationText(result.durationMs)])
            messageLabel.text = result.message
            messageLabel.textColor = result.status == .failed ? JGSTheme.stateFail : JGSTheme.textPrimary
            let actualText = (result.actual?.isEmpty == false) ? (result.actual ?? "") : L10n.tr("v02.result.actual.empty")
            actualLabel.text = L10n.tr("v02.result.actual", [actualText])
            if let note = result.manualNote, !note.isEmpty {
                manualNoteLabel.text = L10n.tr("v02.result.manualNote", [note])
                manualNoteLabel.isHidden = false
            } else {
                manualNoteLabel.text = nil
                manualNoteLabel.isHidden = true
            }
        } else {
            durationLabel.text = L10n.tr("v02.result.duration", ["—"])
            messageLabel.text = L10n.tr("v02.result.notRun")
            messageLabel.textColor = JGSTheme.textSecondary
            actualLabel.text = L10n.tr("v02.result.actual", ["—"])
            manualNoteLabel.isHidden = true
        }

        let busy = center.isRunning
        runButton?.isEnabled = !busy
        runButton?.updateTitle(busy ? L10n.tr("verification.running") : L10n.tr("v02.action.run"))
        markButtons.forEach { $0.isEnabled = !busy }
        noteField.isEnabled = !busy

        if testCase.type == .manual, noteField.text != (noteDrafts[testCase.id] ?? "") {
            // Keep the field in sync when a result loads from disk; do not stomp on active typing.
            if !noteField.isFirstResponder {
                let existing = result?.manualNote ?? ""
                noteField.text = noteDrafts[testCase.id] ?? existing
            }
        }
    }

    // MARK: - Actions

    @objc private func handleChooseCase() {
        let picker = V02CasePickerViewController()
        picker.onSelect = { [weak self] caseID in
            guard let self else { return }
            V02CaseDetailViewController.selectedCaseID = caseID
            self.noteDrafts.removeValue(forKey: caseID)
            self.renderPage()
            self.scrollView.setContentOffset(CGPoint(x: 0, y: -self.scrollView.adjustedContentInset.top), animated: false)
        }
        navigationController?.pushViewController(picker, animated: true)
    }

    @objc private func handleRunCase() {
        guard let testCase = currentCase else { return }
        let center = VerificationCenter.shared
        guard !center.isRunning else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.busy"))
            return
        }
        Task { [weak self] in
            _ = await VerificationCenter.shared.run(caseIDs: [testCase.id])
            await MainActor.run { [weak self] in
                guard let self, let result = VerificationCenter.shared.result(for: testCase.id) else { return }
                let statusText = LabStatusPresentation.text(for: result.status)
                if result.status == .failed {
                    JGSToast.show(withMessage: L10n.tr("v02.toast.failed", [testCase.id, result.message]))
                } else {
                    JGSToast.show(withMessage: L10n.tr("v02.toast.finished", [testCase.id, statusText]))
                }
                self.refreshResult()
            }
        }
    }

    @objc private func handleMarkPassed() {
        markCurrentCase(status: .passed)
    }

    @objc private func handleMarkFailed() {
        markCurrentCase(status: .failed)
    }

    @objc private func handleMarkPending() {
        markCurrentCase(status: .pendingManual)
    }

    private func markCurrentCase(status: VerificationStatus) {
        guard let testCase = currentCase else { return }
        let center = VerificationCenter.shared
        guard !center.isRunning else {
            JGSToast.show(withMessage: L10n.tr("v01.toast.busy"))
            return
        }
        let note = (noteField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if note.count > ReportSanitizer.maxManualNoteLength {
            JGSToast.show(withMessage: L10n.tr("report.error.noteTooLong", [ReportSanitizer.maxManualNoteLength]))
            return
        }
        let success = center.markManual(caseID: testCase.id, status: status, note: note)
        if success {
            noteDrafts[testCase.id] = note
            JGSToast.show(withMessage: L10n.tr("v02.toast.marked", [testCase.id, LabStatusPresentation.text(for: status)]))
        } else {
            JGSToast.show(withMessage: center.lastErrorMessage ?? L10n.tr("v02.toast.markFailed"))
        }
        refreshResult()
    }

    @objc private func handleNoteChanged(_ field: UITextField) {
        guard let text = field.text else { return }
        if text.count > ReportSanitizer.maxManualNoteLength {
            field.text = String(text.prefix(ReportSanitizer.maxManualNoteLength))
        }
        if let id = currentCase?.id {
            noteDrafts[id] = field.text ?? ""
        }
    }

    private func copyValue(_ value: String) {
        UIPasteboard.general.string = value
        JGSToast.show(withMessage: L10n.tr("v02.toast.copied", [value]))
    }

    // MARK: - Keyboard

    @objc private func handleKeyboardWillChange(_ notification: Notification) {
        guard let frame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
        let converted = view.convert(frame, from: nil)
        let overlap = max(0, view.bounds.maxY - converted.minY)
        scrollView.contentInset.bottom = overlap
        scrollView.verticalScrollIndicatorInsets.bottom = overlap
        if noteField.isFirstResponder {
            let target = noteField.convert(noteField.bounds, to: scrollView).insetBy(dx: 0, dy: -24)
            scrollView.scrollRectToVisible(target, animated: true)
        }
    }

    @objc private func handleKeyboardWillHide(_ notification: Notification) {
        scrollView.contentInset.bottom = 0
        scrollView.verticalScrollIndicatorInsets.bottom = 0
    }
}

extension V02CaseDetailViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        let current = textField.text ?? ""
        guard let swiftRange = Range(range, in: current) else { return true }
        let updated = current.replacingCharacters(in: swiftRange, with: string)
        return updated.count <= ReportSanitizer.maxManualNoteLength
    }
}

// MARK: - Case Picker

/// Modal list used by V02 "选择用例" to switch between registered cases.
private final class V02CasePickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    var onSelect: ((String) -> Void)?

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let groups: [(group: VerificationGroup, cases: [VerificationCase])] = VerificationGroup.allCases.compactMap { group in
        let cases = VerificationCaseCatalog.cases(in: group)
        return cases.isEmpty ? nil : (group, cases)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L10n.tr("v02.picker.title")
        view.backgroundColor = JGSTheme.bgCanvas

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = JGSTheme.bgCanvas
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 52
        tableView.accessibilityIdentifier = "v02.picker.table"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "V02CasePickerCell")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        groups.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        groups[section].cases.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        VerificationGroupPresentation.title(for: groups[section].group)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "V02CasePickerCell", for: indexPath)
        let testCase = groups[indexPath.section].cases[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = "\(testCase.id)  \(testCase.title)"
        config.secondaryText = "\(LabCaseTypePresentation.text(for: testCase.type)) · \(testCase.purpose)"
        config.textProperties.color = JGSTheme.textPrimary
        config.secondaryTextProperties.color = JGSTheme.textSecondary
        config.secondaryTextProperties.numberOfLines = 2
        cell.contentConfiguration = config
        cell.backgroundColor = JGSTheme.bgCard
        cell.accessibilityIdentifier = "v02.picker.cell.\(testCase.id)"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let caseID = groups[indexPath.section].cases[indexPath.row].id
        onSelect?(caseID)
        navigationController?.popViewController(animated: true)
    }
}
