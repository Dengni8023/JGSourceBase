//
//  U04ColorImageLabViewController.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:27.
//  Modified by 梅继高 on 2026/12/17 00:28.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U04 颜色与图片页，演示 UIColor / UIImage 扩展能力。
//

import UIKit
import JGSourceBase

/// U04 颜色与图片 — UIColor / UIImage category capabilities (PRD §5.2 U04).
final class U04ColorImageLabViewController: JGSBasePageViewController {

    // MARK: - State

    private var currentColor: UIColor?
    private var currentHexText: String = InterfaceUI.placeholder

    // MARK: - Color Controls

    private lazy var hexField: UITextField = {
        let field = InterfaceUI.makeTextField(
            placeholder: L10n.tr("u04.placeholder.hex"),
            text: U04ColorImageLab.defaultHex,
            identifier: "u04.textField.hex",
            capitalization: .allCharacters
        )
        field.addTarget(self, action: #selector(handleHexChanged), for: .editingChanged)
        return field
    }()

    private let alphaSlider: UISlider = {
        let slider = UISlider()
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.minimumValue = 0
        slider.maximumValue = 1
        slider.value = 1
        slider.minimumTrackTintColor = JGSTheme.brandPrimary
        slider.maximumTrackTintColor = JGSTheme.separator
        slider.accessibilityIdentifier = "u04.slider.alpha"
        slider.heightAnchor.constraint(greaterThanOrEqualToConstant: JGSTheme.Metrics.minTapSize).isActive = true
        return slider
    }()

    private let alphaValueLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = JGSTheme.Fonts.mono
        label.textColor = JGSTheme.textPrimary
        label.textAlignment = .right
        label.text = "1.00"
        label.accessibilityIdentifier = "u04.label.alpha"
        label.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return label
    }()

    private let swatchView = U04SwatchView()

    private let hexMessageLabel = InterfaceUI.makeMessageLabel(identifier: "u04.label.hexMessage")

