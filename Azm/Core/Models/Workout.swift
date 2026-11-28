import Foundation

/// One set as it happened. Following openGym's honest reading of a session: a set counts only
/// when it was ticked, and it counts with the reps you actually logged.
struct LoggedSet: Codable, Hashable, Identifiable {
    var id = UUID()
    var weight: Double
    var reps: Int
    var seconds: Int? = nil
    var done = false
    var warmup = false
}

struct LoggedEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var exerciseID: String
    var target: Slot
    var sets: [LoggedSet]
    /// Why today's target is what it is (the progression's reason), and which way it moved (1 up, -1 down).
    var reason: String? = nil
    var trend: Int? = nil

    var workSets: [LoggedSet] { sets.filter { $0.done && !$0.warmup } }
    var volume: Double { workSets.reduce(0) { $0 + $1.weight * Double($1.reps) } }
}

/// A finished (or running) session.
struct Workout: Codable, Hashable, Identifiable {
    var id = UUID()
    var routineID: String
    var start: Date
    var end: Date?
    var entries: [LoggedEntry]
    var records: [RecordMark] = []
    var sample = false

    var duration: TimeInterval { (end ?? .now).timeIntervalSince(start) }
    var minutes: Int { max(1, Int(duration / 60)) }
    var volume: Double { entries.reduce(0) { $0 + $1.volume } }
    var setsDone: Int { entries.reduce(0) { $0 + $1.workSets.count } }

    /// MET-based energy estimate (openGym active-energy.js uses the same shape).
    func kcal(bodyWeight: Double) -> Int {
        let met = 5.0
        return Int(met * bodyWeight * duration / 3600)
    }
}

/// A record a set earned: openGym's four kinds, kept apart because they are different claims.
struct RecordMark: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case weight, reps, e1rm, volume }
    var id = UUID()
    var kind: Kind
    var exerciseID: String
    var value: Double
    var setID: UUID

    var title: String {
        switch kind {
        case .weight: T("أثقل وزن", "Heaviest weight")
        case .reps: T("أكثر تكرارات بهذا الوزن", "Most reps at this weight")
        case .e1rm: T("أعلى 1RM تقديري", "Best estimated 1RM")
        case .volume: T("أكبر حجم في مجموعة", "Biggest set volume")
        }
    }
}

struct BodyWeightEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var date: Date
    var kg: Double
    /// Added by the illustrative history at first launch. Optional so older saves still decode
    /// (as real entries).
    var sample: Bool? = nil
    /// Imported from Apple Health. Kept in a file that iCloud Backup skips (App Review §5.1.3),
    /// not in the main save file.
    var fromHealth: Bool? = nil
}
