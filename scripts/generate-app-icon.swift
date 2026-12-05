// Génère l'icône de l'app (toutes les tailles macOS) dans App/Resources/Assets.xcassets/AppIcon.appiconset.
// Dessin vectoriel original : les SF Symbols sont interdits dans les icônes d'app par la licence Apple.
// Usage : swift scripts/generate-app-icon.swift
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first
    ?? "App/Resources/Assets.xcassets/AppIcon.appiconset")

/// Dessine l'icône dans un carré de 1024 points (repère AppKit, origine en bas à gauche).
func drawIcon() {
    // Fond : carré arrondi de la grille macOS (824 pt sur 1024), dégradé chaud.
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.shadowBlurRadius = 24
    shadow.set()
    NSColor(calibratedRed: 0.80, green: 0.42, blue: 0.20, alpha: 1).setFill()
    tilePath.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(
        starting: NSColor(calibratedRed: 0.98, green: 0.72, blue: 0.42, alpha: 1),
        ending: NSColor(calibratedRed: 0.74, green: 0.33, blue: 0.16, alpha: 1)
    )?.draw(in: tilePath, angle: -90)

    let white = NSColor.white
    let cream = NSColor(calibratedRed: 1, green: 0.96, blue: 0.90, alpha: 1)

    // Soucoupe.
    cream.setFill()
    NSBezierPath(ovalIn: NSRect(x: 252, y: 258, width: 520, height: 78)).fill()

    // Tasse : corps arrondi vers le bas.
    let cup = NSBezierPath()
    cup.move(to: NSPoint(x: 312, y: 600))
    cup.line(to: NSPoint(x: 672, y: 600))
    cup.curve(to: NSPoint(x: 560, y: 318), controlPoint1: NSPoint(x: 672, y: 450), controlPoint2: NSPoint(x: 640, y: 330))
    cup.line(to: NSPoint(x: 424, y: 318))
    cup.curve(to: NSPoint(x: 312, y: 600), controlPoint1: NSPoint(x: 344, y: 330), controlPoint2: NSPoint(x: 312, y: 450))
    cup.close()
    white.setFill()
    cup.fill()

    // Anse.
    let handle = NSBezierPath(ovalIn: NSRect(x: 600, y: 410, width: 150, height: 150))
    handle.lineWidth = 34
    white.setStroke()
    handle.stroke()
    white.setFill()
    cup.fill()

    // Café, vu de dessus.
    NSColor(calibratedRed: 0.42, green: 0.22, blue: 0.12, alpha: 1).setFill()
    NSBezierPath(ovalIn: NSRect(x: 330, y: 572, width: 324, height: 50)).fill()

    // Vapeur : trois volutes.
    white.withAlphaComponent(0.85).setStroke()
    for x in [412.0, 492.0, 572.0] {
        let steam = NSBezierPath()
        steam.move(to: NSPoint(x: x, y: 650))
        steam.curve(to: NSPoint(x: x, y: 790), controlPoint1: NSPoint(x: x - 46, y: 700), controlPoint2: NSPoint(x: x + 46, y: 740))
        steam.lineWidth = 26
        steam.lineCapStyle = .round
        steam.stroke()
    }
}

/// Rend l'icône à `pixels` × `pixels` en PNG.
func png(pixels: Int) -> Data? {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ) else { return nil }
    rep.size = NSSize(width: 1024, height: 1024)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high
    drawIcon()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

struct Entry: Encodable {
    let filename: String
    let idiom = "mac"
    let scale: String
    let size: String
}

var images: [Entry] = []
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        guard let data = png(pixels: points * scale) else { fatalError("Rendu impossible : \(name)") }
        try data.write(to: output.appendingPathComponent(name))
        images.append(Entry(filename: name, scale: "\(scale)x", size: "\(points)x\(points)"))
    }
}
struct Contents: Encodable {
    struct Info: Encodable {
        let author = "xcode"
        let version = 1
    }
    let images: [Entry]
    let info = Info()
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
try encoder.encode(Contents(images: images)).write(to: output.appendingPathComponent("Contents.json"))
print("✅ \(images.count) images dans \(output.path)")