    private lazy var rgbRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.rgb"),
        monospaced: true,
        valueID: "u04.value.rgb"
    )

    private lazy var hsbRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.hsb"),
        monospaced: true,
        valueID: "u04.value.hsb"
    )

    private lazy var alphaRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.alpha"),
        monospaced: true,
        valueID: "u04.value.alpha"
    )

    private lazy var hexRow: JGSKeyValueRowView = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.hex"),
        monospaced: true,
        valueID: "u04.value.hex",
        copyID: "u04.copy.hex",
        onCopy: { [weak self] in
            guard let self else { return }
            UIPasteboard.general.string = self.currentHexText
            JGSToast.show(
                withMessage: L10n.tr("u04.toast.copied"),
                in: nil,
                position: .center,
                completion: nil
            )
        }
    )

    // MARK: - Image Controls

    private let sourceCell = U04ImageCell(
        titleKey: "u04.image.title.source",
        imageID: "u04.image.source",
        valueID: "u04.value.sourceSize"
    )
    private let scaledCell = U04ImageCell(
        titleKey: "u04.image.title.scaled",
        imageID: "u04.image.scaled",
        valueID: "u04.value.scaledSize"
    )
    private let roundedCell = U04ImageCell(
        titleKey: "u04.image.title.rounded",
        imageID: "u04.image.rounded",
        valueID: "u04.value.roundedSize"
    )
    private let circleCell = U04ImageCell(
        titleKey: "u04.image.title.circle",
        imageID: "u04.image.circle",
        valueID: "u04.value.circleSize"
    )

    private lazy var sourceInfoRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.sourceInfo"),
        monospaced: true,
        valueID: "u04.value.sourceInfo"
    )

    private lazy var jpegRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.jpegSize"),
        value: InterfaceUI.placeholder,
        monospaced: true,
        valueID: "u04.value.jpegSize"
    )

    private lazy var pngRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.pngSize"),
        value: InterfaceUI.placeholder,
        monospaced: true,
        valueID: "u04.value.pngSize"
    )

    private lazy var compressRow = InterfaceUI.makeRow(
        key: L10n.tr("u04.row.compressSize"),
        value: InterfaceUI.placeholder,
        monospaced: true,
        valueID: "u04.value.compressSize"
    )

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        scrollView.keyboardDismissMode = .onDrag
        contentStack.addArrangedSubview(InterfaceHeroCardView(page: page))
        buildColorCard()
        buildImageCard()
        addVerificationSection(pageID: page.id)
        addFooterNote(L10n.tr("u04.footer"))

        alphaSlider.addTarget(self, action: #selector(handleAlphaChanged), for: .valueChanged)
        swatchView.accessibilityLabel = L10n.tr("u04.swatch.label")
        swatchView.accessibilityIdentifier = "u04.swatch"
        swatchView.isAccessibilityElement = true

        updateColorDisplay()
        refreshImageDemo()
    }

    // MARK: - Build UI

    private func buildColorCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u04.section.color"), identifier: "u04.section.color")
        let note = InterfaceUI.makeCaption(L10n.tr("u04.note.color"), identifier: "u04.note.color")

        let hexLabel = InterfaceUI.makeFieldLabel(L10n.tr("u04.label.hex"))
        let alphaLabel = InterfaceUI.makeFieldLabel(L10n.tr("u04.label.alpha"))

        let alphaSpacer = UIView()
        alphaSpacer.setContentHuggingPriority(UILayoutPriority(1), for: .horizontal)
        let alphaSliderRow = UIStackView(arrangedSubviews: [alphaSlider, alphaSpacer, alphaValueLabel])
        alphaSliderRow.axis = .horizontal
        alphaSliderRow.spacing = 10
        alphaSliderRow.alignment = .center

        let swatchRow = UIStackView(arrangedSubviews: [swatchView, UIView()])
        swatchRow.axis = .horizontal
        swatchRow.alignment = .center
        NSLayoutConstraint.activate([
            swatchView.widthAnchor.constraint(equalToConstant: 88),
            swatchView.heightAnchor.constraint(equalToConstant: 88),
        ])

        let presetChips: [UIButton] = U04ColorImageLab.presetHexList.map { hex in
            let color = JGSColorHexString(hex)
            let dot = UIImage.jg_image(with: color, size: CGSize(width: 12, height: 12))
                .withRenderingMode(.alwaysOriginal)
            let identifier = "u04.button.preset.\(hex.replacingOccurrences(of: "#", with: ""))"
            return InterfaceUI.makeChip(
                title: hex,
                image: dot,
                identifier: identifier
            ) { [weak self] in
                self?.applyPreset(hex: hex)
            }
        }
        let presetRow = InterfaceChipRow(chips: presetChips)

        addCard(spacing: 10, views: [
            heading,
            note,
            hexLabel,
            hexField,
            alphaLabel,
            alphaSliderRow,
            presetRow,
            swatchRow,
            hexMessageLabel,
            rgbRow,
            hsbRow,
            alphaRow,
            hexRow,
        ]).accessibilityIdentifier = "u04.card.color"
    }

    private func buildImageCard() {
        let heading = InterfaceUI.makeHeading(L10n.tr("u04.section.image"), identifier: "u04.section.image")
        let note = InterfaceUI.makeCaption(L10n.tr("u04.note.image"), identifier: "u04.note.image")

        let row1 = InterfaceUI.makeButtonRow([sourceCell, scaledCell])
        let row2 = InterfaceUI.makeButtonRow([roundedCell, circleCell])

        let cardsStack = UIStackView(arrangedSubviews: [row1, row2])
        cardsStack.axis = .vertical
        cardsStack.spacing = 10
        cardsStack.alignment = .fill

        addCard(spacing: 10, views: [
            heading,
            note,
            cardsStack,
            sourceInfoRow,
            jpegRow,
            pngRow,
            compressRow,
        ]).accessibilityIdentifier = "u04.card.image"
    }

    // MARK: - Color Actions

    @objc private func handleHexChanged() {
        let raw = hexField.text ?? ""
        if let components = U04ColorImageLab.parseHex(raw), components.hasAlpha {
            alphaSlider.value = Float(components.alpha)
        }
        updateColorDisplay()
    }

    @objc private func handleAlphaChanged() {
        updateColorDisplay()
    }

    private func applyPreset(hex: String) {
        hexField.text = hex
        alphaSlider.value = 1
        updateColorDisplay()
    }

    private func updateColorDisplay() {
        guard isViewLoaded else { return }
        let raw = hexField.text ?? ""
        guard let color = U04ColorImageLab.color(hex: raw, alphaOverride: CGFloat(alphaSlider.value)),
              let readout = U04ColorImageLab.readout(for: color) else {
            showHexError(raw)
            return
        }

        InterfaceUI.showMessage(hexMessageLabel, text: nil, isError: false)
        currentColor = color
        currentHexText = readout.hexString
        swatchView.color = color
        swatchView.accessibilityValue = readout.hexString

        rgbRow.updateValue(L10n.tr("u04.value.rgb.format", [readout.red, readout.green, readout.blue]))
        hsbRow.updateValue(L10n.tr("u04.value.hsb.format", [readout.hue, readout.saturation, readout.brightness]))
        alphaRow.updateValue(String(format: "%.2f", readout.alpha))
        alphaValueLabel.text = String(format: "%.2f", readout.alpha)
        hexRow.updateValue(readout.hexString)
    }

    private func showHexError(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = trimmed.isEmpty ? L10n.tr("u04.error.hexEmpty") : L10n.tr("u04.error.hexInvalid")
        InterfaceUI.showMessage(hexMessageLabel, text: message, isError: true)

        currentColor = nil
        currentHexText = InterfaceUI.placeholder
        swatchView.color = nil
        swatchView.accessibilityValue = L10n.tr("u04.swatch.invalid")
        rgbRow.updateValue(InterfaceUI.placeholder)
        hsbRow.updateValue(InterfaceUI.placeholder)
        alphaRow.updateValue(InterfaceUI.placeholder)
        hexRow.updateValue(InterfaceUI.placeholder)
    }

    // MARK: - Image Demo

    private func refreshImageDemo() {
        let source = U04ColorImageLab.sampleImage()
        let scaled = U04ColorImageLab.scaledSample(source)
        let rounded = scaled.flatMap { U04ColorImageLab.roundedImage($0, cornerRadius: U04ColorImageLab.cornerRadius) }
        let circle = scaled.flatMap { U04ColorImageLab.circleImage($0) }

        sourceCell.update(image: source, value: sizeText(source.size))
        scaledCell.update(image: scaled, value: scaled.map { sizeText($0.size) } ?? InterfaceUI.placeholder)
        roundedCell.update(image: rounded, value: rounded.map { sizeText($0.size) } ?? InterfaceUI.placeholder)
        circleCell.update(image: circle, value: circle.map { sizeText($0.size) } ?? InterfaceUI.placeholder)

        let pixelSize = U04ColorImageLab.pixelSize(of: source)
        sourceInfoRow.updateValue(L10n.tr("u04.value.sourceInfo.format", [
            String(format: "%.1f", source.scale),
            String(format: "%.0f", pixelSize.width),
            String(format: "%.0f", pixelSize.height),
        ]))

        if let scaled {
            let sizes = U04ColorImageLab.encodedSizes(for: scaled)
            jpegRow.updateValue(bytesText(sizes.jpegBytes))
            pngRow.updateValue(bytesText(sizes.pngBytes))
            compressRow.updateValue(bytesText(sizes.libraryCompressedBytes))
        } else {
            jpegRow.updateValue(InterfaceUI.placeholder)
            pngRow.updateValue(InterfaceUI.placeholder)
            compressRow.updateValue(InterfaceUI.placeholder)
        }
    }

    private func sizeText(_ size: CGSize) -> String {
        L10n.tr("u04.image.size.format", [
            String(format: "%.0f", size.width),
            String(format: "%.0f", size.height),
        ])
    }

    private func bytesText(_ bytes: Int?) -> String {
        guard let bytes else { return InterfaceUI.placeholder }
        let formatted = ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
        return L10n.tr("u04.value.bytes.format", [formatted, bytes])
    }
}

