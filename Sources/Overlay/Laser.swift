import AppKit

struct Pulse {
  var point: CGPoint
  var display: UInt32
  var time: Double
}
extension Controller {
  func pointLaser(at point: CGPoint, on display: UInt32) {
    if !prefs.trail { pulses.removeAll() }
    pulses.append(Pulse(point: point, display: display, time: now))
    refresh()
  }
  func drawLaser(on display: UInt32) {
    let time = now
    for pulse in pulses where pulse.display == display {
      let opacity = max(0, 1 - (time - pulse.time) / 0.45)
      let radius = prefs.laserSize / 2 * sqrt(opacity)
      for factor in [2.0, 1, 0.4] {
        let r = radius * factor
        let tint = factor == 0.4 ? NSColor.white : prefs.tint.native
        tint.withAlphaComponent(opacity * (factor == 2 ? 0.18 : 1)).setFill()
        NSBezierPath(
          ovalIn: CGRect(x: pulse.point.x - r, y: pulse.point.y - r, width: 2 * r, height: 2 * r)
        ).fill()
      }
    }
  }
}
