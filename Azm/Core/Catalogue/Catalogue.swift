import Foundation

/// The exercise library and the plans, read once.
///
/// Exercises and the four gym plans come from openGym (github.com/DuarteSantos8/openGym):
/// exercise text from catalogue/ (with its Arabic i18n), routines from
/// api/coach/core/starter-plans.js (CC-BY-4.0). Days are moved to a Sunday-first week.
enum Catalogue {
    static let exercises: [String: Exercise] = {
        guard let url = Bundle.main.url(forResource: "exercises", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Exercise].self, from: data) else { return [:] }
        return Dictionary(uniqueKeysWithValues: list.map { ($0.id, $0) })
    }()

    static func exercise(_ id: String) -> Exercise? { exercises[id] }

    // MARK: Routines

    private static func r(_ id: String, _ ar: String, _ en: String, _ kind: RoutineKind, _ level: Level,
                          _ image: String, _ header: String, rest: Int = 90, _ list: [[Any]]) -> Routine {
        let slots: [Slot] = list.compactMap { line in
            guard let id = line[0] as? String, let sets = line[1] as? Int, let amount = line[2] as? Int else { return nil }
            if line.count > 3 { return Slot(exerciseID: id, sets: sets, reps: 0, seconds: amount) }
            return Slot(exerciseID: id, sets: sets, reps: amount)
        }
        return Routine(id: id, nameAR: ar, nameEN: en, kind: kind, level: level, image: image, header: header, slots: slots, rest: rest)
    }

    static let routines: [Routine] = [
        // Push, pull, legs
        r("push", "يوم الدفع", "Push Day", .strength, .intermediate, "card-push", "detail-bench",
          [["0025", 4, 8], ["0047", 3, 10], ["0426", 3, 10], ["0334", 3, 12], ["0241", 3, 12], ["0251", 3, 10]]),
        r("pull", "يوم السحب", "Pull Day", .strength, .intermediate, "card-pull", "detail-pulldown",
          [["2330", 4, 10], ["0027", 4, 8], ["1323", 3, 10], ["0031", 3, 10], ["0313", 3, 12]]),
        r("legs", "يوم الأرجل", "Leg Day", .strength, .intermediate, "card-legs", "detail-squat",
          [["0043", 4, 8], ["0085", 3, 10], ["0739", 3, 12], ["0585", 3, 12], ["0586", 3, 12], ["0605", 4, 15]]),
        // Upper / lower
        r("upper-a", "الجزء العلوي أ", "Upper A", .strength, .intermediate, "card-strength", "detail-bench",
          [["0025", 3, 8], ["2330", 3, 10], ["0047", 2, 10], ["1323", 2, 10], ["0334", 2, 12], ["0241", 2, 12], ["0031", 2, 12]]),
        r("lower-a", "الجزء السفلي أ", "Lower A", .strength, .intermediate, "card-legs", "detail-squat",
          [["0043", 3, 8], ["0085", 3, 8], ["0739", 2, 10], ["0586", 2, 12], ["0605", 3, 15]]),
        r("upper-b", "الجزء العلوي ب", "Upper B", .strength, .intermediate, "card-pull", "detail-pulldown",
          [["0047", 3, 8], ["0027", 3, 8], ["0426", 2, 10], ["2330", 2, 10], ["0334", 2, 12], ["0241", 2, 12], ["0313", 2, 12]]),
        r("lower-b", "الجزء السفلي ب", "Lower B", .strength, .intermediate, "card-legs", "detail-deadlift",
          [["0739", 3, 10], ["0085", 2, 10], ["0585", 2, 12], ["0586", 3, 12], ["0605", 3, 15]]),
        // Full body
        r("fb-a", "الجسم كامل أ", "Full Body A", .strength, .beginner, "card-strength", "detail-deadlift",
          [["0043", 3, 8], ["0025", 3, 8], ["2330", 3, 10], ["0586", 3, 12], ["0334", 2, 12], ["0031", 2, 12]]),
        r("fb-b", "الجسم كامل ب", "Full Body B", .strength, .beginner, "card-push", "detail-bench",
          [["0085", 3, 8], ["0047", 3, 10], ["1323", 3, 10], ["0585", 3, 12], ["0334", 2, 12], ["0241", 2, 12]]),
        r("fb-c", "الجسم كامل ج", "Full Body C", .strength, .beginner, "card-legs", "detail-squat",
          [["0739", 3, 10], ["0025", 2, 10], ["0027", 3, 10], ["0426", 2, 10], ["0586", 3, 12], ["0605", 3, 15]]),
        // 5×5
        r("5x5-a", "5×5 أ", "5×5 A", .strength, .beginner, "card-legs", "detail-squat", rest: 180,
          [["0043", 5, 5], ["0025", 5, 5], ["0027", 5, 5]]),
        r("5x5-b", "5×5 ب", "5×5 B", .strength, .beginner, "card-strength", "detail-deadlift", rest: 180,
          [["0085", 5, 5], ["0426", 5, 5], ["2330", 5, 5]]),
        r("5x5-c", "5×5 ج", "5×5 C", .strength, .beginner, "card-push", "detail-bench", rest: 180,
          [["0739", 5, 5], ["0047", 5, 5], ["1323", 5, 5]]),
        // At home
        r("home-a", "وزن الجسم أ", "Bodyweight A", .home, .beginner, "card-home", "card-home", rest: 60,
          [["0662", 3, 10], ["1197", 3, 15], ["3381", 3, 8], ["2471", 3, 15], ["0463", 3, 40, 1]]),
        r("home-b", "وزن الجسم ب", "Bodyweight B", .home, .beginner, "card-home", "card-home", rest: 60,
          [["2921", 3, 8], ["0781", 3, 10], ["0815", 3, 10], ["0726", 3, 10], ["0715", 3, 30, 1]]),
        r("db-a", "دمبل أ", "Dumbbells A", .home, .beginner, "card-strength", "card-strength", rest: 75,
          [["1760", 3, 10], ["2982", 3, 10], ["0293", 3, 10], ["0426", 3, 10], ["0294", 2, 12]]),
        r("db-b", "دمبل ب", "Dumbbells B", .home, .beginner, "card-strength", "card-strength", rest: 75,
          [["1459", 3, 10], ["2960", 3, 10], ["4742", 3, 12], ["0293", 3, 10], ["0334", 3, 12], ["0313", 2, 12]]),
        // Azm's own conditioning days, built from openGym exercises
        r("hiit", "حرق متواصل", "HIIT Burn", .hiit, .intermediate, "card-hiit", "card-hiit", rest: 30,
          [["3094", 3, 40, 1], ["1160", 3, 10], ["0630", 3, 40, 1], ["0514", 3, 12], ["3556", 3, 40, 1], ["0549", 3, 15]]),
        r("core", "جذع صلب", "Core Crusher", .core, .beginner, "card-core", "card-core", rest: 45,
          [["0463", 3, 45, 1], ["6211", 3, 20], ["0276", 3, 12], ["0687", 3, 20], ["0472", 3, 10], ["0715", 2, 30, 1]]),
    ]

    static func routine(_ id: String) -> Routine? { routines.first { $0.id == id } }

    // MARK: Plans

    static let plans: [Plan] = [
        Plan(id: "full-body", titleAR: "الجسم كامل", titleEN: "Full body",
             blurbAR: "ثلاثة أيام للجسم كله والتمارين الكبيرة أولًا. الخطة التي تبدأ بها إن كان لديك نادٍ ولا تعرف من أين تبدأ.",
             blurbEN: "Three full-body days with the big lifts up front. The plan to start with when you have a gym and no idea where to begin.",
             level: .beginner, image: "card-strength", schedule: [1: "fb-a", 3: "fb-b", 5: "fb-c"], routineIDs: ["fb-a", "fb-b", "fb-c"]),
        Plan(id: "ppl", titleAR: "دفع، سحب، أرجل", titleEN: "Push, pull, legs",
             blurbAR: "التقسيم الذي سمع به الجميع لسبب وجيه: دفع في يوم، وسحب في يوم، وأرجل في يوم، وراحة كاملة بينها.",
             blurbEN: "The split everyone has heard of, for good reason. Pressing, pulling and legs on their own days, with full rest in between.",
             level: .intermediate, image: "card-push", schedule: [1: "push", 3: "pull", 5: "legs"], routineIDs: ["push", "pull", "legs"]),
        Plan(id: "upper-lower", titleAR: "علوي وسفلي", titleEN: "Upper / lower",
             blurbAR: "أربعة أيام، كل عضلة مرتين في الأسبوع. يومان للعلوي ويومان للسفلي يتبادلان التمرين الأساسي فلا يملّ شيء.",
             blurbEN: "Four days, each muscle twice a week. Two upper and two lower days that swap the main lift, so nothing gets stale.",
             level: .intermediate, image: "card-pull", schedule: [1: "upper-a", 2: "lower-a", 4: "upper-b", 5: "lower-b"],
             routineIDs: ["upper-a", "lower-a", "upper-b", "lower-b"]),
        Plan(id: "5x5", titleAR: "قوة 5×5", titleEN: "5×5 strength",
             blurbAR: "خمس مجموعات من خمس تكرارات على تمارين البار، ثلاثة أيام في الأسبوع. تمارين قليلة وأوزان ثقيلة وزيادة صغيرة كل مرة.",
             blurbEN: "Five sets of five on the barbell lifts, three days a week. Few exercises, heavy weights, and a little more on the bar each time.",
             level: .beginner, image: "card-legs", schedule: [1: "5x5-a", 3: "5x5-b", 5: "5x5-c"], routineIDs: ["5x5-a", "5x5-b", "5x5-c"]),
        Plan(id: "home-bw", titleAR: "في البيت", titleEN: "At home",
             blurbAR: "بلا معدات: يومان بوزن الجسم يتناوبان ثلاث مرات في الأسبوع، لأيام السفر أو حين لا يتسع الوقت للنادي.",
             blurbEN: "No equipment: two bodyweight days alternating three times a week, for travel or days the gym is out of reach.",
             level: .beginner, image: "card-home", schedule: [1: "home-a", 3: "home-b", 5: "home-a"], routineIDs: ["home-a", "home-b"]),
    ]

    static func plan(_ id: String) -> Plan { plans.first { $0.id == id } ?? plans[0] }
}
