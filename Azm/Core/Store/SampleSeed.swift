import Foundation

/// Six weeks of illustrative history so a first look at the app has something to show.
/// Every seeded workout is marked `sample` and can be removed in Settings in one tap.
/// Deterministic: the same seed draws the same history every time.
@MainActor
enum SampleSeed {
    /// Comfortable working weights for an intermediate 78 kg lifter, kg.
    static func startWeight(_ id: String) -> Double {
        let table: [String: Double] = [
            "0025": 60, "0047": 50, "0426": 16, "0334": 8, "0241": 25, "2330": 50, "0027": 55, "1323": 50,
            "0031": 25, "0313": 12, "0043": 80, "0085": 70, "0739": 140, "0585": 40, "0586": 35, "0605": 60,
            "1760": 20, "2982": 18, "0293": 22, "0294": 12, "1459": 22, "2960": 14, "4742": 24, "0549": 16, "0032": 90,
        ]
        return table[id] ?? 0
    }

    static func fill(_ store: AzmStore) {
        var rng = SplitMix(seed: 2026)
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        var weights: [String: Double] = [:]
        var reps: [String: Int] = [:]
        var built: [Workout] = []

        for back in stride(from: 42, through: 1, by: -1) {
            guard let day = cal.date(byAdding: .day, value: -back, to: today) else { continue }
            let wd = cal.component(.weekday, from: day)
            guard let rid = store.plan.schedule[wd], let routine = store.routine(rid) else { continue }
            if rng.unit() < 0.1 { continue } // a missed day now and then
            let start = day.addingTimeInterval(TimeInterval(17 * 3600 + Int(rng.unit() * 7200)))
            var entries: [LoggedEntry] = []
            for slot in routine.slots {
                guard let ex = Catalogue.exercise(slot.exerciseID) else { continue }
                let w = weights[slot.exerciseID] ?? startWeight(slot.exerciseID)
                let target = slot.seconds == nil ? (reps[slot.exerciseID] ?? slot.reps) : 0
                let clean = rng.unit() < 0.78
                var sets: [LoggedSet] = []
                for i in 0..<slot.sets {
                    let miss = !clean && i == slot.sets - 1
                    sets.append(LoggedSet(weight: w, reps: slot.seconds == nil ? (miss ? max(1, target - 1 - Int(rng.unit() * 2)) : target) : 0,
                                          seconds: slot.seconds, done: true))
                }
                entries.append(LoggedEntry(exerciseID: slot.exerciseID,
                                           target: Slot(exerciseID: slot.exerciseID, sets: slot.sets, reps: target, seconds: slot.seconds),
                                           sets: sets))
                if clean {
                    if ex.increment > 0 { weights[slot.exerciseID] = w + ex.increment }
                    else if slot.seconds == nil { reps[slot.exerciseID] = target + 1 }
                }
            }
            let minutes = Double(routine.minutes) * (0.85 + rng.unit() * 0.3)
            var workout = Workout(routineID: rid, start: start, end: start.addingTimeInterval(minutes * 60), entries: entries, sample: true)
            workout.records = records(for: workout, before: built)
            built.append(workout)
        }
        store.workouts = built + store.workouts.filter { !$0.sample }

        // Body weight: eight weekly weigh-ins drifting down toward the goal.
        var kg = 81.4
        let samples: [BodyWeightEntry] = (0..<9).reversed().compactMap { w in
            guard let d = cal.date(byAdding: .day, value: -w * 7, to: today) else { return nil }
            defer { kg -= 0.25 + rng.unit() * 0.3 }
            return BodyWeightEntry(date: d.addingTimeInterval(7 * 3600), kg: (kg * 10).rounded() / 10, sample: true)
        }

        let own = store.bodyWeights.filter { $0.sample != true }
        store.bodyWeights = own.isEmpty ? samples : own

        // Today's meals: breakfast and lunch eaten, dinner and a snack planned.
        if store.todayMeals.isEmpty {
            let plan: [(MealSlot, String, Bool)] = [(.breakfast, "oats", true), (.lunch, "chicken", true), (.dinner, "salmon", false), (.snack, "yogurt", false)]
            store.meals += plan.compactMap { slot, id, eaten in
                FoodLibrary.food(id).map { MealLog(date: today.addingTimeInterval(TimeInterval(7 + slot.order * 4) * 3600), slot: slot, food: $0, eaten: eaten, sample: true) }
            }
        }
        store.save()
    }

    private static func records(for w: Workout, before: [Workout]) -> [RecordMark] {
        var out: [RecordMark] = []
        var bases: [String: RecordBaseline] = [:]
        for e in w.entries {
            var base = bases[e.exerciseID] ?? Records.baseline(e.exerciseID, in: before)
            for s in e.sets {
                out += Records.marks(for: s, exerciseID: e.exerciseID, base: base)
                base.absorb(s)
            }
            bases[e.exerciseID] = base
        }
        return out
    }
}

/// A tiny deterministic generator (SplitMix64) so seeded data never changes between launches.
struct SplitMix {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
