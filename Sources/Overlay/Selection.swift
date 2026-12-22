import AppKit

struct Drag {
  let original: Mark
  let start: CGPoint
  let resizing: Bool
}
extension Controller {
  var selection: Int? {
    guard let id = session.selected else { return nil }
    return session.marks.firstIndex { $0.id == id }
  }
  func modify(_ action: Command) {
    guard let index = selection else { return }
    session.begin()
    switch action {
    case .delete:
      session.marks.remove(at: index)
      session.selected = nil
    case .duplicate:
      var mark = session.marks[index].transformed(CGPoint(x: 18, y: -18), resize: false)
      mark.id = UUID()
      mark.created = Date()
      mark.start = session.mode.holding ? nil : now
      session.marks.append(mark)
      session.selected = mark.id
    default:
      session.marks[index].style = Mark.Style(prefs)
    }
    session.finish(now)
    refresh()
  }
}
extension Canvas {
  func select(at point: CGPoint) {
    let selected = app.selection.flatMap { app.session.marks[$0].screen == display ? $0 : nil }
    let resize = selected.map { app.session.marks[$0].handle.contains(point) } ?? false
    guard let index = resize ? selected : hit(point) else {
      app.session.selected = nil
      drag = nil
      return
    }
    let mark = app.session.marks[index]
    app.session.selected = mark.id
    drag = Drag(original: mark, start: point, resizing: resize)
  }
  func moveSelection(_ point: CGPoint) {
    guard let drag, let index = app.selection, drag.original.id == app.session.selected else {
      return
    }
    let delta = CGPoint(x: point.x - drag.start.x, y: point.y - drag.start.y)
    app.session.marks[index] = drag.original.transformed(delta, resize: drag.resizing)
  }
}
