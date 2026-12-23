import AppKit
import CoreGraphics

let size: CGFloat = 1024
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size),
    pixelsHigh: Int(size),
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
guard let ctx = NSGraphicsContext.current?.cgContext else { fatalError("No graphics context") }

// Rounded macOS squircle background
let rect = CGRect(x: 64, y: 64, width: size - 128, height: size - 128)
let path = CGPath(roundedRect: rect, cornerWidth: 210, cornerHeight: 210, transform: nil)
ctx.saveGState()
ctx.addPath(path)
ctx.clip()

let bgColors = [
    CGColor(red: 0.04, green: 0.06, blue: 0.14, alpha: 1.0),
    CGColor(red: 0.09, green: 0.07, blue: 0.25, alpha: 1.0),
    CGColor(red: 0.03, green: 0.22, blue: 0.30, alpha: 1.0)
] as CFArray
let bgGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0, 0.55, 1])!
ctx.drawLinearGradient(bgGrad, start: CGPoint(x: 64, y: size - 64), end: CGPoint(x: size - 64, y: 64), options: [])

// Subtle cyan glow
let glowColors = [
    CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.42),
    CGColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 0.0)
] as CFArray
let glowGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0, 1])!
ctx.drawRadialGradient(glowGrad, startCenter: CGPoint(x: 512, y: 512), startRadius: 30, endCenter: CGPoint(x: 512, y: 512), endRadius: 430, options: [])

// Stylized trackpad glass slab
let padRect = CGRect(x: 200, y: 270, width: 624, height: 420)
let padPath = CGPath(roundedRect: padRect, cornerWidth: 52, cornerHeight: 52, transform: nil)
ctx.addPath(padPath)
ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.09))
ctx.fillPath()
ctx.addPath(padPath)
ctx.setStrokeColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.85))
ctx.setLineWidth(14)
ctx.strokePath()

// Edge slider bars (left cyan, right purple)
let leftBar = CGRect(x: 226, y: 340, width: 22, height: 280)
ctx.addPath(CGPath(roundedRect: leftBar, cornerWidth: 11, cornerHeight: 11, transform: nil))
ctx.setFillColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.95))
ctx.fillPath()

let rightBar = CGRect(x: 776, y: 340, width: 22, height: 280)
ctx.addPath(CGPath(roundedRect: rightBar, cornerWidth: 11, cornerHeight: 11, transform: nil))
ctx.setFillColor(CGColor(red: 0.66, green: 0.33, blue: 0.97, alpha: 0.95))
ctx.fillPath()

// Three glowing multi-touch pulse rings
let touches: [(CGFloat, CGFloat, CGFloat)] = [(410, 495, 42), (512, 540, 48), (614, 495, 42)]
for (tx, ty, r) in touches {
    ctx.setFillColor(CGColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 0.25))
    ctx.fillEllipse(in: CGRect(x: tx - r * 1.65, y: ty - r * 1.65, width: r * 3.3, height: r * 3.3))
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.96))
    ctx.fillEllipse(in: CGRect(x: tx - r * 0.65, y: ty - r * 0.65, width: r * 1.3, height: r * 1.3))
}

ctx.restoreGState()
NSGraphicsContext.restoreGraphicsState()

let outPath = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "resources/AppIcon.png"
let pngData = rep.representation(using: .png, properties: [:])!
try pngData.write(to: URL(fileURLWithPath: outPath))
print("Generated icon at \(outPath)")
