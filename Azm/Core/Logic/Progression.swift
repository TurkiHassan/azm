import Foundation

// Ported from openGym (AGPL-3.0, github.com/DuarteSantos8/openGym): frontend/src/lib/progression.js,
// onerm.js and plates.js. Everything is a pure function of the history, as there: nothing writes back
// into a finished workout, and the next target is derived every time, together with the reason for it,
// because a suggestion you cannot audit is one you stop trusting.

enum Strength {
    /// Epley, capped at 12 reps like openGym's REP_CAP, exact for a single.
    static func e1RM(weight: Double, reps: Int) -> Double {
        guard weight > 0, reps > 0 else { return 0 }
        if reps == 1 { return weight }
        return weight * (1 + Double(min(reps, 12)) / 30)
    }

    /// Snap to something you can load: a multiple of the step.
    static func snap(_ value: Double, step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded() * step
    }

    static func snapDown(_ value: Double, step: Double) -> Double {
        guard step > 0 else { return value }
        return (value / step).rounded(.down) * step
    }
}

/// What to do next time for one exercise, and why.
struct Prescription: Hashable {
    enum Move: Hashable { case first, increase, hold, deload }
    var weight: Double
    var reps: Int
    var seconds: Int?
    var move: Move
    var reason: String
}

enum Progression {
    enum Rule: String, Codable, CaseIterable {
        case linear, double
        var title: String {
            switch self {
            case .linear: T("تدرّج خطي", "Linear progression")
            case .double: T("تدرّج مزدوج", "Double progression")
            }
        }
        var explanation: String {
            switch self {
            case .linear: T("أكمل كل التكرارات في كل المجموعات فيرتفع الوزن. ثلاث محاولات متتالية دون إكمال تخفّض الوزن 10٪.",
                            "Hit every rep in every set and the weight goes up. Three misses in a row trigger a 10 % deload.")
            case .double: T("اصعد في نطاق التكرارات بالوزن نفسه. حين تبلغ أعلى النطاق في كل المجموعات يرتفع الوزن وتعود التكرارات لأوله.",
                            "Work up through a rep range at the same weight. Reach the top in every set and the weight goes up, reps back to the bottom.")
            }
        }
    }

    static let deloadAfter = 3
    static let deloadFactor = 0.9
    static let doubleRange = 4

    /// A session read honestly: every prescribed set ticked with at least its target reps.
    static func hit(_ entry: LoggedEntry, reps: Int) -> Bool {
        let work = entry.sets.filter { !$0.warmup }
        guard work.count >= entry.target.sets else { return false }
        return work.allSatisfy { $0.done && $0.reps >= reps }
    }

    /// The next target for `slot`, given the user's past entries for that exercise (newest first).
    static func next(for slot: Slot, exercise: Exercise, history: [LoggedEntry], rule: Rule, startWeight: Double) -> Prescription {
        if let seconds = slot.seconds {
            guard let last = history.first else {
                return Prescription(weight: 0, reps: 0, seconds: seconds, move: .first, reason: T("الهدف من الخطة", "Target from the plan"))
            }
            let held = last.sets.filter { !$0.warmup }.allSatisfy { $0.done && ($0.seconds ?? 0) >= (last.target.seconds ?? seconds) }
            let base = last.target.seconds ?? seconds
            return held
                ? Prescription(weight: 0, reps: 0, seconds: base + 5, move: .increase, reason: T("ثبتّ المدة كاملة آخر مرة: +5 ثوانٍ", "You held every set last time: +5 s"))
                : Prescription(weight: 0, reps: 0, seconds: base, move: .hold, reason: T("نفس المدة حتى تثبتها كاملة", "Same time until every set is held"))
        }

        let step = exercise.increment
        guard let last = history.first else {
            return Prescription(weight: startWeight, reps: slot.reps, move: .first,
                                reason: T("أول مرة: اختر وزنًا تتحكم به في كل التكرارات", "First time: pick a weight you control for every rep"))
        }
        let lastWeight = last.sets.filter { !$0.warmup }.map(\.weight).max() ?? startWeight
        guard step > 0 else {
            // Bodyweight: add a rep once every set is clean.
            let target = last.target.reps
            return hit(last, reps: target)
                ? Prescription(weight: lastWeight, reps: target + 1, move: .increase, reason: T("أكملت كل التكرارات: تكرار إضافي", "Every rep done: one more rep"))
                : Prescription(weight: lastWeight, reps: target, move: .hold, reason: T("نفس الهدف حتى تكمله", "Same target until it's clean"))
        }

        switch rule {
        case .linear:
            if hit(last, reps: slot.reps) {
                return Prescription(weight: lastWeight + step, reps: slot.reps, move: .increase,
                                    reason: T("أكملت كل التكرارات آخر مرة: +\(Fmt.kg(step)) كجم", "Every rep done last time: +\(Fmt.kg(step)) kg"))
            }
            let misses = history.prefix(deloadAfter).prefix { !hit($0, reps: slot.reps) }.count
            if misses >= deloadAfter {
                let w = max(step, Strength.snapDown(lastWeight * deloadFactor, step: step))
                return Prescription(weight: w, reps: slot.reps, move: .deload,
                                    reason: T("ثلاث محاولات دون إكمال: خفّض 10٪ وابنِ من جديد", "Three misses in a row: back off 10 % and build again"))
            }
            return Prescription(weight: lastWeight, reps: slot.reps, move: .hold,
                                reason: T("نفس الوزن حتى تكمل كل التكرارات", "Same weight until every rep is done"))
        case .double:
            let top = slot.reps + doubleRange
            let lastReps = last.sets.filter { !$0.warmup && $0.done }.map(\.reps).min() ?? slot.reps
            if hit(last, reps: top) {
                return Prescription(weight: lastWeight + step, reps: slot.reps, move: .increase,
                                    reason: T("بلغت أعلى النطاق في كل المجموعات: وزن أعلى، تكرارات من جديد", "Top of the range in every set: more weight, reps reset"))
            }
            let reps = min(top, max(slot.reps, lastReps + 1))
            return Prescription(weight: lastWeight, reps: reps, move: .hold,
                                reason: T("الوزن نفسه، اصعد إلى \(reps) تكرارات", "Same weight, climb to \(reps) reps"))
        }
    }
}

/// Plate math for a 20 kg bar: what goes on each side (openGym plates.js, greedy with a standard set).
enum Plates {
    static let bar = 20.0
    static let available: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]

    static func perSide(_ total: Double) -> (plates: [Double], remainder: Double) {
        var side = max(0, (total - bar) / 2)
        var out: [Double] = []
        for p in available {
            while side + 0.0001 >= p { out.append(p); side -= p }
        }
        return (out, side * 2)
    }
}

/// Warm-ups that build themselves, the way a coach writes them (openGym warmup-ramp.js):
/// the bar for ten, then climbing sets, each rounded down to what you can load, never as heavy as the work set.
enum Warmup {
    static func ramp(work: Double, exercise: Exercise) -> [LoggedSet] {
        guard exercise.isBarbell, work >= 40 else { return [] }
        var sets = [LoggedSet(weight: Plates.bar, reps: 10, warmup: true)]
        let rungs: [(Double, Int)] = work >= 100 ? [(0.4, 5), (0.6, 3), (0.8, 2)] : work >= 60 ? [(0.5, 5), (0.75, 3)] : [(0.6, 5)]
        for (pct, reps) in rungs {
            let w = Strength.snapDown(work * pct, step: 2.5)
            if w > Plates.bar, w < work, w != sets.last?.weight { sets.append(LoggedSet(weight: w, reps: reps, warmup: true)) }
        }
        return sets
    }
}
