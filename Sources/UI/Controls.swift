import ServiceManagement
import SwiftUI

struct ToolPicker: View {
  @Binding var tool: Tool
  var body: some View {
    Picker("Herramienta", selection: $tool) {
      ForEach(Tool.allCases, id: \.self) { Text($0.rawValue).tag($0) }
    }
  }
}
struct StyleControls: View {
  @ObservedObject var app: Controller
  var body: some View {
    HStack {
      ColorPicker("Color", selection: $app.prefs.tint.color, supportsOpacity: false)
      ForEach(app.prefs.favorites.indices, id: \.self) { index in
        Button {
          app.prefs.tint = app.prefs.favorites[index]
        } label: {
          Circle().fill(app.prefs.favorites[index].color).frame(width: 18, height: 18)
            .overlay(Circle().stroke(.secondary.opacity(0.35)))
        }.buttonStyle(.plain).accessibilityLabel("Color favorito \(index+1)").help(
          "Color favorito \(index+1)")
      }
    }
    Slider(value: $app.prefs.width, in: 1...32, step: 1) {
      Text("Grosor · \(Int(app.prefs.width)) pt")
    }
    Slider(value: $app.prefs.opacity, in: 0.05...1, step: 0.05) {
      Text("Opacidad · \(Int((app.prefs.opacity*100).rounded())) %")
    }
    Stepper("Texto · \(Int(app.prefs.font)) pt", value: $app.prefs.font, in: 10...120)
    Toggle("Rellenar figuras", isOn: $app.prefs.fill)
    Toggle("Flecha de doble punta", isOn: $app.prefs.doubleArrow)
  }
}
struct Bar: View {
  @ObservedObject var app: Controller
  @State var style = false
  func icon(_ symbol: String, _ title: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Image(systemName: symbol).frame(width: 25, height: 28).contentShape(Rectangle())
    }.help(title).accessibilityLabel(title)
  }
  var body: some View {
    let layout =
      app.prefs.vertical ? AnyLayout(VStackLayout(spacing: 3)) : AnyLayout(HStackLayout(spacing: 3))
    layout {
      Handle().frame(width: 18, height: 27).help("Mover barra")
      ForEach(Tool.allCases, id: \.self) { tool in
        icon(
          tool.symbol, tool.rawValue + "  " + app.shortcut(Command(rawValue: tool.rawValue)!).label
        ) { app.select(tool) }
        .background(
          app.session.tool == tool ? Color.accentColor : .clear,
          in: RoundedRectangle(cornerRadius: 7)
        )
        .foregroundStyle(app.session.tool == tool ? Color.white : .primary)
      }
      Rectangle().fill(.secondary.opacity(0.3)).frame(
        width: app.prefs.vertical ? 20 : 1, height: app.prefs.vertical ? 1 : 20)
      Button {
        style.toggle()
      } label: {
        Circle().fill(app.prefs.tint.color).frame(width: 17, height: 17).padding(5)
          .overlay(Circle().stroke(.secondary.opacity(0.4)))
      }.popover(isPresented: $style) {
        Form {
          StyleControls(app: app)
          if app.selection != nil {
            Button("Aplicar a la selección") {
              app.modify(.select)
              style = false
            }
          }
        }.padding(18).frame(width: 340)
      }.help("Color y grosor").accessibilityLabel("Color y grosor")
      icon("arrow.uturn.backward", "Deshacer  " + app.shortcut(.undo).label) {
        app.handle(Command.undo.id, true)
      }.disabled(!app.session.canUndo)
      icon("arrow.uturn.forward", "Rehacer  " + app.shortcut(.redo).label) {
        app.handle(Command.redo.id, true)
      }.disabled(!app.session.canRedo)
      icon("trash", "Borrar todo  " + app.shortcut(.clear).label, app.clear)
      Rectangle().fill(.secondary.opacity(0.3)).frame(
        width: app.prefs.vertical ? 20 : 1, height: app.prefs.vertical ? 1 : 20)
      icon("gearshape", "Configuración", app.settings)
      icon("cursorarrow", "Navegar  " + app.shortcut(.escape).label) { app.leave() }
    }.fixedSize().buttonStyle(.plain).padding(7).background(
      .regularMaterial, in: RoundedRectangle(cornerRadius: 14))
  }
}
struct ProfileForm: View {
  @Binding var profile: Profile
  var body: some View {
    ToolPicker(tool: $profile.tool)
    Toggle("Mostrar barra", isOn: $profile.toolbar)
    Toggle("Desvanecimiento automático", isOn: $profile.fade.enabled)
    if profile.fade.enabled {
      Stepper("Permanencia · \(Int(profile.fade.delay)) s", value: $profile.fade.delay, in: 1...60)
      Slider(value: $profile.fade.duration, in: 0.1...3, step: 0.1) {
        Text("Animación · \(Int((profile.fade.duration*1000).rounded())) ms")
      }
    }
  }
}
struct SettingsView: View {
  @ObservedObject var app: Controller
  @State var confirm = false
  var body: some View {
    TabView {
      Form {
        LoginSetting().id(app.resetCount)
        Toggle("Barra vertical", isOn: $app.prefs.vertical)
        Toggle("Recordar última herramienta", isOn: $app.prefs.remember)
        Picker("Aspecto", selection: $app.prefs.theme) {
          Text("Sistema").tag(0)
          Text("Claro").tag(1)
          Text("Oscuro").tag(2)
        }
        Button("Restablecer datos y preferencias…") { confirm = true }
          .confirmationDialog("¿Eliminar dibujos y preferencias?", isPresented: $confirm) {
            Button("Restablecer", role: .destructive) { app.reset() }
            Button("Cancelar", role: .cancel) {}
          }
        Section(
          "Inko · \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")"
        ) {
          Text(
            "Sin captura de pantalla, registro de teclas ni conexión a internet. Los dibujos se conservan en memoria."
          )
        }
        Button("Salir de Inko", action: app.quit).keyboardShortcut("q", modifiers: .command)
      }.tabItem { Label("General", systemImage: "gearshape") }
      Form {
        Section("Mantener " + app.shortcut(.hold).label + " · Al soltar") {
          ProfileForm(profile: $app.prefs.hold)
        }
        Section("Alternar " + app.shortcut(.toggle).label + " · Al terminar cada trazo") {
          ProfileForm(profile: $app.prefs.toggle)
        }
      }.tabItem { Label("Activación", systemImage: "timer") }
      Form {
        StyleControls(app: app)
        Slider(value: $app.prefs.markerOpacity, in: 0.05...0.8) { Text("Resaltador") }
        Slider(value: $app.prefs.laserSize, in: 6...60) { Text("Tamaño del láser") }
        Toggle("Estela del láser", isOn: $app.prefs.trail)
        HStack {
          ForEach(app.prefs.favorites.indices, id: \.self) { index in
            ColorPicker(
              "Favorito " + String(index + 1), selection: $app.prefs.favorites[index].color,
              supportsOpacity: false
            ).labelsHidden()
          }
        }
        Text(
          "Texto · ⌘↩ para confirmar, Esc para cancelar. Para editar, vuelve a pulsar sobre el texto."
        )
      }.tabItem { Label("Herramientas", systemImage: "pencil") }
      CursorSettings(app: app).tabItem { Label("Cursor", systemImage: "cursorarrow") }
      ShortcutForm(app: app).tabItem { Label("Atajos", systemImage: "keyboard") }
    }.formStyle(.grouped).frame(width: 520, height: 530)
  }
}

