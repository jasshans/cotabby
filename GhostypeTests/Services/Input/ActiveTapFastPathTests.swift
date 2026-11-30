import CoreGraphics
import XCTest
@testable import Ghostype

/// Typing must never wait for Ghostype's main thread: ordinary letters are answered by the
/// background tap, and only keys Ghostype might consume visit the main actor, within a budget.
final class ActiveTapFastPathTests: XCTestCase {
    private let letterA: CGKeyCode = 0
    private let tab: CGKeyCode = 48
    private let space: CGKeyCode = 49

    func testOrdinaryLettersNeverVisitMainActor() {
        let snapshot = ActiveTapFastPathSnapshot()
        XCTAssertFalse(snapshot.acceptTapNeedsMainActor(keyCode: letterA, flags: []))
        XCTAssertFalse(snapshot.acceptTapNeedsMainActor(keyCode: space, flags: []))
        XCTAssertFalse(snapshot.acceptTapNeedsMainActor(keyCode: 51, flags: [])) // Delete
    }

    func testAcceptKeysVisitMainActor() {
        var snapshot = ActiveTapFastPathSnapshot()
        snapshot.acceptKeyCode = 50
        snapshot.fullAcceptKeyCode = 36
        XCTAssertTrue(snapshot.acceptTapNeedsMainActor(keyCode: 50, flags: []))
        XCTAssertTrue(snapshot.acceptTapNeedsMainActor(keyCode: 36, flags: []))
        XCTAssertTrue(snapshot.acceptTapNeedsMainActor(keyCode: tab, flags: []))
        XCTAssertTrue(snapshot.acceptTapNeedsMainActor(keyCode: space, flags: [.maskControl, .maskAlternate]))
    }

    func testOpenCaptureRoutesEveryKey() {
        var snapshot = ActiveTapFastPathSnapshot()
        snapshot.captureActive = true
        XCTAssertTrue(snapshot.acceptTapNeedsMainActor(keyCode: letterA, flags: []))
    }

    func testToggleTapOnlyRoutesBoundKey() {
        var snapshot = ActiveTapFastPathSnapshot()
        XCTAssertFalse(snapshot.toggleTapNeedsMainActor(keyCode: letterA))
        snapshot.toggleKeyCode = 5
        XCTAssertTrue(snapshot.toggleTapNeedsMainActor(keyCode: 5))
        XCTAssertFalse(snapshot.toggleTapNeedsMainActor(keyCode: letterA))
    }

    /// A busy main thread must not hold a key longer than the budget, and the late decision must
    /// not run afterwards (otherwise a Tab could be both typed and accepted).
    func testBusyMainThreadFallsBackAndCancelsLateWork() {
        let finished = expectation(description: "gate returned")
        var answer = true
        var bodyRan = false
        var elapsed: TimeInterval = 0
        DispatchQueue.global(qos: .userInteractive).async {
            let start = Date()
            answer = ActiveTapMainActorGate.run(budget: 0.05, fallback: false) {
                bodyRan = true
                return true
            }
            elapsed = Date().timeIntervalSince(start)
            finished.fulfill()
        }
        Thread.sleep(forTimeInterval: 0.3) // main thread busy
        wait(for: [finished], timeout: 2)
        let drained = expectation(description: "main drained")
        DispatchQueue.main.async { drained.fulfill() }
        wait(for: [drained], timeout: 2)
        XCTAssertFalse(answer)
        XCTAssertFalse(bodyRan)
        XCTAssertLessThan(elapsed, 0.25)
    }

    func testIdleMainThreadReturnsDecision() {
        let finished = expectation(description: "gate returned")
        var answer = false
        DispatchQueue.global().async {
            answer = ActiveTapMainActorGate.run(fallback: false) { true }
            finished.fulfill()
        }
        wait(for: [finished], timeout: 2)
        XCTAssertTrue(answer)
    }
}
