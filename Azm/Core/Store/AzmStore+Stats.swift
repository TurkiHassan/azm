import Foundation

/// Read-only numbers for Home and Progress, all derived from the log.
extension AzmStore {
    private var cal: Calendar { Calendar.current }

    func workouts(on day: Date) -> [Workout] { workouts.filter { cal.isDate($0.start, inSameDayAs: day) } }

    func minutes(on day: Date) -> Int { workouts(on: day).reduce(0) { $0 + $1.minutes } }

    func workoutKcal(on day: Date) -> Int { workouts(on: day).reduce(0) { $0 + $1.kcal(bodyWeight: bodyWeight) } }

    /// The last seven days, oldest first, ending today.
    var lastSevenDays: [Date] {
        let today = cal.startOfDay(for: .now)
        return (0..<7).reversed().compactMap { cal.date(byAdding: .day, value: -$0, to: today) }
    }

    /// The current week, Sunday first (the Saudi week).
    var thisWeek: [Date] {
        var c = Calendar(identifier: .gregorian); c.firstWeekday = 1
        let start = c.dateInterval(of: .weekOfYear, for: .now)?.start ?? cal.startOfDay(for: .now)
        return (0..<7).compactMap { c.date(byAdding: .day, value: $0, to: start) }
    }

    var sessionsThisWeek: Int { thisWeek.filter { !workouts(on: $0).isEmpty }.count }

    /// Weeks in a row (counting back from last week, plus this one if already met) where the plan's
    /// days were all trained. A short honest rule, like openGym's streak-rule.js.
    var weekStreak: Int {
        let need = plan.daysPerWeek
        guard need > 0 else { return 0 }
        var c = Calendar(identifier: .gregorian); c.firstWeekday = 1
        var streak = sessionsThisWeek >= need ? 1 : 0
        var cursor = c.date(byAdding: .weekOfYear, value: -1, to: .now) ?? .now
        for _ in 0..<52 {
            guard let iv = c.dateInterval(of: .weekOfYear, for: cursor) else { break }
            let days = Set(workouts.filter { $0.start >= iv.start && $0.start < iv.end }.map { c.startOfDay(for: $0.start) }).count
            if days >= need { streak += 1 } else { break }
            cursor = c.date(byAdding: .weekOfYear, value: -1, to: cursor) ?? cursor
        }
        return streak
    }

    /// Best estimated 1RM per session for one lift, oldest first.
    func e1rmSeries(_ exerciseID: String) -> [(date: Date, value: Double)] {
        workouts.sorted { $0.start < $1.start }.compactMap { w in
            let best = w.entries.filter { $0.exerciseID == exerciseID }
                .flatMap(\.workSets).map { Strength.e1RM(weight: $0.weight, reps: $0.reps) }.max()
            return best.map { (w.start, $0) }
        }
    }

    /// Records ever earned, newest first.
    var allRecords: [(date: Date, mark: RecordMark)] {
        workouts.sorted { $0.start > $1.start }.flatMap { w in w.records.map { (w.start, $0) } }
    }

    /// Work sets per muscle over the last seven days: openGym's muscle map, as a list.
    var weeklyMuscleSets: [(muscle: String, sets: Int)] {
        let since = cal.date(byAdding: .day, value: -7, to: .now) ?? .now
        var counts: [String: Int] = [:]
        for w in workouts where w.start >= since {
            for e in w.entries {
                guard let ex = Catalogue.exercise(e.exerciseID) else { continue }
                counts[ex.target, default: 0] += e.workSets.count
            }
        }
        return counts.map { ($0.key, $0.value) }.sorted { $0.sets > $1.sets }
    }

    var lifetimeVolume: Double { workouts.reduce(0) { $0 + $1.volume } }
}
