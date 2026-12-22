#if DEBUG
  import Carbon
  import AppKit
  import SwiftUI

  extension Controller {
    // Send only to this process. No accessibility or event posting privilege needed.
    func deliver(_ command: Command, down: Bool) {
      var event: EventRef?
      let kind = down ? kEventHotKeyPressed : kEventHotKeyReleased
      precondition(
        CreateEvent(
          nil, UInt32(kEventClassKeyboard), UInt32(kind), GetCurrentEventTime(), 0, &event) == noErr
      )
      defer { ReleaseEvent(event) }
      var key = EventHotKeyID(signature: 0x494E_4B4F, id: command.id)
      precondition(
        SetEventParameter(
          event, UInt32(kEventParamDirectObject), UInt32(typeEventHotKeyID),
          MemoryLayout.size(ofValue: key), &key) == noErr)
      precondition(SendEventToEventTarget(event, GetApplicationEventTarget()) == noErr)
    }
    func render(_ view: NSView, _ name: String) {
      guard let output = ProcessInfo.processInfo.environment["INKO_TEST_OUTPUT"] else { return }
      view.layoutSubtreeIfNeeded()
      let image = view.bitmapImageRepForCachingDisplay(in: view.bounds)!
      view.cacheDisplay(in: view.bounds, to: image)
      let url = URL(fileURLWithPath: output).appendingPathComponent(name + ".png")
      try! image.representation(using: .png, properties: [:])!.write(to: url)
    }
    func verify() {
      let front = NSWorkspace.shared.frontmostApplication
      guard failures.isEmpty else {
        print("Cierra otras instancias de Inko o libera estos atajos antes de probar: \(failures)")
        exit(1)
      }
      precondition(shortcut(.hold) == Key(49, optionKey))
      precondition(shortcut(.hold).label == "⌥Espacio")
      precondition(assign(shortcut(.toggle), to: .hold) != nil)
      precondition(assign(Key(49), to: .hold) != nil)
      let custom = Key(2, controlKey | optionKey)
      precondition(assign(custom, to: .hold) == nil && shortcut(.hold) == custom)
      precondition(assign(Command.hold.key, to: .hold) == nil)
      precondition(prefs.shortcuts[Command.hold.rawValue] == nil && failures.isEmpty)
      deliver(.hold, down: true)
      deliver(.hold, down: true)
      let panel = panels[0]
      let canvas = panel.contentView!
      precondition(panel.isVisible && !panel.ignoresMouseEvents)
      func mouse(_ type: NSEvent.EventType, _ x: CGFloat, _ y: CGFloat = 350) -> NSEvent {
        NSEvent.mouseEvent(
          with: type, location: CGPoint(x: x, y: y), modifierFlags: session.mode.holding ? shortcut(.hold).flags : [],
          timestamp: now, windowNumber: panel.windowNumber, context: nil, eventNumber: 1,
          clickCount: 1, pressure: 1)!
      }
      panel.sendEvent(mouse(.leftMouseDown, 100))
      panel.sendEvent(mouse(.leftMouseUp, 200))
      panel.sendEvent(mouse(.leftMouseDown, 250))
      panel.sendEvent(mouse(.leftMouseDragged, 330))
      canvas.display()
      precondition(session.tick(now + 10) == nil && session.marks.count == 1)
      deliver(.hold, down: false)
      precondition(panel.ignoresMouseEvents && session.marks.count == 2 && session.draft == nil)
      precondition(front == NSWorkspace.shared.frontmostApplication)
      precondition(
        session.tick(now + 4) != nil && session.tick(now + 6) == nil && session.marks.isEmpty)
      deliver(.toggle, down: true)
      deliver(.toggle, down: false)
      deliver(.space, down: true)
      precondition(panel.ignoresMouseEvents)
      deliver(.space, down: false)
      precondition(!panel.ignoresMouseEvents)
      precondition(toolbar?.isVisible == true)
      deliver(.curvedArrow, down: true)
      deliver(.curvedArrow, down: false)
      precondition(session.tool == .curvedArrow)
      render(toolbar!.contentView!, "Toolbar")
      leave()
      deliver(.hold, down: true)
      panel.sendEvent(mouse(.leftMouseDown, 100))
      panel.sendEvent(mouse(.leftMouseDragged, 155, 420))
      panel.sendEvent(mouse(.leftMouseDragged, 215, 445))
      panel.sendEvent(mouse(.leftMouseDragged, 300, 390))
      deliver(.hold, down: false)
      precondition(session.marks.first?.tool == .curvedArrow && session.marks.first?.points.count == 4)
      precondition(session.marks.first?.start != nil && panel.ignoresMouseEvents)
      precondition(session.tick(now + 6) == nil && session.marks.isEmpty)
      toggle()
      let preferences = NSHostingView(rootView: SettingsView(app: self))
      preferences.setFrameSize(preferences.fittingSize)
      render(preferences, "Settings")
      select(.text)
      panel.sendEvent(mouse(.leftMouseDown, 100))
      precondition(editor != nil && session.mode == .editing)
      precondition(panel.firstResponder === editor)
      editor?.insertText("Árbol\nacción", replacementRange: NSRange(location: 0, length: 0))
      endEdit(true)
      precondition(session.marks.first?.text == "Árbol\nacción")
      panel.sendEvent(mouse(.leftMouseDown, 108))
      precondition(editor?.string == "Árbol\nacción")
      editor?.string = "Acción"
      endEdit(true)
      precondition(session.marks.count == 1 && session.marks.first?.text == "Acción")
      select(.select)
      let textPoint = session.marks[0].bounds.origin
      panel.sendEvent(mouse(.leftMouseDown, 108))
      panel.sendEvent(mouse(.leftMouseDragged, 146))
      panel.sendEvent(mouse(.leftMouseUp, 146))
      precondition(selection != nil && session.marks[0].bounds.origin.x == textPoint.x + 38)
      modify(.duplicate)
      precondition(session.marks.count == 2)
      modify(.delete)
      precondition(session.marks.count == 1)
      precondition(assign(shortcut(.arrow), to: .oval) != nil)
      clear()
      deliver(.escape, down: true)
      precondition(panel.ignoresMouseEvents && !panel.isVisible && failures.isEmpty)
      spotlightAction()
      precondition(panel.isVisible && panel.ignoresMouseEvents)
      canvas.display()
      spotlightAction()
      board = .white
      prefs.vertical = true
      toggle()
      precondition(toolbar!.frame.height > toolbar!.frame.width)
      let local = CGPoint(x: 43, y: 38)
      precondition(panel.convertPoint(fromScreen: panel.convertPoint(toScreen: local)) == local)
      canvas.display()
      board = .transparent
      leave()
      precondition(!panel.isVisible && monitors.isEmpty)
      print("PASS: registration, focus, overlay, drag, release, expiry, toggle, escape")
      exit(0)
    }
  }
#endif
