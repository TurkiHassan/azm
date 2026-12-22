import Foundation

/// The object you are about to lift, as data: what the 3D stage draws, how heavy it turns,
/// and how it is read aloud. Pure, so it can be tested without a scene.
enum ToolLoad: Hashable {
    /// A 20 kg bar with this total on it.
    case bar(Double)
    /// One dumbbell of this weight.
    case dumbbell(Double)
    case kettlebell(Double)
    /// A machine's or cable's weight stack, pinned at this weight.
    case stack(Double)
    /// No weight to hold: a counter disc with one notch per rep, or the seconds to hold.
    case reps(Int)
    case time(Int)

    init(exercise: Exercise, weight: Double, reps: Int, seconds: Int?) {
        if let seconds { self = .time(max(1, seconds)); return }
        switch exercise.equipment {
        case "barbell": self = .bar(max(0, weight))
        case "dumbbell" where weight > 0: self = .dumbbell(weight)
        case "kettlebell" where weight > 0: self = .kettlebell(weight)
        case "cable", "leverage machine", "sled machine":
            self = weight > 0 ? .stack(weight) : .reps(max(1, reps))
        default: self = .reps(max(1, reps))
        }
    }

    init(exercise: Exercise, set: LoggedSet) {
        self.init(exercise: exercise, weight: set.weight, reps: set.reps, seconds: set.seconds)
    }

    /// Something in your hands or on a machine, rather than your own body.
    var isHeld: Bool {
        switch self { case .reps, .time: false; default: true }
    }

    var isBar: Bool { if case .bar = self { true } else { false } }

    /// The file name of this load's still picture.
    var artName: String {
        switch self {
        case .bar(let kg): "bar-\(Fmt.kg(kg))"
        case .dumbbell(let kg): "dumbbell-\(Fmt.kg(kg))"
        case .kettlebell(let kg): "kettlebell-\(Fmt.kg(kg))"
        case .stack(let kg): "stack-\(Fmt.kg(kg))"
        case .reps(let n): "reps-\(n)"
        case .time(let s): "time-\(s)"
        }
    }

    /// Plates on one side of the bar, heaviest inside, never more than the sleeve can hold.
    var plates: [Double] {
        guard case .bar(let total) = self else { return [] }
        var room = Self.sleeve
        return Plates.perSide(total).plates.prefix { plate in
            room -= Plates.thickness(plate)
            return room >= 0
        }
    }

    /// Usable sleeve length, metres (415 mm less room for the clip).
    static let sleeve = 0.37

    /// Kilograms that turn with your finger.
    var mass: Double {
        switch self {
        case .bar(let kg): max(Plates.bar, kg)
        case .dumbbell(let kg), .kettlebell(let kg), .stack(let kg): kg
        case .reps, .time: 5
        }
    }

    /// Moment of inertia about the bar, kg·m²: a solid disc is ½·m·r², and there are two sides.
    var inertia: Double {
        switch self {
        case .bar: plates.reduce(0) { $0 + $1 * pow(Plates.radius($1), 2) }
        case .dumbbell(let kg): 0.5 * kg * 0.012
        case .kettlebell(let kg), .stack(let kg): 0.4 * kg * 0.02
        case .reps, .time: 0.12
        }
    }

    /// What VoiceOver says for the stage.
    var spoken: String {
        switch self {
        case .bar(let kg):
            let side = plates
            guard !side.isEmpty else { return T("بار فارغ، 20 كيلوغرامًا", "Empty bar, 20 kilograms") }
            let list = side.map(Fmt.kg).joined(separator: isAR ? "، " : ", ")
            return T("بار محمّل، \(Fmt.kg(kg)) كيلوغرام. على كل جانب: \(list)", "Loaded bar, \(Fmt.kg(kg)) kilograms. Each side: \(list)")
        case .dumbbell(let kg): return T("دمبل \(Fmt.kg(kg)) كيلوغرام", "\(Fmt.kg(kg)) kilogram dumbbell")
        case .kettlebell(let kg): return T("كيتل بل \(Fmt.kg(kg)) كيلوغرام", "\(Fmt.kg(kg)) kilogram kettlebell")
        case .stack(let kg): return T("أوزان الجهاز على \(Fmt.kg(kg)) كيلوغرام", "Weight stack at \(Fmt.kg(kg)) kilograms")
        case .reps(let n): return T("وزن الجسم، \(n) تكرار", "Bodyweight, \(n) reps")
        case .time(let s): return T("ثبات \(Fmt.clock(s))", "Hold for \(Fmt.clock(s))")
        }
    }
}

extension Plates {
    /// Metres. Plates of 10 kg and up share the competition diameter; change plates step down.
    static func radius(_ kg: Double) -> Double {
        switch kg {
        case 10...: 0.225
        case 5..<10: 0.150
        case 2.5..<5: 0.118
        default: 0.094
        }
    }

