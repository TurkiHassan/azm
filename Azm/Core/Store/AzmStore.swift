import Foundation
import Observation

/// Everything the user owns, kept on the device in a JSON file (like openGym's per-user state file).
/// The training log has no account and no server. It rides in the phone's own iCloud Backup like
/// any app's data, except weights imported from Apple Health, which live in a second file that
/// backups skip.
@MainActor
@Observable
final class AzmStore {
    // Profile and plan
    var name: String
    var planID: String
    var rule: Progression.Rule
    var onboarded: Bool
    var bodyWeights: [BodyWeightEntry]
    var goalWeight: Double
    var stepGoal: Int
    var minutesGoal: Int

    // Your own days and edits to the built-in ones (same id overrides the catalogue), and your own week.
    var customRoutines: [Routine]
    var customSchedule: [Int: String]

    // Reminders
    var remindersOn: Bool
    var reminderMinutes: Int   // minutes after midnight
    var healthOn: Bool

    // Log
    var workouts: [Workout]
    var meals: [MealLog]
    var nutrition: NutritionGoal

    // The running session (also saved, so a closed app picks up where you were)
    var session: Workout?
    var restUntil: Date?
    var restTotal: Int = 90
    var lastRecords: [RecordMark] = []
    var recordPulse = 0

    var hasSample: Bool {
        workouts.contains { $0.sample } || meals.contains { $0.sample == true } || bodyWeights.contains { $0.sample == true }
    }
    var plan: Plan {
        guard planID == Plan.customID else { return Catalogue.plan(planID) }
        let ids = customSchedule.keys.sorted().compactMap { customSchedule[$0] }
        var unique: [String] = []
        for id in ids where !unique.contains(id) { unique.append(id) }
        return Plan(id: Plan.customID, titleAR: "خطتي الخاصة", titleEN: "My own plan",
                    blurbAR: "أيامك وتمارينك كما بنيتها.", blurbEN: "Your days and moves, as you built them.",
                    level: .intermediate, image: unique.first.flatMap { routine($0)?.image } ?? "card-strength",
                    schedule: customSchedule, routineIDs: unique)
    }

    /// A routine by id: your edited copy if there is one, else the catalogue's.
    func routine(_ id: String) -> Routine? {
        customRoutines.first { $0.id == id } ?? Catalogue.routine(id)
    }

    /// Every routine: yours first, then the catalogue's (with your edits applied).
    var allRoutines: [Routine] {
        customRoutines.filter(\.isCustom) + Catalogue.routines.map { routine($0.id) ?? $0 }
    }

    func saveRoutine(_ r: Routine) {
        if let i = customRoutines.firstIndex(where: { $0.id == r.id }) { customRoutines[i] = r } else { customRoutines.append(r) }
        save()
    }

    /// Deletes your own day, and takes it off the days of your plan.
    func removeRoutine(_ id: String) {
        customRoutines.removeAll { $0.id == id }
        for (wd, rid) in customSchedule where rid == id { customSchedule[wd] = nil }
        save()
    }

    /// Drops your edits to a built-in day. The day stays on your plan (the built-in one still
    /// exists under the same id).
    func restoreRoutine(_ id: String) {
        customRoutines.removeAll { $0.id == id }
        save()
    }

    func isEdited(_ id: String) -> Bool { !id.hasPrefix("u-") && customRoutines.contains { $0.id == id } }
    var bodyWeight: Double { bodyWeights.last?.kg ?? 78 }

    private var saveTask: Task<Void, Never>?
    /// Called after every save (the app publishes the widget snapshot from here).
    @ObservationIgnored var onSaved: (() -> Void)?

    @ObservationIgnored private let inMemory: Bool

