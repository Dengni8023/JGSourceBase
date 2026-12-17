//
//  D04WindowSafeAreaViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:25.
//  Modified by 梅继高 on 2026/12/17 00:25.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：D04 窗口与安全区页，展示不同形态下窗口几何、安全区与比例示意图。
//

import UIKit
import JGSourceBase

/// D04 窗口与安全区 — window geometry and safe area across form factors (PRD §5.1 D04).
final class D04WindowSafeAreaViewController: JGSBasePageViewController {

    private static let placeholder = "—"

    private let heroView = D04HeroCardView(pageID: "D04", symbolName: "rectangle.dashed")
    private let diagramView = D04GeometryDiagramView()
    private var rows: [String: JGSKeyValueRowView] = [:]
    private var pendingRefresh: DispatchWorkItem?
    private var lastLayoutSize: CGSize = .zero

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        heroView.configure(title: page.title, moduleTag: page.moduleTag, subtitle: page.subtitle)
        contentStack.addArrangedSubview(heroView)

        buildDiagramCard()
        buildValuesCard()
        buildNotesCard()

        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("d04.footer"))

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnvironmentChange(_:)),
            name: UIDevice.orientationDidChangeNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnvironmentChange(_:)),
            name: NSNotification.Name.JGSDevicePostureDidChange,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnvironmentChange(_:)),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )

        reloadGeometry()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadGeometry()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        scheduleRefresh()
    }

    deinit {
        pendingRefresh?.cancel()
        NotificationCenter.default.removeObserver(self)
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        scheduleRefresh()
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            self?.scheduleRefresh()
        }
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.horizontalSizeClass != traitCollection.horizontalSizeClass
            || previousTraitCollection?.verticalSizeClass != traitCollection.verticalSizeClass
            || previousTraitCollection?.displayScale != traitCollection.displayScale {
            diagramView.setNeedsDisplay()
            scheduleRefresh()
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let size = view.bounds.size
        guard size.width > 0, size.height > 0 else { return }
        if lastLayoutSize == .zero {
            lastLayoutSize = size
            scheduleRefresh()
        } else if abs(size.width - lastLayoutSize.width) > 0.5 || abs(size.height - lastLayoutSize.height) > 0.5 {
            lastLayoutSize = size
            scheduleRefresh()
        }
    }

    // MARK: - Build

    private func buildDiagramCard() {
        let heading = makeHeading(L10n.tr("d04.section.diagram"), id: "d04.section.diagram")

        diagramView.translatesAutoresizingMaskIntoConstraints = false
        diagramView.heightAnchor.constraint(equalToConstant: 250).isActive = true

        let caption = UILabel()
        caption.translatesAutoresizingMaskIntoConstraints = false
        caption.font = JGSTheme.Fonts.caption
        caption.textColor = JGSTheme.textTertiary
        caption.numberOfLines = 0
        caption.text = L10n.tr("d04.diagram.caption")
        caption.accessibilityIdentifier = "d04.diagram.caption"

        let card = addCard(spacing: 10, views: [heading, diagramView, caption])
        card.accessibilityIdentifier = "d04.card.diagram"
    }

    private func buildValuesCard() {
        let heading = makeHeading(L10n.tr("d04.section.values"), id: "d04.section.values")
        let stack = makeSectionStack(heading: heading)
        appendRows([
            makeRow(key: "JGSWindowSize()", id: "windowSize", monospaced: true),
            makeRow(key: "JGSDisplayScale()", id: "displayScale", monospaced: true),
            makeRow(key: "JGSInterfaceOrientation()", id: "orientation", monospaced: false),
            makeRow(key: "JGSInterfaceOrientationIsPortrait()", id: "isPortrait", monospaced: false),
            makeRow(key: "JGSInterfaceOrientationIsLandscape()", id: "isLandscape", monospaced: false),
            makeRow(key: "JGSDevice.safeAreaInsets().top", id: "safeAreaTop", monospaced: true),
            makeRow(key: "JGSDevice.safeAreaInsets().left", id: "safeAreaLeft", monospaced: true),
            makeRow(key: "JGSDevice.safeAreaInsets().bottom", id: "safeAreaBottom", monospaced: true),
            makeRow(key: "JGSDevice.safeAreaInsets().right", id: "safeAreaRight", monospaced: true),
            makeRow(key: "JGSDevice.isFullScreen()", id: "isFullScreen", monospaced: false),
            makeRow(key: "JGSKeyWindow()?.bounds", id: "keyWindowBounds", monospaced: true),
            makeRow(key: "view.safeAreaInsets", id: "pageSafeArea", monospaced: false),
            makeRow(key: L10n.tr("d04.row.hinge"), id: "hinge", monospaced: true),
        ], to: stack)

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d04.card.values"
    }

    private func buildNotesCard() {
        let heading = makeHeading(L10n.tr("d04.section.notes"), id: "d04.section.notes")

        let intro = UILabel()
        intro.translatesAutoresizingMaskIntoConstraints = false
        intro.font = JGSTheme.Fonts.secondary
        intro.textColor = JGSTheme.textSecondary
        intro.numberOfLines = 0
        intro.text = L10n.tr("d04.notes.intro")
        intro.accessibilityIdentifier = "d04.notes.intro"

        let stack = UIStackView(arrangedSubviews: [heading, intro])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 10
        stack.alignment = .fill

        let items: [(titleKey: String, titleID: String, bodyKey: String, bodyID: String)] = [
            ("d04.notes.screen.title", "d04.notes.screen.title", "d04.notes.screen", "d04.notes.screen"),
            ("d04.notes.keyWindow.title", "d04.notes.keyWindow.title", "d04.notes.keyWindow", "d04.notes.keyWindow"),
            ("d04.notes.statusBarOrientation.title", "d04.notes.statusBarOrientation.title", "d04.notes.statusBarOrientation", "d04.notes.statusBarOrientation"),
        ]
        for item in items {
            let title = UILabel()
            title.translatesAutoresizingMaskIntoConstraints = false
            title.font = JGSTheme.Fonts.mono
            title.textColor = JGSTheme.textPrimary
            title.numberOfLines = 0
            title.text = L10n.tr(item.titleKey)
            title.accessibilityIdentifier = item.titleID

            let body = UILabel()
            body.translatesAutoresizingMaskIntoConstraints = false
            body.font = JGSTheme.Fonts.secondary
            body.textColor = JGSTheme.textSecondary
            body.numberOfLines = 0
            body.text = L10n.tr(item.bodyKey)
            body.accessibilityIdentifier = item.bodyID

            let itemStack = UIStackView(arrangedSubviews: [title, body])
            itemStack.axis = .vertical
            itemStack.spacing = 2
            itemStack.alignment = .fill
            stack.addArrangedSubview(itemStack)
        }

        let card = addCard(spacing: 12, views: [stack])
        card.accessibilityIdentifier = "d04.card.notes"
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
        row.accessibilityIdentifier = "d04.row.\(id)"
        row.valueAccessibilityIdentifier = "d04.value.\(id)"
        rows[id] = row
        return row
    }

    // MARK: - Refresh

    @objc private func handleEnvironmentChange(_ notification: Notification) {
        scheduleRefresh()
    }

    private func scheduleRefresh() {
        pendingRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self, self.viewIfLoaded?.window != nil else { return }
            self.reloadGeometry()
        }
        pendingRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
    }

    private func reloadGeometry() {
        guard isViewLoaded, let hostView = viewIfLoaded else { return }

        let keyWindow = JGSKeyWindow()
        let keyWindowBounds = keyWindow?.bounds
        let windowSize = keyWindowBounds?.size ?? JGSWindowSize()
        let insets = JGSDevice.safeAreaInsets()
        let displayScale = JGSDisplayScale()
        let orientation = JGSInterfaceOrientation()
        let isPortrait = JGSInterfaceOrientationIsPortrait()
        let isLandscape = JGSInterfaceOrientationIsLandscape()
        let isFullScreen = JGSDevice.isFullScreen()
        let pageInsets = hostView.safeAreaInsets
        let isFoldable = JGSDevice.isFoldableDevice()
        let hingeAvailable = JGSDevice.isHingeAvailable()
        let posture = JGSDevice.currentPosture()
        let hingeStatus = JGSDevice.currentHingeStatus()

        setValue(Self.format(size: windowSize), for: "windowSize")
        setValue(String(format: "%.2f", displayScale), for: "displayScale")
        setValue(Self.format(orientation: orientation), for: "orientation")
        setValue(Self.boolText(isPortrait), for: "isPortrait")
        setValue(Self.boolText(isLandscape), for: "isLandscape")
        setValue(Self.format(value: insets.top), for: "safeAreaTop")
        setValue(Self.format(value: insets.left), for: "safeAreaLeft")
        setValue(Self.format(value: insets.bottom), for: "safeAreaBottom")
        setValue(Self.format(value: insets.right), for: "safeAreaRight")
        setValue(Self.boolText(isFullScreen), for: "isFullScreen")
        if let bounds = keyWindowBounds {
            setValue(
                L10n.tr("d04.bounds.value", [
                    Self.format(value: bounds.origin.x),
                    Self.format(value: bounds.origin.y),
                    Self.format(value: bounds.size.width),
                    Self.format(value: bounds.size.height),
                ]),
                for: "keyWindowBounds"
            )
        } else {
            setValue(Self.placeholder, for: "keyWindowBounds")
        }
        setValue(
            L10n.tr("d01.safeArea.value", [
                Self.format(value: pageInsets.top),
                Self.format(value: pageInsets.left),
                Self.format(value: pageInsets.bottom),
                Self.format(value: pageInsets.right),
            ]),
            for: "pageSafeArea"
        )
        setValue(
            L10n.tr("d04.hinge.value", [
                Self.boolText(isFoldable),
                Self.boolText(hingeAvailable),
                Self.postureRawName(posture),
                Self.hingeRawName(hingeStatus),
            ]),
            for: "hinge"
        )

        let model = D04DiagramModel(
            windowSize: windowSize,
            safeArea: insets,
            pageInsets: pageInsets,
            isFoldable: isFoldable,
            isHingeAvailable: hingeAvailable,
            posture: posture,
            hingeStatus: hingeStatus
        )
        diagramView.update(model: model)
        diagramView.accessibilityLabel = L10n.tr("d04.diagram.a11y", [
            Self.format(value: windowSize.width),
            Self.format(value: windowSize.height),
            Self.format(value: insets.top),
            Self.format(value: insets.left),
            Self.format(value: insets.bottom),
            Self.format(value: insets.right),
            Self.boolText(isFoldable),
            Self.postureRawName(posture),
        ])

        heroView.update(
            highlight: Self.format(size: windowSize),
            meta: L10n.tr("d04.hero.meta", [
                Self.orientationName(orientation),
                Self.format(value: insets.top),
                Self.format(value: insets.bottom),
            ]),
            badgeText: Self.formBadgeText(isFoldable: isFoldable, posture: posture)
        )
    }

    private func setValue(_ value: String, for id: String) {
        rows[id]?.updateValue(value)
    }

    // MARK: - Formatting

    private static func boolText(_ value: Bool) -> String {
        L10n.tr(value ? "common.yes" : "common.no")
    }

    private static func format(value: CGFloat) -> String {
        String(format: "%.1f", value)
    }

    private static func format(size: CGSize) -> String {
        String(format: "%.1f × %.1f pt", size.width, size.height)
    }

    private static func orientationNameKey(_ orientation: UIInterfaceOrientation) -> String {
        switch orientation {
        case .portrait: return "d01.orientation.portrait"
        case .portraitUpsideDown: return "d01.orientation.portraitUpsideDown"
        case .landscapeLeft: return "d01.orientation.landscapeLeft"
        case .landscapeRight: return "d01.orientation.landscapeRight"
        case .unknown: return "d01.orientation.unknown"
        @unknown default: return "d01.orientation.unknown"
        }
    }

    private static func orientationRawName(_ orientation: UIInterfaceOrientation) -> String {
        switch orientation {
        case .portrait: return "portrait"
        case .portraitUpsideDown: return "portraitUpsideDown"
        case .landscapeLeft: return "landscapeLeft"
        case .landscapeRight: return "landscapeRight"
        case .unknown: return "unknown"
        @unknown default: return "unknown"
        }
    }

    private static func orientationName(_ orientation: UIInterfaceOrientation) -> String {
        L10n.tr(orientationNameKey(orientation))
    }

    private static func format(orientation: UIInterfaceOrientation) -> String {
        L10n.tr("d01.orientation.value", [orientationName(orientation), orientationRawName(orientation)])
    }

    private static func postureRawName(_ posture: JGSDevicePosture) -> String {
        switch posture {
        case .unknown: return "Unknown"
        case .folded: return "Folded"
        case .expandedPortrait: return "ExpandedPortrait"
        case .expandedLandscape: return "ExpandedLandscape"
        @unknown default: return "Unknown"
        }
    }

    private static func hingeRawName(_ status: JGSDeviceHingeStatus) -> String {
        switch status {
        case .unknown: return "Unknown"
        case .closed: return "Closed"
        case .partiallyOpen: return "PartiallyOpen"
        case .fullyOpen: return "FullyOpen"
        @unknown default: return "Unknown"
        }
    }

    private static func formBadgeText(isFoldable: Bool, posture: JGSDevicePosture) -> String {
        guard isFoldable else { return L10n.tr("d01.badge.normal") }
        switch posture {
        case .folded:
            return L10n.tr("d01.badge.folded")
        case .expandedPortrait, .expandedLandscape:
            return L10n.tr("d01.badge.expanded")
        default:
            return L10n.tr("d01.badge.foldable")
        }
    }
}

