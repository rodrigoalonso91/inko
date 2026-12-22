import AppKit
import Carbon

enum Command: String, CaseIterable, Codable {
  case hold = "Mantener"
  case toggle = "Alternar"
  case spotlight = "Spotlight"
  case escape = "Cancelar"
  case undo = "Deshacer"
  case redo = "Rehacer"
  case select = "Selección"
  case marker = "Resaltador"
  case laser = "Láser"
  case duplicate = "Duplicar"
  case delete = "Eliminar"
  case clear = "Borrar todo"
  case bar = "Barra"
  case space = "Navegar"
  case pen = "Lápiz"
  case line = "Línea"
  case arrow = "Flecha"
  case curvedArrow = "Flecha curva"
  case rect = "Rectángulo"
  case oval = "Elipse"
  case text = "Texto"
  case eraser = "Borrador"
  var id: UInt32 { UInt32(Self.allCases.firstIndex(of: self)! + 1) }
  var key: Key {
    switch self {
    case .hold: return Key(49, optionKey)
    case .toggle: return Key(0, controlKey | optionKey)
    case .spotlight: return Key(1, controlKey | optionKey)
    case .escape: return Key(53)
    case .undo: return Key(6, cmdKey)
    case .redo: return Key(6, cmdKey | shiftKey)
    case .clear: return Key(51, cmdKey)
    case .bar: return Key(48)
    case .space: return Key(49)
    case .select: return Key(9)
    case .marker: return Key(4)
    case .laser: return Key(40)
    case .duplicate: return Key(2, cmdKey)
    case .delete: return Key(51)
    case .pen: return Key(35)
    case .line: return Key(37)
    case .arrow: return Key(0)
    case .curvedArrow: return Key(8)
    case .rect: return Key(15)
    case .oval: return Key(31)
    case .text: return Key(17)
    case .eraser: return Key(14)
    }
  }
}
extension Controller {
  func bind(_ command: Command, _ key: Key) {
    if !keys.register(command.id, key) && !failures.contains(command.rawValue) {
      failures.append(command.rawValue)
    }
  }
  func capture() {
    failures.removeAll { name in Command.allCases.dropFirst(3).contains { $0.rawValue == name } }
    for command in Command.allCases.dropFirst(3) {
      var key = shortcut(command)
      if session.mode.holding {
        key.mods |= shortcut(.hold).mods
        if key == shortcut(.toggle) || key == shortcut(.hold) || key == shortcut(.spotlight) {
          continue
        }
      }
      bind(command, key)
    }
  }
  func stopCapture() {
    watchdog?.invalidate()
    for command in Command.allCases.dropFirst(3) {
      keys.remove(command.id)
      pressed.remove(command.id)
    }
    paused = false
  }
  func handle(_ id: UInt32, _ down: Bool) {
    guard let command = Command.allCases.first(where: { $0.id == id }) else { return }
    if command == .hold && !down {
      if session.mode.holding { leave() }
      return
    }
    if command == .space && session.mode == .drawing(hold: false) {
      paused = down
      session.finish(now)
      refresh()
      return
    }
    guard down else { return }
    switch command {
    case .hold, .toggle:
      if editor != nil {
        endEdit(true)
        leave()
        return
      }
      if session.mode.draws {
        if command == .toggle { leave() }
        return
      }
      session.mode = .drawing(hold: command == .hold)
      session.tool = prefs.remember ? prefs.last ?? profile.tool : profile.tool
      objectWillChange.send()
      if session.mode.holding && prefs.remember {
        session.tool = prefs.lastQuickTool ?? profile.tool
      }
      capture()
      if command == .hold {
        let held = shortcut(.hold)
        let canReadKey = CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(held.code))
        watchdog = Timer.scheduledTimer(withTimeInterval: 0.18, repeats: true) { [weak self] _ in
          guard let self else { return }
          let key = self.shortcut(.hold)
          if (canReadKey
            && !CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(key.code)))
            || !NSEvent.modifierFlags.contains(key.flags)
          {
            self.leave()
          }
        }
      }
    case .spotlight: spotlightAction()
    case .escape: leave(cancel: true)
    case .undo, .redo: session.history(forward: command == .redo)
    case .delete, .duplicate: modify(command)
    case .clear: clear()
    case .bar: flipBar()
    default:
      if let tool = Tool(rawValue: command.rawValue) { select(tool) }
    }
    refresh()
  }
}
