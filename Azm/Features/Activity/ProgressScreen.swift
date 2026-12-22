import SwiftUI

/// Progress: the activity view from the reference (range, trend, rings, steps), then what a
/// lifter actually tracks (openGym's progress): estimated maxes, records, sets per muscle, body weight.
struct ProgressScreen: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @State private var range: Range = .week
    @State private var selected = 6
    @State private var shown = false

    enum Range: Hashable { case week, month, quarter }

    var body: some View {
        let lifts = LiftHistory.all(store.workouts)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(T("التقدّم", "Progress"))
                        .font(AzmFont.display(30, .bold)).foregroundStyle(UF.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button { router.open(.history) } label: {
                        Label(T("السجلّ", "History"), systemImage: "clock.arrow.circlepath")
                            .font(AzmFont.body(14, .semibold)).foregroundStyle(UF.accent)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background(AzmColor.tealSoft, in: Capsule())
                    }
                    .buttonStyle(UFPressStyle(scale: 0.96))
                }
                .ufRise(shown)
                if store.workouts.isEmpty {
                    firstWorkout.ufLift(shown, delay: 0.04)
                } else {
                    if !lifts.isEmpty { LiftTimeline(lifts: lifts).ufLift(shown, delay: 0.04) }
                    rangePicker.ufRise(shown, delay: 0.06)
                    volumeCard.ufLift(shown, delay: 0.08)
                }
                WeekCard().ufLift(shown, delay: 0.1)
                TodayProgressCard().ufLift(shown, delay: 0.11)
                RingsCard().ufLift(shown, delay: 0.12)
                StrengthCard().ufLift(shown, delay: 0.16)
                MuscleCard().ufLift(shown, delay: 0.2)
                BodyWeightCard().ufLift(shown, delay: 0.24)
                RecordsCard().ufLift(shown, delay: 0.28)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground(tone: .warm))
        .qaInsets()
        .onFirstAppear { shown = true }
    }

    private var firstWorkout: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "chart.bar.xaxis").font(.title).foregroundStyle(UF.accent)
            Text(T("هنا يبدأ تقدّمك", "Your progress starts here"))
                .font(AzmFont.display(24)).foregroundStyle(UF.ink)
            Text(T("بعد حفظ أول حصة، ستجد هنا حجم تدريبك وتفاصيل كل مجموعة.",
                   "Save your first workout to see your training volume and a breakdown of every set."))
                .font(AzmFont.body(15)).foregroundStyle(UF.muted).fixedSize(horizontal: false, vertical: true)
            Button {
                Feedback.play(.open)
                if store.session != nil { router.showSession = true } else { router.tab = .workouts }
            } label: {
                Label(store.session == nil ? T("اختر تمرينًا", "Choose a workout") : T("استأنف التمرين", "Resume workout"),
                      systemImage: "dumbbell.fill")
            }
            .buttonStyle(.azm)
            .accessibilityIdentifier("progress.first")
        }.softCard(padding: 22)
    }

    private var rangePicker: some View {
        AzmSegments(choices: [.week, .month, .quarter], selection: $range) { item in
            switch item {
            case .week: T("أسبوع", "Week")
            case .month: T("5 أسابيع", "5 weeks")
            case .quarter: T("12 أسبوعًا", "12 weeks")
            }
        }
        .onChange(of: range) { _, _ in selected = defaultSelection }
    }

    /// Training volume per day (week) or per week (month, three months), plus the same span before it.
    private func series(offset: Int = 0) -> [(label: String, value: Double)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        switch range {
        case .week:
            return (0..<7).reversed().compactMap { back -> (String, Double)? in
                guard let d = cal.date(byAdding: .day, value: -back - offset * 7, to: today) else { return nil }
                return (Fmt.weekdayLetters[cal.component(.weekday, from: d) - 1], store.workouts(on: d).reduce(0) { $0 + $1.volume })
            }
        case .month, .quarter:
            let weeks = range == .month ? 5 : 12
            return (0..<weeks).reversed().map { back in
                let b = back + offset * weeks
                let end = cal.date(byAdding: .day, value: -7 * b + 1, to: today) ?? today
                let start = cal.date(byAdding: .day, value: -7, to: end) ?? today
                let v = store.workouts.filter { $0.start >= start && $0.start < end }.reduce(0) { $0 + $1.volume }
                return (String(Calendar(identifier: .gregorian).component(.day, from: start)), v)
            }
        }
    }

    private var points: [(label: String, value: Double)] { series() }

    /// The latest point with training in it, so the bubble opens on something real.
    private var defaultSelection: Int {
        let pts = points
        return pts.lastIndex { $0.value > 0 } ?? max(0, pts.count - 1)
    }

    private var volumeCard: some View {
        let pts = points
        let total = pts.reduce(0) { $0 + $1.value }
        let before = series(offset: 1).reduce(0) { $0 + $1.value }
        let delta = before > 0 ? (total - before) / before * 100 : 0
        let span = range == .week ? T("الأيام السبعة السابقة", "the 7 days before") : range == .month ? T("الأسابيع الخمسة السابقة", "the 5 weeks before") : T("الأسابيع الاثني عشر السابقة", "the 12 weeks before")
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(T("حجم التدريب", "Training volume")).font(AzmFont.display(19)).foregroundStyle(UF.ink)
                Spacer()
                if store.hasSample { SampleBadge() }
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: num(total)).font(AzmFont.number(30, .semibold)).foregroundStyle(UF.ink)
                    .contentTransition(.numericText(value: total))
                Text(T("كجم", "kg")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
            if before > 0 {
                Label {
                    Text(T("\(num(abs(delta)))٪ \(delta >= 0 ? "أعلى" : "أقل") من \(span)",
                           "\(num(abs(delta)))% \(delta >= 0 ? "up" : "down") on \(span)"))
                } icon: { Image(systemName: delta >= 0 ? "arrow.up.right" : "arrow.down.right") }
                .font(AzmFont.body(12, .medium))
                .foregroundStyle(delta >= 0 ? UF.accent : AzmColor.coralText)
            }
            Group {
                if range == .week {
                    DayBars(values: pts.map(\.value), labels: pts.map(\.label), format: { num($0) }, selected: $selected)
                } else {
                    TrendChart(values: pts.map(\.value), labels: pts.map(\.label), tint: AzmColor.teal,
                               format: { num($0) }, selected: $selected)
                }
            }
            .frame(height: 170)
            .id(range)
            if range == .week, let day = store.lastSevenDays[safe: selected], !store.workouts(on: day).isEmpty {
                Button { router.open(.day(day)) } label: {
                    HStack {
                        Label(T("حصص \(Fmt.monthDay(day))", "Workouts on \(Fmt.monthDay(day))"), systemImage: "calendar")
                        Spacer()
                        Image(systemName: "chevron.forward")
                    }
                    .font(AzmFont.body(14, .semibold)).foregroundStyle(UF.accent)
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityIdentifier("progress.day")
            }
        }
        .softCard(padding: 18, lifted: true)
        .onAppear { selected = defaultSelection }
    }
}
