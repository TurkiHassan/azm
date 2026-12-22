import SwiftUI

/// A drafted plan in plain types (so the screen doesn't depend on the model framework).
struct DraftedPlan: Equatable {
    struct Day: Equatable { var weekday: Int; var name: String; var slots: [Slot] }
    var title: String
    var why: String
    var days: [Day]
}

#if canImport(FoundationModels)
@available(iOS 26.0, *)
extension CoachEngine {
    func draft(days: Int, goal: String, equipment: String) async throws -> DraftedPlan {
        let d = try await draftPlan(days: days, goal: goal, equipment: equipment)
        var used = Set<Int>()
        let list: [DraftedPlan.Day] = d.days.compactMap { day in
            guard used.insert(day.weekday).inserted else { return nil }  // one workout per weekday
            let slots = day.moves.compactMap { m -> Slot? in
                guard let ex = Catalogue.exercise(m.id) else { return nil }
                return ex.mode == .reps ? Slot(exerciseID: m.id, sets: m.sets, reps: m.reps)
                                        : Slot(exerciseID: m.id, sets: m.sets, reps: 0, seconds: max(20, m.reps * 5))
            }
            return slots.isEmpty ? nil : .init(weekday: day.weekday, name: day.name, slots: slots)
        }
        return DraftedPlan(title: d.title, why: d.why, days: list.sorted { $0.weekday < $1.weekday })
    }
}
#endif

/// Choose days, goal and equipment; the coach drafts; you read it and approve it (or ask again).
struct PlanDraftSheet: View {
    /// Ask in English and translate the plan's words into Arabic on the device.
    var bridging: Bool
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var days = 4
    @State private var goal = 0
    @State private var gear = 0
    @State private var working = false
    @State private var draft: DraftedPlan?
    @State private var failure: String?

