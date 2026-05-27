#!/usr/bin/env swift

import AppKit
import CoreGraphics

let outputDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "./AppIcon.iconset"

try? FileManager.default.removeItem(atPath: outputDir)
try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

let sizes: [(filename: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024),
]

func renderPNG(pixels: Int) -> Data? {
    let cs = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: pixels,
        height: pixels,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else {
        return nil
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

    let s = CGFloat(pixels)

    let inset = s * 0.08
    let rect = NSRect(x: inset, y: inset, width: s - 2 * inset, height: s - 2 * inset)
    let cornerRadius = rect.width * 0.22
    let backgroundPath = NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)

    NSColor.white.setFill()
    backgroundPath.fill()

    if let sym = NSImage(systemSymbolName: "eye", accessibilityDescription: nil) {
        var config = NSImage.SymbolConfiguration(pointSize: s * 0.50, weight: .medium)
        config = config.applying(.init(hierarchicalColor: NSColor(calibratedWhite: 0.10, alpha: 1.0)))
        if let configured = sym.withSymbolConfiguration(config) {
            let symSize = configured.size
            let x = (s - symSize.width) / 2
            let y = (s - symSize.height) / 2
            configured.draw(in: NSRect(x: x, y: y, width: symSize.width, height: symSize.height))
        }
    }

    NSGraphicsContext.restoreGraphicsState()

    guard let cgImage = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImage)
    return rep.representation(using: .png, properties: [:])
}

for (filename, pixels) in sizes {
    guard let png = renderPNG(pixels: pixels) else {
        print("failed: \(filename)")
        continue
    }
    let url = URL(fileURLWithPath: outputDir).appendingPathComponent(filename)
    do {
        try png.write(to: url)
        print("wrote \(filename) (\(pixels)x\(pixels))")
    } catch {
        print("failed to write \(filename): \(error)")
    }
}

print("done -> \(outputDir)")
