import Foundation

/// One lift through time: the best set of every session that included it, oldest first.
struct LiftHistory: Identifiable, Hashable {
    struct Step: Identifiable, Hashable {
        let id: UUID
        let date: Date
        let load: ToolLoad
        let weight: Double
        let reps: Int
        let seconds: Int?
        /// This session set the heaviest weight so far (or, with no weight, the most reps).
        let record: Bool
        let sample: Bool
    }

    let exercise: Exercise
    let steps: [Step]
    var id: String { exercise.id }

    /// What is compared across sessions: kilograms when there is a weight, else reps or seconds.
    func value(_ step: Step) -> Double {
        switch steps.last?.load {
        case .reps: Double(step.reps)
        case .time: Double(step.seconds ?? 0)
        default: step.weight
        }
    }

    /// How far `index` is from the first session.
    func gain(at index: Int) -> Double {
        guard let first = steps.first, steps.indices.contains(index) else { return 0 }
        return value(steps[index]) - value(first)
    }

    /// Every lift with two sessions or more: barbell lifts first, then the ones trained most.
    static func all(_ workouts: [Workout]) -> [LiftHistory] {
        var steps: [String: [Step]] = [:]
        for w in workouts.sorted(by: { $0.start < $1.start }) {
            var best: [String: LoggedSet] = [:]
            for entry in w.entries {
                for set in entry.workSets {
                    let old = best[entry.exerciseID]
                    if old.map({ ($0.weight, $0.reps, $0.seconds ?? 0) < (set.weight, set.reps, set.seconds ?? 0) }) ?? true {
                        best[entry.exerciseID] = set
                    }
                }
            }
            for (id, set) in best {
                guard let ex = Catalogue.exercise(id) else { continue }
                let load = ToolLoad(exercise: ex, set: set)
                let record = w.records.contains { $0.exerciseID == id && $0.kind == (load.isHeld ? .weight : .reps) }
                steps[id, default: []].append(Step(id: w.id, date: w.start, load: load, weight: set.weight, reps: set.reps,
                                                   seconds: set.seconds, record: record, sample: w.sample))
            }
        }
        return steps.compactMap { id, list in
            guard list.count >= 2, let ex = Catalogue.exercise(id) else { return nil }
            return LiftHistory(exercise: ex, steps: list)
        }
        .sorted { a, b in
            let x = (LeadLift.rank(a.exercise), a.steps.count, a.steps.last?.weight ?? 0)
            let y = (LeadLift.rank(b.exercise), b.steps.count, b.steps.last?.weight ?? 0)
            return x == y ? a.id < b.id : x > y
        }
    }
}
