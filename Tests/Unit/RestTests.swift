import XCTest
@testable import Azm

/// The rest countdown follows every ticked set, warm-ups included.
@MainActor
final class RestTests: XCTestCase {
    private func store(_ sets: [LoggedSet]) -> AzmStore {
        let store = AzmStore(inMemory: true)
        store.session = Workout(routineID: "fb-a", start: .now, entries: [
            LoggedEntry(exerciseID: "0043", target: Slot(exerciseID: "0043", sets: 1, reps: 8), sets: sets)
        ])
        store.restTotal = 90
        return store
    }

    func testAWarmupStartsTheCountdown() throws {
        let store = store([LoggedSet(weight: 20, reps: 10, warmup: true), LoggedSet(weight: 80, reps: 8)])
        store.toggleSet(entry: 0, set: 0)
        let left = try XCTUnwrap(store.restUntil, "a ticked warm-up is followed by a rest").timeIntervalSinceNow
        XCTAssertEqual(left, 90, accuracy: 2)
    }

    func testAWorkSetStartsItAndTheLastSetDoesNot() {
        let store = store([LoggedSet(weight: 80, reps: 8), LoggedSet(weight: 80, reps: 8)])
        store.toggleSet(entry: 0, set: 0)
        XCTAssertNotNil(store.restUntil)
        store.toggleSet(entry: 0, set: 1)
        XCTAssertNil(store.restUntil, "nothing is left to rest for")
    }

    func testUntickingStopsIt() {
        let store = store([LoggedSet(weight: 20, reps: 10, warmup: true), LoggedSet(weight: 80, reps: 8)])
        store.toggleSet(entry: 0, set: 0)
        store.toggleSet(entry: 0, set: 0)
        XCTAssertNil(store.restUntil)
    }
}
