import Foundation

/// A read-only, already-worded picture of the user's log for the coach's tools. Built on the main
/// actor when a conversation starts; the model only ever sees what these lines say, nothing else.
struct CoachData: Sendable {
    struct Session: Sendable { let date: Date; let title: String; let minutes: Int; let volume: Double; let lines: [String] }
    struct Point: Sendable { let date: Date; let best: String; let e1rm: Double }

    let arabic: Bool
    let name: String
    let rule: String
    let plan: String
    let today: String
    let sessions: [Session]                     // newest first
    let history: [String: [Point]]              // exercise id → points, oldest first
    let names: [String: (ar: String, en: String)]
    let records: [String]
    let muscles: [String]
    let body: String
    let nutrition: String

    func t(_ ar: String, _ en: String) -> String { arabic ? ar : en }

    /// - Parameter arabic: the language the summary is worded in. The coach talks to Apple's model in
    ///   English when the model doesn't support Arabic yet (answers are translated on the device).
    @MainActor
    init(store: AzmStore, arabic: Bool) {
        self.arabic = arabic
        let L: (String, String) -> String = { a, e in arabic ? a : e }
        let exTitle: (Exercise) -> String = { arabic ? ($0.nameAR ?? $0.name) : $0.name }
        let rTitle: (Routine) -> String = { arabic ? $0.nameAR : $0.nameEN }
        let wd: (Int) -> String = { CoachData.weekday($0, arabic: arabic) }
        name = store.name
        rule = L(store.rule == .linear ? "تدرّج خطي" : "تدرّج مزدوج", store.rule == .linear ? "linear progression" : "double progression")
        let p = store.plan
        plan = L(p.titleAR, p.titleEN) + ": " + p.schedule.keys.sorted().compactMap { d in
            p.schedule[d].flatMap(store.routine).map { wd(d) + " " + rTitle($0) }
        }.joined(separator: ", ")
        if let r = store.todayRoutine {
            today = (store.trainedToday ? L("أنجز اليوم: ", "Done today: ") : L("اليوم: ", "Today: ")) + rTitle(r) + " (" +
                r.slots.compactMap { s in Catalogue.exercise(s.exerciseID).map { "\(exTitle($0)) \(s.sets)x\(s.seconds.map { "\($0)s" } ?? "\(s.reps)")" } }
                .joined(separator: ", ") + ")"
        } else if let n = store.nextRoutine {
            today = L("اليوم راحة. التالي ", "Rest day today. Next: ") + wd(n.weekday) + " " + rTitle(n.routine)
        } else { today = L("لا خطة", "No plan") }

        let sorted = store.workouts.sorted { $0.start > $1.start }
        sessions = sorted.prefix(30).map { w in
            Session(date: w.start, title: store.routine(w.routineID).map(rTitle) ?? "", minutes: w.minutes, volume: w.volume,
                    lines: w.entries.compactMap { e in
                        guard let ex = Catalogue.exercise(e.exerciseID) else { return nil }
                        let sets = e.sets.filter { !$0.warmup }.map { s -> String in
                            let v = s.seconds.map { "\($0)s" } ?? (s.weight > 0 ? "\(Fmt.kg(s.weight))x\(s.reps)" : "x\(s.reps)")
                            return s.done ? v : v + L(" لم تُؤدَّ", " missed")
                        }
                        return exTitle(ex) + ": " + sets.joined(separator: ", ")
                    })
        }
        var h: [String: [Point]] = [:]
        var n: [String: (String, String)] = [:]
        for w in sorted.reversed() {
            for e in w.entries {
                guard let ex = Catalogue.exercise(e.exerciseID) else { continue }
                n[ex.id] = (ex.nameAR ?? ex.name, ex.name)
                guard let best = e.workSets.max(by: { Strength.e1RM(weight: $0.weight, reps: $0.reps) < Strength.e1RM(weight: $1.weight, reps: $1.reps) }) else { continue }
                h[ex.id, default: []].append(Point(date: w.start, best: "\(Fmt.kg(best.weight))x\(best.reps)",
                                                   e1rm: Strength.e1RM(weight: best.weight, reps: best.reps)))
            }
        }
        history = h
        names = n
        var seen = Set<String>()
        records = store.allRecords.filter { $0.mark.kind == .weight && seen.insert($0.mark.exerciseID).inserted }.prefix(10).map {
            (Catalogue.exercise($0.mark.exerciseID).map(exTitle) ?? "") + " " + Fmt.kg($0.mark.value) + " kg, " + CoachData.day($0.date, arabic: arabic)
        }
        muscles = store.weeklyMuscleSets.map { Muscle.title($0.muscle, arabic: arabic) + " \($0.sets)" }
        let weights = store.bodyWeights.suffix(8)
        if let last = weights.last, let first = weights.first {
            body = L("الوزن الآن ", "Body weight now ") + num(last.kg, 1) + " kg; " + L("قبل \(weights.count) قياسات ", "\(weights.count) weigh-ins ago ") +
                num(first.kg, 1) + " kg; " + L("الهدف ", "goal ") + num(store.goalWeight, 1) + " kg"
        } else { body = L("لا أوزان مسجلة", "No weigh-ins logged") }
        let e = store.eatenToday
        nutrition = L("غذاء اليوم: ", "Food today: ") + "\(e.kcal)/\(store.nutrition.kcal) kcal, " +
            L("بروتين ", "protein ") + "\(e.protein)/\(store.nutrition.protein) g, " +
            L("كربوهيدرات ", "carbs ") + "\(e.carbs)/\(store.nutrition.carbs) g, " + L("دهون ", "fat ") + "\(e.fat)/\(store.nutrition.fat) g"
    }

