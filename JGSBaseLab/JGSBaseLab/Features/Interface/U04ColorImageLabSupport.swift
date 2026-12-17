//
//  U04ColorImageLabSupport.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:26.
//  Modified by 梅继高 on 2026/12/17 21:59.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：U04 颜色与图片辅助工具及演示输入输出。
//

import UIKit
import JGSourceBase

/// Color / image helpers shared by U04 and UI-09 ~ UI-10.
///
/// Library facts (verified against the built `JGSourceBase` module):
/// - `UIColor+JGSBase` exposes `JGSColorHexString`, `JGSColorHexStringA`, `JGSColorHex`,
///   `JGSColorHexA`, `JGSColorRGB`, `JGSColorRGBA`, `JGSColorFRGB`, `JGSColorFRGBA`,
///   `UIColor.jg_ColorHex`, `UIColor.jg_revert()` etc. `JGSColorHexString` only parses the
///   first 6 hex digits and asserts (Debug NSCAssert) on malformed input; the 8-digit alpha byte
///   is therefore split out, and every caller here validates with `parseHex` before calling into
///   the library constructors.
/// - There is no `UIColor -> hex string` helper in the library, so the hex readout is formatted
///   from resolved RGBA components.
/// - `UIImage+JGSBase` exposes `jg_imageScaleAspectFit(_:)`, `jg_cropImage(with:)`,
///   `jg_compressSizeAndQualityData(withExpectKBSize:minQuality:)` etc. It does **not** expose
///   rounded / circular clipping or JPEG/PNG data helpers; rounded/circle clipping is rendered
///   with `UIGraphicsImageRenderer` keeping the original size, and JPEG/PNG encoding uses the
///   system `jpegData(compressionQuality:)` / `pngData()` alongside the library compressor.
enum U04ColorImageLab {

    // MARK: - Color

    struct HexComponents {
        let red: UInt8
        let green: UInt8
        let blue: UInt8
        let alpha: CGFloat
        let hasAlpha: Bool
    }

    struct ColorReadout {
        let red: Int
        let green: Int
        let blue: Int
        let alpha: CGFloat
        let hue: CGFloat
        let saturation: CGFloat
        let brightness: CGFloat
        let hexString: String
    }

    static let defaultHex = "#2563EB"
    static let alphaHex = "#2563EB80"
    static let presetHexList = ["#2563EB", "#38BDF8", "#7C3AED", "#0A1238", "#16A34A"]

    /// Parses `#RRGGBB`, `#RRGGBBAA`, `0xRRGGBB`, `0xRRGGBBAA` or without prefix.
    /// Returns `nil` for empty or malformed input (never crashes).
    static func parseHex(_ raw: String) -> HexComponents? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if text.hasPrefix("#") {
            text.removeFirst()
        } else if text.lowercased().hasPrefix("0x") {
            text.removeFirst(2)
        }
        guard text.count == 6 || text.count == 8 else { return nil }
        let chars = Array(text)
        guard chars.allSatisfy({ $0.isHexDigit }) else { return nil }

