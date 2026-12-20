#!/usr/bin/env swift
// Generates @3x (1140x228) Liquid Glass download CTA PNGs for zh-Hans / ja / en READMEs,
// automatically reading CFBundleShortVersionString from Info.plist unless overridden on argv[1].

import AppKit
import CoreGraphics
import Foundation

struct ButtonSpec {
    let filename: String
    let label: String
    let fontSize: CGFloat
}

let scriptURL = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let plistURL = rootURL.appendingPathComponent("Info.plist")

func readInfoPlistVersion() -> String {
    guard let data = try? Data(contentsOf: plistURL),
          let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
          let ver = dict["CFBundleShortVersionString"] as? String,
          !ver.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
        fputs("error: failed to read CFBundleShortVersionString from \(plistURL.path)\n", stderr)
        exit(1)
    }
    return ver.trimmingCharacters(in: .whitespacesAndNewlines)
}

let version = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : readInfoPlistVersion()
let badgeText = "v\(version) · Universal 2"

let specs: [ButtonSpec] = [
    ButtonSpec(filename: "btn-download.png", label: "下载最新版本", fontSize: 19.0),
    ButtonSpec(filename: "btn-download-ja.png", label: "最新版をダウンロード", fontSize: 15.0),
    ButtonSpec(filename: "btn-download-en.png", label: "Download Latest", fontSize: 17.5),
]

