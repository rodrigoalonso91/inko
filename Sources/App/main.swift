import Carbon
import SwiftUI

final class Controller: NSObject, NSApplicationDelegate, NSMenuDelegate, ObservableObject {
  var session = Session()
  private var lastActions = (false, false, false)
  var now: Double { ProcessInfo.processInfo.systemUptime }
  var panels = [Overlay]()
  let keys = HotKeys()
  var item: NSStatusItem!
  var timer: Timer?
  var watchdog: Timer?
  var previousApp: NSRunningApplication?
  var sleepObserver: NSObjectProtocol?
  var pressed = Set<UInt32>()
  var failures = [String]()
  var paused = false
  var pulses = [Pulse]()
  var spotlight = false
  var resetCount = 0
  var board = Board.transparent
  var monitors = [Any]()
  var click: (CGPoint, Double)?
  var editor: Editor?
  var editingMark: Mark?
  var settingsWindow: NSWindow?
  var toolbar: NSPanel?
  @Published var prefs =
    CommandLine.arguments.contains("--verify") ? Preferences() : Preferences.read()
  {
    didSet {
      if !CommandLine.arguments.contains("--verify") { prefs.save() }
      if oldValue.vertical != prefs.vertical {
        toolbar?.orderOut(nil)
        toolbar = nil
      }
      if oldValue.halo != prefs.halo || oldValue.ring != prefs.ring
        || oldValue.clicks != prefs.clicks
      {
        resetMonitors()
        if effects && session.mode == .inactive { session.mode = .navigation }
      }
      NSApp.appearance =
        prefs.theme == 0 ? nil : NSAppearance(named: prefs.theme == 1 ? .aqua : .darkAqua)
      refresh()
    }
  }
  var profile: Profile { session.mode.holding ? prefs.hold : prefs.toggle }