    init(inMemory: Bool = false) {
        self.inMemory = inMemory
        let snap = inMemory ? nil : Self.load()
        name = snap?.name ?? (QA.page == nil ? "" : T("خالد", "Khalid"))
        planID = snap?.planID ?? "ppl"
        rule = snap?.rule ?? .linear
        onboarded = snap?.onboarded ?? false
        bodyWeights = ((snap?.bodyWeights ?? []) + (inMemory ? [] : Self.loadHealthWeights())).sorted { $0.date < $1.date }
        goalWeight = snap?.goalWeight ?? 76
        stepGoal = snap?.stepGoal ?? 10_000
        minutesGoal = snap?.minutesGoal ?? 60
        customRoutines = snap?.customRoutines ?? []
        customSchedule = snap?.customSchedule ?? [:]
        remindersOn = snap?.remindersOn ?? false
        reminderMinutes = snap?.reminderMinutes ?? 7 * 60
        healthOn = snap?.healthOn ?? false
        workouts = snap?.workouts ?? []
        meals = snap?.meals ?? []
        nutrition = snap?.nutrition ?? NutritionGoal()
        session = snap?.session
        restTotal = snap?.restTotal ?? 90
        // Only a rest still running comes back; an expired one simply ended while we were away.
        if session != nil, let until = snap?.restUntil, until > .now { restUntil = until }
        if inMemory { return }
        if QA.flag("-fresh") { reset(keepOnboarding: false) }
        if QA.flag("-empty") { onboarded = true }
        else if QA.flag("-seed") || (QA.page != nil && workouts.isEmpty) {
            onboarded = true
            SampleSeed.fill(self)
        }
    }

    // MARK: Persistence

    private struct Snapshot: Codable {
        var name: String
        var planID: String
        var rule: Progression.Rule
        var onboarded: Bool
        var bodyWeights: [BodyWeightEntry]
        var goalWeight: Double
        var stepGoal: Int
        var minutesGoal: Int
        var workouts: [Workout]
        var meals: [MealLog]
        var nutrition: NutritionGoal
        var session: Workout?
        var customRoutines: [Routine]?
        var customSchedule: [Int: String]?
        var remindersOn: Bool?
        var reminderMinutes: Int?
        var healthOn: Bool?
        var restUntil: Date?
        var restTotal: Int?
    }

