import Carbon
import XCTest

final class InkTests: XCTestCase {
  var mark = Mark(
    screen: 1, tool: .arrow, points: [.zero, CGPoint(x: 100, y: 0)], style: .init(Preferences()),
    fade: Fade())
  func testCurvedArrowUsesLocalDirectionAtBothEnds() {
    mark.tool = .curvedArrow
    mark.points = [.zero, CGPoint(x: 80, y: 0), CGPoint(x: 80, y: 65),
                   CGPoint(x: 80, y: 80), CGPoint(x: 80, y: 80)]
    let head = mark.curvedTips(atStart: false)
    let tail = mark.curvedTips(atStart: true)
    XCTAssertEqual(head.count, 2)
    XCTAssertTrue(head.allSatisfy { $0.y < 80 })
    XCTAssertEqual(head[0].x + head[1].x, 160, accuracy: 0.001)
    XCTAssertTrue(tail.allSatisfy { $0.x > 0 })
    XCTAssertEqual(tail[0].y + tail[1].y, 0, accuracy: 0.001)
    let count = mark.path.elementCount
    mark.style.doubleArrow = true
    XCTAssertEqual(mark.path.elementCount, count + 4)
    XCTAssertTrue(mark.hit(head[0]))
    XCTAssertFalse(mark.hit(CGPoint(x: 40, y: 40)))
    XCTAssertEqual(mark.transformed(CGPoint(x: 10, y: 20), resize: true).points.count, mark.points.count)
  }

  func testCurvedArrowHandlesShortStrokesAndLoops() {
    mark.tool = .curvedArrow
    mark.points = [.zero, .zero]
    XCTAssertTrue(mark.curvedTips(atStart: false).isEmpty)
    mark.points.append(CGPoint(x: 4, y: 0))
    let wing = mark.curvedTips(atStart: false)[0]
    XCTAssertEqual(hypot(wing.x - 4, wing.y), 2.4, accuracy: 0.001)
    mark.points = [.zero, CGPoint(x: 100, y: 0), CGPoint(x: 0, y: 100), .zero]
    XCTAssertEqual(mark.curvedTips(atStart: false).count, 2)
  }

  func testGeometry() {
    let tips = mark.tips(mark.a, mark.b)
    XCTAssertEqual(tips[0].x, tips[1].x, accuracy: 0.001)
    XCTAssertEqual(tips[0].y, -tips[1].y, accuracy: 0.001)
    XCTAssertLessThan(tips[0].x, mark.b.x)
    XCTAssertEqual(mark.constrained(CGPoint(x: 20, y: 2)).y, 0, accuracy: 0.001)
    mark.tool = .rect
    let p = mark.constrained(CGPoint(x: -5, y: 20))
    XCTAssertEqual(p, CGPoint(x: -20, y: 20))
    mark.points[1] = p
    XCTAssertEqual(mark.box.origin.x, -20)
    XCTAssertTrue(mark.hit(CGPoint(x: 0, y: 10)))
    XCTAssertFalse(mark.hit(CGPoint(x: 90, y: 10)))
  }
  func testReleaseGroupAndIndependentFade() {
    var s = Session()
    s.mode = .drawing(hold: true)
    s.draft = mark
    s.finish(0)
    XCTAssertNil(s.tick(100))
    mark.id = UUID()
    s.draft = mark
    s.leave(101)
    XCTAssertEqual(s.mode, .navigation)
    XCTAssertEqual(s.marks.map(\.start), [101, 101])
    XCTAssertEqual(mark.fade.alpha(start: 101, now: 106.2), 0.5, accuracy: 0.001)
    s.mode = .drawing(hold: false)
    mark.id = UUID()
    s.draft = mark
    s.finish(104)
    _ = s.tick(107)
    XCTAssertEqual(s.marks.map(\.id), [mark.id])
    s.selected = mark.id
    XCTAssertNil(s.tick(120))
    XCTAssertEqual(s.marks.count, 1)
    s.selected = nil
    _ = s.tick(120)
    XCTAssertTrue(s.marks.isEmpty)
  }
  func testCancelHistoryAndExpiration() {
    var s = Session()
    s.mode = .drawing(hold: true)
    s.draft = mark
    s.leave(2, cancel: true)
    XCTAssertFalse(s.canUndo)
    XCTAssertNil(s.draft)
    s.draft = mark
    s.finish(3)
    s.history(forward: false)
    XCTAssertTrue(s.marks.isEmpty)
    s.history(forward: true)
    XCTAssertEqual(s.marks.count, 1)
    s.history(forward: false)
    s.history(forward: true)
    _ = s.tick(10)
    XCTAssertTrue(s.marks.isEmpty)
  }
  func testPreferences() {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    var p = Preferences.read(defaults)
    XCTAssertTrue(p.hold.fade.enabled)
    XCTAssertFalse(p.toggle.fade.enabled)
    p.last = .pen
    p.shortcuts["Mantener"] = Key(2, controlKey | optionKey)
    p.width = 12
    p.save(defaults)
    XCTAssertEqual(Preferences.read(defaults).last, .pen)
    XCTAssertEqual(Preferences.read(defaults).shortcuts, p.shortcuts)
    XCTAssertEqual(Preferences.read(defaults).width, 12)
  }

  func testUndoDoesNotReviveExpiredMarks() {
    var s = Session()
    s.mode = .drawing(hold: true)
    s.draft = mark
    s.finish(5)
    s.history(forward: false)
    s.leave(10)
    XCTAssertNotNil(s.tick(11))
    XCTAssertNil(s.tick(16))
    s.history(forward: true)
    XCTAssertTrue(s.marks.isEmpty)
  }
  func testGestureIsOneEdit() {
    var s = Session()
    s.marks = [mark]
    s.begin()
    for dx in 1...50 {
      s.marks[0] = mark.transformed(CGPoint(x: dx, y: 0), resize: false)
    }
    s.finish(100)
    XCTAssertEqual(s.marks[0].a.x, 50)
    s.history(forward: false)
    XCTAssertEqual(s.marks, [mark])
    s.history(forward: true)
    XCTAssertEqual(s.marks[0].b.x, 150)
    let resized = mark.transformed(CGPoint(x: 55, y: 0), resize: true)
    XCTAssertEqual(resized.a, mark.a)
    XCTAssertEqual(resized.b.x, 155)
  }
  func testFreehandAndShapes() {
    for tool in [Tool.pen, .marker, .oval, .rect, .line, .arrow] {
      mark.tool = tool
      mark.points = [.zero, CGPoint(x: 100, y: 100)]
      mark.style.fill = true
      XCTAssertTrue(mark.hit(CGPoint(x: 50, y: 50)))
      XCTAssertFalse(mark.hit(CGPoint(x: -90, y: 30)))
    }
  }
  func testBoundedHistory() {
    var s = Session()
    for _ in 1...65 {
      mark.id = UUID()
      mark.fade.enabled = false
      s.draft = mark
      s.finish(0)
    }
    for _ in 1...65 { s.history(forward: false) }
    XCTAssertEqual(s.marks.count, 5)
    XCTAssertNil(s.tick(100))
  }
}
