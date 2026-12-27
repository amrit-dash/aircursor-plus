import XCTest
@testable import AirCursorCore

final class CaseModeTests: XCTestCase {
    func testSingleTapFiresAtOnceWhenLongerSequencesDoNothing() {
        var s = CaseTapSequencer()
        XCTAssertEqual(s.tap(at: 1, window: 0.3, longest: 1), .caseTap)
        XCTAssertEqual(s.tap(at: 1.1, window: 0.3, longest: 1), .caseTap)
    }

    func testSingleTapWaitsForAPossibleDoubleThenFires() {
        var s = CaseTapSequencer()
        XCTAssertNil(s.tap(at: 1, window: 0.3, longest: 2))
        XCTAssertNil(s.poll(now: 1.2, window: 0.3))
        XCTAssertEqual(s.poll(now: 1.31, window: 0.3), .caseTap)
        XCTAssertNil(s.poll(now: 2, window: 0.3), "a sequence fires once")
    }

    func testDoubleFiresImmediatelyWhenTripleDoesNothing() {
        var s = CaseTapSequencer()
        XCTAssertNil(s.tap(at: 1, window: 0.3, longest: 2))
        XCTAssertEqual(s.tap(at: 1.2, window: 0.3, longest: 2), .caseDoubleTap)
    }

    func testTripleTapAndSlowTapsStaySeparate() {
        var s = CaseTapSequencer()
        XCTAssertNil(s.tap(at: 1, window: 0.3, longest: 3))
        XCTAssertNil(s.tap(at: 1.2, window: 0.3, longest: 3))
        XCTAssertEqual(s.tap(at: 1.4, window: 0.3, longest: 3), .caseTripleTap)
        XCTAssertNil(s.tap(at: 3, window: 0.3, longest: 3))
        XCTAssertNil(s.tap(at: 3.5, window: 0.3, longest: 3), "too slow to be a double: starts over")
        XCTAssertEqual(s.poll(now: 3.9, window: 0.3), .caseTap)
    }

    func testBackPushRightAfterAFrontTapIsItsEcho() {
        var a = CaseTapArbiter()
        XCTAssertTrue(a.accept(back: false, at: 1))
        XCTAssertFalse(a.accept(back: true, at: 1.1))
        XCTAssertTrue(a.accept(back: true, at: 2))
        XCTAssertFalse(a.accept(back: false, at: 2.2))
        XCTAssertTrue(a.accept(back: false, at: 2.4), "once the echo window has passed, the other side counts again")
    }

    func testHoldKeysTellSidesApart() {
        let leftOption: UInt64 = 0x80000 | 0x20, rightOption: UInt64 = 0x80000 | 0x40
        XCTAssertTrue(HoldKey.leftOption.isDown(inFlags: leftOption))
        XCTAssertFalse(HoldKey.leftOption.isDown(inFlags: rightOption))
        XCTAssertTrue(HoldKey.rightOption.isDown(inFlags: rightOption))
        XCTAssertTrue(HoldKey.leftCommand.isDown(inFlags: 0x100000 | 0x08))
        XCTAssertTrue(HoldKey.fn.isDown(inFlags: 0x800000))
        XCTAssertFalse(HoldKey.none.isDown(inFlags: .max))
    }

    func testDragStartsWhereTheKeyWentDownOnceThePointerMoves() {
        var g = DragHoldGate()
        XCTAssertNil(g.update(held: true, interrupted: false, x: 100, y: 100, now: 1))
        XCTAssertNil(g.update(held: true, interrupted: false, x: 120, y: 100, now: 1.1), "too soon")
        XCTAssertEqual(g.update(held: true, interrupted: false, x: 120, y: 100, now: 1.3), .begin(x: 100, y: 100))
        XCTAssertNil(g.update(held: true, interrupted: true, x: 200, y: 100, now: 2), "a key press doesn't drop a drag")
        XCTAssertEqual(g.update(held: false, interrupted: false, x: 200, y: 100, now: 3), .end)
        XCTAssertNil(g.update(held: false, interrupted: false, x: 200, y: 100, now: 4))
    }

    func testShortcutsNeverStartADrag() {
        var g = DragHoldGate()
        _ = g.update(held: true, interrupted: false, x: 0, y: 0, now: 1)
        XCTAssertNil(g.update(held: true, interrupted: true, x: 2, y: 0, now: 1.1))
        XCTAssertNil(g.update(held: true, interrupted: false, x: 90, y: 0, now: 5), "ignored until released")
        XCTAssertNil(g.update(held: false, interrupted: false, x: 90, y: 0, now: 6))
        _ = g.update(held: true, interrupted: false, x: 0, y: 0, now: 7)
        XCTAssertNil(g.update(held: true, interrupted: false, x: 3, y: 0, now: 20), "a still pointer never presses")
        XCTAssertNil(g.update(held: false, interrupted: false, x: 3, y: 0, now: 21))
    }

    func testOtherModifiersAreNoticed() {
        XCTAssertFalse(HoldKey.leftCommand.hasOtherModifier(inFlags: 0x100000 | 0x08))
        XCTAssertTrue(HoldKey.leftCommand.hasOtherModifier(inFlags: 0x100000 | 0x08 | 0x20000))
    }

    func testLongestSequenceFollowsBindings() {
        var map = ActionMap()
        XCTAssertEqual(map.longestCaseTapSequence, 2, "double tap double-clicks by default")
        map[.caseDoubleTap] = .none
        XCTAssertEqual(map.longestCaseTapSequence, 1)
        map[.caseTripleTap] = .toggleScrollMode
        XCTAssertEqual(map.longestCaseTapSequence, 3)
    }

    func testOlderSettingsDecodeWithCaseDefaults() throws {
        let old = #"{"version":3,"actions":{"nod":"leftClick"}}"#.data(using: .utf8)!
        let s = try JSONDecoder().decode(AppSettings.self, from: old)
        XCTAssertEqual(s.inputSource, .head)
        XCTAssertEqual(s.caseMode, CaseSettings())
        XCTAssertEqual(s.actions[.caseBackTap], .rightClick)
        XCTAssertEqual(s.caseMode.scrollHoldKey, .leftOption)
    }
}
