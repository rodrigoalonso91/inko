import AppKit

final class Overlay: NSPanel {
  var editing = false
  override var canBecomeKey: Bool { editing }
}
final class Editor: NSTextView {
  var end: ((Bool) -> Void)?
  override func mouseDown(with event: NSEvent) {
    let point = convert(event.locationInWindow, from: nil)
    if let layoutManager, let textContainer,
      point.y > max(40, layoutManager.usedRect(for: textContainer).maxY + 12)
    {
      end?(true)
    } else {
      super.mouseDown(with: event)
    }
  }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command {
      switch event.charactersIgnoringModifiers {
      case "a": selectAll(nil)
      case "c": copy(nil)
      case "v": paste(nil)
      case "x": cut(nil)
      case "z": undoManager?.undo()
      default: return super.performKeyEquivalent(with: event)
      }
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
  override func keyDown(with event: NSEvent) {
    if !hasMarkedText() {
      if event.keyCode == 53 {
        end?(false)
        return
      }
      if event.keyCode == 36 && event.modifierFlags.contains(.command) {
        end?(true)
        return
      }
    }
    super.keyDown(with: event)
  }
}
final class Canvas: NSView {
  unowned let app: Controller
  let display: UInt32
  var drag: Drag?
  init(_ app: Controller, _ screen: NSScreen) {
    self.app = app
    display =
      (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! NSNumber).uint32Value
    super.init(frame: NSRect(origin: .zero, size: screen.frame.size))
  }
  required init?(coder: NSCoder) { fatalError() }
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  func hit(_ point: CGPoint) -> Int? {
    app.session.marks.lastIndex { $0.screen == display && $0.hit(point) }
  }
  override func rightMouseDown(with event: NSEvent) {
    if app.session.mode.holding { mouseDown(with: event) }
  }
  override func rightMouseDragged(with event: NSEvent) {
    if app.session.mode.holding { mouseDragged(with: event) }
  }
  override func rightMouseUp(with event: NSEvent) {
    if app.session.mode.holding { mouseUp(with: event) }
  }
  override func mouseDown(with event: NSEvent) {
    if app.editor != nil {
      app.endEdit(true)
      return
    }
    guard app.session.mode.draws else { return }
    let point = event.locationInWindow
    let tool = app.session.tool
    if tool == .text && app.session.mode.holding {
      app.session.leave(app.now)
      app.session.mode = .drawing(hold: false)
    }
    app.session.begin()
    var mark = Mark(
      screen: display, tool: tool, points: [point], style: .init(app.prefs), fade: app.profile.fade)
    switch tool {
    case .select: select(at: point)
    case .laser: app.pointLaser(at: point, on: display)
    case .marker:
      mark.style.opacity = app.prefs.markerOpacity
      mark.style.width *= 4
      app.session.draft = mark
    case .eraser:
      if let index = hit(point) { app.session.marks.remove(at: index) }
    case .text:
      if let index = hit(point), app.session.marks[index].tool == .text {
        mark = app.session.marks.remove(at: index)
      }
      app.edit(mark, in: self)
    default: app.session.draft = mark
    }
    app.refresh()
  }
  override func mouseDragged(with event: NSEvent) {
    guard app.session.mode.draws else { return }
    let point = event.locationInWindow
    if app.session.tool == .select {
      moveSelection(point)
    } else if app.session.tool == .laser {
      app.pointLaser(at: point, on: display)
    } else if app.session.tool == .eraser {
      if let index = hit(point) { app.session.marks.remove(at: index) }
    } else if app.session.draft?.tool.freehand == true {
      if app.session.draft?.points.last != point { app.session.draft?.points.append(point) }
    } else if let mark = app.session.draft {
      app.session.draft?.points = [
        mark.a, event.modifierFlags.contains(.shift) ? mark.constrained(point) : point,
      ]
    }
    app.refresh()
  }
  override func mouseUp(with event: NSEvent) {
    guard app.session.mode.draws else { return }
    if app.session.draft != nil || drag != nil { mouseDragged(with: event) }
    app.session.finish(app.now)
    drag = nil
    app.refresh()
  }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    for area in trackingAreas { removeTrackingArea(area) }
    addTrackingArea(
      NSTrackingArea(
        rect: .zero, options: [.activeAlways, .inVisibleRect, .mouseMoved], owner: self,
        userInfo: nil))
  }
  override func mouseMoved(with event: NSEvent) {
    if app.session.tool == .laser { app.pointLaser(at: event.locationInWindow, on: display) }
  }
  override func draw(_ dirtyRect: NSRect) {
    NSColor.clear.setFill()
    dirtyRect.fill(using: .copy)
    background()
    for mark in app.session.marks where mark.screen == display {
      mark.draw(
        alpha: mark.id == app.session.selected
          ? 1 : mark.fade.alpha(start: mark.start, now: app.now))
      if mark.id == app.session.selected {
        NSColor.controlAccentColor.set()
        NSBezierPath(rect: mark.bounds.insetBy(dx: -3, dy: -3)).stroke()
        NSBezierPath(ovalIn: mark.handle).fill()
      }
    }
    app.drawLaser(on: display)
    cursor()
    if let draft = app.session.draft, draft.screen == display { draft.draw(alpha: 1) }
  }
}

extension Controller {
  func edit(_ mark: Mark, in canvas: Canvas) {
    guard let panel = canvas.window as? Overlay else { return }
    stopCapture()
    session.mode = .editing
    editingMark = mark
    panel.editing = true
    let top = min(canvas.bounds.height, max(80, mark.a.y + 5))
    let x = max(0, min(mark.a.x - 5, canvas.bounds.width - 160))
    let view = Editor(frame: CGRect(x: x, y: 0, width: canvas.bounds.width - x, height: top))
    editor = view
    view.allowsUndo = true
    view.isRichText = false
    view.drawsBackground = false
    view.font = .systemFont(ofSize: mark.style.font, weight: .medium)
    view.textColor = mark.style.tint.native
    view.insertionPointColor = mark.style.tint.native
    view.string = mark.text
    view.end = { [weak self] save in self?.endEdit(save) }
    canvas.addSubview(view)
    previousApp = NSWorkspace.shared.frontmostApplication
    if previousApp != NSRunningApplication.current { NSApp.activate() }
    panel.makeKey()
    panel.makeFirstResponder(view)
    view.selectAll(nil)
  }
  func endEdit(_ save: Bool) {
    guard let view = editor, var mark = editingMark else { return }
    let panel = view.window as? Overlay
    view.removeFromSuperview()
    panel?.resignKey()
    panel?.editing = false
    if NSApp.isActive, let previousApp, previousApp != NSRunningApplication.current {
      previousApp.activate()
    }
    previousApp = nil
    editor = nil
    editingMark = nil
    session.mode = .drawing(hold: false)
    if save {
      mark.text = view.string
      if !mark.text.isEmpty { session.draft = mark }
      session.finish(now)
    } else {
      session.cancel()
    }
    capture()
    refresh()
  }
}
