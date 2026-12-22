import AppKit

enum Tool: String, Codable, CaseIterable {
  case select = "Selección"
  case pen = "Lápiz"
  case line = "Línea"
  case arrow = "Flecha"
  case curvedArrow = "Flecha curva"
  case rect = "Rectángulo"
  case oval = "Elipse"
  case text = "Texto"
  case marker = "Resaltador"
  case laser = "Láser"
  case eraser = "Borrador"
  var freehand: Bool { self == .pen || self == .marker || self == .curvedArrow }
  var symbol: String {
    switch self {
    case .select: return "cursorarrow.rays"
    case .laser: return "dot.scope"
    case .marker: return "highlighter"
    case .pen: return "pencil"
    case .line: return "line.diagonal"
    case .arrow: return "arrow.up.right"
    case .curvedArrow: return "arrow.turn.up.right"
    case .rect: return "rectangle"
    case .oval: return "circle"
    case .text: return "textformat"
    case .eraser: return "eraser"
    }
  }
}

enum Mode: Equatable {
  case inactive
  case drawing(hold: Bool)
  case navigation, editing
  var draws: Bool {
    if case .drawing = self { return true }
    return false
  }
  var holding: Bool { self == .drawing(hold: true) }
}

struct Fade: Codable, Equatable {
  var enabled = true
  var delay = 5.0
  var duration = 0.4
  func alpha(start: Double?, now: Double) -> Double {
    guard enabled, let start else { return 1 }
    return min(1, max(0, 1 - (now - start - delay) / duration))
  }
}

struct Mark: Identifiable, Equatable {
  var id = UUID()
  var screen: UInt32
  var tool: Tool
  var points: [CGPoint]
  var created = Date()
  var style: Style
  var fade: Fade
  var start: Double?
  var text = ""
  struct Style: Equatable {
    var tint: Tint
    var width, opacity, font: Double
    var fill, doubleArrow: Bool
    init(_ prefs: Preferences) {
      tint = prefs.tint
      width = prefs.width
      opacity = prefs.opacity
      font = prefs.font
      fill = prefs.fill
      doubleArrow = prefs.doubleArrow
    }
  }

