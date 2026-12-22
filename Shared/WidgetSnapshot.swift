import Foundation

/// What the widgets show, written by the app into the shared App Group after every change.
/// Widgets never read the app's own log: they only see this small, already-worded summary.
struct WidgetSnapshot: Codable, Equatable {
    static let appGroup = "group.com.turki.azm"
    private static let file = "widget-snapshot.json"

    var arabic = true
    var name = ""
    var progress = 0.0            // today's ring, 0…1
    var steps = 0
    var kcal = 0
    var minutes = 0
    var today: Day?               // nil on a rest day
    var trainedToday = false
    var next: Day?                // next scheduled day after today
    var nextWeekday = ""
    var week: [Double] = Array(repeating: 0, count: 7)   // minutes per day, Sunday first
    var weekLetters: [String] = ["ح", "ن", "ث", "ر", "خ", "ج", "س"]
    var trained: [Bool] = Array(repeating: false, count: 7)
    var todayIndex = 0
    var sessions = 0
    var planDays = 3
    var streak = 0
    var lastRecord: Record?
    var updated = Date.now
    /// The local day the numbers above belong to.
    var day: Date? = nil
    /// The plan's routine for each weekday, Sunday first (nil = rest), so the widget can show
    /// tomorrow's workout after midnight without the app running.
    var schedule: [Day?]? = nil

    struct Day: Codable, Equatable {
        var title: String
        var moves: Int
        var minutes: Int
        var image: String
        var firstMoves: [String]
        /// The day's lead lift as the widget says it ("60", "kg", "Barbell bench press") and the name of its
        /// picture. Optional so a summary saved by an earlier version still decodes.
        var amount: String? = nil
        var unit: String? = nil
        var lift: String? = nil
        var art: String? = nil
    }

    struct Record: Codable, Equatable {
        var exercise: String
        var kg: Double
    }

    static var url: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?.appendingPathComponent(file)
    }

    static func load() -> WidgetSnapshot? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func save() {
        guard let url = Self.url, let data = try? JSONEncoder().encode(self) else { return }
        try? data.write(to: url, options: .atomic)
    }

    func t(_ ar: String, _ en: String) -> String { arabic ? ar : en }

    /// The workout to talk about: today's until it is done, then the next one.
    var lead: Day? { trainedToday ? (next ?? today) : (today ?? next) }

    /// This snapshot as it should read on `date`. Same day: unchanged. A later day: yesterday's
    /// steps, minutes, energy and ring are zeroed (the app hasn't measured today yet), today's
    /// and the next workout come from the schedule, and a new week clears the week row.
    func rolled(to date: Date, calendar cal: Calendar = .current) -> WidgetSnapshot {
        guard let day, !cal.isDate(day, inSameDayAs: date), date > day else { return self }
        var s = self
        s.progress = 0; s.steps = 0; s.kcal = 0; s.minutes = 0
        s.trainedToday = false
        let wd = cal.component(.weekday, from: date)          // 1 = Sunday
        s.todayIndex = wd - 1
        s.day = cal.startOfDay(for: date)
        if let schedule, schedule.count == 7 {
            s.today = schedule[wd - 1]
            s.next = nil; s.nextWeekday = ""
            for offset in 1...7 {
                let next = (wd - 1 + offset) % 7
                if let d = schedule[next] {
                    s.next = d
                    s.nextWeekday = Self.weekdayNames(arabic)[next]
                    break
                }
            }
        }
        let weekStart = { (d: Date) in cal.dateInterval(of: .weekOfYear, for: d)?.start }
        if weekStart(day) != weekStart(date) {
            s.week = Array(repeating: 0, count: 7)
            s.trained = Array(repeating: false, count: 7)
            s.sessions = 0
        }
        return s
    }

    private static func weekdayNames(_ arabic: Bool) -> [String] {
        arabic ? ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
               : ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    }

    /// Before the app has run: no progress, no workout claimed.
    static var empty: WidgetSnapshot {
        var s = WidgetSnapshot()
        s.arabic = Locale.preferredLanguages.first?.hasPrefix("ar") ?? true
        return s
    }

    /// A believable preview for the widget gallery.
    static let preview = WidgetSnapshot(
        arabic: true, name: "خالد", progress: 0.62, steps: 7420, kcal: 380, minutes: 42,
        today: Day(title: "يوم الدفع", moves: 6, minutes: 40, image: "w-card-push",
                   firstMoves: ["بنش برس بالبار", "بنش برس مائل للأعلى", "ضغط فوق الرأس"],
                   amount: "60", unit: "كجم", lift: "بنش برس بالبار", art: "bar-60"),
        trainedToday: false, next: Day(title: "يوم السحب", moves: 5, minutes: 35, image: "w-card-pull", firstMoves: []),
        nextWeekday: "الثلاثاء", week: [0.7, 0, 0.8, 0, 0.9, 0, 0], trained: [true, false, true, false, true, false, false],
        todayIndex: 5, sessions: 3, planDays: 3, streak: 4, lastRecord: Record(exercise: "سكوات كامل بالبار", kg: 100))
}
