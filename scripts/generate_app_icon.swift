#!/usr/bin/env swift
import AppKit
import Foundation

// Renders a macOS Squircle AppIcon.icns featuring 3 concentric circular AI quota rings.
let args = CommandLine.arguments
let scriptURL = URL(fileURLWithPath: args[0]).resolvingSymlinksInPath()
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let icnsOutputURL = rootURL.appendingPathComponent("AppConfig/AppIcon.icns")

var previewPNGPath: String?
if let idx = args.firstIndex(of: "--preview"), idx + 1 < args.count {
    previewPNGPath = args[idx + 1]
}

func renderIconImage(pixelSize: Int) -> NSBitmapImageRep {
    let size = CGFloat(pixelSize)
    let isSmall = pixelSize <= 32
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: size, height: size)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    guard let ctx = NSGraphicsContext.current?.cgContext else {
        fatalError("Unable to acquire CGContext")
    }

    ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

    // macOS App Icon canvas margin (~9.5% inset for standard 1024px squircle proportion)
    let inset = size * 0.095
    let cardRect = CGRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let cornerRadius = cardRect.width * 0.225

    let squircle = CGPath(
        roundedRect: cardRect,
        cornerWidth: cornerRadius,
        cornerHeight: cornerRadius,
        transform: nil
    )

    if isSmall {
        ctx.addPath(squircle)
        ctx.setFillColor(NSColor(calibratedRed: 0.13, green: 0.16, blue: 0.25, alpha: 1).cgColor)
        ctx.fillPath()
    } else {
        // Soft drop shadow
        ctx.saveGState()
        ctx.setShadow(
            offset: CGSize(width: 0, height: -size * 0.018),
            blur: size * 0.045,
            color: NSColor.black.withAlphaComponent(0.38).cgColor
        )
        ctx.addPath(squircle)
        ctx.setFillColor(NSColor(calibratedRed: 0.14, green: 0.16, blue: 0.24, alpha: 1.0).cgColor)
        ctx.fillPath()
        ctx.restoreGState()

        // Clip to squircle for internal gradients
        ctx.saveGState()
        ctx.addPath(squircle)
        ctx.clip()

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bgColors = [
            NSColor(calibratedRed: 0.11, green: 0.13, blue: 0.21, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.18, green: 0.22, blue: 0.34, alpha: 1.0).cgColor,
            NSColor(calibratedRed: 0.26, green: 0.18, blue: 0.31, alpha: 1.0).cgColor
        ] as CFArray
        if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 0.55, 1.0]) {
            ctx.drawLinearGradient(
                grad,
                start: CGPoint(x: cardRect.minX, y: cardRect.minY),
                end: CGPoint(x: cardRect.maxX, y: cardRect.maxY),
                options: []
            )
        }

        // Subtle upper-right ambient radial sheen
        let glowColors = [
            NSColor(calibratedRed: 0.42, green: 0.62, blue: 1.0, alpha: 0.20).cgColor,
            NSColor.clear.cgColor
        ] as CFArray
        if let glow = CGGradient(colorsSpace: colorSpace, colors: glowColors, locations: [0.0, 1.0]) {
            ctx.drawRadialGradient(
                glow,
                startCenter: CGPoint(x: cardRect.maxX * 0.85, y: cardRect.maxY * 0.85),
                startRadius: 0,
                endCenter: CGPoint(x: cardRect.maxX * 0.85, y: cardRect.maxY * 0.85),
                endRadius: cardRect.width * 0.72,
                options: []
            )
        }
        ctx.restoreGState()

        // Specular inner rim highlight
        ctx.saveGState()
        let rimRect = cardRect.insetBy(dx: max(0.75, size * 0.004), dy: max(0.75, size * 0.004))
        let rimPath = CGPath(
            roundedRect: rimRect,
            cornerWidth: cornerRadius - size * 0.004,
            cornerHeight: cornerRadius - size * 0.004,
            transform: nil
        )
        ctx.addPath(rimPath)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
        ctx.setLineWidth(max(1.0, size * 0.007))
        ctx.strokePath()
        ctx.restoreGState()
    }

    // At menu-sized resolutions, give two arcs enough space to read independently.
    let center = CGPoint(x: size / 2.0, y: size / 2.0)
    let strokeWidth = cardRect.width * (isSmall ? 0.13 : 0.088)
    let standardRings: [(radiusRatio: CGFloat, fraction: CGFloat, color: NSColor)] = [
        (0.355, 0.84, NSColor(calibratedRed: 0.96, green: 0.56, blue: 0.43, alpha: 1.0)), // Claude coral
        (0.245, 0.72, NSColor(calibratedRed: 0.37, green: 0.60, blue: 1.00, alpha: 1.0)), // Gemini blue
        (0.135, 0.62, NSColor(calibratedRed: 0.16, green: 0.87, blue: 0.63, alpha: 1.0))  // Codex emerald
    ]

    let ringSpecs = isSmall
        ? [(radiusRatio: 0.335, fraction: 0.79, color: standardRings[0].color),
           (radiusRatio: 0.145, fraction: 0.67, color: standardRings[1].color)]
        : standardRings

    for spec in ringSpecs {
        let radius = cardRect.width * spec.radiusRatio

        // Track ring
        ctx.saveGState()
        ctx.setLineWidth(strokeWidth)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.13).cgColor)
        ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2.0, clockwise: false)
        ctx.strokePath()
        ctx.restoreGState()

        // Active arc starting from 12 o'clock clockwise
        // CoreGraphics default y-up coordinates: 12 o'clock is +pi/2, clockwise decreases angle.
        let startAngle = CGFloat.pi / 2.0
        let endAngle = startAngle - (CGFloat.pi * 2.0 * spec.fraction)

        ctx.saveGState()
        ctx.setLineWidth(strokeWidth)
        ctx.setLineCap(.round)
        ctx.setStrokeColor(spec.color.cgColor)
        if !isSmall {
            ctx.setShadow(
                offset: .zero,
                blur: size * 0.015,
                color: spec.color.withAlphaComponent(0.45).cgColor
            )
        }
        ctx.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: true)
        ctx.strokePath()
        ctx.restoreGState()
    }

    if !isSmall {
        // Crisp central jewel dot
        let dotRadius = cardRect.width * 0.042
        ctx.saveGState()
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.95).cgColor)
        ctx.fillEllipse(in: CGRect(
            x: center.x - dotRadius,
            y: center.y - dotRadius,
            width: dotRadius * 2,
            height: dotRadius * 2
        ))
        ctx.restoreGState()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let tempIconset = FileManager.default.temporaryDirectory
    .appendingPathComponent("FuelRings-\(UUID().uuidString).iconset", isDirectory: true)
try FileManager.default.createDirectory(at: tempIconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: tempIconset) }

let iconSlots: [(name: String, px: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for slot in iconSlots {
    let rep = renderIconImage(pixelSize: slot.px)
    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("Failed PNG encoding for \(slot.name)")
    }
    try png.write(to: tempIconset.appendingPathComponent(slot.name))
}

if let previewPNGPath {
    let rep = renderIconImage(pixelSize: 512)
    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("Failed PNG encoding for preview")
    }
    let outURL = URL(fileURLWithPath: (previewPNGPath as NSString).expandingTildeInPath)
    try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try png.write(to: outURL)
    print("Saved icon preview to \(outURL.path)")
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", tempIconset.path, "-o", icnsOutputURL.path]
try iconutil.run()
iconutil.waitUntilExit()
if iconutil.terminationStatus != 0 {
    fputs("iconutil failed with status \(iconutil.terminationStatus)\n", stderr)
    exit(1)
}
print("Generated \(icnsOutputURL.path)")
