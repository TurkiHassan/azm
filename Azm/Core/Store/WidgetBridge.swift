import ActivityKit
import Foundation
import WidgetKit

/// Writes the widget snapshot after every save and asks WidgetKit to redraw (only when it changed).
@MainActor
enum WidgetBridge {
    private static var last: WidgetSnapshot?

    static func publish(_ store: AzmStore, steps: StepCounter) {
        var s = WidgetSnapshot()
        s.arabic = isAR
        s.name = store.name
        s.steps = steps.today
        s.minutes = store.minutes(on: .now)
        s.kcal = steps.activeKcal ?? (store.workoutKcal(on: .now) + Int(Double(steps.today) * 0.04))
        let parts = [Double(s.minutes) / Double(max(1, store.minutesGoal)), Double(s.kcal) / 600,
                     Double(s.steps) / Double(max(1, store.stepGoal)), Double(s.minutes + s.steps / 110) / 90]
        s.progress = parts.map { min(1, $0) }.reduce(0, +) / Double(parts.count)
        s.today = store.todayRoutine.map(day)
        s.trainedToday = store.trainedToday
        if let n = store.nextRoutine { s.next = day(n.routine); s.nextWeekday = Fmt.weekdayName(n.weekday) }
        let week = store.thisWeek
        let mins = week.map { Double(store.minutes(on: $0)) }
        let top = max(mins.max() ?? 1, Double(store.minutesGoal))
        s.week = mins.map { $0 / top }
        s.trained = mins.map { $0 > 0 }
        s.weekLetters = Fmt.weekdayLetters
        s.todayIndex = week.firstIndex { Calendar.current.isDateInToday($0) } ?? 0
        s.sessions = store.sessionsThisWeek
        s.planDays = store.plan.daysPerWeek
        s.streak = store.weekStreak
        s.day = Calendar.current.startOfDay(for: .now)
        s.schedule = (1...7).map { wd in store.plan.schedule[wd].flatMap(store.routine).map(day) }
        if let r = store.allRecords.first(where: { $0.mark.kind == .weight }) {
            s.lastRecord = .init(exercise: Catalogue.exercise(r.mark.exerciseID)?.title ?? "", kg: r.mark.value)
        }
        var compare = s; compare.updated = last?.updated ?? s.updated
        guard compare != last else { return }
        s.save()
        last = s
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func day(_ r: Routine) -> WidgetSnapshot.Day {
        .init(title: r.title, moves: r.slots.count, minutes: r.minutes, image: "w-" + r.image,
              firstMoves: r.slots.prefix(3).compactMap { Catalogue.exercise($0.exerciseID)?.title })
    }
}

/// The session's Live Activity: started with the workout, updated on every tick and rest change, ended at finish.
@MainActor
final class LiveSession {
    static let shared = LiveSession()
    private var activity: Activity<SessionActivityAttributes>?

    func start(_ store: AzmStore) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, let w = store.session else { return }
        end()
        let attrs = SessionActivityAttributes(routine: store.routine(w.routineID)?.title ?? "", started: w.start, arabic: isAR)
        activity = try? Activity.request(attributes: attrs, content: .init(state: state(store), staleDate: store.restUntil), pushType: nil)
    }

    func update(_ store: AzmStore) {
        guard let activity, store.session != nil else { return }
        // Stale when the rest ends: the app may be suspended then, so iOS redraws the activity
        // itself (isStale) and swaps the frozen countdown for the workout's elapsed time.
        let content = ActivityContent(state: state(store), staleDate: store.restUntil)
        Task { await activity.update(content) }
    }

    func end() {
        guard let activity else { return }
        self.activity = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// Ends Live Activities left over from a previous launch that no longer have a session.
    func cleanUp(hasSession: Bool) {
        guard !hasSession else { return }
        for a in Activity<SessionActivityAttributes>.activities { Task { await a.end(nil, dismissalPolicy: .immediate) } }
    }

    /// At launch with a session still open: keep the Live Activity the last launch started (and
    /// end any extras), or start one if there is none.
    func resume(_ store: AzmStore) {
        let existing = Activity<SessionActivityAttributes>.activities
        guard let keep = existing.first else { start(store); return }
        for extra in existing.dropFirst() { Task { await extra.end(nil, dismissalPolicy: .immediate) } }
        activity = keep
        update(store)
    }

    private func state(_ store: AzmStore) -> SessionActivityAttributes.ContentState {
        let w = store.session
        let all = w?.entries.flatMap(\.sets).filter { !$0.warmup } ?? []
        let (exercise, detail) = store.nextSetText()
        return .init(restEnds: store.restUntil, restTotal: store.restTotal, exercise: exercise, detail: detail,
                     done: all.filter(\.done).count, total: all.count)
    }
}
