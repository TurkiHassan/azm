import Foundation

/// The guided session, openGym's flow: today's workout starts itself, weights come pre-filled from
/// last time (by the progression rule), a ticked set starts the rest timer, and records are caught
/// the moment they happen.
extension AzmStore {
    /// Your own past entries for one exercise, newest first. The illustrative sample history
    /// is left out: it can fill a chart, but it must not set your next weight or your records.
    func history(for exerciseID: String) -> [LoggedEntry] {
        realWorkouts.sorted { $0.start > $1.start }.flatMap { $0.entries.filter { $0.exerciseID == exerciseID } }
    }

    var realWorkouts: [Workout] { workouts.filter { !$0.sample } }

    func prescription(for slot: Slot) -> Prescription? {
        guard let ex = Catalogue.exercise(slot.exerciseID) else { return nil }
        return Progression.next(for: slot, exercise: ex, history: history(for: slot.exerciseID), rule: rule,
                                startWeight: SampleSeed.startWeight(slot.exerciseID))
    }

    func startSession(_ routine: Routine) {
        restTotal = routine.rest
        var entries: [LoggedEntry] = []
        for slot in routine.slots {
            guard let ex = Catalogue.exercise(slot.exerciseID), let p = prescription(for: slot) else { continue }
            var sets = Warmup.ramp(work: p.weight, exercise: ex)
            for _ in 0..<slot.sets {
                sets.append(LoggedSet(weight: p.weight, reps: p.seconds == nil ? p.reps : 0, seconds: p.seconds))
            }
            entries.append(LoggedEntry(exerciseID: slot.exerciseID, target: Slot(exerciseID: slot.exerciseID, sets: slot.sets,
                                                                                  reps: p.reps, seconds: p.seconds), sets: sets,
                                       reason: p.reason, trend: p.move == .increase ? 1 : p.move == .deload ? -1 : 0))
        }
        session = Workout(routineID: routine.id, start: .now, entries: entries)
        lastRecords = []
        restUntil = nil
        save()
        LiveSession.shared.start(self)
        Reminders.shared.askBeforeFirstRest()
    }

    /// The next undone set as an object, or nil once every set is done.
    var nextSetLoad: ToolLoad? {
        for e in session?.entries ?? [] {
            guard let set = e.sets.first(where: { !$0.done }), let ex = Catalogue.exercise(e.exerciseID) else { continue }
            return ToolLoad(exercise: ex, set: set)
        }
        return nil
    }

    /// What comes next, worded for the Live Activity and the rest notification.
    func nextSetText() -> (exercise: String, detail: String) {
        guard let w = session else { return ("", "") }
        for e in w.entries {
            guard let i = e.sets.firstIndex(where: { !$0.done }), let ex = Catalogue.exercise(e.exerciseID) else { continue }
            let s = e.sets[i]
            let n = e.sets[..<i].filter { !$0.warmup }.count + 1
            let of = e.sets.filter { !$0.warmup }.count
            let load: String
            if let sec = s.seconds { load = T("\(sec) ث", "\(sec) s") }
            else if s.weight > 0 { load = "\(Fmt.kg(s.weight)) " + T("كجم", "kg") + " × \(s.reps)" }
            else { load = T("\(s.reps) تكرار", "\(s.reps) reps") }
            let which = s.warmup ? T("إحماء", "warm-up") : T("مجموعة \(n) من \(of)", "set \(n) of \(of)")
            return (ex.title, load + " · " + which)
        }
        return (T("أنهيت كل المجموعات", "Every set done"), "")
    }

    /// Keeps the rest notification and the Live Activity in step with the session.
    func restDidChange() {
        Reminders.shared.scheduleRestEnd(at: restUntil, next: restUntil == nil ? nil : {
            let n = nextSetText(); return n.detail.isEmpty ? n.exercise : n.exercise + " · " + n.detail
        }())
        LiveSession.shared.update(self)
    }

    /// Ticks or unticks a set. A tick starts the rest timer and checks for records.
    func toggleSet(entry e: Int, set s: Int) {
        guard var w = session, w.entries.indices.contains(e), w.entries[e].sets.indices.contains(s) else { return }
        var set = w.entries[e].sets[s]
        set.done.toggle()
        w.entries[e].sets[s] = set
        let exID = w.entries[e].exerciseID
        let fresh = rereadRecords(&w, marking: set.done ? (e, s) : nil)
        session = w

        if set.done {
            Feedback.play(.pluck)
            if !fresh.isEmpty {
                lastRecords = fresh
                recordPulse += 1
            }
            let isLastOfAll = w.entries.allSatisfy { $0.sets.allSatisfy(\.done) }
            // Warm-ups rest too: a tick that starts no countdown reads as a broken timer.
            restUntil = isLastOfAll ? nil : .now.addingTimeInterval(TimeInterval(restTotal))
        } else {
            restUntil = nil
            if exID == lastRecords.first?.exerciseID { lastRecords = [] }
        }
        save()
        restDidChange()
    }

