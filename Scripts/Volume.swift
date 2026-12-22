import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
let guide = directory.appendingPathComponent("Arrastra Inko a Applications.txt")
let message = """
  Inko · Make your point.

  1. Arrastra Inko a Applications.
  2. Expulsa esta imagen y abre Inko desde Aplicaciones.
  3. Mantén ⌥ + Espacio, dibuja y suelta para seguir trabajando.
  4. Pulsa ⌃⌥A para ver la barra. Esc vuelve a navegación.
  """
try message.write(to: guide, atomically: true, encoding: .utf8)
let icon = NSImage(size: NSSize(width: 512, height: 512), flipped: false) { _ in
  let arrow = NSBezierPath()
  arrow.move(to: CGPoint(x: 100, y: 256))
  arrow.line(to: CGPoint(x: 412, y: 256))
  arrow.move(to: CGPoint(x: 277, y: 391))
  arrow.line(to: CGPoint(x: 412, y: 256))
  arrow.line(to: CGPoint(x: 277, y: 121))
  arrow.lineCapStyle = .round
  arrow.lineJoinStyle = .round
  arrow.lineWidth = 58
  NSColor(srgbRed: 1, green: 0.19, blue: 0.27, alpha: 1).setStroke()
  arrow.stroke()
  return true
}
guard NSWorkspace.shared.setIcon(icon, forFile: guide.path, options: []) else { exit(1) }
