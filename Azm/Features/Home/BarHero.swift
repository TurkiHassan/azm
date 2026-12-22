import SwiftUI

/// Home's one object: what you lift on the selected day, as the real thing. Changing the day changes the plates.
struct BarHero: View {
    let day: Date
    let offset: Int
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.accessibilityReduceMotion) private var reduced

    private var weekday: Int { Calendar.current.component(.weekday, from: day) }
    private var dateLabel: String { "\(Fmt.weekdayName(weekday)) · \(Fmt.monthDay(day))" }

    var body: some View {
        let now = scene
        VStack(alignment: .leading, spacing: 14) {
            ToolStage(load: now.load, gold: now.gold)
                .frame(minHeight: AzmMetric.stageMin, maxHeight: .infinity)
                .padding(.horizontal, -AzmMetric.gutter)
                // The object is physical: it is not mirrored in Arabic.
                .environment(\.layoutDirection, .leftToRight)
            Button { now.details() } label: { words(now) }
                .buttonStyle(UFPressStyle(scale: 0.985))
                .accessibilityElement(children: .combine)
                .accessibilityHint(T("يفتح التفاصيل", "Opens the details"))
                .accessibilityIdentifier("home.hero")
                .ufZoomSource(now.zoomID ?? "home", corner: 0)
            Button { now.act() } label: { Label(now.action, systemImage: now.icon) }
                .buttonStyle(now.quiet ? .azmQuiet : .azm)
                .accessibilityIdentifier("home.start")
        }
        .animation(reduced ? nil : .snappy(duration: 0.4), value: day)
    }

    // MARK: Words

    @ViewBuilder
    private func words(_ now: Scene) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(now.caption).font(AzmFont.body(14, .semibold)).foregroundStyle(UF.accent)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .lastTextBaseline, spacing: 16) {
                    figure(now)
                    Spacer(minLength: 0)
                    lift(now, alignment: .trailing)
                }
                VStack(alignment: .leading, spacing: 2) {
                    figure(now)
                    lift(now, alignment: .leading)
                }
            }
            Text(now.title).font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
            if let note = now.note {
                Label {
                    Text(note).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    if now.up { Image(systemName: "arrow.up.right").foregroundStyle(UF.accent) }
                }
                .labelStyle(NoteLabel(icon: now.up))
                .font(AzmFont.body(14, .medium)).foregroundStyle(UF.muted)
                .padding(.top, 4)
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func figure(_ now: Scene) -> some View {
        if let lead = now.lead {
            let amount = Amount(lead)
            HStack(alignment: .lastTextBaseline, spacing: 6) {
                Text(verbatim: amount.value)
                    .font(AzmFont.number(76, .bold)).monospacedDigit()
                    .contentTransition(reduced ? .identity : .numericText(value: amount.number))
                    .foregroundStyle(UF.ink)
                Text(amount.unit).font(AzmFont.body(18, .semibold)).foregroundStyle(UF.muted)
            }
            .lineLimit(1).minimumScaleFactor(0.6)
        } else {
            Text(now.word ?? "").font(AzmFont.display(58, .heavy)).foregroundStyle(UF.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.vertical, 6)
        }
    }

    @ViewBuilder
    private func lift(_ now: Scene, alignment: HorizontalAlignment) -> some View {
        if let lead = now.lead {
            VStack(alignment: alignment, spacing: 2) {
                Text(lead.exercise.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                    .lineLimit(2).multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
                Text(verbatim: lead.seconds == nil ? "\(lead.sets) × \(lead.reps)" : "\(lead.sets) × \(Fmt.clock(lead.seconds ?? 0))")
                    .font(AzmFont.number(15, .medium)).foregroundStyle(UF.muted)
                    .environment(\.layoutDirection, .leftToRight)
            }
            .frame(minWidth: 96, alignment: Alignment(horizontal: alignment, vertical: .center))
        }
    }

    // MARK: What the day holds

    private struct Scene {
        var load: ToolLoad = .bar(Plates.bar)
        var gold = false
        var lead: LeadLift?
        var caption: String
        /// Shown in place of the number when there is nothing to lift.
        var word: String?
        var title: String
        var note: String?
        var up = false
        var action: String
        var icon: String
        var quiet = false
        var zoomID: String?
        var details: () -> Void
        var act: () -> Void
    }

    private var scene: Scene {
        let logged = store.workouts(on: day).sorted { $0.start > $1.start }
        if offset == 0, let w = store.session { return running(w) }
        if let w = logged.first { return done(w, several: logged.count > 1) }
        if offset < 0 {
            let open = { router.open(.history) }
            return Scene(caption: dateLabel, word: T("لا شيء", "Nothing"), title: T("لم تسجّل تمرينًا في هذا اليوم", "Nothing logged on this day"),
                         action: T("سجلّ التمارين", "Workout history"), icon: "clock.arrow.circlepath", quiet: true, details: open, act: open)
        }
        if let id = store.plan.schedule[weekday], let r = store.routine(id) { return planned(r) }
        return rest
    }

    private func running(_ w: Workout) -> Scene {
        let next = NextSet(w)
        let lead = next.map {
            LeadLift(exercise: $0.exercise, load: ToolLoad(exercise: $0.exercise, set: $0.set), weight: $0.set.weight,
                     reps: $0.set.reps, seconds: $0.set.seconds, sets: $0.entry.workSets.count)
        } ?? LeadLift.logged(w)
        let open = { Feedback.play(.open); router.showSession = true }
        return Scene(load: lead?.load ?? .bar(Plates.bar), lead: lead, caption: T("تمرين جارٍ", "In progress"), word: T("مستمر", "Going"),
                     title: store.routine(w.routineID)?.title ?? T("تمرينك", "Your workout"), note: summary(w),
                     action: T("استأنف التمرين", "Resume workout"), icon: "play.fill", details: open, act: open)
    }

    private func done(_ w: Workout, several: Bool) -> Scene {
        let lead = LeadLift.logged(w)
        let open = { router.open(several ? .day(day) : .recap(w.id)) }
        return Scene(load: lead?.load ?? .bar(Plates.bar), gold: !w.records.isEmpty, lead: lead,
                     caption: w.sample ? T("حصة توضيحية", "Sample session") : dateLabel, word: T("تم", "Done"),
                     title: store.routine(w.routineID)?.title ?? T("حصة مسجّلة", "Logged workout"), note: summary(w),
                     action: several ? T("حصص اليوم", "Day summary") : T("عرض الملخّص", "View summary"),
                     icon: "chart.bar.fill", quiet: true, details: open, act: open)
    }

    private func planned(_ r: Routine) -> Scene {
        let lead = LeadLift.planned(r.slots, prescribe: store.prescription)
        let today = offset == 0
        let details = { view(r) }
        return Scene(load: lead?.load ?? .bar(Plates.bar), lead: lead,
                     caption: today ? T("تمرين اليوم", "Today’s workout") : dateLabel, word: r.title, title: line(r),
                     note: lead?.reason, up: lead?.move == .increase,
                     action: today ? T("ابدأ التمرين", "Start workout") : T("عرض التمرين", "View workout"),
                     icon: today ? "play.fill" : "list.bullet", quiet: !today, zoomID: "routine-\(r.id)", details: details,
                     act: today ? { start(r) } : details)
    }

    private var rest: Scene {
        let next = store.nextRoutine
        let open = { if let r = next?.routine { view(r) } else { router.open(.plans) } }
        return Scene(caption: offset == 0 ? T("اليوم", "Today") : dateLabel, word: T("راحة", "Rest"),
                     title: next.map { T("القادم \(Fmt.weekdayName($0.weekday)): \($0.routine.title)", "Next on \(Fmt.weekdayName($0.weekday)): \($0.routine.title)") }
                        ?? store.plan.title,
                     note: T("البار فارغ اليوم. العضلات تُبنى في الراحة.", "The bar is empty today. Rest is when muscle is built."),
                     action: next == nil ? T("عرض الخطط", "View plans") : T("عرض التمرين القادم", "View next workout"),
                     icon: next == nil ? "calendar" : "list.bullet", quiet: true,
                     zoomID: next.map { "routine-\($0.routine.id)" }, details: open, act: open)
    }

    // MARK: Actions and lines

    private func view(_ r: Routine) {
        router.zoomSource = "routine-\(r.id)"
        router.open(.routine(r.id))
    }

    private func start(_ r: Routine) {
        Feedback.play(.rise)
        store.startSession(r)
        router.showSession = true
    }

    private func line(_ r: Routine) -> String {
        T("\(r.title) · \(Fmt.counted(r.slots.count, few: "حركات", many: "حركة")) · \(r.minutes) د", "\(r.title) · \(r.slots.count) moves · \(r.minutes) min")
    }

    private func summary(_ w: Workout) -> String {
        T("\(Fmt.counted(w.setsDone, few: "مجموعات", many: "مجموعة")) · \(num(w.volume)) كجم", "\(w.setsDone) sets · \(num(w.volume)) kg")
    }
}

/// The big number and its unit: kilograms, or reps and seconds when there is no weight.
struct Amount {
    let value: String
    let unit: String
    let number: Double

    init(_ lead: LeadLift) { self.init(lead.load, weight: lead.weight) }

    init(_ load: ToolLoad, weight: Double) {
        switch load {
        case .reps(let n):
            value = "\(n)"; number = Double(n)
            unit = T(Fmt.noun(n, few: "تكرارات", many: "تكرارًا"), n == 1 ? "rep" : "reps")
        case .time(let s):
            value = "\(s)"; number = Double(s)
            unit = T(Fmt.noun(s, few: "ثوانٍ", many: "ثانية"), "sec")
        default:
            value = Fmt.kg(weight); number = weight
            unit = T("كجم", "kg")
        }
    }
}

private struct NoteLabel: LabelStyle {
    var icon: Bool
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            if icon { configuration.icon }
            configuration.title
        }
    }
}
