import Foundation

/// One line of a routine: openGym's `[exerciseId, sets, reps]`, or `[id, sets, seconds, 'time']`.
struct Slot: Codable, Hashable {
    var exerciseID: String
    var sets: Int
    var reps: Int
    var seconds: Int? = nil
}

enum RoutineKind: String, Codable, CaseIterable {
    case strength, hiit, core, home

    var title: String {
        switch self {
        case .strength: T("قوة", "Strength")
        case .hiit: T("تحمّل", "HIIT")
        case .core: T("جذع", "Core")
        case .home: T("منزلي", "Home")
        }
    }
}

enum Level: String, Codable {
    case beginner, intermediate, advanced
    var title: String {
        switch self {
        case .beginner: T("مبتدئ", "Beginner")
        case .intermediate: T("متوسط", "Intermediate")
        case .advanced: T("متقدم", "Advanced")
        }
    }
}

/// A workout day, e.g. openGym's "Push Day" or "5×5 A".
struct Routine: Codable, Identifiable, Hashable {
    let id: String
    var nameAR: String
    var nameEN: String
    var kind: RoutineKind
    var level: Level
    var image: String
    var header: String
    var slots: [Slot]
    /// Rest between sets, seconds.
    var rest: Int = 90

    var title: String { T(nameAR, nameEN) }

    /// A routine the user made (not one of the catalogue's days).
    var isCustom: Bool { id.hasPrefix("u-") }

    /// A new empty day of the user's own.
    static func blank(name: String) -> Routine {
        Routine(id: "u-" + UUID().uuidString.prefix(8).lowercased(), nameAR: name, nameEN: name, kind: .strength,
                level: .intermediate, image: "card-strength", header: "detail-deadlift", slots: [], rest: 90)
    }

    /// Picks the photograph from what the day mostly trains.
    mutating func refreshArt() {
        let targets = slots.compactMap { Catalogue.exercise($0.exerciseID)?.target }
        func share(_ set: Set<String>) -> Int { targets.filter(set.contains).count }
        let legs = share(["quads", "hamstrings", "glutes", "calves"]), push = share(["pectorals", "front delts", "side delts", "triceps"])
        let pull = share(["lats", "upper back", "biceps"]), core = share(["abs", "obliques", "spine"])
        let cardio = share(["cardiovascular system"])
        let best = [(legs, "legs"), (push, "push"), (pull, "pull"), (core, "core"), (cardio, "hiit")].max { $0.0 < $1.0 }?.1 ?? "push"
        switch best {
        case "legs": image = "card-legs"; header = "detail-squat"
        case "pull": image = "card-pull"; header = "detail-pulldown"
        case "core": image = "card-core"; header = "card-core"; kind = .core
        case "hiit": image = "card-hiit"; header = "card-hiit"; kind = .hiit
        default: image = "card-push"; header = "detail-bench"
        }
    }

    /// Planned minutes: work + rest per set, rounded to five.
    var minutes: Int {
        let seconds = slots.reduce(0) { sum, s in
            let work = s.seconds ?? max(30, s.reps * 4)
            return sum + s.sets * (work + rest)
        }
        return max(10, Int((Double(seconds) / 60 / 5).rounded()) * 5)
    }

    /// Estimated energy for a 75 kg lifter (MET 5 strength, 8 HIIT, 3.8 core).
    var kcal: Int {
        let met: Double = switch kind { case .hiit: 8; case .core: 3.8; case .home: 4.5; case .strength: 5 }
        return Int((met * 75 * Double(minutes) / 60 / 10).rounded() * 10)
    }
}

/// A weekly plan: openGym's STARTER_PLANS, with the weekday each routine falls on.
struct Plan: Identifiable, Hashable {
    static let customID = "custom"

    let id: String
    let titleAR: String, titleEN: String
    let blurbAR: String, blurbEN: String
    let level: Level
    let image: String
    /// Calendar weekday (1 = Sunday … 7 = Saturday) → routine id.
    let schedule: [Int: String]
    let routineIDs: [String]

    var title: String { T(titleAR, titleEN) }
    var blurb: String { T(blurbAR, blurbEN) }
    var daysPerWeek: Int { schedule.count }
}
