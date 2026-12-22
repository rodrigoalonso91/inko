import AppKit

enum Board: String, CaseIterable {
  case transparent = "Transparente"
  case white = "Blanca"
  case black = "Negra"
}
extension Controller {
  var effects: Bool { spotlight || prefs.halo || prefs.ring || prefs.clicks }
  var visibleBackground: Bool { board != .transparent || effects }
  func updatePointer() {
    let enabled = session.mode != .inactive && effects
    if !enabled {
      for monitor in monitors { NSEvent.removeMonitor(monitor) }
      monitors.removeAll()
      click = nil
    } else if monitors.isEmpty {
      var mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown]
      if spotlight || prefs.halo || prefs.ring {
        mask.formUnion([.mouseMoved, .leftMouseDragged, .rightMouseDragged])
      }
      let receive: (NSEvent) -> Void = { [weak self] event in
        guard let self else { return }
        if self.prefs.clicks && (event.type == .leftMouseDown || event.type == .rightMouseDown) {
          self.click = (NSEvent.mouseLocation, self.now)
          self.refresh()
        } else {
          for panel in self.panels { panel.contentView?.needsDisplay = true }
        }
      }
      if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: receive) {
        monitors.append(global)
      }
      if let local = NSEvent.addLocalMonitorForEvents(
        matching: mask,
        handler: {
          receive($0)
          return $0
        })
      {
        monitors.append(local)
      }
    }
  }
  func resetMonitors() {
    for monitor in monitors { NSEvent.removeMonitor(monitor) }
    monitors.removeAll()
  }
  @objc func spotlightAction() {
    spotlight.toggle()
    if session.mode == .inactive { session.mode = .navigation }
    resetMonitors()
    refresh()
  }
  @objc func boardAction(_ sender: NSMenuItem) {
    board = Board(rawValue: sender.title) ?? .transparent
    if board != .transparent && !session.mode.draws && editor == nil { toggle() }
    refresh()
  }
}
extension Canvas {
  func background() {
    if app.board != .transparent && !app.paused {
      (app.board == .white ? NSColor.white : .black).setFill()
      bounds.fill()
    }
    if app.spotlight {
      let path = NSBezierPath(rect: bounds)
      path.windingRule = .evenOdd
      path.appendOval(in: circle(NSEvent.mouseLocation, app.prefs.radius))
      app.prefs.shade.native.withAlphaComponent(app.prefs.dim).setFill()
      path.fill()
    }
  }
  func circle(_ global: CGPoint, _ radius: CGFloat) -> CGRect {
    let local = window!.convertPoint(fromScreen: global)
    return CGRect(x: local.x - radius, y: local.y - radius, width: 2 * radius, height: 2 * radius)
  }
  func cursor() {
    let color = app.prefs.cursorTint.native
    if app.prefs.halo || app.prefs.ring {
      let path = NSBezierPath(ovalIn: circle(NSEvent.mouseLocation, 22))
      if app.prefs.halo {
        color.withAlphaComponent(0.32).setFill()
        path.fill()
      }
      if app.prefs.ring {
        color.setStroke()
        path.lineWidth = 2
        path.stroke()
      }
    }
    if let (point, start) = app.click {
      let t = min(1, (app.now - start) / 0.38)
      let path = NSBezierPath(ovalIn: circle(point, 10 + 36 * t))
      color.withAlphaComponent(1 - t).setStroke()
      path.lineWidth = 3
      path.stroke()
    }
  }
}
