import XCTest
@testable import Azm

final class HistoryTests: XCTestCase {
    private func day(_ n: Int) -> Date { Date(timeIntervalSince1970: 1_790_000_000 + Double(n) * 86_400) }

    private func workout(_ n: Int, _ id: String, _ sets: [LoggedSet], records: [RecordMark] = []) -> Workout {
        let slot = Slot(exerciseID: id, sets: sets.count, reps: 8, seconds: nil)
        return Workout(routineID: "push", start: day(n), end: day(n).addingTimeInterval(1800),
                       entries: [LoggedEntry(exerciseID: id, target: slot, sets: sets)], records: records)
    }

    func testHistoryIsTheBestWorkSetOfEachSessionOldestFirst() throws {
        let warm = LoggedSet(weight: 100, reps: 1, done: true, warmup: true), undone = LoggedSet(weight: 90, reps: 8)
        let second = LoggedSet(weight: 65, reps: 8, done: true)
        let log = [
            workout(5, "0025", [second, warm, undone], records: [RecordMark(kind: .weight, exerciseID: "0025", value: 65, setID: second.id)]),
            workout(1, "0025", [LoggedSet(weight: 60, reps: 8, done: true), LoggedSet(weight: 60, reps: 10, done: true)]),
        ]
        let bench = try XCTUnwrap(LiftHistory.all(log).first)
        XCTAssertEqual(bench.steps.map(\.weight), [60, 65], "warm-ups and sets never done are not history")
        XCTAssertEqual(bench.steps.map(\.reps), [10, 8], "of two sets at one weight, the one with more reps")
        XCTAssertEqual(bench.steps.map(\.load), [.bar(60), .bar(65)])
        XCTAssertEqual(bench.steps.map(\.record), [false, true])
        XCTAssertEqual(bench.gain(at: 1), 5)
        XCTAssertEqual(bench.gain(at: 0), 0)
    }

    func testOneSessionIsNotAHistory() {
        XCTAssertTrue(LiftHistory.all([]).isEmpty)
        XCTAssertTrue(LiftHistory.all([workout(1, "0025", [LoggedSet(weight: 60, reps: 8, done: true)])]).isEmpty)
        XCTAssertTrue(LiftHistory.all([workout(1, "0025", [LoggedSet(weight: 60, reps: 8)]), workout(2, "0025", [LoggedSet(weight: 60, reps: 8)])]).isEmpty)
    }

    func testBodyweightMovesCountRepsAndBarbellsComeFirst() throws {
        let log = (1...4).map { workout($0, "0662", [LoggedSet(weight: 0, reps: 10 + $0, done: true)]) }
            + (5...6).map { workout($0, "0025", [LoggedSet(weight: 60, reps: 8, done: true)]) }
        let all = LiftHistory.all(log)
        XCTAssertEqual(all.map(\.id), ["0025", "0662"])
        XCTAssertEqual(all[1].gain(at: 3), 3)
    }

    func testAWidgetSummaryFromAnEarlierVersionStillDecodes() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(WidgetSnapshot.preview)) as? [String: Any])
        var today = try XCTUnwrap(json["today"] as? [String: Any])
        for new in ["amount", "unit", "lift", "art"] { today[new] = nil }
        json["today"] = today
        let old = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertEqual(old.today?.title, WidgetSnapshot.preview.today?.title)
        XCTAssertNil(old.today?.art)
    }

    func testTheWidgetTalksAboutTheNextWorkoutOnceTodayIsDone() {
        var s = WidgetSnapshot.preview
        XCTAssertEqual(s.lead?.title, s.today?.title)
        s.trainedToday = true
        XCTAssertEqual(s.lead?.title, s.next?.title)
        s.next = nil
        XCTAssertEqual(s.lead?.title, s.today?.title)
        s.today = nil
        XCTAssertNil(s.lead)
    }

    @MainActor
    func testALoadIsDrawnOnNothing() async throws {
        let drawn = await ToolPicture.render(.bar(60), dark: true)
        let picture = try XCTUnwrap(drawn?.cgImage)
        XCTAssertEqual(CGSize(width: picture.width, height: picture.height), ToolPicture.size)
        var pixels = [UInt8](repeating: 0, count: picture.width * picture.height * 4)
        let ctx = CGContext(data: &pixels, width: picture.width, height: picture.height, bitsPerComponent: 8, bytesPerRow: picture.width * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        ctx?.draw(picture, in: CGRect(origin: .zero, size: ToolPicture.size))
        let alpha = stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] }
        XCTAssertEqual(alpha[picture.width - 5], 0, "the empty corner is see-through")
        let solid = Double(alpha.filter { $0 > 250 }.count) / Double(alpha.count)
        XCTAssertTrue((0.1...0.6).contains(solid), "a loaded bar covers part of the picture, got \(solid)")
    }
}
