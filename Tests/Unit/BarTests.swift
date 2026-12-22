import XCTest
@testable import Azm

final class BarTests: XCTestCase {
    private func exercise(_ id: String) throws -> Exercise { try XCTUnwrap(Catalogue.exercise(id)) }

    func testEveryExerciseBecomesAnObject() throws {
        XCTAssertEqual(ToolLoad(exercise: try exercise("0025"), weight: 60, reps: 8, seconds: nil), .bar(60))
        XCTAssertEqual(ToolLoad(exercise: try exercise("0426"), weight: 16, reps: 10, seconds: nil), .dumbbell(16))
        XCTAssertEqual(ToolLoad(exercise: try exercise("0549"), weight: 16, reps: 15, seconds: nil), .kettlebell(16))
        XCTAssertEqual(ToolLoad(exercise: try exercise("2330"), weight: 50, reps: 10, seconds: nil), .stack(50))
        XCTAssertEqual(ToolLoad(exercise: try exercise("0662"), weight: 0, reps: 12, seconds: nil), .reps(12))
        XCTAssertEqual(ToolLoad(exercise: try exercise("0463"), weight: 0, reps: 0, seconds: 40), .time(40))
        // A dumbbell move with no weight yet must not promise a 0 kg dumbbell.
        XCTAssertEqual(ToolLoad(exercise: try exercise("0426"), weight: 0, reps: 10, seconds: nil), .reps(10))
    }

    func testOddAndExtremeWeights() {
        XCTAssertEqual(ToolLoad.bar(60).plates, [20])
        XCTAssertEqual(ToolLoad.bar(61).plates, [20], "A weight the plates can't make shows the nearest below")
        for light in [0.0, 10, 20] { XCTAssertEqual(ToolLoad.bar(light).plates, []) }
        let heavy = ToolLoad.bar(900).plates
        XCTAssertFalse(heavy.isEmpty)
        XCTAssertLessThanOrEqual(heavy.reduce(0) { $0 + Plates.thickness($1) }, ToolLoad.sleeve)
    }

    func testHeavierBarTrailsTheFingerAndCoastsLonger() {
        func run(_ kg: Double) -> (reached: Double, coast: Double) {
            var wheel = Flywheel(inertia: ToolLoad.bar(kg).inertia)
            for _ in 0..<6 { wheel.step(1.0 / 60, finger: 1) }
            let reached = wheel.angle
            wheel.velocity = 6
            var coast = 0.0
            while !wheel.isStill, coast < 120 { wheel.step(1.0 / 60); coast += 1.0 / 60 }
            return (reached, coast)
        }
        let light = run(20), medium = run(60), heavy = run(180)
        XCTAssertGreaterThan(light.reached, medium.reached)
        XCTAssertGreaterThan(medium.reached, heavy.reached)
        XCTAssertLessThan(light.coast, medium.coast)
        XCTAssertLessThan(medium.coast, heavy.coast)
        XCTAssertLessThan(heavy.coast, 120, "Even a heavy bar comes to rest")
    }

    func testFlywheelSettlesOnTheFinger() {
        for kg in [20.0, 100, 300] {
            var wheel = Flywheel(inertia: ToolLoad.bar(kg).inertia)
            for _ in 0..<600 { wheel.step(1.0 / 60, finger: 2) }
            XCTAssertEqual(wheel.angle, 2, accuracy: 0.02)
        }
    }

    func testRestWheelSlowsAndStopsUpright() {
        var wheel = RestWheel(), previous = -Double.infinity, speeds: [Double] = []
        for tick in 0...(90 * 60) {
            let angle = wheel.advance(left: 90 - Double(tick) / 60, total: 90, dt: 1.0 / 60)
            XCTAssertGreaterThanOrEqual(angle, previous)
            if tick > 0 { speeds.append(angle - previous) }
            previous = angle
        }
        XCTAssertEqual(wheel.angle, 0, accuracy: 0.0001)
        XCTAssertGreaterThan(speeds[0], speeds[speeds.count / 2])
        XCTAssertGreaterThan(speeds[speeds.count / 2], speeds[speeds.count - 2])
    }

