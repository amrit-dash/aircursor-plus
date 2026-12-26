#!/usr/bin/env swift
// Renders Resources/AppIcon.icns and docs/icon.png from original vector artwork.
// (No SF Symbols — Apple's license doesn't allow them in app icons.)
// Usage: swift scripts/make-icon.swift [repo-root]
import AppKit

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : FileManager.default.currentDirectoryPath)
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

func draw(in s: CGFloat) {
    // Tile on the macOS icon grid (824/1024, centered).
    let inset = s * 100 / 1024
    let tile = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: tile.width * 0.225, yRadius: tile.width * 0.225)
    let u = tile.width
    func p(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: tile.minX + x * u, y: tile.minY + y * u) }
    func r(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSRect { NSRect(x: tile.minX + x * u, y: tile.minY + y * u, width: w * u, height: h * u) }

    // Tile: deep indigo with a drop shadow.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x000000, 0.4)
    shadow.shadowBlurRadius = s * 0.028
    shadow.shadowOffset = NSSize(width: 0, height: -s * 0.014)
    shadow.set()
    color(0x0E0B24).setFill()
    tilePath.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.saveGraphicsState()
    tilePath.addClip()
    NSGradient(colors: [color(0x1A1446), color(0x0B0A1E)])!.draw(in: tile, angle: -90)
    // Violet and blue glows behind the case.
    NSGradient(colors: [color(0x7B5CFF, 0.7), color(0x7B5CFF, 0.25), color(0x7B5CFF, 0)])!
        .draw(fromCenter: p(0.47, 0.56), radius: 0, toCenter: p(0.47, 0.56), radius: 0.55 * u, options: [])
    NSGradient(colors: [color(0x2FB8FF, 0.4), color(0x2FB8FF, 0)])!
        .draw(fromCenter: p(0.85, 0.12), radius: 0, toCenter: p(0.85, 0.12), radius: 0.45 * u, options: [])
    // Fine top highlight on the tile edge.
    NSGradient(colors: [color(0xFFFFFF, 0.16), color(0xFFFFFF, 0)])!.draw(in: r(0, 0.6, 1, 0.4), angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Motion arcs around the case.
    NSGraphicsContext.saveGraphicsState()
    tilePath.addClip()
    for (radius, alpha, width) in [(0.36, 0.55, 0.018), (0.43, 0.32, 0.014), (0.5, 0.16, 0.011)] as [(CGFloat, CGFloat, CGFloat)] {
        let arc = NSBezierPath()
        arc.appendArc(withCenter: p(0.47, 0.49), radius: radius * u, startAngle: 205, endAngle: 285, clockwise: false)
        arc.lineWidth = width * u
        arc.lineCapStyle = .round
        color(0x9FD8FF, alpha).setStroke()
        arc.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()

    // The case: a soft pebble, lid and body split by a seam, with a status light.
    let caseRect = r(0.2, 0.27, 0.54, 0.44)
    let pebble = NSBezierPath(roundedRect: caseRect, xRadius: 0.17 * u, yRadius: 0.17 * u)
    NSGraphicsContext.saveGraphicsState()
    let caseShadow = NSShadow()
    caseShadow.shadowColor = color(0x05030F, 0.6)
    caseShadow.shadowBlurRadius = s * 0.04
    caseShadow.shadowOffset = NSSize(width: 0, height: -s * 0.025)
    caseShadow.set()
    color(0xF2F3F8).setFill()
    pebble.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    pebble.addClip()
    NSGradient(colorsAndLocations: (color(0xFFFFFF), 0), (color(0xF3F4FA), 0.45), (color(0xD7DAE6), 0.85), (color(0xC6C9DA), 1))!
        .draw(in: caseRect, angle: -90)
    // Violet bounce light on the lower edge and a crisp sheen on the lid.
    NSGradient(colors: [color(0xA48BFF, 0.35), color(0xA48BFF, 0)])!.draw(in: r(0.2, 0.27, 0.54, 0.14), angle: 90)
    NSGradient(colors: [color(0xFFFFFF, 0.9), color(0xFFFFFF, 0)])!.draw(in: NSBezierPath(ovalIn: r(0.28, 0.6, 0.3, 0.08)), relativeCenterPosition: .zero)
    // Seam.
    let seamY = caseRect.minY + caseRect.height * 0.7
    let seam = NSBezierPath()
    seam.move(to: NSPoint(x: caseRect.minX, y: seamY))
    seam.line(to: NSPoint(x: caseRect.maxX, y: seamY))
    seam.lineWidth = 0.008 * u
    color(0x8E92A8, 0.9).setStroke()
    seam.stroke()
    let seamLight = NSBezierPath()
    seamLight.move(to: NSPoint(x: caseRect.minX, y: seamY - 0.008 * u))
    seamLight.line(to: NSPoint(x: caseRect.maxX, y: seamY - 0.008 * u))
    seamLight.lineWidth = 0.005 * u
    color(0xFFFFFF, 0.8).setStroke()
    seamLight.stroke()
    NSGraphicsContext.restoreGraphicsState()
    // Status light with a glow.
    let led = p(0.47, 0.45)
    NSGradient(colors: [color(0x4BFF8A, 0.55), color(0x4BFF8A, 0)])!.draw(in: NSBezierPath(ovalIn: NSRect(x: led.x - 0.04 * u, y: led.y - 0.04 * u, width: 0.08 * u, height: 0.08 * u)), relativeCenterPosition: .zero)
    color(0x3CF07C).setFill()
    NSBezierPath(ovalIn: NSRect(x: led.x - 0.012 * u, y: led.y - 0.012 * u, width: 0.024 * u, height: 0.024 * u)).fill()

    // Cursor arrow (tip at top-left), overlapping the case's lower right.
    let ax = 0.6, ay = 0.46, sc = 0.31
    func a(_ x: CGFloat, _ y: CGFloat) -> NSPoint { p(ax + x * sc, ay - y * sc) }
    let arrow = NSBezierPath()
    arrow.move(to: a(0, 0))
    arrow.line(to: a(0, 1.0))
    arrow.line(to: a(0.25, 0.78))
    arrow.line(to: a(0.42, 1.14))
    arrow.line(to: a(0.58, 1.07))
    arrow.line(to: a(0.41, 0.71))
    arrow.line(to: a(0.73, 0.71))
    arrow.close()
    arrow.lineJoinStyle = .round
    NSGraphicsContext.saveGraphicsState()
    let arrowShadow = NSShadow()
    arrowShadow.shadowColor = color(0x05030F, 0.55)
    arrowShadow.shadowBlurRadius = s * 0.03
    arrowShadow.shadowOffset = NSSize(width: 0, height: -s * 0.015)
    arrowShadow.set()
    color(0x11102A).setFill()
    arrow.fill()
    NSGraphicsContext.restoreGraphicsState()
    arrow.lineWidth = 0.026 * u
    color(0xFFFFFF).setStroke()
    arrow.stroke()
    NSGraphicsContext.saveGraphicsState()
    arrow.addClip()
    NSGradient(colors: [color(0x3A2F8F), color(0x14122E)])!.draw(in: arrow.bounds, angle: -90)
    NSGraphicsContext.restoreGraphicsState()
}

func render(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw(in: CGFloat(px))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for base in [16, 32, 128, 256, 512] {
    try render(base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try render(base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
let docs = root.appendingPathComponent("docs")
try FileManager.default.createDirectory(at: docs, withIntermediateDirectories: true)
try render(512).write(to: docs.appendingPathComponent("icon.png"))

let out = root.appendingPathComponent("Resources/AppIcon.icns")
let task = Process()
task.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
task.arguments = ["-c", "icns", iconset.path, "-o", out.path]
try task.run()
task.waitUntilExit()
print(task.terminationStatus == 0 ? "Wrote \(out.path)" : "iconutil failed")
exit(task.terminationStatus)
