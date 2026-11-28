import Foundation

// Ported from openGym (AGPL-3.0): frontend/src/lib/set-records.js.
// Four kinds of record, kept apart because they are different claims. A set is held against the
// history before its session plus the sets before it in that session, so set 3 can beat set 2 and
// both keep their trophy. An exercise logged for the first time sets no records: everything would be one.

struct RecordBaseline {
    var any = false
    var weight = 0.0
    var e1rm = 0.0
    var volume = 0.0
    /// Most reps logged at each weight or heavier is answered from these points.
    var points: [(w: Double, r: Int)] = []

    mutating func absorb(_ set: LoggedSet) {
        guard set.done, !set.warmup, set.reps > 0 else { return }
        any = true
        weight = max(weight, set.weight)
        e1rm = max(e1rm, Strength.e1RM(weight: set.weight, reps: set.reps))
        volume = max(volume, set.weight * Double(set.reps))
        points.append((set.weight, set.reps))
    }

    func bestReps(atLeast w: Double) -> Int? {
        points.filter { $0.w + 1e-9 >= w }.map(\.r).max()
    }
}

enum Records {
    static func baseline(_ exerciseID: String, in history: [Workout]) -> RecordBaseline {
        var b = RecordBaseline()
        for w in history { for e in w.entries where e.exerciseID == exerciseID { e.sets.forEach { b.absorb($0) } } }
        return b
    }

    /// The marks this set earns against `base` (which already includes earlier sets of the session).
    static func marks(for set: LoggedSet, exerciseID: String, base: RecordBaseline) -> [RecordMark] {
        guard base.any, set.done, !set.warmup, set.reps > 0, set.weight > 0 else { return [] }
        var out: [RecordMark] = []
        if set.weight > base.weight + 1e-9 {
            out.append(RecordMark(kind: .weight, exerciseID: exerciseID, value: set.weight, setID: set.id))
        } else if let best = base.bestReps(atLeast: set.weight), set.reps > best {
            out.append(RecordMark(kind: .reps, exerciseID: exerciseID, value: Double(set.reps), setID: set.id))
        }
        let e = Strength.e1RM(weight: set.weight, reps: set.reps)
        if e > base.e1rm + 1e-9 { out.append(RecordMark(kind: .e1rm, exerciseID: exerciseID, value: e, setID: set.id)) }
        let v = set.weight * Double(set.reps)
        if v > base.volume + 1e-9 { out.append(RecordMark(kind: .volume, exerciseID: exerciseID, value: v, setID: set.id)) }
        return out
    }

    /// "How close am I": the line shown before a set.
    static func hint(weight: Double, base: RecordBaseline) -> String? {
        guard base.any, weight > 0 else { return nil }
        if weight > base.weight { return T("هذا الوزن رقم قياسي جديد", "This weight is a new record") }
        guard let best = base.bestReps(atLeast: weight) else { return nil }
        return T("\(best + 1) تكرارات بهذا الوزن رقم قياسي", "\(best + 1) reps at this weight is a record")
    }
}