    static func weekday(_ d: Int, arabic: Bool) -> String {
        let ar = ["الأحد", "الاثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت"]
        let en = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let i = max(0, min(6, d - 1))
        return arabic ? ar[i] : en[i]
    }

    /// "Mon 24 Nov" / "الاثنين 24/11": short, with Western digits, so the model doesn't spell dates out.
    static func day(_ date: Date, arabic: Bool) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.weekday, .day, .month], from: date)
        let en = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
        let w = weekday(c.weekday ?? 1, arabic: arabic)
        return arabic ? "\(w) \(c.day ?? 1)/\(c.month ?? 1)" : "\(w.prefix(3)) \(c.day ?? 1) \(en[(c.month ?? 1) - 1])"
    }

    // MARK: Answers for the tools (short: the on-device model's context is small)

    func recent(days: Int) -> String {
        let since = Calendar.current.date(byAdding: .day, value: -max(1, min(60, days)), to: .now) ?? .now
        let list = sessions.filter { $0.date >= since }
        guard !list.isEmpty else { return t("لا حصص في هذه الفترة.", "No sessions in this period.") }
        let minutes = list.reduce(0) { $0 + $1.minutes }, volume = list.reduce(0) { $0 + $1.volume }
        let head = t("الملخص: \(list.count) حصص، \(minutes) دقيقة، حجم \(num(volume)) كجم.",
                     "Summary: \(list.count) sessions, \(minutes) minutes, \(num(volume)) kg total volume.")
        return head + "\n" + list.prefix(6).map { s in
            "\(CoachData.day(s.date, arabic: arabic)) | \(s.title) | \(s.minutes) min | \(num(s.volume)) kg\n" + s.lines.map { "  " + $0 }.joined(separator: "\n")
        }.joined(separator: "\n") + (list.count > 6 ? t("\n(و\(list.count - 6) حصص أقدم)", "\n(+\(list.count - 6) older)") : "")
    }

    func progress(of query: String) -> String {
        let q = query.studioSearchKey
        let match = names.first { _, v in v.ar.studioSearchKey.contains(q) || v.en.studioSearchKey.contains(q) || q.contains(v.ar.studioSearchKey) }
            ?? names.first { _, v in q.split(separator: " ").contains { w in w.count > 2 && (v.ar.studioSearchKey.contains(w) || v.en.studioSearchKey.contains(w)) } }
        guard let (id, n) = match, let pts = history[id], !pts.isEmpty else {
            return t("لا سجل لهذا التمرين. التمارين المسجلة: ", "No history for that move. Logged moves: ") +
                names.values.map { arabic ? $0.ar : $0.en }.joined(separator: "، ")
        }
        let first = pts.first!.e1rm, last = pts.last!.e1rm
        let weeks = max(1, Int((pts.last!.date.timeIntervalSince(pts.first!.date) / (7 * 86400)).rounded()))
        let recent = pts.suffix(3).map(\.e1rm)
        let recentChange = (recent.last ?? 0) - (recent.first ?? 0)
        let trend = recentChange > 1 ? t("صاعد", "RISING") : recentChange < -1 ? t("هابط", "FALLING") : t("ثابت", "FLAT (stalled)")
        let verdict = t("الاتجاه في آخر 3 حصص: \(trend). المدة: \(weeks) أسابيع، \(pts.count) حصص. ",
                        "Trend over the last 3 sessions: \(trend). Span: \(weeks) weeks, \(pts.count) sessions. ")
        return verdict + (arabic ? n.ar : n.en) + ": " + pts.suffix(8).map { "\(CoachData.day($0.date, arabic: arabic)) \($0.best) (e1RM \(Fmt.kg($0.e1rm.rounded())))" }.joined(separator: "; ")
            + t(". التغير في 1RM التقديري خلال \(weeks) أسابيع: ", ". Est. 1RM change over those \(weeks) weeks: ") + (last >= first ? "+" : "") + Fmt.kg((last - first).rounded()) + " kg"
    }

    var overview: String {
        t("الاسم: ", "Name: ") + name + "\n" + t("الخطة: ", "Plan: ") + plan + "\n" + today + "\n" +
        t("قاعدة التدرج: ", "Progression: ") + rule + "\n" + t("مجموعات العمل لكل عضلة في 7 أيام: ", "Work sets per muscle, last 7 days: ") +
        (muscles.isEmpty ? "-" : muscles.joined(separator: "، "))
    }

    var recordsText: String { records.isEmpty ? t("لا أرقام قياسية بعد.", "No records yet.") : records.joined(separator: "\n") }
    var bodyText: String { body + "\n" + nutrition }
}