    /// Records are re-read for the whole session, against your real history, so unticking,
    /// correcting or deleting a set gives or takes a trophy honestly. Returns the marks of the
    /// set at `marking`, if any.
    @discardableResult
    func rereadRecords(_ w: inout Workout, marking: (Int, Int)? = nil) -> [RecordMark] {
        w.records = []
        var bases: [String: RecordBaseline] = [:]
        var fresh: [RecordMark] = []
        let history = realWorkouts
        for (ei, entry) in w.entries.enumerated() {
            var base = bases[entry.exerciseID] ?? Records.baseline(entry.exerciseID, in: history)
            for (si, st) in entry.sets.enumerated() {
                let marks = Records.marks(for: st, exerciseID: entry.exerciseID, base: base)
                w.records.append(contentsOf: marks)
                if let m = marking, m.0 == ei, m.1 == si { fresh = marks }
                base.absorb(st)
            }
            bases[entry.exerciseID] = base
        }
        return fresh
    }

    func updateSet(entry e: Int, set s: Int, weight: Double? = nil, reps: Int? = nil, seconds: Int? = nil) {
        guard var w = session, w.entries.indices.contains(e), w.entries[e].sets.indices.contains(s) else { return }
        if let weight { w.entries[e].sets[s].weight = max(0, weight) }
        if let reps { w.entries[e].sets[s].reps = max(0, reps) }
        if let seconds, w.entries[e].sets[s].seconds != nil { w.entries[e].sets[s].seconds = max(1, seconds) }
        if w.entries[e].sets[s].done { rereadRecords(&w) }
        session = w
        save()
        LiveSession.shared.update(self)
    }

    /// A change of equipment should not require editing every remaining set by hand.
    func copyToRemainingSets(entry index: Int, from setIndex: Int) {
        guard var workout = session, var entry = workout.entries[safe: index],
              let source = entry.sets[safe: setIndex], !source.warmup else { return }
        for i in entry.sets.indices where i > setIndex && !entry.sets[i].done && !entry.sets[i].warmup {
            entry.sets[i].weight = source.weight
            entry.sets[i].reps = source.reps
            entry.sets[i].seconds = source.seconds
        }
        workout.entries[index] = entry
        session = workout
        save()
        restDidChange()
    }

    /// Adds a work set like the last one, or uses the exercise target if all work sets were removed.
    func addSet(entry e: Int) {
        guard var workout = session, var entry = workout.entries[safe: e] else { return }

        let newSet: LoggedSet
        if let last = entry.sets.last(where: { !$0.warmup }) {
            newSet = LoggedSet(weight: last.weight, reps: last.reps, seconds: last.seconds)
        } else {
            guard let target = prescription(for: entry.target) else { return }
            newSet = LoggedSet(weight: target.weight, reps: entry.target.reps, seconds: entry.target.seconds)
        }

        entry.sets.append(newSet)
        entry.target.sets = entry.sets.count { !$0.warmup }
        workout.entries[e] = entry
        session = workout
        save()
        restDidChange()
    }

    /// Removes the last unfinished work set.
    func removeOpenSet(entry e: Int) {
        guard let entry = session?.entries[safe: e],
              let index = entry.sets.lastIndex(where: { !$0.warmup && !$0.done }) else { return }
        removeSet(entry: e, set: index)
    }

    func removeSet(entry e: Int, set s: Int) {
        guard var workout = session, var entry = workout.entries[safe: e],
              let set = entry.sets[safe: s] else { return }

        entry.sets.remove(at: s)
        if !set.warmup {
            entry.target.sets = max(1, entry.sets.count { !$0.warmup })
        }
        workout.entries[e] = entry
        if set.done { rereadRecords(&workout) }
        if workout.entries.allSatisfy({ $0.sets.allSatisfy(\.done) }) { restUntil = nil }
        session = workout
        save()
        restDidChange()
    }

    func adjustRest(by seconds: Int) {
        guard let until = restUntil else { return }
        let next = until.addingTimeInterval(TimeInterval(seconds))
        restUntil = next > .now ? next : nil
        save()
        restDidChange()
    }

    func skipRest() {
        restUntil = nil
        save()
        restDidChange()
    }

    /// Saves the session to the log. Unticked sets are kept as what they were: not done.
    @discardableResult
    func finishSession() -> Workout? {
        guard var w = session else { return nil }
        w.end = .now
        rereadRecords(&w)
        workouts.append(w)
        session = nil
        restUntil = nil
        saveNow()
        Reminders.shared.scheduleRestEnd(at: nil, next: nil)
        LiveSession.shared.end()
        // Apple Health gets only a workout with at least one finished work set, and never more
        // time than twice the plan's length: a session left open overnight isn't eight hours of
        // lifting (App Review §5.1.3: health data must be accurate).
        if healthOn, w.entries.contains(where: { $0.sets.contains { $0.done && !$0.warmup } }) {
            var export = w
            let plan = Double(routine(w.routineID)?.minutes ?? 60) * 60
            if export.duration > plan * 2 { export.end = export.start.addingTimeInterval(plan * 2) }
            let kcal = export.kcal(bodyWeight: bodyWeight), title = routine(w.routineID)?.title ?? ""
            Task { await HealthService.shared.save(workout: export, kcal: kcal, title: title) }
        }
        return w
    }

    func discardSession() {
        session = nil
        restUntil = nil
        lastRecords = []
        saveNow()
        Reminders.shared.scheduleRestEnd(at: nil, next: nil)
        LiveSession.shared.end()
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
}