  func applicationDidFinishLaunching(_ notification: Notification) {
    item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    item.button?.image = menuIcon()
    item.menu = NSMenu()
    item.menu?.delegate = self
    rebuild()
    keys.action = { [weak self] id, down in
      guard let self else { return }
      if down && !self.pressed.insert(id).inserted { return }
      if !down { self.pressed.remove(id) }
      self.handle(id, down)
    }
    sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
      forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.leave(cancel: true)
      self?.pressed.removeAll()
    }
    registerGlobals()
    if effects { session.mode = .navigation }
    let initial = prefs
    prefs = initial
    #if DEBUG
      if CommandLine.arguments.contains("--verify") { verify() }
    #endif
  }
  func applicationWillTerminate(_ notification: Notification) {
    timer?.invalidate()
    watchdog?.invalidate()
    resetMonitors()
    if let sleepObserver { NSWorkspace.shared.notificationCenter.removeObserver(sleepObserver) }
  }
  func rebuild() {
    panels.forEach { $0.orderOut(nil) }
    panels.removeAll()
    for screen in NSScreen.screens {
      let panel = Overlay(
        contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
        backing: .buffered, defer: false)
      panel.isOpaque = false
      panel.backgroundColor = .clear
      panel.hasShadow = false
      panel.hidesOnDeactivate = false
      panel.acceptsMouseMovedEvents = true
      panel.level = .floating
      panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
      panel.contentView = Canvas(self, screen)
      panels.append(panel)
    }
  }
  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    for message in Set(failures) {
      menu.addItem(withTitle: "Atajo no disponible · " + message, action: nil, keyEquivalent: "")
    }
    func add(_ title: String, _ selector: Selector) {
      menu.addItem(withTitle: title, action: selector, keyEquivalent: "").target = self
    }
    add(
      session.mode.draws || editor != nil ? "Navegar" : "Dibujar  " + shortcut(.toggle).label,
      #selector(toggle))
    add(
      (profile.toolbar && session.mode.draws) ? "Ocultar barra" : "Mostrar barra",
      #selector(flipBar))
    add(
      session.mode == .inactive ? "Mostrar anotaciones" : "Ocultar anotaciones", #selector(hideInk))
    add("Borrar todo", #selector(clear))
    add("Desvanecimiento automático", #selector(flipFade))
    menu.items.last?.state = profile.fade.enabled ? .on : .off
    menu.addItem(.separator())
    add("Spotlight  " + shortcut(.spotlight).label, #selector(spotlightAction))
    menu.items.last?.state = spotlight ? .on : .off
    let submenu = NSMenu()
    for value in Board.allCases {
      let option = submenu.addItem(
        withTitle: value.rawValue, action: #selector(boardAction(_:)), keyEquivalent: "")
      option.target = self
      option.state = value == board ? .on : .off
    }
    menu.addItem(withTitle: "Pizarra", action: nil, keyEquivalent: "").submenu = submenu
    menu.addItem(.separator())
    add("Configuración…", #selector(settings))
    add("Acerca de Inko", #selector(about))
    add("Salir de Inko", #selector(quit))
  }
  func select(_ tool: Tool) {
    endEdit(true)
    session.cancel()
    session.selected = nil
    session.tool = tool
    if prefs.remember {
      prefs.last = tool
      if ![.text, .eraser, .select].contains(tool) { prefs.lastQuickTool = tool }
    }
    objectWillChange.send()
    refresh()
  }
  @objc func flipFade() {
    if session.mode.holding {
      prefs.hold.fade.enabled.toggle()
    } else {
      prefs.toggle.fade.enabled.toggle()
    }
  }
  @objc func flipBar() {
    if session.mode.holding {
      prefs.hold.toolbar.toggle()
    } else {
      prefs.toggle.toolbar = session.mode.draws ? !prefs.toggle.toolbar : true
      if prefs.toggle.toolbar && !session.mode.draws && editor == nil { toggle() }
    }
  }
  @objc func hideInk() {
    let show = session.mode == .inactive
    leave()
    session.mode = show ? .navigation : .inactive
    refresh()
  }
  @objc func about() {
    leave()
    NSApp.activate()
    NSApp.orderFrontStandardAboutPanel(nil)
  }
  @objc func clear() {
    endEdit(false)
    session.cancel()
    session.selected = nil
    session.begin()
    session.marks = []
    session.finish(now)
    refresh()
  }
  @objc func quit() { NSApp.terminate(nil) }
  @objc func toggle() { handle(Command.toggle.id, true) }
  func leave(cancel: Bool = false) {
    endEdit(!cancel)
    stopCapture()
    board = .transparent
    session.leave(now, cancel: cancel)
    pressed.remove(Command.hold.id)
    refresh()
  }
  func refresh() {
    timer?.invalidate()
    updatePointer()
    if let click, now - click.1 >= 0.38 { self.click = nil }
    pulses.removeAll { now - $0.time >= 0.45 }
    let deadline = session.tick(now)
    if let delay = pulses.isEmpty && click == nil ? deadline : 1.0 / 60 {
      timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in self?.refresh() }
      RunLoop.main.add(timer!, forMode: .common)
    }
    let actions = (session.canUndo, session.canRedo, session.selected != nil)
    if actions != lastActions {
      lastActions = actions
      objectWillChange.send()
    }
    let active = (session.mode.draws && !paused) || editor != nil
    for panel in panels {
      panel.ignoresMouseEvents = !active
      if session.mode == .inactive
        || (!active && !visibleBackground && session.marks.isEmpty && pulses.isEmpty)
      {
        panel.orderOut(nil)
      } else if !panel.isVisible {
        panel.orderFrontRegardless()
      }
      panel.contentView?.needsDisplay = true
    }
    if active && profile.toolbar { showToolbar() } else { toolbar?.orderOut(nil) }
  }
}

let controller = Controller()
NSApplication.shared.delegate = controller
NSApp.run()
