import Foundation

enum MealSlot: String, Codable, CaseIterable {
    case breakfast, lunch, dinner, snack
    var title: String {
        switch self {
        case .breakfast: T("الفطور", "Breakfast")
        case .lunch: T("الغداء", "Lunch")
        case .dinner: T("العشاء", "Dinner")
        case .snack: T("وجبة خفيفة", "Snack")
        }
    }
}

/// A food the log sheet offers. Values are per serving, rounded, from common nutrition tables.
struct Food: Codable, Hashable, Identifiable {
    var id: String
    var nameAR: String
    var nameEN: String
    var kcal: Int
    var carbs: Int
    var protein: Int
    var fat: Int
    var image: String?

    var title: String { T(nameAR, nameEN) }
    /// A meal logged before its food had a photo takes the library's.
    var picture: String? { image ?? FoodLibrary.food(id)?.image }

    func portion(_ servings: Double) -> Food {
        var result = self
        result.kcal = Int((Double(kcal) * servings).rounded())
        result.carbs = Int((Double(carbs) * servings).rounded())
        result.protein = Int((Double(protein) * servings).rounded())
        result.fat = Int((Double(fat) * servings).rounded())
        return result
    }
}

struct MealLog: Codable, Hashable, Identifiable {
    var id = UUID()
    var date: Date
    var slot: MealSlot
    var food: Food
    var eaten: Bool
    /// Added by the illustrative history at first launch. Optional so older saves still decode
    /// (as real entries).
    var sample: Bool? = nil
    /// Older logs store one serving. Keep the original values to avoid rounding drift on edits.
    var servings: Double? = nil
    var portion: Food { food.portion(servings ?? 1) }
}

struct NutritionGoal: Codable, Hashable {
    var kcal = 2200
    var carbs = 240
    var protein = 150
    var fat = 70
}

enum FoodLibrary {
    static let all: [Food] = [
        Food(id: "oats", nameAR: "شوفان بالفواكه", nameEN: "Oatmeal with fruit", kcal: 450, carbs: 72, protein: 14, fat: 11, image: "meal-oats"),
        Food(id: "chicken", nameAR: "سلطة دجاج مشوي", nameEN: "Grilled chicken salad", kcal: 550, carbs: 28, protein: 48, fat: 24, image: "meal-chicken"),
        Food(id: "salmon", nameAR: "سلمون مع خضار", nameEN: "Salmon with veggies", kcal: 520, carbs: 34, protein: 40, fat: 22, image: "meal-salmon"),
        Food(id: "yogurt", nameAR: "زبادي يوناني", nameEN: "Greek yogurt", kcal: 180, carbs: 16, protein: 17, fat: 5, image: "meal-yogurt"),
        Food(id: "kabsa", nameAR: "كبسة دجاج (صحن)", nameEN: "Chicken kabsa (plate)", kcal: 680, carbs: 82, protein: 42, fat: 18, image: "meal-kabsa"),
        Food(id: "dates", nameAR: "تمر (3 حبات)", nameEN: "Dates (3)", kcal: 70, carbs: 18, protein: 1, fat: 0, image: "meal-dates"),
        Food(id: "laban", nameAR: "لبن (كوب)", nameEN: "Laban (cup)", kcal: 120, carbs: 12, protein: 8, fat: 4, image: "meal-laban"),
        Food(id: "eggs", nameAR: "بيض مسلوق (2)", nameEN: "Boiled eggs (2)", kcal: 155, carbs: 1, protein: 13, fat: 11, image: "meal-eggs"),
        Food(id: "shake", nameAR: "مخفوق بروتين", nameEN: "Protein shake", kcal: 160, carbs: 6, protein: 30, fat: 2, image: "meal-shake"),
        Food(id: "foul", nameAR: "فول مدمس", nameEN: "Foul medames", kcal: 320, carbs: 40, protein: 18, fat: 9, image: "meal-foul"),
    ]

    static func food(_ id: String) -> Food? { all.first { $0.id == id } }
}
