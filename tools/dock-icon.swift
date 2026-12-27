// Run swift tools/dock-icon.swift from the repository root on macOS.
import AppKit

let artwork = NSImage(contentsOfFile: "app/icon.png")!
let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: canvas)
NSGraphicsContext.current?.imageInterpolation = .high

// Match the visible footprint of a standard square Dock tile.
let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
let mask = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)
NSGraphicsContext.saveGraphicsState()
let shadow = NSShadow()
shadow.shadowOffset = NSSize(width: 0, height: -12)
shadow.shadowBlurRadius = 22
shadow.shadowColor = NSColor.black.withAlphaComponent(0.26)
shadow.set()
mask.fill()
NSGraphicsContext.restoreGraphicsState()
mask.addClip()
artwork.draw(in: tile)
NSGraphicsContext.current = nil
try canvas.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "app/icon-macos.png"))