    func testChangingRestNeverTurnsThePlateBack() {
        for change in [15.0, -15] {
            var wheel = RestWheel(), left = 90.0, previous = -Double.infinity
            var unwrapped = 0.0, seen: Double?
            for tick in 0..<(60 * 60) {
                left -= 1.0 / 60
                if tick == 30 { left += change }
                let angle = wheel.advance(left: left, total: 90, dt: 1.0 / 60)
                if let seen {
                    var move = (angle - seen).truncatingRemainder(dividingBy: 2 * .pi)
                    if move < -.pi { move += 2 * .pi } else if move > .pi { move -= 2 * .pi }
                    XCTAssertLessThan(abs(move), 0.5, "The plate jumped")
                    unwrapped += move
                }
                seen = angle
                XCTAssertGreaterThanOrEqual(unwrapped, previous - 0.0001, "The plate turned back")
                previous = unwrapped
            }
        }
    }

    @MainActor
    func testTheDayIsLedByItsHeaviestBarbellMove() throws {
        let store = AzmStore(inMemory: true)
        func lead(_ id: String) throws -> LeadLift {
            try XCTUnwrap(LeadLift.planned(XCTUnwrap(store.routine(id)).slots, prescribe: store.prescription))
        }
        XCTAssertEqual(try lead("push").exercise.id, "0025")
        XCTAssertEqual(try lead("pull").load, .bar(55), "A bar leads even when a cable is heavier or first")
        XCTAssertEqual(try lead("legs").load, .bar(80))
        guard case .dumbbell = try lead("db-a").load else { return XCTFail("Dumbbell day needs a dumbbell") }
        XCTAssertEqual(try lead("home-a").exercise.id, "0662", "With no weights the day's first move leads")
        guard case .reps = try lead("home-a").load else { return XCTFail("Bodyweight day needs a counter") }
        XCTAssertNil(LeadLift.planned([], prescribe: store.prescription))
    }

    func testLoggedLeadIgnoresWarmupsAndOpenSets() {
        var workout = Workout(routineID: "push", start: .now, entries: [
            LoggedEntry(exerciseID: "0025", target: Slot(exerciseID: "0025", sets: 2, reps: 5), sets: [
                LoggedSet(weight: 200, reps: 5, done: true, warmup: true),
                LoggedSet(weight: 70, reps: 5, done: true),
                LoggedSet(weight: 90, reps: 5),
            ])])
        XCTAssertEqual(LeadLift.logged(workout)?.load, .bar(70))
        workout.entries[0].sets[1].done = false
        XCTAssertNil(LeadLift.logged(workout))
    }

    func testARecordLeadsTheDayOverAHeavierLift() throws {
        func entry(_ id: String, _ kg: Double) -> LoggedEntry {
            LoggedEntry(exerciseID: id, target: Slot(exerciseID: id, sets: 1, reps: 5), sets: [LoggedSet(weight: kg, reps: 5, done: true)])
        }
        var workout = Workout(routineID: "push", start: .now, entries: [entry("0025", 100), entry("0047", 60)])
        XCTAssertEqual(LeadLift.logged(workout)?.exercise.id, "0025")
        workout.records = [RecordMark(kind: .weight, exerciseID: "0047", value: 60, setID: workout.entries[1].sets[0].id)]
        XCTAssertEqual(LeadLift.logged(workout)?.exercise.id, "0047")
    }

    func testArabicNounFollowsItsNumber() {
        XCTAssertEqual([1, 3, 10, 11, 19].map { Fmt.noun($0, few: "مجموعات", many: "مجموعة") },
                       ["مجموعة", "مجموعات", "مجموعات", "مجموعة", "مجموعة"])
    }
}
