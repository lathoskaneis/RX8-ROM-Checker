import AppKit

let size = 1024
guard CommandLine.arguments.count == 2,
      let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                    isPlanar: false, colorSpaceName: .deviceRGB,
                                    bytesPerRow: 0, bitsPerPixel: 0),
      let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    fatalError("Expected output PNG path and a bitmap context")
}
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = context
let background = NSBezierPath(roundedRect: NSRect(x: 28, y: 28, width: 968, height: 968),
                              xRadius: 220, yRadius: 220)
background.addClip()
NSGradient(starting: NSColor(calibratedRed: 0.06, green: 0.13, blue: 0.20, alpha: 1),
           ending: NSColor(calibratedRed: 0.02, green: 0.06, blue: 0.11, alpha: 1))!
    .draw(in: NSRect(x: 28, y: 28, width: 968, height: 968), angle: 90)

let cyan = NSColor(calibratedRed: 0.27, green: 0.84, blue: 0.86, alpha: 1)
let light = NSColor(calibratedRed: 0.88, green: 0.97, blue: 0.97, alpha: 1)
let pins = NSBezierPath()
pins.lineWidth = 31
pins.lineCapStyle = .round
for position in stride(from: 310, through: 610, by: 100) {
    pins.move(to: NSPoint(x: position, y: 220))
    pins.line(to: NSPoint(x: position, y: 270))
    pins.move(to: NSPoint(x: position, y: 700))
    pins.line(to: NSPoint(x: position, y: 750))
    pins.move(to: NSPoint(x: 194, y: position + 25))
    pins.line(to: NSPoint(x: 244, y: position + 25))
    pins.move(to: NSPoint(x: 676, y: position + 25))
    pins.line(to: NSPoint(x: 726, y: position + 25))
}
cyan.setStroke()
pins.stroke()
let chip = NSBezierPath(roundedRect: NSRect(x: 245, y: 270, width: 430, height: 430),
                        xRadius: 68, yRadius: 68)
NSColor(calibratedRed: 0.09, green: 0.21, blue: 0.28, alpha: 1).setFill()
chip.fill()
chip.lineWidth = 18
cyan.setStroke()
chip.stroke()
let label = "ROM" as NSString
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 106, weight: .bold),
    .foregroundColor: light
]
let labelSize = label.size(withAttributes: attributes)
label.draw(at: NSPoint(x: 460 - labelSize.width / 2, y: 476 - labelSize.height / 2),
           withAttributes: attributes)

let lensCenter = NSPoint(x: 684, y: 356)
let handle = NSBezierPath()
handle.move(to: NSPoint(x: 771, y: 269))
handle.line(to: NSPoint(x: 861, y: 179))
handle.lineWidth = 57
handle.lineCapStyle = .round
light.setStroke()
handle.stroke()
let lens = NSBezierPath(ovalIn: NSRect(x: lensCenter.x - 132, y: lensCenter.y - 132,
                                      width: 264, height: 264))
NSColor(calibratedRed: 0.05, green: 0.17, blue: 0.23, alpha: 1).setFill()
lens.fill()
lens.lineWidth = 29
light.setStroke()
lens.stroke()
NSGraphicsContext.restoreGraphicsState()
guard let png = bitmap.representation(using: .png, properties: [:]) else {
    fatalError("Cannot encode icon PNG")
}
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]), options: .withoutOverwriting)
