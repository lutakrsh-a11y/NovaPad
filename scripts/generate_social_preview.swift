import AppKit
import CoreGraphics

let width: CGFloat = 1280
let height: CGFloat = 640
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(width),
    pixelsHigh: Int(height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
guard let ctx = NSGraphicsContext.current?.cgContext else { fatalError("No context") }

// Midnight Navy -> Deep Graphite -> Teal gradient
let bgColors = [
    CGColor(red: 0.03, green: 0.05, blue: 0.12, alpha: 1.0),
    CGColor(red: 0.08, green: 0.07, blue: 0.22, alpha: 1.0),
    CGColor(red: 0.03, green: 0.18, blue: 0.26, alpha: 1.0)
] as CFArray
let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 0.55, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 0, y: height), end: CGPoint(x: width, y: 0), options: [])

// Ambient glow
let glowColors = [
    CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.28),
    CGColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 0.0)
] as CFArray
let glowGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0, 1])!
ctx.drawRadialGradient(glowGrad, startCenter: CGPoint(x: 960, y: 320), startRadius: 20, endCenter: CGPoint(x: 960, y: 320), endRadius: 360, options: [])

// Right trackpad card
let padRect = CGRect(x: 740, y: 150, width: 450, height: 320)
let padPath = CGPath(roundedRect: padRect, cornerWidth: 36, cornerHeight: 36, transform: nil)
ctx.addPath(padPath)
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.06))
ctx.fillPath()
ctx.addPath(padPath)
ctx.setStrokeColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.72))
ctx.setLineWidth(4)
ctx.strokePath()

// Edge slider bars
ctx.addPath(CGPath(roundedRect: CGRect(x: 762, y: 200, width: 14, height: 220), cornerWidth: 7, cornerHeight: 7, transform: nil))
ctx.setFillColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.9))
ctx.fillPath()
ctx.addPath(CGPath(roundedRect: CGRect(x: 1154, y: 200, width: 14, height: 220), cornerWidth: 7, cornerHeight: 7, transform: nil))
ctx.setFillColor(CGColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 0.9))
ctx.fillPath()

// Touch rings
for (tx, ty, r) in [(900.0, 310.0, 26.0), (965.0, 345.0, 30.0), (1030.0, 310.0, 26.0)] {
    ctx.setFillColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.25))
    ctx.fillEllipse(in: CGRect(x: tx - r * 1.6, y: ty - r * 1.6, width: r * 3.2, height: r * 3.2))
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.95))
    ctx.fillEllipse(in: CGRect(x: tx - r * 0.55, y: ty - r * 0.55, width: r * 1.1, height: r * 1.1))
}

// Crisp typography (AppKit draws with bottom-left origin)
let titleAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 78, weight: .bold),
    .foregroundColor: NSColor.white
]
("NovaPad" as NSString).draw(at: NSPoint(x: 84, y: 380), withAttributes: titleAttrs)

let badgeAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 22, weight: .semibold),
    .foregroundColor: NSColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1.0)
]
("ULTIMATE EDITION  •  MIT OPEN SOURCE" as NSString).draw(at: NSPoint(x: 88, y: 340), withAttributes: badgeAttrs)

let subAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: 28, weight: .medium),
    .foregroundColor: NSColor(white: 0.86, alpha: 1.0)
]
("Customizable cross-platform\ntrackpad productivity platform." as NSString).draw(at: NSPoint(x: 88, y: 235), withAttributes: subAttrs)

let metaAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 19, weight: .regular),
    .foregroundColor: NSColor(white: 0.65, alpha: 1.0)
]
("macOS Universal / Intel / ARM  •  Windows x64  •  Linux x86_64" as NSString).draw(at: NSPoint(x: 88, y: 150), withAttributes: metaAttrs)

NSGraphicsContext.restoreGraphicsState()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/assets/social-preview.png"
let data = rep.representation(using: .png, properties: [:])!
try data.write(to: URL(fileURLWithPath: outPath))
print("Generated social preview at \(outPath) (\(data.count) bytes)")