// MARK: - Swatch View

/// Color preview with a light checkerboard underneath so alpha / transparency is visible.
private final class U04SwatchView: UIView {

    var color: UIColor? {
        didSet { setNeedsDisplay() }
    }

    init() {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = .clear
        isOpaque = false
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func draw(_ rect: CGRect) {
        guard let context = UIGraphicsGetCurrentContext() else { return }
        UIBezierPath(
            roundedRect: rect,
            cornerRadius: JGSTheme.Metrics.cardCornerRadius
        ).addClip()

        let tile: CGFloat = 8
        let light = UIColor(hex: 0xF9FAFB).cgColor
        let dark = UIColor(hex: 0xE5E7EB).cgColor
        context.setFillColor(light)
        context.fill(rect)

        context.setFillColor(dark)
        var row = 0
        var y: CGFloat = 0
        while y < rect.height {
            var column = 0
            var x: CGFloat = 0
            while x < rect.width {
                if (row + column) % 2 == 0 {
                    context.fill(CGRect(x: x, y: y, width: tile, height: tile))
                }
                x += tile
                column += 1
            }
            y += tile
            row += 1
        }

        if let color {
            color.setFill()
            context.fill(rect)
        }
    }
}

// MARK: - Image Cell

private final class U04ImageCell: UIView {

    private let imageView = UIImageView()
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()

    init(titleKey: String, imageID: String, valueID: String) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        backgroundColor = JGSTheme.bgCanvas
        layer.cornerRadius = JGSTheme.Metrics.controlCornerRadius
        layer.borderWidth = 0.5
        layer.borderColor = JGSTheme.separator.resolvedColor(with: UITraitCollection.current).cgColor

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .clear
        imageView.isAccessibilityElement = true
        imageView.accessibilityIdentifier = imageID
        imageView.accessibilityLabel = L10n.tr(titleKey)

        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = JGSTheme.Fonts.caption
        titleLabel.textColor = JGSTheme.textSecondary
        titleLabel.textAlignment = .center
        titleLabel.numberOfLines = 0
        titleLabel.text = L10n.tr(titleKey)

        valueLabel.translatesAutoresizingMaskIntoConstraints = false
        valueLabel.font = JGSTheme.Fonts.mono
        valueLabel.textColor = JGSTheme.textPrimary
        valueLabel.textAlignment = .center
        valueLabel.numberOfLines = 0
        valueLabel.text = InterfaceUI.placeholder
        valueLabel.accessibilityIdentifier = valueID

        let stack = UIStackView(arrangedSubviews: [imageView, titleLabel, valueLabel])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 4
        stack.alignment = .center
        addSubview(stack)

        NSLayoutConstraint.activate([
            imageView.widthAnchor.constraint(equalToConstant: 72),
            imageView.heightAnchor.constraint(equalToConstant: 72),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            widthAnchor.constraint(greaterThanOrEqualToConstant: 72),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(image: UIImage?, value: String) {
        imageView.image = image
        imageView.accessibilityValue = value
        valueLabel.text = value
    }
}