func renderButton(spec: ButtonSpec, badgeText: String, outURL: URL) throws {
    let ptW: CGFloat = 380
    let ptH: CGFloat = 76
    let scale: CGFloat = 3
    let pxW = Int(ptW * scale)
    let pxH = Int(ptH * scale)

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pxW,
        pixelsHigh: pxH,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw NSError(domain: "MakeDownloadBtn", code: 1)
    }
    rep.size = NSSize(width: ptW, height: ptH)

    NSGraphicsContext.saveGraphicsState()
    guard let nsCtx = NSGraphicsContext(bitmapImageRep: rep) else {
        throw NSError(domain: "MakeDownloadBtn", code: 2)
    }
    NSGraphicsContext.current = nsCtx
    let cg = nsCtx.cgContext
    cg.setAllowsAntialiasing(true)
    cg.setShouldAntialias(true)
    cg.setShouldSmoothFonts(true)
    cg.interpolationQuality = .high

    // Clear transparent canvas
    cg.clear(CGRect(x: 0, y: 0, width: ptW, height: ptH))

    let btnRect = CGRect(x: 12, y: 12, width: 356, height: 52)
    let cornerRadius: CGFloat = 17
    let btnPath = CGPath(roundedRect: btnRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)
    let colorSpace = CGColorSpaceCreateDeviceRGB()

    // 1. Soft blue ambient drop shadow
    cg.saveGState()
    cg.setShadow(
        offset: CGSize(width: 0, height: -4.5),
        blur: 10.5,
        color: CGColor(colorSpace: colorSpace, components: [0.0, 0.46, 1.0, 0.34])!
    )
    cg.addPath(btnPath)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [0.07, 0.56, 1.0, 1.0])!)
    cg.fillPath()
    cg.restoreGState()

    // 2. Main glossy Liquid Glass blue vertical gradient
    cg.saveGState()
    cg.addPath(btnPath)
    cg.clip()
    let bgColors = [
        CGColor(colorSpace: colorSpace, components: [0.44, 0.77, 1.00, 1.0])!, // top bright sky
        CGColor(colorSpace: colorSpace, components: [0.16, 0.63, 1.00, 1.0])!, // upper-mid
        CGColor(colorSpace: colorSpace, components: [0.06, 0.55, 1.00, 1.0])!, // center
        CGColor(colorSpace: colorSpace, components: [0.02, 0.48, 0.98, 1.0])!, // bottom rich blue
    ] as CFArray
    let bgLocations: [CGFloat] = [0.0, 0.28, 0.62, 1.0]
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: bgLocations) {
        // CoreGraphics origin is bottom-left: draw from top (maxY) down to bottom (minY)
        cg.drawLinearGradient(
            grad,
            start: CGPoint(x: btnRect.midX, y: btnRect.maxY),
            end: CGPoint(x: btnRect.midX, y: btnRect.minY),
            options: []
        )
    }

    // Subtle upper liquid sheen arc
    let sheenRect = CGRect(x: btnRect.minX + 6, y: btnRect.midY + 2, width: btnRect.width - 12, height: btnRect.height * 0.52)
    let sheenPath = CGPath(roundedRect: sheenRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
    cg.addPath(sheenPath)
    cg.clip()
    let sheenColors = [
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.20])!,
        CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.0])!,
    ] as CFArray
    if let sheenGrad = CGGradient(colorsSpace: colorSpace, colors: sheenColors, locations: [0.0, 1.0]) {
        cg.drawLinearGradient(
            sheenGrad,
            start: CGPoint(x: btnRect.midX, y: btnRect.maxY),
            end: CGPoint(x: btnRect.midX, y: btnRect.midY + 2),
            options: []
        )
    }
    cg.restoreGState()

    // 3. Outer crisp blue border + inner Liquid Glass specular rim
    cg.saveGState()
    cg.addPath(btnPath)
    cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: [0.02, 0.43, 0.92, 1.0])!)
    cg.setLineWidth(1.2)
    cg.strokePath()

    let innerRect = btnRect.insetBy(dx: 1.5, dy: 1.5)
    let innerPath = CGPath(roundedRect: innerRect, cornerWidth: cornerRadius - 1.5, cornerHeight: cornerRadius - 1.5, transform: nil)
    cg.addPath(innerPath)
    cg.setLineWidth(1.1)
    cg.replacePathWithStrokedPath()
    cg.clip()
    let rimColors = [
        CGColor(colorSpace: colorSpace, components: [0.88, 0.96, 1.0, 0.85])!,
        CGColor(colorSpace: colorSpace, components: [0.70, 0.88, 1.0, 0.45])!,
        CGColor(colorSpace: colorSpace, components: [0.82, 0.93, 1.0, 0.72])!,
    ] as CFArray
    if let rimGrad = CGGradient(colorsSpace: colorSpace, colors: rimColors, locations: [0.0, 0.5, 1.0]) {
        cg.drawLinearGradient(
            rimGrad,
            start: CGPoint(x: innerRect.midX, y: innerRect.maxY),
            end: CGPoint(x: innerRect.midX, y: innerRect.minY),
            options: []
        )
    }
    cg.restoreGState()

    // 4. Measure icon + main label + version pill badge for perfect horizontal & vertical centering
    let labelFont = NSFont.systemFont(ofSize: spec.fontSize, weight: .semibold)
    let labelShadow = NSShadow()
    labelShadow.shadowColor = NSColor(calibratedWhite: 0, alpha: 0.14)
    labelShadow.shadowOffset = NSSize(width: 0, height: -0.7)
    labelShadow.shadowBlurRadius = 1.5
    let labelAttrs: [NSAttributedString.Key: Any] = [
        .font: labelFont,
        .foregroundColor: NSColor.white,
        .shadow: labelShadow,
    ]
    let labelStr = NSAttributedString(string: spec.label, attributes: labelAttrs)
    let labelSize = labelStr.size()

    let badgeFont = NSFont.monospacedDigitSystemFont(ofSize: 12.0, weight: .semibold)
    let badgeAttrs: [NSAttributedString.Key: Any] = [
        .font: badgeFont,
        .foregroundColor: NSColor.white,
    ]
    let badgeStr = NSAttributedString(string: badgeText, attributes: badgeAttrs)
    let badgeTextSize = badgeStr.size()
    let badgePadX: CGFloat = 11.5
    let badgeW = ceil(badgeTextSize.width) + badgePadX * 2
    let badgeH: CGFloat = 25.0

    let iconSize: CGFloat = 17.5
    let gapIconLabel: CGFloat = 9.0
    let gapLabelBadge: CGFloat = 11.5
    let totalW = iconSize + gapIconLabel + ceil(labelSize.width) + gapLabelBadge + badgeW
    let startX = round(btnRect.midX - totalW / 2.0)

    // 5. Crisp vector download icon (arrow + tray bar)
    let iconCenterX = startX + iconSize / 2.0
    let iconCenterY = btnRect.midY
    cg.saveGState()
    cg.setStrokeColor(NSColor.white.cgColor)
    cg.setLineWidth(2.05)
    cg.setLineCap(.round)
    cg.setLineJoin(.round)
    // Vertical stem
    cg.move(to: CGPoint(x: iconCenterX, y: iconCenterY + 8.0))
    cg.addLine(to: CGPoint(x: iconCenterX, y: iconCenterY - 3.5))
    // Arrowhead
    cg.move(to: CGPoint(x: iconCenterX - 5.2, y: iconCenterY + 1.2))
    cg.addLine(to: CGPoint(x: iconCenterX, y: iconCenterY - 4.0))
    cg.addLine(to: CGPoint(x: iconCenterX + 5.2, y: iconCenterY + 1.2))
    // Bottom horizontal bar
    cg.move(to: CGPoint(x: iconCenterX - 6.2, y: iconCenterY - 8.2))
    cg.addLine(to: CGPoint(x: iconCenterX + 6.2, y: iconCenterY - 8.2))
    cg.strokePath()
    cg.restoreGState()

    // 6. Main label
    let labelX = startX + iconSize + gapIconLabel
    let labelY = btnRect.midY - labelSize.height / 2.0 + 0.5
    labelStr.draw(at: NSPoint(x: labelX, y: labelY))

    // 7. Translucent glass version pill badge
    let badgeX = labelX + ceil(labelSize.width) + gapLabelBadge
    let badgeY = btnRect.midY - badgeH / 2.0
    let badgeRect = CGRect(x: badgeX, y: badgeY, width: badgeW, height: badgeH)
    let badgePath = CGPath(roundedRect: badgeRect, cornerWidth: badgeH / 2.0, cornerHeight: badgeH / 2.0, transform: nil)
    cg.saveGState()
    cg.addPath(badgePath)
    cg.setFillColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.14])!)
    cg.fillPath()
    cg.addPath(badgePath)
    cg.setStrokeColor(CGColor(colorSpace: colorSpace, components: [1.0, 1.0, 1.0, 0.52])!)
    cg.setLineWidth(1.0)
    cg.strokePath()
    cg.restoreGState()

    let badgeTextX = badgeRect.midX - badgeTextSize.width / 2.0
    let badgeTextY = badgeRect.midY - badgeTextSize.height / 2.0 + 0.5
    badgeStr.draw(at: NSPoint(x: badgeTextX, y: badgeTextY))

    NSGraphicsContext.restoreGraphicsState()

    guard let pngData = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "MakeDownloadBtn", code: 3)
    }
    try pngData.write(to: outURL)
}

let assetsDir = rootURL.appendingPathComponent("assets")
for spec in specs {
    let outURL = assetsDir.appendingPathComponent(spec.filename)
    try renderButton(spec: spec, badgeText: badgeText, outURL: outURL)
    print("Generated: \(outURL.path) (\(badgeText))")
}
