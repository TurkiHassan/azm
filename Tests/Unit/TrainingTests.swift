import XCTest
@testable import Azm

final class TrainingTests: XCTestCase {
    @MainActor
    func testRealMeasurementsSurviveSamplesAndRemoval() {
        let store = AzmStore(inMemory: true)
        let imported = BodyWeightEntry(date: .now, kg: 73, fromHealth: true)
        store.bodyWeights = [imported]
        SampleSeed.fill(store)
        store.logWeight(75)
        store.clearSample()
        XCTAssertEqual(store.bodyWeights.map(\.kg), [73, 75])
        XCTAssertNil(store.bodyWeights.last?.fromHealth)
        XCTAssertTrue(store.workouts.isEmpty)
        SampleSeed.fill(store)
        store.clearSample()
        XCTAssertEqual(store.bodyWeights.map(\.kg), [73, 75])
    }

    @MainActor
    func testTodayManualMeasurementDoesNotInheritSampleFlag() {
        let store = AzmStore(inMemory: true)
        SampleSeed.fill(store)
        store.logWeight(80)
        store.logWeight(80.5)
        store.clearSample()
        XCTAssertEqual(store.bodyWeights.map(\.kg), [80.5])
    }

    @MainActor
    func testEditsUseOriginalServingAndKeepIdentity() throws {
        let store = AzmStore(inMemory: true)
        let eggs = try XCTUnwrap(FoodLibrary.food("eggs"))
        store.logFood(eggs, slot: .breakfast, servings: 0.5)
        let original = try XCTUnwrap(store.meals.first)
        XCTAssertEqual(store.eatenToday.kcal, 78)
        store.logFood(eggs, slot: .lunch, servings: 1.5, editing: original.id)
        XCTAssertEqual(store.meals.map(\.id), [original.id])
        XCTAssertEqual(store.meals.first?.slot, .lunch)
        XCTAssertEqual(store.eatenToday.kcal, 233)
        store.toggleMeal(original.id)
        XCTAssertEqual(store.eatenToday.kcal, 0)
        store.logFood(eggs, slot: .lunch, servings: -1)
        XCTAssertEqual(store.meals.count, 1)
    }

    func testLegacyMealDefaultsToOneServing() throws {
        let meal = MealLog(date: .now, slot: .snack, food: try XCTUnwrap(FoodLibrary.food("dates")), eaten: true)
        let encoded = try JSONEncoder().encode(meal)
        XCTAssertFalse(String(decoding: encoded, as: UTF8.self).contains("servings"))
        XCTAssertEqual(try JSONDecoder().decode(MealLog.self, from: encoded).portion, meal.food)
    }

    @MainActor
    func testFocusUsesFirstUntickedSetAndHandlesUndo() throws {
        let slot = Slot(exerciseID: "0025", sets: 1, reps: 8)
        let item = LoggedEntry(exerciseID: slot.exerciseID, target: slot, sets: [
            LoggedSet(weight: 20, reps: 10, warmup: true), LoggedSet(weight: 35, reps: 8)
        ])
        var w = Workout(routineID: "push", start: .now, entries: [item])
        XCTAssertEqual(NextSet(w)?.id, item.sets.first?.id)
        w.entries[0].sets[0].done = true
        XCTAssertEqual(NextSet(w)?.setIndex, 1)
        XCTAssertEqual(w.setsDone, 0)
        w.entries[0].sets[1].done = true
        XCTAssertNil(NextSet(w))
        XCTAssertEqual(w.volume, 280)
        w.entries[0].sets[1].done = false
        XCTAssertEqual(NextSet(w)?.setIndex, 1)
    }

    @MainActor
    func testApplyToRemainingDoesNotOverwriteCompletedSetsOrWarmups() {
        let store = AzmStore(inMemory: true)
        let target = Slot(exerciseID: "0025", sets: 3, reps: 8)
        let entry = LoggedEntry(exerciseID: target.exerciseID, target: target, sets: [
            LoggedSet(weight: 35, reps: 7), LoggedSet(weight: 20, reps: 10, warmup: true),
            LoggedSet(weight: 40, reps: 8, done: true), LoggedSet(weight: 45, reps: 8)
        ])
        store.session = Workout(routineID: "push", start: .now, entries: [entry])
        store.copyToRemainingSets(entry: 0, from: 0)
        let sets = store.session?.entries.first?.sets ?? []
        XCTAssertEqual(sets.map(\.weight), [35, 20, 40, 35])
        XCTAssertEqual(sets.map(\.reps), [7, 10, 8, 7])
        XCTAssertEqual(sets.map(\.id), entry.sets.map(\.id))
    }

    func testArabicExerciseCoverage() {
        XCTAssertEqual(Catalogue.exercises.count, 47)
        for ex in Catalogue.exercises.values {
            XCTAssertFalse(ex.descAR?.isEmpty ?? true, ex.id)
            XCTAssertFalse(ex.stepsAR.isEmpty, ex.id)
        }
    }
}
