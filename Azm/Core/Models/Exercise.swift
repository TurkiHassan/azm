import Foundation

/// One exercise from openGym's catalogue (catalogue/exercises/<id>.json + i18n/ar.json),
/// bundled as Resources/Data/exercises.json. The id is openGym's permanent number.
struct Exercise: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let nameAR: String?
    let bodyPart: String
    let equipment: String
    let target: String
    let secondary: [String]
    let category: String?
    let desc: String?
    let descAR: String?
    let steps: [String]
    let stepsAR: [String]

    var title: String {
        if isAR, let nameAR, !nameAR.isEmpty { return nameAR }
        return name.prefix(1).uppercased() + name.dropFirst()
    }
    var summary: String { (isAR ? descAR : desc) ?? desc ?? "" }
    var instructions: [String] { isAR && !stepsAR.isEmpty ? stepsAR : steps }

    enum Mode { case reps, time, cardio }
    /// Holds are timed; conditioning moves are timed intervals; everything else is reps.
    var mode: Mode {
        if ["0463", "0715"].contains(id) { return .time }
        if target == "cardiovascular system" { return .cardio }
        return .reps
    }

    var isBodyweight: Bool { equipment == "body weight" }
    var isBarbell: Bool { equipment == "barbell" }

    /// The smallest sensible load step (openGym exercises.js defaultIncrement, simplified).
    var increment: Double {
        switch equipment {
        case "barbell": return ["upper legs", "back"].contains(bodyPart) && target != "upper back" ? 5 : 2.5
        case "dumbbell", "kettlebell": return 2
        case "cable": return 2.5
        case "leverage machine", "sled machine": return 5
        default: return 0
        }
    }

    /// Which of the app's photographed movement patterns illustrates this exercise.
    var thumb: String {
        switch target {
        case "pectorals": return id == "0662" || id == "0251" ? "ex-pushup" : "ex-press"
        case "upper back": return "ex-row"
        case "lats": return "ex-pull"
        case "quads": return equipment.contains("machine") ? "ex-machine" : "ex-squat"
        case "hamstrings", "glutes": return equipment.contains("machine") ? "ex-machine" : "ex-hinge"
        case "front delts", "side delts": return "ex-shoulder"
        case "biceps", "triceps": return "ex-arms"
        case "calves": return "ex-machine"
        case "abs", "obliques", "spine": return "ex-plank"
        case "cardiovascular system": return "ex-squat"
        default: return "ex-press"
        }
    }

    var targetTitle: String { Muscle.title(target) }
    var equipmentTitle: String { Muscle.equipment(equipment) }
}

/// Muscle and equipment words in both languages.
enum Muscle {
    static func title(_ key: String) -> String { title(key, arabic: isAR) }

    static func title(_ key: String, arabic: Bool) -> String {
        let map: [String: (String, String)] = [
            "pectorals": ("الصدر", "Chest"), "upper chest": ("أعلى الصدر", "Upper chest"), "chest": ("الصدر", "Chest"),
            "upper back": ("أعلى الظهر", "Upper back"), "lats": ("الظهر العريض", "Lats"), "rhomboids": ("المعينية", "Rhomboids"),
            "traps": ("الترابيس", "Traps"), "lower back": ("أسفل الظهر", "Lower back"), "spine": ("الظهر", "Spine"),
            "quads": ("الفخذ الأمامي", "Quads"), "quadriceps": ("الفخذ الأمامي", "Quads"), "hamstrings": ("الفخذ الخلفي", "Hamstrings"),
            "glutes": ("الأرداف", "Glutes"), "calves": ("السمانة", "Calves"), "soleus": ("النعلية", "Soleus"),
            "adductors": ("الضامّة", "Adductors"), "hip flexors": ("ثانيات الورك", "Hip flexors"),
            "front delts": ("الكتف الأمامي", "Front delts"), "side delts": ("الكتف الجانبي", "Side delts"),
            "rear delts": ("الكتف الخلفي", "Rear delts"), "biceps": ("البايسبس", "Biceps"), "triceps": ("الترايسبس", "Triceps"),
            "forearms": ("الساعد", "Forearms"), "abs": ("البطن", "Abs"), "abdominals": ("البطن", "Abs"),
            "obliques": ("الخواصر", "Obliques"), "core": ("الجذع", "Core"), "ankle stabilizers": ("مثبّتات الكاحل", "Ankles"),
            "cardiovascular system": ("القلب والتحمّل", "Cardio"),
        ]
        guard let m = map[key] else { return key }
        return arabic ? m.0 : m.1
    }

    static func equipment(_ key: String) -> String {
        let map: [String: (String, String)] = [
            "barbell": ("بار", "Barbell"), "dumbbell": ("دمبل", "Dumbbell"), "cable": ("كابل", "Cable"),
            "body weight": ("وزن الجسم", "Bodyweight"), "kettlebell": ("كيتل بل", "Kettlebell"),
            "leverage machine": ("جهاز", "Machine"), "sled machine": ("جهاز ضغط", "Sled"),
        ]
        guard let m = map[key] else { return key }
        return T(m.0, m.1)
    }
}
