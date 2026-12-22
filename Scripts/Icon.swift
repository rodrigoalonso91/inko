import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let n = size * scale
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
      hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let c = NSGraphicsContext.current!.cgContext
    c.scaleBy(x: CGFloat(n) / 1024, y: CGFloat(n) / 1024)
    let tile = NSBezierPath(
      roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), xRadius: 190, yRadius: 190)
    NSGradient(
      starting: NSColor(srgbRed: 0.16, green: 0.17, blue: 0.27, alpha: 1),
      ending: NSColor(srgbRed: 0.04, green: 0.045, blue: 0.1, alpha: 1))!.draw(in: tile, angle: -90)
    let drop = NSBezierPath()
    drop.move(to: CGPoint(x: 660, y: 824))
    drop.curve(
      to: CGPoint(x: 270, y: 448), controlPoint1: CGPoint(x: 550, y: 740),
      controlPoint2: CGPoint(x: 321, y: 590))
    drop.curve(
      to: CGPoint(x: 687, y: 310), controlPoint1: CGPoint(x: 177, y: 181),
      controlPoint2: CGPoint(x: 554, y: 118))
    drop.curve(
      to: CGPoint(x: 660, y: 824), controlPoint1: CGPoint(x: 777, y: 441),
      controlPoint2: CGPoint(x: 682, y: 724))
    NSGradient(
      starting: NSColor(srgbRed: 1, green: 0.39, blue: 0.23, alpha: 1),
      ending: NSColor(srgbRed: 0.96, green: 0.07, blue: 0.29, alpha: 1))!.draw(
        in: drop, angle: -110)
    NSColor.white.set()
    NSBezierPath(ovalIn: NSRect(x: 494, y: 521, width: 97, height: 97)).fill()
    let stroke = NSBezierPath()
    stroke.move(to: CGPoint(x: 493, y: 435))
    stroke.curve(
      to: CGPoint(x: 515, y: 321), controlPoint1: CGPoint(x: 442, y: 321),
      controlPoint2: CGPoint(x: 413, y: 269))
    stroke.lineCapStyle = .round
    stroke.lineWidth = 74
    stroke.stroke()
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: directory.appendingPathComponent(name))
  }
}
