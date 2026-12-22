import SwiftUI

struct Tint: Codable, Equatable {
  var r = 1.0, g = 0.16, b = 0.21
  var native: NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
  var color: Color {
    get { Color(nsColor: native) }
    set {
      guard let c = NSColor(newValue).usingColorSpace(.sRGB) else { return }
      r = c.redComponent
      g = c.greenComponent
      b = c.blueComponent
    }
  }
}
struct Profile: Codable {
  var toolbar: Bool
  var tool = Tool.arrow
  var fade: Fade
}
struct Preferences: Codable {
  var hold = Profile(toolbar: false, fade: Fade())
  var toggle = Profile(toolbar: true, fade: Fade(enabled: false))
  var remember = true
  var last: Tool?
  var lastQuickTool: Tool?
  var tint = Tint()
  var width = 4.0
  var opacity = 1.0
  var font = 30.0
  var fill = false
  var doubleArrow = false
  var theme = 0
  var shortcuts = [String: Key]()
  var barOrigin: CGPoint?
  var trail = true
  var vertical = false
  var halo = false
  var clicks = false
  var ring = false
  var cursorTint = Tint(r: 1, g: 0.72, b: 0.04)
  var radius = 145.0
  var dim = 0.62
  var shade = Tint(r: 0, g: 0, b: 0)
  var laserSize = 16.0
  var markerOpacity = 0.32
  var favorites = [
    Tint(), Tint(r: 1, g: 0.75, b: 0), Tint(r: 0, g: 0.8, b: 0.54), Tint(r: 0.12, g: 0.48, b: 1),
    Tint(r: 1, g: 1, b: 1), Tint(r: 0, g: 0, b: 0),
  ]
  static func read(_ defaults: UserDefaults = .standard) -> Self {
    guard let data = defaults.data(forKey: "preferences"),
      let prefs = try? JSONDecoder().decode(Self.self, from: data)
    else { return Self() }
    return prefs
  }
  func save(_ defaults: UserDefaults = .standard) {
    defaults.set(try? JSONEncoder().encode(self), forKey: "preferences")
  }
}