extension Controller {
  func reset() {
    leave()
    session = Session()
    board = .transparent
    spotlight = false
    if [.enabled, .requiresApproval].contains(SMAppService.mainApp.status) {
      do { try SMAppService.mainApp.unregister() } catch { NSApp.presentError(error) }
    }
    resetCount += 1
    prefs = Preferences()
    registerGlobals()
    position()
  }
  @objc func settings() {
    leave()
    if settingsWindow == nil {
      let window = NSWindow(
        contentViewController: NSHostingController(rootView: SettingsView(app: self)))
      window.title = "Inko"
      window.styleMask = [.titled, .closable, .miniaturizable]
      window.isReleasedWhenClosed = false
      window.center()
      settingsWindow = window
    }
    NSApp.activate()
    settingsWindow?.makeKeyAndOrderFront(nil)
  }
  func showToolbar() {
    if toolbar == nil {
      let view = NSHostingView(rootView: Bar(app: self))
      let panel = NSPanel(
        contentRect: NSRect(origin: .zero, size: view.fittingSize),
        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
      panel.isOpaque = false
      panel.backgroundColor = .clear
      panel.isMovableByWindowBackground = true
      panel.hidesOnDeactivate = false
      panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
      panel.level = .statusBar
      panel.contentView = view
      toolbar = panel
      position()
      panel.delegate = self
    }
    if toolbar?.isVisible == false {
      objectWillChange.send()
      toolbar?.orderFrontRegardless()
    }
  }
}