    nonisolated private static var fileURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("azm-state.json")
    }

    /// `nil` means start fresh. A file that exists but can't be read or decoded (a failed
    /// upgrade, a damaged write) is moved aside first, never left to be overwritten by the
    /// fresh state's first save: the user's history stays recoverable.
    private static func load() -> Snapshot? {
        let url = fileURL
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        if let data = try? Data(contentsOf: url), let snap = try? d.decode(Snapshot.self, from: data) {
            return snap
        }
        let stamp = ISO8601DateFormatter().string(from: .now).replacingOccurrences(of: ":", with: "-")
        let aside = url.deletingLastPathComponent().appendingPathComponent("azm-state-unreadable-\(stamp).json")
        try? FileManager.default.moveItem(at: url, to: aside)
        return nil
    }

    /// Coalesces bursts of edits (a set ticked, a weight nudged) into one write.
    func save() {
        onSaved?()
        guard !inMemory, !QA.flag("-nosave") else { return }
        saveTask?.cancel()
        let snap = snapshot, health = healthWeights
        saveTask = Task.detached(priority: .utility) {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            AzmStore.write(snap, health: health)
        }
    }

    /// Writes now, replacing any pending debounced write. For moments that must survive the app
    /// being closed straight after: finishing or discarding a workout, going to the background.
    func saveNow() {
        onSaved?()
        guard !inMemory, !QA.flag("-nosave") else { return }
        saveTask?.cancel()
        saveTask = nil
        AzmStore.write(snapshot, health: healthWeights)
    }

    nonisolated private static func write(_ snap: Snapshot, health: [BodyWeightEntry]) {
        let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601
        if let data = try? e.encode(snap) { try? data.write(to: AzmStore.fileURL, options: .atomic) }
        if let data = try? e.encode(health) {
            var url = healthURL
            try? data.write(to: url, options: [.atomic, .completeFileProtection])
            // Set after every write: an atomic write replaces the file and its resource values.
            var values = URLResourceValues(); values.isExcludedFromBackup = true
            try? url.setResourceValues(values)
        }
    }

    /// Health-sourced weigh-ins: on this phone only, never in iCloud Backup.
    nonisolated private static var healthURL: URL {
        fileURL.deletingLastPathComponent().appendingPathComponent("azm-health.json")
    }

    private var healthWeights: [BodyWeightEntry] { bodyWeights.filter { $0.fromHealth == true } }

    private static func loadHealthWeights() -> [BodyWeightEntry] {
        guard let data = try? Data(contentsOf: healthURL) else { return [] }
        let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601
        return (try? d.decode([BodyWeightEntry].self, from: data)) ?? []
    }

    private var snapshot: Snapshot {
        Snapshot(name: name, planID: planID, rule: rule, onboarded: onboarded,
                 bodyWeights: bodyWeights.filter { $0.fromHealth != true },
                            goalWeight: goalWeight, stepGoal: stepGoal, minutesGoal: minutesGoal, workouts: workouts,
                            meals: meals, nutrition: nutrition, session: session, customRoutines: customRoutines,
                            customSchedule: customSchedule, remindersOn: remindersOn, reminderMinutes: reminderMinutes,
                 healthOn: healthOn, restUntil: restUntil, restTotal: restTotal)
    }

    func reset(keepOnboarding: Bool) {
        workouts = []; meals = []; bodyWeights = []; session = nil; restUntil = nil
        if !keepOnboarding { onboarded = false }
        save()
        // An erased session leaves no alert to ring and nothing running on the Lock Screen.
        Reminders.shared.scheduleRestEnd(at: nil, next: nil)
        LiveSession.shared.end()
    }

    /// Removes only the illustrative history the app added at first launch.
    /// Only entries the seed marked go; anything the user logged (or anything from before the
    /// marks existed) stays.
    func clearSample() {
        workouts.removeAll { $0.sample }
        meals.removeAll { $0.sample == true }
        bodyWeights.removeAll { $0.sample == true }
        saveNow()
    }

    // MARK: Plan

    func choosePlan(_ id: String) {
        planID = id
        save()
    }

    /// Today's routine from the plan, or nil on a rest day.
    var todayRoutine: Routine? {
        let wd = Calendar.current.component(.weekday, from: .now)
        return plan.schedule[wd].flatMap(routine)
    }

    /// The next scheduled routine and its weekday, looking from tomorrow.
    var nextRoutine: (routine: Routine, weekday: Int)? {
        let today = Calendar.current.component(.weekday, from: .now)
        for offset in 1...7 {
            let wd = (today - 1 + offset) % 7 + 1
            if let id = plan.schedule[wd], let r = routine(id) { return (r, wd) }
        }
        return nil
    }

    var trainedToday: Bool { workouts.contains { Calendar.current.isDateInToday($0.start) } }

    // MARK: Nutrition

    var todayMeals: [MealLog] {
        meals.filter { Calendar.current.isDateInToday($0.date) }.sorted { $0.slot.order < $1.slot.order }
    }

    var eatenToday: (kcal: Int, carbs: Int, protein: Int, fat: Int) {
        todayMeals.filter(\.eaten).reduce((0, 0, 0, 0)) { a, m in
            let portion = m.portion
            return (a.0 + portion.kcal, a.1 + portion.carbs, a.2 + portion.protein, a.3 + portion.fat)
        }
    }

    func toggleMeal(_ id: UUID) {
        guard let i = meals.firstIndex(where: { $0.id == id }) else { return }
        meals[i].eaten.toggle()
        save()
    }

    func logFood(_ food: Food, slot: MealSlot, servings: Double = 1, editing id: UUID? = nil) {
        guard (0.5...6).contains(servings) else { return }
        if let id {
            guard let i = meals.firstIndex(where: { $0.id == id }) else { return }
            meals[i].slot = slot
            meals[i].servings = servings
            meals[i].sample = false
        } else {
            meals.append(MealLog(date: .now, slot: slot, food: food, eaten: true, servings: servings))
        }
        save()
    }

    func removeMeal(_ id: UUID) {
        meals.removeAll { $0.id == id }
        save()
    }

    // MARK: Body

    func logWeight(_ kg: Double) {
        let now = Date.now
        bodyWeights.removeAll { $0.fromHealth != true && Calendar.current.isDate($0.date, inSameDayAs: now) }
        bodyWeights.append(BodyWeightEntry(date: now, kg: kg))
        save()
        if healthOn { Task { await HealthService.shared.save(bodyMass: kg, at: .now) } }
    }
}

extension MealSlot {
    var order: Int { MealSlot.allCases.firstIndex(of: self) ?? 0 }
}
