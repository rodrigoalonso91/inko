import AppKit
import SwiftUI

final class Grip: NSView {
  override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.secondaryLabelColor.setFill()
    for x in [4, 10] {
      for y in [6, 12, 18] { NSBezierPath(ovalIn: CGRect(x: x, y: y, width: 3, height: 3)).fill() }
    }
  }
}
struct Handle: NSViewRepresentable {
  func makeNSView(context: Context) -> Grip { Grip() }
  func updateNSView(_ nsView: Grip, context: Context) {}
}

extension Controller: NSWindowDelegate {
  func applicationDidChangeScreenParameters(_ notification: Notification) {
    leave()
    rebuild()
    position()
    refresh()
  }
  func windowDidMove(_ notification: Notification) {
    guard let frame = toolbar?.frame,
      NSScreen.screens.contains(where: { $0.visibleFrame.contains(frame) }),
      frame.origin != prefs.barOrigin
    else { return }
    prefs.barOrigin = frame.origin
  }
  func position() {
    guard let panel = toolbar, let frame = NSScreen.main?.visibleFrame else { return }
    if let point = prefs.barOrigin,
      NSScreen.screens.contains(where: {
        $0.visibleFrame.contains(CGRect(origin: point, size: panel.frame.size))
      })
    {
      panel.setFrameOrigin(point)
    } else {
      panel.setFrameTopLeftPoint(CGPoint(x: frame.midX - panel.frame.width / 2, y: frame.maxY - 28))
    }
  }
  func menuIcon() -> NSImage {
    let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
      NSColor.black.set()
      let drop = NSBezierPath()
      drop.move(to: CGPoint(x: 12, y: 17.5))
      drop.curve(
        to: CGPoint(x: 2.5, y: 7), controlPoint1: CGPoint(x: 9, y: 15),
        controlPoint2: CGPoint(x: 3, y: 10))
      drop.curve(
        to: CGPoint(x: 14, y: 4), controlPoint1: CGPoint(x: 0, y: 0),
        controlPoint2: CGPoint(x: 11, y: -2))
      drop.curve(
        to: CGPoint(x: 12, y: 17.5), controlPoint1: CGPoint(x: 16, y: 8),
        controlPoint2: CGPoint(x: 13, y: 14))
      drop.appendOval(in: CGRect(x: 8.7, y: 9, width: 2.7, height: 2.7))
      drop.append(
        NSBezierPath(
          roundedRect: CGRect(x: 7, y: 3.2, width: 2.6, height: 4.8), xRadius: 1.3, yRadius: 1.3))
      drop.windingRule = .evenOdd
      drop.fill()
      return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "Inko"
    return image
  }
}
