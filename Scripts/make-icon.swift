import AppKit

let out = CommandLine.arguments[1]
let sizes = [16, 32, 64, 128, 256, 512, 1024]

func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px)
    let inset = s * 0.1
    let tile = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: tile.width * 0.225, yRadius: tile.width * 0.225)
    NSGradient(colors: [NSColor(red: 0.20, green: 0.24, blue: 0.40, alpha: 1),
                        NSColor(red: 0.07, green: 0.08, blue: 0.14, alpha: 1)])!.draw(in: tilePath, angle: -70)

    tilePath.addClip()
    let w = tile.width * 0.62, h = tile.height * 0.56, r = tile.width * 0.09
    let x = tile.midX - w / 2, top = tile.maxY, bottom = top - h
    let panel = NSBezierPath()
    panel.move(to: NSPoint(x: x, y: top))
    panel.line(to: NSPoint(x: x, y: bottom + r))
    panel.appendArc(withCenter: NSPoint(x: x + r, y: bottom + r), radius: r, startAngle: 180, endAngle: 270)
    panel.line(to: NSPoint(x: x + w - r, y: bottom))
    panel.appendArc(withCenter: NSPoint(x: x + w - r, y: bottom + r), radius: r, startAngle: 270, endAngle: 360)
    panel.line(to: NSPoint(x: x + w, y: top))
    panel.close()

    let glow = NSShadow()
    glow.shadowColor = NSColor(red: 0.04, green: 0.52, blue: 1, alpha: 0.75)
    glow.shadowBlurRadius = s * 0.05
    glow.shadowOffset = .zero
    NSGraphicsContext.saveGraphicsState()
    glow.set()
    NSColor.black.setFill()
    panel.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSColor(red: 0.04, green: 0.52, blue: 1, alpha: 0.9).setStroke()
    panel.lineWidth = max(1, s * 0.008)
    panel.stroke()

    let rowH = h * 0.085, gap = h * 0.11
    var y = top - h * 0.3
    for (i, frac) in [0.72, 0.52, 0.62].enumerated() {
        let dot = NSRect(x: x + w * 0.12, y: y, width: rowH, height: rowH)
        (i == 0 ? NSColor(red: 0.04, green: 0.52, blue: 1, alpha: 1) : NSColor(white: 1, alpha: 0.35)).setFill()
        NSBezierPath(ovalIn: dot).fill()
        let line = NSRect(x: dot.maxX + w * 0.06, y: y, width: w * 0.66 * frac, height: rowH)
        NSColor(white: 1, alpha: i == 0 ? 0.9 : 0.4).setFill()
        NSBezierPath(roundedRect: line, xRadius: rowH / 2, yRadius: rowH / 2).fill()
        y -= rowH + gap
    }
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

try FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
for size in sizes {
    let data = draw(size)
    if size <= 512 { try data.write(to: URL(fileURLWithPath: "\(out)/icon_\(size)x\(size).png")) }
    if size >= 32 { try data.write(to: URL(fileURLWithPath: "\(out)/icon_\(size / 2)x\(size / 2)@2x.png")) }
}