        func byte(at index: Int) -> UInt8? {
            UInt8(String(chars[index..<(index + 2)]), radix: 16)
        }
        guard let red = byte(at: 0), let green = byte(at: 2), let blue = byte(at: 4) else {
            return nil
        }
        if text.count == 8 {
            guard let alphaByte = byte(at: 6) else { return nil }
            return HexComponents(
                red: red,
                green: green,
                blue: blue,
                alpha: CGFloat(alphaByte) / 255.0,
                hasAlpha: true
            )
        }
        return HexComponents(red: red, green: green, blue: blue, alpha: 1.0, hasAlpha: false)
    }

    /// Builds a `UIColor` through the library hex constructors.
    /// - Parameters:
    ///   - hex: 6 or 8 digit hex string.
    ///   - alphaOverride: when provided (slider value), overrides the embedded alpha.
    /// - Returns: `nil` when `hex` is invalid.
    static func color(hex: String, alphaOverride: CGFloat? = nil) -> UIColor? {
        guard let components = parseHex(hex) else { return nil }
        let rgbHex = String(
            format: "#%02X%02X%02X",
            Int(components.red),
            Int(components.green),
            Int(components.blue)
        )
        let alpha = max(0, min(1, alphaOverride ?? components.alpha))
        if alphaOverride == nil && !components.hasAlpha {
            return JGSColorHexString(rgbHex)
        }
        return JGSColorHexStringA(rgbHex, Float(alpha))
    }

    static func readout(for color: UIColor) -> ColorReadout? {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return nil }

        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var hsbAlpha: CGFloat = 0
        let hasHSB = color.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &hsbAlpha)

        let red255 = Int(round(red * 255))
        let green255 = Int(round(green * 255))
        let blue255 = Int(round(blue * 255))
        let alpha255 = Int(round(alpha * 255))

        let hexString: String
        if alpha255 < 255 {
            hexString = String(format: "#%02X%02X%02X%02X", red255, green255, blue255, alpha255)
        } else {
            hexString = String(format: "#%02X%02X%02X", red255, green255, blue255)
        }

        return ColorReadout(
            red: red255,
            green: green255,
            blue: blue255,
            alpha: alpha,
            hue: hasHSB ? hue * 360 : 0,
            saturation: hasHSB ? saturation * 100 : 0,
            brightness: hasHSB ? brightness * 100 : 0,
            hexString: hexString
        )
    }

    // MARK: - Image

    static let scaledSize = CGSize(width: 120, height: 120)
    static let cornerRadius: CGFloat = 20

    /// Built-in brand gradient asset (`LaunchGradient`), falling back to a rendered brand gradient.
    static func sampleImage() -> UIImage {
        if let asset = UIImage(named: "LaunchGradient") {
            return asset
        }
        return generatedGradientImage(size: CGSize(width: 360, height: 240))
    }

    static func generatedGradientImage(size: CGSize) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors = JGSTheme.brandGradientColors.map(\.cgColor) as CFArray
            let colorSpace = CGColorSpaceCreateDeviceRGB()
            if let gradient = CGGradient(colorsSpace: colorSpace, colors: colors, locations: [0, 1]) {
                context.cgContext.drawLinearGradient(
                    gradient,
                    start: CGPoint(x: 0, y: 0),
                    end: CGPoint(x: size.width, y: size.height),
                    options: []
                )
            } else {
                JGSTheme.brandPrimary.setFill()
                context.fill(CGRect(origin: .zero, size: size))
            }
        }
    }

    /// Scales the sample to exactly 120 × 120 using the library `jg_imageScaleAspectFit(_:)`.
    static func scaledSample(_ image: UIImage) -> UIImage? {
        image.jg_imageScaleAspectFit(scaledSize)
    }

    /// Rounded-corner clip that preserves `image.size` (library has no rounded clip API).
    static func roundedImage(_ image: UIImage, cornerRadius: CGFloat) -> UIImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            let rect = CGRect(origin: .zero, size: size)
            let radius = min(cornerRadius, min(size.width, size.height) / 2)
            UIBezierPath(roundedRect: rect, cornerRadius: radius).addClip()
            image.draw(in: rect)
        }
    }

    /// Circular clip that preserves `image.size` (library has no circular clip API).
    static func circleImage(_ image: UIImage) -> UIImage? {
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { _ in
            let rect = CGRect(origin: .zero, size: size)
            UIBezierPath(ovalIn: rect).addClip()
            image.draw(in: rect)
        }
    }

    struct EncodedSizes {
        let jpegBytes: Int?
        let pngBytes: Int?
        let libraryCompressedBytes: Int?
    }

    static func encodedSizes(for image: UIImage) -> EncodedSizes {
        EncodedSizes(
            jpegBytes: image.jpegData(compressionQuality: 0.8)?.count,
            pngBytes: image.pngData()?.count,
            libraryCompressedBytes: image.jg_compressSizeAndQualityData(withExpectKBSize: 20, minQuality: 0.4).count
        )
    }

    static func pixelSize(of image: UIImage) -> CGSize {
        if let cgImage = image.cgImage {
            return CGSize(width: cgImage.width, height: cgImage.height)
        }
        return CGSize(width: image.size.width * image.scale, height: image.size.height * image.scale)
    }
}
