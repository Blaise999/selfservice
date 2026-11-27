import AppKit
import Foundation
let base = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let catalog = base.appendingPathComponent("Assets.xcassets", isDirectory: true)
let icon = catalog.appendingPathComponent("AppIcon.appiconset", isDirectory: true)
try FileManager.default.createDirectory(at: icon, withIntermediateDirectories: true)
try Data("{\"info\":{\"author\":\"xcode\",\"version\":1}}".utf8).write(to: catalog.appendingPathComponent("Contents.json"))
try Data("{\"images\":[{\"filename\":\"AppIcon.png\",\"idiom\":\"universal\",\"platform\":\"ios\",\"size\":\"1024x1024\"}],\"info\":{\"author\":\"xcode\",\"version\":1}}".utf8).write(to: icon.appendingPathComponent("Contents.json"))
let image = NSImage(size: NSSize(width: 1024, height: 1024), flipped: false) { bounds in
    NSColor.white.setFill(); bounds.fill()
    let ink = NSColor(srgbRed: 23/255, green: 19/255, blue: 29/255, alpha: 1)
    let purple = NSColor(srgbRed: 98/255, green: 0, blue: 238/255, alpha: 1)
    NSGraphicsContext.saveGraphicsState()
    let t1 = NSAffineTransform(); t1.translateX(by: 414, yBy: 455); t1.rotate(byDegrees: 12); t1.concat()
    ink.setFill(); NSBezierPath(roundedRect: NSRect(x: -205, y: -232, width: 410, height: 464), xRadius: 90, yRadius: 90).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    let t2 = NSAffineTransform(); t2.translateX(by: 609, yBy: 559); t2.rotate(byDegrees: -9); t2.concat()
    purple.setFill(); NSBezierPath(roundedRect: NSRect(x: -205, y: -232, width: 410, height: 464), xRadius: 90, yRadius: 90).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSColor.white.setFill()
    NSBezierPath(roundedRect: NSRect(x: 441, y: 470, width: 292, height: 196), xRadius: 38, yRadius: 38).fill()
    let tail = NSBezierPath(); tail.move(to: NSPoint(x: 525,y: 485)); tail.line(to: NSPoint(x: 525,y: 410)); tail.line(to: NSPoint(x: 610,y: 485)); tail.close(); tail.fill()
    purple.setFill()
    for x in [518.0, 588.0, 658.0] { NSBezierPath(ovalIn: NSRect(x: x-22,y: 546,width: 44,height: 44)).fill() }
    return true
}
// Render into an RGB bitmap with no alpha channel for the app icon.
let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 3, hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
image.draw(in: NSRect(x: 0,y: 0,width: 1024,height: 1024))
NSGraphicsContext.restoreGraphicsState()
guard let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("Icon rendering failed") }
try png.write(to: icon.appendingPathComponent("AppIcon.png"))
