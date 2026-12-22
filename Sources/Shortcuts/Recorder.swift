import Carbon
import SwiftUI

extension Key {
  static let modifiers: [(NSEvent.ModifierFlags, Int, String)] = [
    (.control, controlKey, "⌃"), (.option, optionKey, "⌥"), (.shift, shiftKey, "⇧"),
    (.command, cmdKey, "⌘"),
  ]
  var flags: NSEvent.ModifierFlags {
    Self.modifiers.reduce(into: []) { if mods & UInt32($1.1) != 0 { $0.insert($1.0) } }
  }
  var label: String {
    let names =
      "A S D F H G Z X C V § B Q W E R Y T 1 2 3 4 6 5 = 9 7 - 8 0 ] O U [ I P ↩ L J ' K ; \\ , / N M . ⇥ Espacio ` ⌫"
      .split(separator: " ")
    let symbol =
      code == 53 ? "Esc" : Int(code) < names.count ? String(names[Int(code)]) : "Tecla \(code)"
    return Self.modifiers.filter { flags.contains($0.0) }.map { $0.2 }.joined() + symbol
  }
}

extension Controller {
  func shortcut(_ command: Command) -> Key { prefs.shortcuts[command.rawValue] ?? command.key }
  func registerGlobals() {
    failures.removeAll()
    for command in [Command.hold, .toggle, .spotlight] {
      keys.remove(command.id)
      bind(command, shortcut(command))
    }
    item.button?.toolTip =
      failures.isEmpty ? "Inko" : "Atajo no disponible · " + failures.joined(separator: ", ")
  }
  func assign(_ key: Key, to command: Command) -> String? {
    if [.hold, .toggle, .spotlight].contains(command)
      && key.flags.intersection([.control, .option, .command]).isEmpty
    {
      return "Incluye Control, Opción o Comando."
    }
    if let other = Command.allCases.first(where: { $0 != command && shortcut($0) == key }) {
      return "Combinación en uso por «\(other.rawValue)»."
    }
    if key == shortcut(command) { return nil }
    guard keys.register(900, key) else { return "macOS no permite registrar esta combinación." }
    keys.remove(900)
    prefs.shortcuts[command.rawValue] = key == command.key ? nil : key
    registerGlobals()
    return nil
  }
}

final class RecorderButton: NSButton {
  var record: ((Key) -> Void)?
  var label = ""
  var recording = false
  override var acceptsFirstResponder: Bool { true }
  override func mouseDown(with event: NSEvent) {
    if recording {
      stop()
      return
    }
    window?.makeFirstResponder(self)
    recording = true
    title = "Pulsa teclas…"
  }
  func stop() {
    recording = false
    title = label
  }
  override func resignFirstResponder() -> Bool {
    stop()
    return super.resignFirstResponder()
  }
  override func performKeyEquivalent(with event: NSEvent) -> Bool {
    if recording {
      keyDown(with: event)
      return true
    }
    return super.performKeyEquivalent(with: event)
  }
  override func keyDown(with event: NSEvent) {
    guard recording else {
      super.keyDown(with: event)
      return
    }
    stop()
    let flags = Key.modifiers.reduce(0) { event.modifierFlags.contains($1.0) ? $0 | $1.1 : $0 }
    record?(Key(UInt32(event.keyCode), flags))
  }
}
struct Recorder: NSViewRepresentable {
  let label: String
  let record: (Key) -> Void
  func makeNSView(context: Context) -> RecorderButton {
    let button = RecorderButton()
    button.bezelStyle = .rounded
    return button
  }
  func updateNSView(_ button: RecorderButton, context: Context) {
    button.record = record
    button.label = label
    if !button.recording { button.title = label }
  }
}
struct ShortcutForm: View {
  @ObservedObject var app: Controller
  @State var error: String?
  var body: some View {
    Form {
      Text("Pulsá la combinación de Mantener y presioná las teclas que quieras usar para dibujar temporalmente.")
        .font(.callout).foregroundStyle(.secondary)
      Button("Restaurar todos los atajos") {
        app.prefs.shortcuts = [:]
        app.registerGlobals()
      }
      ForEach(Command.allCases, id: \.self) { command in
        LabeledContent(command.rawValue) {
          if command == .hold && app.shortcut(command) != command.key {
            Button("Usar \(command.key.label)") { error = app.assign(command.key, to: command) }
          }
          Recorder(label: app.shortcut(command).label) { error = app.assign($0, to: command) }
            .frame(width: 135, height: 24)
        }
      }
    }.alert(
      "Atajo no disponible", isPresented: Binding(get: { error != nil }, set: { _ in error = nil })
    ) {
      Button("Aceptar") {}
    } message: {
      Text(error ?? "")
    }
  }
}
