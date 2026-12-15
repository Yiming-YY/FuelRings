#!/usr/bin/env swift
import AppKit
import Foundation

let args = CommandLine.arguments
let scriptURL = URL(fileURLWithPath: args[0]).resolvingSymlinksInPath()
let rootURL = scriptURL.deletingLastPathComponent().deletingLastPathComponent()
let icnsOutputURL = rootURL.appendingPathComponent("AppConfig/AppIcon.icns")
let sourceURL = rootURL.appendingPathComponent("AppConfig/AppIcon.png")
guard let artwork = NSBitmapImageRep(data: try Data(contentsOf: sourceURL))?.cgImage,
      artwork.width == 1024, artwork.height == 1024 else {
    fatalError("Expected a 1024 x 1024 master at AppConfig/AppIcon.png")
}

var previewPNGPath: String?
if let idx = args.firstIndex(of: "--preview"), idx + 1 < args.count {
    previewPNGPath = args[idx + 1]
}

// Keep the flame and one open arc distinct at 16 and 32 pixels.
func drawSmallIcon(in ctx: CGContext, size: CGFloat) {
    ctx.scaleBy(x: size / 32, y: size / 32)
    let tile = CGPath(roundedRect: CGRect(x: 3, y: 3, width: 26, height: 26),
                      cornerWidth: 7, cornerHeight: 7, transform: nil)
    ctx.addPath(tile)
    ctx.setFillColor(NSColor(srgbRed: 0.94, green: 0.95, blue: 0.98, alpha: 1).cgColor)
    ctx.fillPath()

    let center = CGPoint(x: 16, y: 14)
    ctx.move(to: CGPoint(x: 13, y: 24))
    ctx.addCurve(to: CGPoint(x: 7, y: 14), control1: CGPoint(x: 13, y: 21), control2: CGPoint(x: 7, y: 21))
    ctx.addArc(center: center, radius: 9, startAngle: .pi, endAngle: 2 * .pi, clockwise: false)
    ctx.addCurve(to: CGPoint(x: 17, y: 28), control1: CGPoint(x: 25, y: 22), control2: CGPoint(x: 15, y: 22))
    ctx.addCurve(to: CGPoint(x: 22, y: 14), control1: CGPoint(x: 11, y: 22), control2: CGPoint(x: 22, y: 22))
    ctx.addArc(center: center, radius: 6, startAngle: 0, endAngle: -.pi, clockwise: true)
    ctx.addCurve(to: CGPoint(x: 13, y: 24), control1: CGPoint(x: 10, y: 19), control2: CGPoint(x: 17, y: 20))
    ctx.closePath()
    ctx.saveGState()
    ctx.clip()
    let gradient = CGGradient(colorsSpace: ctx.colorSpace,
                              colors: [NSColor(srgbRed: 0.91, green: 0.10, blue: 0.08, alpha: 1).cgColor,
                                       NSColor(srgbRed: 1, green: 0.61, blue: 0.07, alpha: 1).cgColor] as CFArray,
                              locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: CGPoint(x: 16, y: 5), end: CGPoint(x: 16, y: 28), options: [])
    ctx.restoreGState()

    ctx.setLineWidth(2.6)
    ctx.setLineCap(.round)
    ctx.setStrokeColor(NSColor(srgbRed: 0.04, green: 0.48, blue: 0.96, alpha: 1).cgColor)
    ctx.addArc(center: center, radius: 3.3, startAngle: .pi / 2, endAngle: -.pi, clockwise: true)
    ctx.strokePath()
}

func renderIconImage(pixelSize: Int) -> NSBitmapImageRep {
    let ctx = CGContext(data: nil, width: pixelSize, height: pixelSize, bitsPerComponent: 8,
                        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    if pixelSize <= 32 {
        drawSmallIcon(in: ctx, size: CGFloat(pixelSize))
    } else {
        ctx.interpolationQuality = .high
        ctx.draw(artwork, in: CGRect(x: 0, y: 0, width: pixelSize, height: pixelSize))
    }
    return NSBitmapImageRep(cgImage: ctx.makeImage()!)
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
