//
//  D06ReachabilityViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:27.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D06 网络与可达性页，展示网络状态并演示多监听者。
//

import UIKit
import JGSourceBase

/// D06 网络与可达性 — reachability status and multi-observer demo (PRD §5.1 D06).
final class D06ReachabilityViewController: JGSBasePageViewController {

    private static let maxCallbacks = 5
    private static let maxEvents = 10
    private static let placeholder = "—"

    private struct CallbackRecord {
        let time: Date
        let status: JGSReachabilityStatus
    }

    private struct StatusEvent {
        let time: Date
        var status: JGSReachabilityStatus
        var sources: [String]
    }

    private let heroView = D06HeroCardView(pageID: "D06", symbolName: "wifi")
    private let reachability = JGSReachability.sharedInstance()
    private var rows: [String: JGSKeyValueRowView] = [:]

    private let observerABadge = JGSStatusBadgeView(style: .pass, text: "—")
    private let observerBBadge = JGSStatusBadgeView(style: .pass, text: "—")
    private let observerACountLabel = UILabel()
    private let observerBCountLabel = UILabel()
    private let observerAListStack = UIStackView()
    private let observerBListStack = UIStackView()
    private let eventListStack = UIStackView()
    private let eventCountLabel = UILabel()
    private var removeAButton: JGSSecondaryButton?
    private var removeBButton: JGSSecondaryButton?
    private var clearEventsButton: JGSSecondaryButton?

    // Desired registration state (survives tab switches) vs. active state in the library.
    private var isARegistered = true
    private var isBRegistered = true
    private var activeObserverA = false
    private var activeObserverB = false