    private var goals: [(String, String)] {
        [(T("قوة", "Strength"), "strength (heavy, low reps)"), (T("تضخيم", "Muscle"), "muscle growth (hypertrophy)"),
         (T("لياقة عامة", "General fitness"), "general fitness"), (T("خسارة دهون", "Fat loss"), "fat loss with conditioning")]
    }
    private var gears: [(String, String)] {
        [(T("نادٍ كامل", "Full gym"), "full gym with barbells, cables and machines"), (T("دمبل فقط", "Dumbbells only"), "dumbbells only"),
         (T("وزن الجسم", "Bodyweight"), "bodyweight only, no equipment")]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(T("خطة من مدرّبك", "A plan from your coach")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                    Spacer()
                    SoftIconButton(symbol: "xmark", label: T("إغلاق", "Close"), size: 40) { dismiss() }
                }
                if let draft {
                    preview(draft)
                } else {
                    form
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 18)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground(tone: .cool))
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(T("أيام التمرين في الأسبوع", "Training days a week")).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                Spacer()
                CountStepper(value: days, canDecrease: days > 2, canIncrease: days < 6, decrease: { days -= 1 }, increase: { days += 1 },
                             label: T("أيام التمرين", "Training days"))
            }
            .softCard(padding: 12, radius: 16)
            choice(T("هدفك", "Your goal"), goals.map(\.0), $goal)
            choice(T("المعدات", "Equipment"), gears.map(\.0), $gear)
            if let failure {
                Text(failure).font(AzmFont.body(13)).foregroundStyle(AzmColor.coralText)
            }
            Button { generate() } label: {
                HStack(spacing: 10) {
                    if working { ProgressView().tint(AzmColor.onAccent) }
                    Text(working ? T("يكتب المدرّب خطتك…", "Your coach is writing…") : T("اكتب لي الخطة", "Write my plan"))
                }
            }
            .buttonStyle(.azm)
            .disabled(working)
            Text(T("الخطة تُكتب على جهازك من مكتبة تمارين عزم، ولا تُعتمد إلا بموافقتك.", "Written on your phone from Azm's library; nothing changes until you approve it."))
                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
        }
    }

    private func choice(_ title: String, _ options: [String], _ selection: Binding<Int>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
            FlowLayout(spacing: 8) {
                ForEach(options.indices, id: \.self) { i in
                    FilterChip(title: options[i], on: selection.wrappedValue == i) { selection.wrappedValue = i }
                }
            }
        }
    }

    private func preview(_ d: DraftedPlan) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(d.title).font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                Text(d.why).font(AzmFont.body(13)).foregroundStyle(UF.muted).fixedSize(horizontal: false, vertical: true)
                WeekStrip(schedule: Dictionary(uniqueKeysWithValues: d.days.map { ($0.weekday, $0.name) })).padding(.top, 4)
            }
            .softCard(padding: 16, lifted: true)
            ForEach(d.days, id: \.weekday) { day in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(Fmt.weekdayName(day.weekday)).font(AzmFont.body(12, .semibold)).foregroundStyle(UF.accent)
                        Text(day.name).font(AzmFont.body(15, .bold)).foregroundStyle(UF.ink)
                    }
                    ForEach(Array(day.slots.enumerated()), id: \.offset) { _, s in
                        if let ex = Catalogue.exercise(s.exerciseID) {
                            HStack(spacing: 10) {
                                ExerciseThumb(exercise: ex, size: 34)
                                Text(ex.title).font(AzmFont.body(13)).foregroundStyle(UF.ink).lineLimit(1)
                                Spacer(minLength: 4)
                                Text(verbatim: "\(s.sets)×" + (s.seconds.map { "\($0)s" } ?? "\(s.reps)"))
                                    .font(AzmFont.number(13)).foregroundStyle(UF.muted)
                            }
                        }
                    }
                }
                .softCard(padding: 14, radius: 16)
            }
            Button { approve(d) } label: { Text(T("اعتمد هذه الخطة", "Use this plan")) }
                .buttonStyle(.azm)
            Button { draft = nil } label: {
                Text(T("غيّر الاختيارات واطلب غيرها", "Change the options and ask again"))
                    .font(AzmFont.body(14, .medium)).foregroundStyle(UF.accent).frame(maxWidth: .infinity, minHeight: 44)
            }
        }
    }

    private func generate() {
        failure = nil
        working = true
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            let engine = CoachEngine(data: CoachData(store: store, arabic: bridging ? false : isAR))
            let bridge = bridging
            Task {
                do {
                    var d = try await engine.draft(days: days, goal: goals[goal].1, equipment: gears[gear].1)
                    if bridge {
                        let tr = CoachTranslator.shared
                        d.title = (try? await tr.toArabic(d.title)) ?? d.title
                        d.why = (try? await tr.toArabic(d.why)) ?? d.why
                        for i in d.days.indices { d.days[i].name = (try? await tr.toArabic(d.days[i].name)) ?? d.days[i].name }
                    }
                    if d.days.isEmpty { failure = T("لم تخرج خطة صالحة. حاول مرة أخرى.", "No usable plan came out. Try again.") }
                    else { withAnimation(.snappy) { draft = d }; Feedback.play(.confirm) }
                } catch {
                    failure = CoachEngine.message(for: error)
                }
                working = false
            }
            return
        }
        #endif
        working = false
    }

    /// Saves each day as your own routine and switches to your own plan.
    private func approve(_ d: DraftedPlan) {
        var schedule: [Int: String] = [:]
        for day in d.days {
            var r = Routine.blank(name: day.name)
            r.slots = day.slots
            r.refreshArt()
            store.saveRoutine(r)
            schedule[day.weekday] = r.id
        }
        store.customSchedule = schedule
        store.choosePlan(Plan.customID)
        Reminders.shared.reschedule(store)
        UFToastCenter.shared.show(T("اعتُمدت خطة المدرّب", "Your coach's plan is on"), symbol: "sparkles")
        dismiss()
    }
}
