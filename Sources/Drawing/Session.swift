import Foundation

struct Session {
  var mode = Mode.inactive
  var tool = Tool.arrow
  var marks = [Mark]()
  var draft: Mark?
  var selected: UUID?
  private var undo = [[Mark]](), redo = [[Mark]]()
  private var before: [Mark]?
  var canUndo: Bool { !undo.isEmpty }
  var canRedo: Bool { !redo.isEmpty }
  // Also wake for marks that only survive in a history snapshot.
  private var historyDeadline: Double?
  private mutating func schedule(_ snapshot: [Mark]) {
    for mark in snapshot where mark.fade.enabled {
      guard let start = mark.start else { continue }
      let end = start + mark.fade.delay + mark.fade.duration
      historyDeadline = min(historyDeadline ?? end, end)
    }
  }

  mutating func begin() { if before == nil { before = marks } }
  mutating func finish(_ now: Double) {
    if var mark = draft {
      begin()
      if !mode.holding { mark.start = now }
      marks.append(mark)
      draft = nil
    }
    if let before, before != marks {
      schedule(before)
      undo.append(before)
      if undo.count > 60 { undo.removeFirst() }
      redo.removeAll()
    }
    before = nil
  }
  mutating func cancel() {
    if let before { marks = before }
    before = nil
    draft = nil
  }
  mutating func history(forward: Bool) {
    cancel()
    selected = nil
    schedule(marks)
    if forward {
      guard let next = redo.popLast() else { return }
      undo.append(marks)
      marks = next
    } else {
      guard let last = undo.popLast() else { return }
      redo.append(marks)
      marks = last
    }
  }
  mutating func leave(_ now: Double, cancel abort: Bool = false) {
    if abort { cancel() } else { finish(now) }
    selected = nil
    func release(_ list: inout [Mark]) {
      for i in list.indices where list[i].start == nil { list[i].start = now }
    }
    release(&marks)
    for i in undo.indices {
      release(&undo[i])
      schedule(undo[i])
    }
    for i in redo.indices {
      release(&redo[i])
      schedule(redo[i])
    }
    mode = .navigation
  }

  mutating func tick(_ now: Double) -> Double? {
    let protected = selected
    func expired(_ mark: Mark) -> Bool {
      mark.id != protected && mark.fade.alpha(start: mark.start, now: now) <= 0
    }
    if marks.contains(where: expired) || (historyDeadline ?? .infinity) <= now {
      historyDeadline = nil
      marks.removeAll(where: expired)
      before?.removeAll(where: expired)
      for i in undo.indices { undo[i].removeAll(where: expired) }
      for i in redo.indices { redo[i].removeAll(where: expired) }
      for snapshot in undo + redo {
        schedule(snapshot.filter { $0.id != protected })
      }
      while undo.last == marks { undo.removeLast() }
      while redo.last == marks { redo.removeLast() }
    }
    let visible = marks.compactMap { mark -> Double? in
      guard mark.id != protected, let start = mark.start, mark.fade.enabled else { return nil }
      return max(1 / 60, start + mark.fade.delay - now)
    }.min()
    guard let end = historyDeadline else { return visible }
    return min(visible ?? .infinity, max(1 / 60, end - now))
  }
}