  var a: CGPoint { points.first! }
  var b: CGPoint { points.last! }
  var box: CGRect { CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y).standardized }
  var attributed: NSAttributedString {
    NSAttributedString(
      string: text,
      attributes: [
        .font: NSFont.systemFont(ofSize: style.font, weight: .medium),
        .foregroundColor: style.tint.native,
      ])
  }
  var bounds: CGRect {
    if tool == .text {
      let size = attributed.size()
      return CGRect(x: a.x, y: a.y - size.height, width: size.width, height: size.height)
    }
    return path.bounds
  }
  func constrained(_ p: CGPoint) -> CGPoint {
    let x = p.x - a.x
    let y = p.y - a.y
    if tool == .rect || tool == .oval {
      let side = max(abs(x), abs(y))
      return CGPoint(x: a.x + (x < 0 ? -side : side), y: a.y + (y < 0 ? -side : side))
    }
    let angle = (atan2(y, x) * 4 / .pi).rounded() * .pi / 4
    return CGPoint(x: a.x + cos(angle) * hypot(x, y), y: a.y + sin(angle) * hypot(x, y))
  }
  func tips(_ from: CGPoint, _ to: CGPoint, length: CGFloat? = nil) -> [CGPoint] {
    let angle = atan2(to.y - from.y, to.x - from.x)
    let size = min((length ?? hypot(to.x - from.x, to.y - from.y)) * 0.6, style.width * 3 + 6)
    return [-0.52, 0.52].map {
      CGPoint(x: to.x - size * cos(angle + $0), y: to.y - size * sin(angle + $0))
    }
  }
  // Sample a short distance along the stroke to suppress jitter at mouse-up.
  func curvedTips(atStart: Bool) -> [CGPoint] {
    let end = atStart ? a : b
    let reach = style.width * 3 + 6
    var distance: CGFloat = 0
    var previous = end
    var anchor = end
    for offset in 1..<points.count {
      let point = points[atStart ? offset : points.count - 1 - offset]
      let dx = point.x - previous.x
      let dy = point.y - previous.y
      let step = hypot(dx, dy)
      guard step > 0 else { continue }
      if distance < reach * 0.7 {
        let fraction = min(1, (reach * 0.7 - distance) / step)
        anchor = CGPoint(x: previous.x + dx * fraction, y: previous.y + dy * fraction)
      }
      distance += step
      previous = point
      if distance * 0.6 >= reach { break }
    }
    guard anchor != end else { return [] }
    return tips(anchor, end, length: distance)
  }
  var path: NSBezierPath {
    let path = NSBezierPath()
    path.lineWidth = style.width
    path.lineCapStyle = .round
    path.lineJoinStyle = .round
    switch tool {
    case .rect: path.appendRect(box)
    case .oval: path.appendOval(in: box)
    case .pen, .marker, .curvedArrow:
      path.move(to: a)
      var previous = a
      for point in points.dropFirst() {
        path.curve(
          to: CGPoint(x: (previous.x + point.x) / 2, y: (previous.y + point.y) / 2),
          controlPoint1: previous, controlPoint2: previous)
        previous = point
      }
      path.line(to: b)
    default:
      path.move(to: a)
      path.line(to: b)
    }
    if tool == .arrow || tool == .curvedArrow {
      func addHead(from start: CGPoint, to end: CGPoint, atStart: Bool) {
        let wings = tool == .curvedArrow ? curvedTips(atStart: atStart) : tips(start, end)
        for tip in wings {
          path.move(to: end)
          path.line(to: tip)
        }
      }
      addHead(from: a, to: b, atStart: false)
      if style.doubleArrow { addHead(from: b, to: a, atStart: true) }
    }
    return path
  }
  var filled: Bool { style.fill && (tool == .oval || tool == .rect) }
  func hit(_ point: CGPoint) -> Bool {
    if tool == .text { return bounds.insetBy(dx: -4, dy: -4).contains(point) }
    let shape = path
    return (filled && shape.contains(point))
      || shape.cgPath.copy(
        strokingWithWidth: style.width + 12,
        lineCap: .round, lineJoin: .round, miterLimit: 1
      ).contains(point)
  }
  func draw(alpha: Double) {
    let context = NSGraphicsContext.current!.cgContext
    context.saveGState()
    defer { context.restoreGState() }
    context.setAlpha(alpha * style.opacity)
    if tool == .text {
      attributed.draw(at: bounds.origin)
      return
    }
    style.tint.native.set()
    let shape = path
    if filled { shape.fill() }
    shape.stroke()
  }
}

extension Mark {
  func transformed(_ delta: CGPoint, resize: Bool) -> Self {
    var copy = self
    if resize && tool == .text {
      copy.style.font = min(120, max(10, style.font + delta.x / 4))
    } else if resize && [.rect, .oval, .line, .arrow].contains(tool) {
      copy.points = [a, CGPoint(x: b.x + delta.x, y: b.y + delta.y)]
    } else {
      let origin = bounds.origin
      let sx = resize ? max(0.05, 1 + delta.x / max(1, bounds.width)) : 1
      let sy = resize ? max(0.05, 1 + delta.y / max(1, bounds.height)) : 1
      copy.points = points.map {
        resize
          ? CGPoint(x: origin.x + ($0.x - origin.x) * sx, y: origin.y + ($0.y - origin.y) * sy)
          : CGPoint(x: $0.x + delta.x, y: $0.y + delta.y)
      }
    }
    return copy
  }
  var handle: CGRect {
    let corner =
      [.rect, .oval, .line, .arrow].contains(tool) ? b : CGPoint(x: bounds.maxX, y: bounds.maxY)
    return CGRect(x: corner.x - 6, y: corner.y - 6, width: 12, height: 12)
  }
}