    private var callbacksA: [CallbackRecord] = []
    private var callbacksB: [CallbackRecord] = []
    private var events: [StatusEvent] = []

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter
    }()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        heroView.configure(title: page.title, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)

        buildStatusCard()
        buildObserverCards()
        buildObserverActionsCard()
        buildEventLogCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d06.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReachabilityNotification(_:)),
            name: NSNotification.Name.JGSReachabilityStatusChanged,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReachabilityNotification(_:)),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )

        reachability.startMonitor()
        registerObserverAIfNeeded()
        registerObserverBIfNeeded()
        updateObserversUI()
        updateEventLogUI()
        refreshStatus()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reachability.startMonitor()
        registerObserverAIfNeeded()
        registerObserverBIfNeeded()
        updateObserversUI()
        refreshStatus()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Stop receiving callbacks while the page is off screen; registration intent is preserved.
        unregisterObserverA()
        unregisterObserverB()
    }

    deinit {
        unregisterObserverA()
        unregisterObserverB()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Build

    private func buildStatusCard() {
        let heading = makeHeading(L10n.tr("d06.section.status"), id: "d06.section.status")
        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: "reachabilityStatus", id: "reachabilityStatus", monospaced: false),
            makeRow(key: "reachable", id: "reachable", monospaced: false),
            makeRow(key: "reachableViaWiFi", id: "reachableViaWiFi", monospaced: false),
            makeRow(key: "reachableViaWWAN", id: "reachableViaWWAN", monospaced: false),
            makeRow(key: "wwanType", id: "wwanType", monospaced: false),
            makeRow(key: "reachabilityStatusString", id: "reachabilityStatusString", monospaced: false),
            makeRow(key: L10n.tr("d06.row.rawStatusString"), id: "rawStatusString", monospaced: true),
        ], to: stack)

        let refresh = JGSSecondaryButton(title: L10n.tr("d06.action.refresh"), symbolName: "arrow.clockwise")
        refresh.accessibilityIdentifier = "d06.button.refresh"
        refresh.addTarget(self, action: #selector(handleRefreshStatus), for: .touchUpInside)
        stack.setCustomSpacing(12, after: stack.arrangedSubviews.last ?? heading)
        stack.addArrangedSubview(refresh)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d06.card.status"
    }

    private func buildObserverCards() {
        addObserverCard(
            letter: "A",
            title: L10n.tr("d06.observerA.title"),
            statusBadge: observerABadge,
            badgeID: "d06.badge.observerA",
            countLabel: observerACountLabel,
            countID: "d06.label.observerACount",
            listStack: observerAListStack,
            listID: "d06.list.observerA",
            cardID: "d06.card.observerA",
            sectionID: "d06.section.observerA"
        )
        addObserverCard(
            letter: "B",
            title: L10n.tr("d06.observerB.title"),
            statusBadge: observerBBadge,
            badgeID: "d06.badge.observerB",
            countLabel: observerBCountLabel,
            countID: "d06.label.observerBCount",
            listStack: observerBListStack,
            listID: "d06.list.observerB",
            cardID: "d06.card.observerB",
            sectionID: "d06.section.observerB"
        )
    }

    private func addObserverCard(
        letter: String,
        title: String,
        statusBadge: JGSStatusBadgeView,
        badgeID: String,
        countLabel: UILabel,
        countID: String,
        listStack: UIStackView,
        listID: String,
        cardID: String,
        sectionID: String
    ) {
        let letterBadge = JGSBadgeView(text: letter, color: JGSTheme.brandPrimary, monospacedDigits: true)
        letterBadge.textAccessibilityIdentifier = "\(cardID).letter"

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.textPrimary
        titleLabel.numberOfLines = 0
        titleLabel.text = title
        titleLabel.accessibilityIdentifier = sectionID
        titleLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let spacer = UIView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)

        statusBadge.textAccessibilityIdentifier = badgeID
        let headerRow = UIStackView(arrangedSubviews: [letterBadge, titleLabel, spacer, statusBadge])
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center

        countLabel.translatesAutoresizingMaskIntoConstraints = false
        countLabel.font = JGSTheme.Fonts.caption
        countLabel.textColor = JGSTheme.textTertiary
        countLabel.numberOfLines = 0
        countLabel.accessibilityIdentifier = countID

        listStack.translatesAutoresizingMaskIntoConstraints = false
        listStack.axis = .vertical
        listStack.spacing = 6
        listStack.alignment = .fill
        listStack.accessibilityIdentifier = listID

        let card = addCard(spacing: 10, views: [headerRow, countLabel, listStack])
        card.accessibilityIdentifier = cardID
    }

    private func buildObserverActionsCard() {
        let heading = makeHeading(L10n.tr("d06.section.actions"), id: "d06.section.actions")

        let hint = UILabel()
        hint.translatesAutoresizingMaskIntoConstraints = false
        hint.font = JGSTheme.Fonts.body
        hint.textColor = JGSTheme.textPrimary
        hint.numberOfLines = 0
        hint.text = L10n.tr("d06.hint.airplane")
        hint.accessibilityIdentifier = "d06.label.hint"

        let removeA = JGSSecondaryButton(title: L10n.tr("d06.action.removeA"), symbolName: "minus.circle")
        removeA.accessibilityIdentifier = "d06.button.removeA"
        removeA.addTarget(self, action: #selector(handleRemoveA), for: .touchUpInside)
        removeAButton = removeA

        let removeB = JGSSecondaryButton(title: L10n.tr("d06.action.removeB"), symbolName: "minus.circle")
        removeB.accessibilityIdentifier = "d06.button.removeB"
        removeB.addTarget(self, action: #selector(handleRemoveB), for: .touchUpInside)
        removeBButton = removeB

        let removeRow = UIStackView(arrangedSubviews: [removeA, removeB])
        removeRow.axis = .horizontal
        removeRow.spacing = 12
        removeRow.distribution = .fillEqually
        removeRow.alignment = .fill

        let reregister = JGSPrimaryButton(title: L10n.tr("d06.action.reregisterAll"), symbolName: "arrow.clockwise.circle")
        reregister.accessibilityIdentifier = "d06.button.reregisterAll"
        reregister.addTarget(self, action: #selector(handleReregisterAll), for: .touchUpInside)

        let note = UILabel()
        note.translatesAutoresizingMaskIntoConstraints = false
        note.font = JGSTheme.Fonts.caption
        note.textColor = JGSTheme.textTertiary
        note.numberOfLines = 0
        note.text = L10n.tr("d06.actions.note")
        note.accessibilityIdentifier = "d06.actions.note"

        let stack = makeSectionStack(heading: heading)
        stack.addArrangedSubview(hint)
        stack.setCustomSpacing(12, after: hint)
        stack.addArrangedSubview(removeRow)
        stack.setCustomSpacing(10, after: removeRow)
        stack.addArrangedSubview(reregister)
        stack.setCustomSpacing(10, after: reregister)
        stack.addArrangedSubview(note)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d06.card.observerActions"
    }

    private func buildEventLogCard() {
        let heading = makeHeading(L10n.tr("d06.section.events"), id: "d06.section.events")
        heading.setContentHuggingPriority(.defaultLow, for: .horizontal)

        let clear = JGSSecondaryButton(title: L10n.tr("d06.action.clear"), symbolName: "trash")
        clear.accessibilityIdentifier = "d06.button.clearEvents"
        clear.addTarget(self, action: #selector(handleClearEvents), for: .touchUpInside)
        clear.setContentHuggingPriority(.required, for: .horizontal)
        clear.setContentCompressionResistancePriority(.required, for: .horizontal)
        clearEventsButton = clear

        let headerSpacer = UIView()
        headerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let headerRow = UIStackView(arrangedSubviews: [heading, headerSpacer, clear])
        headerRow.axis = .horizontal
        headerRow.spacing = 8
        headerRow.alignment = .center

        eventCountLabel.translatesAutoresizingMaskIntoConstraints = false
        eventCountLabel.font = JGSTheme.Fonts.caption
        eventCountLabel.textColor = JGSTheme.textTertiary
        eventCountLabel.numberOfLines = 0
        eventCountLabel.accessibilityIdentifier = "d06.label.eventCount"

        eventListStack.translatesAutoresizingMaskIntoConstraints = false
        eventListStack.axis = .vertical
        eventListStack.spacing = 6
        eventListStack.alignment = .fill
        eventListStack.accessibilityIdentifier = "d06.list.events"

        let stack = UIStackView(arrangedSubviews: [headerRow, eventCountLabel, eventListStack])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 8
        stack.alignment = .fill

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d06.card.events"
    }

    private func makeHeading(_ title: String, id: String) -> UILabel {
        let heading = UILabel()
        heading.translatesAutoresizingMaskIntoConstraints = false
        heading.font = JGSTheme.Fonts.cardTitle
        heading.textColor = JGSTheme.textPrimary
        heading.numberOfLines = 0
        heading.text = title
        heading.accessibilityIdentifier = id
        return heading
    }

    private func makeSectionStack(heading: UILabel) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [heading])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 6
        stack.alignment = .fill
        stack.setCustomSpacing(10, after: heading)
        return stack
    }

    private func appendRows(_ newRows: [JGSKeyValueRowView], to stack: UIStackView) {
        for (index, row) in newRows.enumerated() {
            stack.addArrangedSubview(row)
            if index < newRows.count - 1 {
                let separator = UIView()
                separator.translatesAutoresizingMaskIntoConstraints = false
                separator.backgroundColor = JGSTheme.separator
                separator.heightAnchor.constraint(equalToConstant: JGSTheme.Metrics.separatorWidth).isActive = true
                stack.addArrangedSubview(separator)
            }
        }
    }

    private func makeRow(key: String, id: String, monospaced: Bool) -> JGSKeyValueRowView {
        let row = JGSKeyValueRowView(key: key, value: Self.placeholder, monospaced: monospaced)
        row.accessibilityIdentifier = "d06.row.\(id)"
        row.valueAccessibilityIdentifier = "d06.value.\(id)"
        rows[id] = row
        return row
    }

    // MARK: - Observer Registration

    private func registerObserverAIfNeeded() {
        guard isARegistered, !activeObserverA else { return }
        activeObserverA = true
        reachability.addObserver(self, statusChange: { [weak self] status in
            guard let self else { return }
            let deliver: () -> Void = { self.handleObserverACallback(status: status) }
            if Thread.isMainThread {
                deliver()
            } else {
                DispatchQueue.main.async(execute: deliver)
            }
        })
    }

    private func unregisterObserverA() {
        guard activeObserverA else { return }
        reachability.removeStatusChangeBlock(withObserver: self)
        activeObserverA = false
    }

    private func registerObserverBIfNeeded() {
        guard isBRegistered, !activeObserverB else { return }
        activeObserverB = true
        reachability.addObserver(self, selector: #selector(handleObserverBSelector(_:)))
    }

    private func unregisterObserverB() {
        guard activeObserverB else { return }
        reachability.removeSelector(withObserver: self)
        activeObserverB = false
    }

    @objc private func handleObserverBSelector(_ sender: JGSReachability) {
        let status = sender.reachabilityStatus
        let deliver: () -> Void = { [weak self] in
            guard let self else { return }
            self.handleObserverBCallback(status: status)
        }
        if Thread.isMainThread {
            deliver()
        } else {
            DispatchQueue.main.async(execute: deliver)
        }
    }

    // MARK: - Callbacks

    private func handleObserverACallback(status: JGSReachabilityStatus) {
        guard isARegistered else { return }
        let now = Date()
        callbacksA.insert(CallbackRecord(time: now, status: status), at: 0)
        if callbacksA.count > Self.maxCallbacks {
            callbacksA.removeLast(callbacksA.count - Self.maxCallbacks)
        }
        recordEvent(status: status, source: "A", at: now)
        updateObserverAList()
        updateObserverACount()
        refreshStatus()
    }

    private func handleObserverBCallback(status: JGSReachabilityStatus) {
        guard isBRegistered else { return }
        let now = Date()
        callbacksB.insert(CallbackRecord(time: now, status: status), at: 0)
        if callbacksB.count > Self.maxCallbacks {
            callbacksB.removeLast(callbacksB.count - Self.maxCallbacks)
        }
        recordEvent(status: status, source: "B", at: now)
        updateObserverBList()
        updateObserverBCount()
        refreshStatus()
    }

    private func recordEvent(status: JGSReachabilityStatus, source: String, at time: Date) {
        // A and B normally fire for the same change; merge them into one global event row.
        if var latest = events.first,
           latest.status == status,
           abs(time.timeIntervalSince(latest.time)) < 0.8 {
            if !latest.sources.contains(source) {
                latest.sources.append(source)
                events[0] = latest
            }
        } else {
            events.insert(StatusEvent(time: time, status: status, sources: [source]), at: 0)
            if events.count > Self.maxEvents {
                events.removeLast(events.count - Self.maxEvents)
            }
        }
        updateEventLogUI()
    }

    // MARK: - Actions

    @objc private func handleRemoveA() {
        isARegistered = false
        unregisterObserverA()
        updateObserversUI()
        JGSToast.show(withMessage: L10n.tr("d06.toast.removedA"))
    }

    @objc private func handleRemoveB() {
        isBRegistered = false
        unregisterObserverB()
        updateObserversUI()
        JGSToast.show(withMessage: L10n.tr("d06.toast.removedB"))
    }

    @objc private func handleReregisterAll() {
        unregisterObserverA()
        unregisterObserverB()
        isARegistered = true
        isBRegistered = true
        reachability.startMonitor()
        registerObserverAIfNeeded()
        registerObserverBIfNeeded()
        updateObserversUI()
        refreshStatus()
        JGSToast.show(withMessage: L10n.tr("d06.toast.reregistered"))
    }

    @objc private func handleRefreshStatus() {
        refreshStatus()
    }

    @objc private func handleClearEvents() {
        events.removeAll()
        updateEventLogUI()
    }

    @objc private func handleReachabilityNotification(_ notification: Notification) {
        let deliver: () -> Void = { [weak self] in
            guard let self else { return }
            self.refreshStatus()
        }
        if Thread.isMainThread {
            deliver()
        } else {
            DispatchQueue.main.async(execute: deliver)
        }
    }

    // MARK: - UI Updates

    private func refreshStatus() {
        guard isViewLoaded else { return }
        let status = reachability.reachabilityStatus
        let reachable = reachability.reachable
        let viaWiFi = reachability.reachableViaWiFi
        let viaWWAN = reachability.reachableViaWWAN
        let wwanType = reachability.wwanType
        let statusString = reachability.reachabilityStatusString

        setValue(statusDisplay(status), for: "reachabilityStatus")
        setValue(Self.boolText(reachable), for: "reachable")
        setValue(Self.boolText(viaWiFi), for: "reachableViaWiFi")
        setValue(Self.boolText(viaWWAN), for: "reachableViaWWAN")
        setValue(wwanDisplay(wwanType), for: "wwanType")
        setValue(localizedStatusText(from: statusString), for: "reachabilityStatusString")
        setValue(Self.nonEmpty(statusString), for: "rawStatusString")

        heroView.update(
            highlight: statusLocalizedName(status),
            meta: L10n.tr("d06.hero.meta", [
                Self.boolText(reachable),
                Self.boolText(viaWiFi),
                Self.boolText(viaWWAN),
            ]),
            badgeText: localizedStatusText(from: statusString)
        )
    }

    private func updateObserversUI() {
        observerABadge.update(
            style: isARegistered ? .pass : .neutral,
            text: L10n.tr(isARegistered ? "d06.observer.registered" : "d06.observer.removed")
        )
        observerBBadge.update(
            style: isBRegistered ? .pass : .neutral,
            text: L10n.tr(isBRegistered ? "d06.observer.registered" : "d06.observer.removed")
        )
        removeAButton?.isEnabled = isARegistered
        removeBButton?.isEnabled = isBRegistered
        updateObserverACount()
        updateObserverBCount()
        updateObserverAList()
        updateObserverBList()
    }

    private func updateObserverACount() {
        observerACountLabel.text = L10n.tr("d06.observer.count", [callbacksA.count, Self.maxCallbacks])
    }

    private func updateObserverBCount() {
        observerBCountLabel.text = L10n.tr("d06.observer.count", [callbacksB.count, Self.maxCallbacks])
    }

    private func updateObserverAList() {
        rebuildCallbackList(stack: observerAListStack, records: callbacksA, prefix: "d06.observerA")
    }

    private func updateObserverBList() {
        rebuildCallbackList(stack: observerBListStack, records: callbacksB, prefix: "d06.observerB")
    }

    private func rebuildCallbackList(stack: UIStackView, records: [CallbackRecord], prefix: String) {
        stack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if records.isEmpty {
            let empty = UILabel()
            empty.translatesAutoresizingMaskIntoConstraints = false
            empty.font = JGSTheme.Fonts.secondary
            empty.textColor = JGSTheme.textTertiary
            empty.numberOfLines = 0
            empty.text = L10n.tr("d06.observer.empty")
            empty.accessibilityIdentifier = "\(prefix).empty"
            stack.addArrangedSubview(empty)
            return
        }
        for (index, record) in records.enumerated() {
            let label = UILabel()
            label.translatesAutoresizingMaskIntoConstraints = false
            label.font = JGSTheme.Fonts.mono
            label.textColor = JGSTheme.textSecondary
            label.numberOfLines = 0
            label.text = L10n.tr("d06.callback.row", [
                Self.timeFormatter.string(from: record.time),
                callbackStatusDisplay(record.status),
            ])
            label.accessibilityIdentifier = "\(prefix).callback.\(index)"
            stack.addArrangedSubview(label)
        }
    }

    private func updateEventLogUI() {
        guard isViewLoaded else { return }
        eventCountLabel.text = L10n.tr("d06.events.count", [events.count, Self.maxEvents])
        clearEventsButton?.isEnabled = !events.isEmpty
        eventListStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        if events.isEmpty {
            let empty = UILabel()
            empty.translatesAutoresizingMaskIntoConstraints = false
            empty.font = JGSTheme.Fonts.secondary
            empty.textColor = JGSTheme.textTertiary
            empty.numberOfLines = 0
            empty.text = L10n.tr("d06.events.empty")
            empty.accessibilityIdentifier = "d06.events.empty"
            eventListStack.addArrangedSubview(empty)
            return
        }
        for (index, event) in events.enumerated() {
            let label = UILabel()
            label.translatesAutoresizingMaskIntoConstraints = false
            label.font = JGSTheme.Fonts.mono
            label.textColor = JGSTheme.textSecondary
            label.numberOfLines = 0
            label.text = L10n.tr("d06.event.row", [
                Self.timeFormatter.string(from: event.time),
                callbackStatusDisplay(event.status),
                event.sources.joined(separator: " / "),
            ])
            label.accessibilityIdentifier = "d06.events.entry.\(index)"
            eventListStack.addArrangedSubview(label)
        }
    }

    private func setValue(_ value: String, for id: String) {
        rows[id]?.updateValue(value)
    }

    // MARK: - Formatting

    private func statusRawName(_ status: JGSReachabilityStatus) -> String {
        switch status {
        case .notReachable: return "notReachable"
        case .viaWiFi: return "viaWiFi"
        case .viaWWAN: return "viaWWAN"
        @unknown default: return "unknown"
        }
    }

    private func statusLocalizedName(_ status: JGSReachabilityStatus) -> String {
        switch status {
        case .notReachable: return L10n.tr("d06.status.notReachable")
        case .viaWiFi: return L10n.tr("d06.status.viaWiFi")
        case .viaWWAN: return L10n.tr("d06.status.viaWWAN")
        @unknown default: return L10n.tr("d06.status.notReachable")
        }
    }

    private func statusDisplay(_ status: JGSReachabilityStatus) -> String {
        L10n.tr("d06.status.value", [statusRawName(status), String(status.rawValue), statusLocalizedName(status)])
    }

    private func callbackStatusDisplay(_ status: JGSReachabilityStatus) -> String {
        L10n.tr("d06.callback.status", [statusLocalizedName(status), statusRawName(status)])
    }

    private func wwanRawName(_ type: JGSWWANType) -> String {
        switch type {
        case .typeUnknown: return "unknown"
        case .typeGPRS: return "GPRS"
        case .type2G: return "2G"
        case .type3G: return "3G"
        case .type4G: return "4G"
        case .type5G: return "5G"
        @unknown default: return "unknown"
        }
    }

    private func wwanLocalizedName(_ type: JGSWWANType) -> String {
        switch type {
        case .typeUnknown: return L10n.tr("d06.wwan.unknown")
        case .typeGPRS: return L10n.tr("d06.wwan.gprs")
        case .type2G: return L10n.tr("d06.wwan.twoG")
        case .type3G: return L10n.tr("d06.wwan.threeG")
        case .type4G: return L10n.tr("d06.wwan.fourG")
        case .type5G: return L10n.tr("d06.wwan.fiveG")
        @unknown default: return L10n.tr("d06.wwan.unknown")
        }
    }

    private func wwanDisplay(_ type: JGSWWANType) -> String {
        L10n.tr("d06.status.value", [wwanRawName(type), String(type.rawValue), wwanLocalizedName(type)])
    }

    private func localizedStatusText(from raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        switch trimmed {
        case "NoNetwork":
            return L10n.tr("d06.statusText.noNetwork")
        case "WiFi":
            return L10n.tr("d06.statusText.wifi")
        case "Mobile":
            return L10n.tr("d06.statusText.mobile")
        case "GPRS", "2G", "3G", "4G", "5G":
            return trimmed
        default:
            return trimmed.isEmpty ? Self.placeholder : trimmed
        }
    }

    private static func nonEmpty(_ value: String?, fallback: String = placeholder) -> String {
        guard let value else { return fallback }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty || trimmed == "(null)" || trimmed == "null" || trimmed == "nil" {
            return fallback
        }
        return trimmed
    }

    private static func boolText(_ value: Bool) -> String {
        L10n.tr(value ? "common.yes" : "common.no")
    }
}

// MARK: - Hero Card

/// Compact brand hero card shared in style across D02–D06.
private final class D06HeroCardView: UIView {

    private let gradientLayer = CAGradientLayer()
    private let iconTile: JGSIconTileView
    private let titleLabel = UILabel()
    private let idBadge: JGSBadgeView
    private let moduleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let highlightLabel = UILabel()
    private let metaLabel = UILabel()
    private let badge: JGSBadgeView

    init(pageID: String, symbolName: String) {
        iconTile = JGSIconTileView(symbolName: symbolName, side: 40, cornerRadius: 11)
        idBadge = JGSBadgeView(text: pageID, color: JGSTheme.heroTextPrimary, monospacedDigits: true)
        badge = JGSBadgeView(text: "—", color: JGSTheme.heroTextPrimary)
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgHero
        layer.cornerRadius = JGSTheme.Metrics.cardCornerRadius
        layer.cornerCurve = .continuous
        clipsToBounds = true

        gradientLayer.colors = [JGSTheme.bgHero.cgColor, JGSTheme.heroGradientAccent.cgColor]
        gradientLayer.startPoint = CGPoint(x: 0, y: 0)
        gradientLayer.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradientLayer, at: 0)

        let pid = pageID.lowercased()
        accessibilityIdentifier = "\(pid).hero"

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.cardTitle
        titleLabel.textColor = JGSTheme.heroTextPrimary
        titleLabel.numberOfLines = 0
        titleLabel.accessibilityIdentifier = "\(pid).hero.title"
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)

        idBadge.textAccessibilityIdentifier = "\(pid).hero.idBadge"

        moduleLabel.translatesAutoresizingMaskIntoConstraints = false
        moduleLabel.font = JGSTheme.Fonts.mono
        moduleLabel.textColor = JGSTheme.heroTextSecondary
        moduleLabel.numberOfLines = 0
        moduleLabel.accessibilityIdentifier = "\(pid).hero.module"

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = JGSTheme.Fonts.secondary
        subtitleLabel.textColor = JGSTheme.heroTextSecondary
        subtitleLabel.numberOfLines = 0
        subtitleLabel.accessibilityIdentifier = "\(pid).hero.subtitle"

        highlightLabel.translatesAutoresizingMaskIntoConstraints = false
        highlightLabel.font = JGSTheme.Fonts.pageTitle
        highlightLabel.textColor = JGSTheme.heroTextPrimary
        highlightLabel.numberOfLines = 0
        highlightLabel.accessibilityIdentifier = "\(pid).hero.highlight"

        metaLabel.translatesAutoresizingMaskIntoConstraints = false
        metaLabel.font = JGSTheme.Fonts.secondary
        metaLabel.textColor = JGSTheme.heroTextSecondary
        metaLabel.numberOfLines = 0
        metaLabel.accessibilityIdentifier = "\(pid).hero.meta"

        badge.textAccessibilityIdentifier = "\(pid).hero.badge"

        let titleSpacer = UIView()
        titleSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let titleRow = UIStackView(arrangedSubviews: [titleLabel, idBadge, titleSpacer])
        titleRow.axis = .horizontal
        titleRow.spacing = 6
        titleRow.alignment = .center

        let headerText = UIStackView(arrangedSubviews: [titleRow, moduleLabel])
        headerText.axis = .vertical
        headerText.spacing = 3
        headerText.alignment = .fill

        let topRow = UIStackView(arrangedSubviews: [iconTile, headerText])
        topRow.axis = .horizontal
        topRow.spacing = 12
        topRow.alignment = .center

        let badgeSpacer = UIView()
        badgeSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let badgeRow = UIStackView(arrangedSubviews: [badge, badgeSpacer])
        badgeRow.axis = .horizontal
        badgeRow.spacing = 8
        badgeRow.alignment = .center

        let mainStack = UIStackView(arrangedSubviews: [
            topRow, subtitleLabel, highlightLabel, metaLabel, badgeRow,
        ])
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.axis = .vertical
        mainStack.alignment = .fill
        mainStack.spacing = 8
        mainStack.setCustomSpacing(12, after: topRow)
        mainStack.setCustomSpacing(4, after: highlightLabel)
        mainStack.setCustomSpacing(10, after: metaLabel)
        addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 16),
            mainStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -16),
            mainStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradientLayer.frame = bounds
    }

    func configure(title: String, moduleTag: String, subtitle: String) {
        titleLabel.text = title
        moduleLabel.text = moduleTag
        subtitleLabel.text = subtitle
    }

    func update(highlight: String, meta: String, badgeText: String) {
        highlightLabel.text = highlight
        metaLabel.text = meta
        badge.updateText(badgeText)
    }
}