    static func thickness(_ kg: Double) -> Double {
        switch kg {
        case 25...: 0.062
        case 20..<25: 0.054
        case 15..<20: 0.044
        case 10..<15: 0.034
        case 5..<10: 0.027
        case 2.5..<5: 0.020
        default: 0.016
        }
    }
}

/// A finger on a flywheel. The finger pulls through a spring, so a heavier load trails it more,
/// and once let go it coasts for longer.
struct Flywheel {
    var angle = 0.0
    var velocity = 0.0
    var inertia: Double

    private static let bearing = 0.22   // what the bar itself resists with, so an empty bar is still a thing
    private static let grip = 90.0
    private static let friction = 0.55

    init(inertia: Double) { self.inertia = inertia }

    private var total: Double { inertia + Self.bearing }

    /// Advances by `dt` seconds. `finger` is the angle being asked for, or nil once released.
    mutating func step(_ dt: Double, finger: Double? = nil) {
        var left = min(max(dt, 0), 0.1)
        while left > 0 {
            let h = min(left, 1.0 / 240)
            var torque = -Self.friction * velocity
            if let finger {
                torque = Self.grip * (finger - angle) - 1.5 * (Self.grip * total).squareRoot() * velocity
            }
            velocity += torque / total * h
            angle += velocity * h
            left -= h
        }
        if finger == nil, abs(velocity) < 0.02 { velocity = 0 }
    }

    var isStill: Bool { velocity == 0 }
}

/// Rest as a turning plate: its speed falls in step with the time left, and it stops upright
/// exactly when the rest is over. Adding or removing time never makes it jump or turn back.
struct RestWheel {
    private(set) var angle = 0.0
    private var lag = 0.0
    private var last: (left: Double, total: Double)?

    static let topSpeed = 2.6   // radians per second at the start of the rest

    /// Where the wheel belongs with `left` seconds to go. Zero at the end; rising towards it.
    static func target(left: Double, total: Double) -> Double {
        let total = max(total, left, 1)
        return -0.5 * topSpeed * left * left / total
    }

    @discardableResult
    mutating func advance(left: Double, total: Double, dt: Double) -> Double {
        let left = max(0, left)
        let goal = Self.target(left: left, total: total)
        if let last, abs(last.left - left - dt) > 0.75 || last.total != total {
            // Time was added or taken: keep the plate where it is, and make up the difference forwards.
            lag = (angle - goal).truncatingRemainder(dividingBy: 2 * .pi)
            if lag > 0 { lag -= 2 * .pi }
        }
        lag *= exp(-dt * 1.4)
        if left == 0 { lag = 0 }
        last = (left, total)
        angle = goal + lag
        return angle
    }
}

/// The lift a day is remembered by: its heaviest barbell move, else its heaviest dumbbell or
/// kettlebell, else its machine, else the first move.
struct LeadLift: Hashable {
    let exercise: Exercise
    let load: ToolLoad
    let weight: Double
    let reps: Int
    let seconds: Int?
    let sets: Int
    var reason: String?
    var move: Prescription.Move?

    static func rank(_ exercise: Exercise) -> Int {
        switch exercise.equipment {
        case "barbell": 3
        case "dumbbell", "kettlebell": 2
        case "cable", "leverage machine", "sled machine": 1
        default: 0
        }
    }

    private static func pick(_ all: [LeadLift]) -> LeadLift? {
        // `max` keeps the first of equals, so the earlier move in the day wins a tie.
        all.max { (rank($0.exercise), $0.weight) < (rank($1.exercise), $1.weight) }
    }

    /// What a planned day will ask for.
    static func planned(_ slots: [Slot], prescribe: (Slot) -> Prescription?) -> LeadLift? {
        pick(slots.compactMap { slot in
            guard let ex = Catalogue.exercise(slot.exerciseID), let p = prescribe(slot) else { return nil }
            return LeadLift(exercise: ex, load: ToolLoad(exercise: ex, weight: p.weight, reps: p.reps, seconds: p.seconds),
                            weight: p.weight, reps: p.reps, seconds: p.seconds, sets: slot.sets, reason: p.reason, move: p.move)
        })
    }

    /// What a session actually did: the heaviest completed set of each move. A day with records is
    /// led by a move that set one.
    static func logged(_ workout: Workout) -> LeadLift? {
        let record = Set(workout.records.map(\.exerciseID))
        let entries = record.isEmpty ? workout.entries : workout.entries.filter { record.contains($0.exerciseID) }
        return pick(entries.compactMap { entry in
            guard let ex = Catalogue.exercise(entry.exerciseID),
                  let best = entry.workSets.max(by: { ($0.weight, $0.reps) < ($1.weight, $1.reps) }) else { return nil }
            return LeadLift(exercise: ex, load: ToolLoad(exercise: ex, set: best), weight: best.weight,
                            reps: best.reps, seconds: best.seconds, sets: entry.workSets.count)
        })
    }
}
