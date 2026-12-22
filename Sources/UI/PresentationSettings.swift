import ServiceManagement
import SwiftUI

struct LoginSetting: View {
  @State private var status = SMAppService.mainApp.status
  @State private var issue: String?
  var body: some View {
    Toggle(
      "Iniciar con macOS",
      isOn: Binding(
        get: { status == .enabled || status == .requiresApproval },
        set: { value in
          do {
            if value {
              try SMAppService.mainApp.register()
            } else {
              try SMAppService.mainApp.unregister()
            }
            issue = nil
          } catch { issue = error.localizedDescription }
          status = SMAppService.mainApp.status
        }))
    if status == .requiresApproval {
      Button("Autorizar en Ajustes del Sistema") { SMAppService.openSystemSettingsLoginItems() }
    }
    if let issue { Text(issue).foregroundStyle(.red) }
  }
}

struct CursorSettings: View {
  @ObservedObject var app: Controller
  var body: some View {
    Form {
      Section("Puntero") {
        Toggle("Círculo", isOn: $app.prefs.ring)
        Toggle("Halo", isOn: $app.prefs.halo)
        Toggle("Animar clics", isOn: $app.prefs.clicks)
        ColorPicker("Color", selection: $app.prefs.cursorTint.color, supportsOpacity: false)
      }
      Section("Spotlight · " + app.shortcut(.spotlight).label) {
        Slider(value: $app.prefs.radius, in: 45...560) {
          Text("Radio · \(Int(app.prefs.radius)) pt")
        }
        Slider(value: $app.prefs.dim, in: 0.1...0.95) { Text("Intensidad") }
        ColorPicker("Fondo", selection: $app.prefs.shade.color, supportsOpacity: false)
      }
    }
  }
}
