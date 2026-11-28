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
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(T("التقدّم", "Progress"))
                        .font(AzmFont.display(28, .bold)).foregroundStyle(UF.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                }
                .ufRise(shown)
                rangePicker.ufRise(shown, delay: 0.04)
                volumeCard.ufLift(shown, delay: 0.08)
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

    private var rangePicker: some View {
        HStack(spacing: 4) {
            seg(T("أسبوع", "Week"), .week)
            seg(T("شهر", "Month"), .month)
            seg(T("3 أشهر", "3 months"), .quarter)
        }
        .padding(4)
        .background(Capsule().fill(AzmColor.card.opacity(0.7)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.8), lineWidth: 0.75))
    }

    private func seg(_ title: String, _ r: Range) -> some View {
        let on = range == r
        return Button {
            guard !on else { return }
            Feedback.play(.select)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) {
                range = r
                selected = defaultSelection
            }
        } label: {
            Text(title)
                .font(AzmFont.body(13, on ? .bold : .medium))
                .foregroundStyle(on ? .white : UF.muted)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background { if on { Capsule().fill(AzmColor.tealDeep).shadow(color: AzmColor.tealDeep.opacity(0.3), radius: 6, y: 3) } }
                .contentShape(Capsule())
        }
        .buttonStyle(UFPressStyle(scale: 0.95))
        .accessibilityAddTraits(on ? .isSelected : [])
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
                return (Fmt.monthDay(start).components(separatedBy: " ").first ?? "", v)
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
            Text(T("حجم التدريب", "Training volume")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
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
                    TrendChart(values: pts.map(\.value), labels: pts.map(\.label), tint: AzmColor.coral,
                               format: { num($0) }, selected: $selected)
                }
            }
            .frame(height: 170)
            .id(range)
        }
        .softCard(padding: 18, lifted: true)
        .onAppear { selected = defaultSelection }
    }
}
