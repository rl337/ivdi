import XCTest
@testable import IVDIStdlib

final class SchedulerTests: XCTestCase {
    private func make() -> (ManualTime, ManualScheduler) {
        let time = ManualTime()
        return (time, ManualScheduler(time: time))
    }

    func testNothingRunsUntilTimeAdvancesThroughTheScheduler() {
        let (time, s) = make()
        var ran = false
        s.schedule(after: 20) { ran = true }
        time.advance(seconds: 100)
        XCTAssertFalse(ran, "moving the clock alone runs nothing")
        s.runDue()
        XCTAssertTrue(ran, "but what is already due can be run without moving time")
    }

    func testRunsAtTheDueTimeAndNotBefore() {
        let (_, s) = make()
        var ran = 0
        let t = s.schedule(after: 20) { ran += 1 }
        s.advance(seconds: 19.9)
        XCTAssertEqual(ran, 0)
        XCTAssertEqual(s.pendingCount, 1)
        s.advance(seconds: 0.1)
        XCTAssertEqual(ran, 1)
        XCTAssertEqual(t.runCount, 1)
        XCTAssertEqual(s.pendingCount, 0)
        s.advance(seconds: 100)
        XCTAssertEqual(ran, 1, "a one-shot task runs once")
    }

    func testTheClockReadsTheDueTimeWhileATaskRuns() {
        let (time, s) = make()
        var seen: [TimeInterval] = []
        s.schedule(after: 5) { seen.append(time.monotonic) }
        s.schedule(after: 8) { seen.append(time.monotonic) }
        s.advance(seconds: 60)
        XCTAssertEqual(seen, [5, 8])
        XCTAssertEqual(time.monotonic, 60)
    }

    func testTasksRunInDueOrderThenInOrderScheduled() {
        let (_, s) = make()
        var log: [String] = []
        s.schedule(after: 3) { log.append("c") }
        s.schedule(after: 1) { log.append("a") }
        s.schedule(after: 3) { log.append("d") }
        s.schedule(after: 2) { log.append("b") }
        s.advance(seconds: 10)
        XCTAssertEqual(log, ["a", "b", "c", "d"])
    }

    func testWorkScheduledByWorkRunsInsideTheSameWindow() {
        let (_, s) = make()
        var log: [String] = []
        s.schedule(after: 1) {
            log.append("first")
            s.schedule(after: 2) { log.append("second") }
        }
        s.advance(seconds: 3)
        XCTAssertEqual(log, ["first", "second"])
    }

    func testRepeatingTasksRunEveryIntervalUntilCancelled() {
        let (_, s) = make()
        var n = 0
        let t = s.schedule(after: 1, repeating: 2) { n += 1 }
        s.advance(seconds: 6)            // runs at 1, 3, 5
        XCTAssertEqual(n, 3)
        XCTAssertEqual(t.runCount, 3)
        t.cancel()
        s.advance(seconds: 10)
        XCTAssertEqual(n, 3)
        XCTAssertEqual(s.pendingCount, 0)
    }

    func testARepeatingTaskCanCancelItself() {
        let (_, s) = make()
        var n = 0
        var task: ScheduledTask?
        task = s.schedule(after: 1, repeating: 1) { n += 1; if n == 2 { task?.cancel() } }
        s.advance(seconds: 10)
        XCTAssertEqual(n, 2)
        XCTAssertEqual(s.pendingCount, 0)
    }

    func testAnIntervalOfZeroOrLessRunsOnce() {
        let (_, s) = make()
        var n = 0
        s.schedule(after: 1, repeating: 0) { n += 1 }
        s.advance(seconds: 10)
        XCTAssertEqual(n, 1)
    }

    func testCancelledWorkNeverRunsAndCancelIsIdempotent() {
        let (_, s) = make()
        var ran = false
        let t = s.schedule(after: 5) { ran = true }
        t.cancel(); t.cancel()
        XCTAssertTrue(t.isCancelled)
        XCTAssertEqual(s.pendingCount, 0)
        s.advance(seconds: 10)
        XCTAssertFalse(ran)
    }

    func testReplacingABannerTimerCancelsTheOldOne() {
        // The pattern the handle exists for: a new banner must not be hidden by the old banner's timer.
        let (_, s) = make()
        var shown: String? = "one"
        var timer = s.schedule(after: 3.5) { shown = nil }
        s.advance(seconds: 2)
        shown = "two"
        timer.cancel()
        timer = s.schedule(after: 3.5) { shown = nil }
        s.advance(seconds: 2)            // the old timer would have fired at 3.5
        XCTAssertEqual(shown, "two")
        s.advance(seconds: 2)
        XCTAssertNil(shown)
    }

    func testNextDelayAndZeroDelay() {
        let (_, s) = make()
        XCTAssertNil(s.nextDelay)
        s.schedule(after: 7) {}
        s.advance(seconds: 2)
        XCTAssertEqual(s.nextDelay, 5)
        var ran = false
        s.schedule(after: -1) { ran = true }   // a negative delay means now
        s.runDue()
        XCTAssertTrue(ran)
    }

    func testSleepWakesWhenTimeAdvances() async throws {
        let (_, s) = make()
        let waiter = Task { () -> String in try await s.sleep(for: 3); return "done" }
        while s.pendingCount == 0 { await Task.yield() }
        s.advance(seconds: 2.9)
        XCTAssertEqual(s.pendingCount, 1)
        s.advance(seconds: 0.1)
        let result = try await waiter.value
        XCTAssertEqual(result, "done")
    }

    func testCancellingASleepThrowsAndDropsTheWait() async throws {
        let (_, s) = make()
        let waiter = Task { try await s.sleep(for: 3) }
        while s.pendingCount == 0 { await Task.yield() }
        waiter.cancel()
        do { try await waiter.value; XCTFail("should have thrown") } catch is CancellationError {}
        XCTAssertEqual(s.pendingCount, 0)
    }

    func testSleepingInAnAlreadyCancelledTaskThrowsAtOnce() async {
        let (_, s) = make()
        let waiter = Task { () -> Bool in
            withUnsafeCurrentTask { $0?.cancel() }
            do { try await s.sleep(for: 3); return false } catch { return error is CancellationError }
        }
        let threw = await waiter.value
        XCTAssertTrue(threw)
        XCTAssertEqual(s.pendingCount, 0)
    }

    func testSystemSchedulerRunsOnItsQueueAndRepeats() {
        let s = SystemScheduler(queue: DispatchQueue(label: "test"))
        let twice = expectation(description: "twice")
        twice.expectedFulfillmentCount = 2
        let task = s.schedule(after: 0.01, repeating: 0.01) { twice.fulfill() }
        wait(for: [twice], timeout: 5)
        task.cancel()
        XCTAssertGreaterThanOrEqual(task.runCount, 2)
    }

    func testSystemSchedulerHonoursCancel() {
        let queue = DispatchQueue(label: "test2")
        let s = SystemScheduler(queue: queue)
        var ran = false
        let t = s.schedule(after: 0.05) { ran = true }
        t.cancel()
        let flushed = expectation(description: "flushed")
        queue.asyncAfter(deadline: .now() + 0.2) { flushed.fulfill() }
        wait(for: [flushed], timeout: 5)
        XCTAssertFalse(ran)
    }

    func testSystemSchedulerSleepReturns() async throws {
        let s = SystemScheduler(queue: DispatchQueue(label: "test3"))
        try await s.sleep(for: 0.01)
    }
}