// MARK: - Geometry Diagram

private struct D04DiagramModel {
    let windowSize: CGSize
    let safeArea: UIEdgeInsets
    let pageInsets: UIEdgeInsets
    let isFoldable: Bool
    let isHingeAvailable: Bool
    let posture: JGSDevicePosture
    let hingeStatus: JGSDeviceHingeStatus
}

/// Proportionally scaled screen diagram: window frame, device safe area, page nav/tab bands and hinge line.
private final class D04GeometryDiagramView: UIView {

    private var model: D04DiagramModel?

    private static let edgeFont = UIFont.monospacedSystemFont(ofSize: 10, weight: .medium)
    private static let bandFont = UIFont.systemFont(ofSize: 10, weight: .semibold)
    private static let centerFont = UIFont.monospacedSystemFont(ofSize: 11, weight: .semibold)
    private static let hingeFont = UIFont.monospacedSystemFont(ofSize: 10, weight: .semibold)

    override init(frame: CGRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
        isAccessibilityElement = true
        accessibilityTraits = .image
        accessibilityIdentifier = "d04.diagram"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(model: D04DiagramModel) {
        self.model = model
        setNeedsDisplay()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        let bounds = self.bounds
        guard bounds.width > 20, bounds.height > 20 else { return }

        let traits = traitCollection
        let separator = JGSTheme.separator.resolvedColor(with: traits)
        let canvas = JGSTheme.bgCanvas.resolvedColor(with: traits)
        let brand = JGSTheme.brandPrimary.resolvedColor(with: traits)
        let secondary = JGSTheme.brandSecondary.resolvedColor(with: traits)
        let pending = JGSTheme.statePending.resolvedColor(with: traits)
        let textPrimary = JGSTheme.textPrimary.resolvedColor(with: traits)
        let textSecondary = JGSTheme.textSecondary.resolvedColor(with: traits)
        let textTertiary = JGSTheme.textTertiary.resolvedColor(with: traits)

        guard let model, model.windowSize.width > 0, model.windowSize.height > 0 else {
            drawCentered(
                text: L10n.tr("d04.diagram.empty"),
                in: bounds.insetBy(dx: 12, dy: 12),
                color: textTertiary,
                font: Self.bandFont
            )
            return
        }

        let available = bounds.insetBy(dx: 10, dy: 10)
        guard available.width > 10, available.height > 10 else { return }

        let scale = min(available.width / model.windowSize.width, available.height / model.windowSize.height)
        let size = CGSize(width: model.windowSize.width * scale, height: model.windowSize.height * scale)
        let screenRect = CGRect(
            x: available.midX - size.width / 2,
            y: available.midY - size.height / 2,
            width: size.width,
            height: size.height
        )

        // Outer window frame
        let outerPath = UIBezierPath(roundedRect: screenRect, cornerRadius: 8)
        ctx.saveGState()
        ctx.addPath(outerPath.cgPath)
        ctx.setFillColor(canvas.cgColor)
        ctx.fillPath()
        ctx.addPath(outerPath.cgPath)
        ctx.setStrokeColor(separator.cgColor)
        ctx.setLineWidth(1)
        ctx.strokePath()
        ctx.restoreGState()

        // Navigation bar occupied band (approximated with the page safe area top)
        let navBandHeight = min(max(0, model.pageInsets.top) * scale, screenRect.height / 2)
        if navBandHeight > 1 {
            let band = CGRect(x: screenRect.minX, y: screenRect.minY, width: screenRect.width, height: navBandHeight)
            ctx.saveGState()
            ctx.addPath(outerPath.cgPath)
            ctx.clip()
            ctx.setFillColor(brand.withAlphaComponent(0.16).cgColor)
            ctx.fill(band)
            ctx.restoreGState()
            if band.height >= 14 {
                drawCentered(
                    text: L10n.tr("d04.diagram.navBand", [Self.format(model.pageInsets.top)]),
                    in: band,
                    color: brand,
                    font: Self.bandFont
                )
            }
        }

        // Tab bar occupied band (approximated with the page safe area bottom)
        let tabBandHeight = min(max(0, model.pageInsets.bottom) * scale, screenRect.height / 2)
        if tabBandHeight > 1 {
            let band = CGRect(x: screenRect.minX, y: screenRect.maxY - tabBandHeight, width: screenRect.width, height: tabBandHeight)
            ctx.saveGState()
            ctx.addPath(outerPath.cgPath)
            ctx.clip()
            ctx.setFillColor(brand.withAlphaComponent(0.16).cgColor)
            ctx.fill(band)
            ctx.restoreGState()
            if band.height >= 14 {
                drawCentered(
                    text: L10n.tr("d04.diagram.tabBand", [Self.format(model.pageInsets.bottom)]),
                    in: band,
                    color: brand,
                    font: Self.bandFont
                )
            }
        }

        // Device safe area rect
        let safeLeft = max(0, model.safeArea.left) * scale
        let safeTop = max(0, model.safeArea.top) * scale
        let safeRight = max(0, model.safeArea.right) * scale
        let safeBottom = max(0, model.safeArea.bottom) * scale
        let safeRect = CGRect(
            x: screenRect.minX + safeLeft,
            y: screenRect.minY + safeTop,
            width: max(0, screenRect.width - safeLeft - safeRight),
            height: max(0, screenRect.height - safeTop - safeBottom)
        )
        let hasSafeRect = safeRect.width > 1 && safeRect.height > 1
        if hasSafeRect {
            ctx.saveGState()
            ctx.setFillColor(secondary.withAlphaComponent(0.10).cgColor)
            ctx.fill(safeRect)
            ctx.setStrokeColor(secondary.cgColor)
            ctx.setLineWidth(1.2)
            ctx.setLineDash(phase: 0, lengths: [4, 3])
            ctx.stroke(safeRect)
            ctx.restoreGState()
        }

        // Hinge center line (Duo expanded posture only)
        let isExpanded = model.isFoldable
            && (model.posture == .expandedPortrait || model.posture == .expandedLandscape)
        if isExpanded {
            let isLandscapeExpanded = model.posture == .expandedLandscape
            ctx.saveGState()
            ctx.addPath(outerPath.cgPath)
            ctx.clip()
            ctx.setStrokeColor(pending.cgColor)
            ctx.setLineWidth(1.5)
            ctx.setLineDash(phase: 0, lengths: [5, 4])
            ctx.beginPath()
            if isLandscapeExpanded {
                ctx.move(to: CGPoint(x: screenRect.midX, y: screenRect.minY))
                ctx.addLine(to: CGPoint(x: screenRect.midX, y: screenRect.maxY))
            } else {
                ctx.move(to: CGPoint(x: screenRect.minX, y: screenRect.midY))
                ctx.addLine(to: CGPoint(x: screenRect.maxX, y: screenRect.midY))
            }
            ctx.strokePath()
            ctx.restoreGState()

            let hingeLabel = L10n.tr("d04.diagram.hinge")
            if isLandscapeExpanded {
                drawText(
                    hingeLabel,
                    at: CGPoint(x: min(screenRect.midX + 4, bounds.maxX - 70), y: safeRect.minY + 3),
                    color: pending,
                    font: Self.hingeFont
                )
            } else {
                drawText(
                    hingeLabel,
                    at: CGPoint(x: safeRect.minX + 4, y: min(safeRect.midY + 4, bounds.maxY - 16)),
                    color: pending,
                    font: Self.hingeFont
                )
            }
        }

        // Center window size label
        let sizeText = L10n.tr("d04.diagram.size", [
            Self.format(model.windowSize.width),
            Self.format(model.windowSize.height),
        ])
        if safeRect.height > 70, safeRect.width > 60 {
            let centerRect = CGRect(
                x: safeRect.minX + 4,
                y: safeRect.midY - 24,
                width: safeRect.width - 8,
                height: 16
            )
            drawCentered(text: sizeText, in: centerRect, color: textPrimary, font: Self.centerFont)
        }

        // Edge annotations for the four safe area insets
        let edgeFont = Self.edgeFont
        if safeRect.height > 24 {
            drawText(
                L10n.tr("d04.diagram.edge.top", [Self.format(model.safeArea.top)]),
                at: CGPoint(x: safeRect.minX + 3, y: safeRect.minY + 2),
                color: textSecondary,
                font: edgeFont
            )
            drawTextRightAligned(
                L10n.tr("d04.diagram.edge.bottom", [Self.format(model.safeArea.bottom)]),
                rightEdge: safeRect.maxX - 3,
                y: safeRect.maxY - 14,
                color: textSecondary,
                font: edgeFont
            )
        }
        if safeRect.width > 44 {
            drawText(
                L10n.tr("d04.diagram.edge.left", [Self.format(model.safeArea.left)]),
                at: CGPoint(x: safeRect.minX + 3, y: safeRect.midY - 6),
                color: textSecondary,
                font: edgeFont
            )
            drawTextRightAligned(
                L10n.tr("d04.diagram.edge.right", [Self.format(model.safeArea.right)]),
                rightEdge: safeRect.maxX - 3,
                y: safeRect.midY + 6,
                color: textSecondary,
                font: edgeFont
            )
        }
    }

    // MARK: - Drawing Helpers

    private func drawText(_ text: String, at point: CGPoint, color: UIColor, font: UIFont) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        (text as NSString).draw(at: point, withAttributes: attributes)
    }

    private func drawTextRightAligned(_ text: String, rightEdge: CGFloat, y: CGFloat, color: UIColor, font: UIFont) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (text as NSString).size(withAttributes: attributes)
        let x = max(0, rightEdge - size.width)
        (text as NSString).draw(at: CGPoint(x: x, y: y), withAttributes: attributes)
    }

    private func drawCentered(text: String, in rect: CGRect, color: UIColor, font: UIFont) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let size = (text as NSString).size(withAttributes: attributes)
        guard size.width <= rect.width + 1, rect.height > 0 else { return }
        let origin = CGPoint(
            x: rect.midX - size.width / 2,
            y: rect.midY - size.height / 2
        )
        (text as NSString).draw(at: origin, withAttributes: attributes)
    }

    private static func format(_ value: CGFloat) -> String {
        String(format: "%.1f", value)
    }
}

// MARK: - Hero Card

/// Compact brand hero card shared in style across D02–D06.
private final class D04HeroCardView: UIView {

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
