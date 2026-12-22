import SwiftUI

/// A glance at today's completion and the four metrics that contribute to it.
struct TodayProgressCard: View {
    @Environment(AzmStore.self) private var store
    @Environment(StepCounter.self) private var steps

    private var minutes: Int { store.minutes(on: .now) }
    private var kcal: Int { steps.activeKcal ?? (store.workoutKcal(on: .now) + Int(Double(steps.today) * 0.04)) }
    private var activeMinutes: Int { minutes + steps.today / 110 }

    private var progress: Double {
        let parts = [Double(minutes) / Double(max(1, store.minutesGoal)),
                     Double(kcal) / 600,
                     Double(steps.today) / Double(max(1, store.stepGoal)),
                     Double(activeMinutes) / 90]
        return parts.map { min(1, $0) }.reduce(0, +) / Double(parts.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Text(T("نشاط اليوم", "Today’s activity"))
                    .font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                Spacer(minLength: 0)
                if steps.isSample || steps.source == .unavailable {
                    Text(steps.isSample ? T("خطوات توضيحية", "Sample steps") : T("الخطوات بلا إذن", "Steps off"))
                        .font(AzmFont.body(11, .medium)).foregroundStyle(UF.muted)
                }
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 18) {
                    ring
                    metrics.fixedSize(horizontal: true, vertical: false)
                }
                VStack(spacing: 14) { ring; metrics }
            }.frame(maxWidth: .infinity)
        }
        .softCard(padding: 20)
    }

    private var metrics: some View {
        Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 14) {
            GridRow { cell(stats[0]); cell(stats[1]) }
            GridRow { cell(stats[2]); cell(stats[3]) }
        }
    }

    private struct Stat { let title: String; let value: String; let unit: String?; let tint: Color }

    private var stats: [Stat] {
        [Stat(title: T("التمرين", "Workout"), value: "\(minutes)", unit: T("د", "min"), tint: AzmColor.teal),
         Stat(title: T("السعرات", "Calories"), value: num(kcal), unit: T("سعرة", "kcal"), tint: AzmColor.coral),
         Stat(title: T("الخطوات", "Steps"), value: num(steps.today), unit: nil, tint: AzmColor.amber),
         Stat(title: T("وقت النشاط", "Active time"), value: Fmt.hm(activeMinutes), unit: nil, tint: AzmColor.lilac)]
    }

    private var ring: some View {
        ZStack {
            ProgressRing(progress: progress, lineWidth: 9)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(verbatim: "\(Int((progress * 100).rounded()))")
                    .font(AzmFont.number(26, .bold))
                    .foregroundStyle(UF.ink)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text(verbatim: "%")
                    .font(AzmFont.number(14, .semibold))
                    .foregroundStyle(UF.ink)
            }
            .padding(.horizontal, 15)
            .environment(\.layoutDirection, .leftToRight)
        }
        .frame(width: 88, height: 88)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(T("إنجاز اليوم", "Today's completion"))
        .accessibilityValue(Text(verbatim: "\(Int((progress * 100).rounded()))%"))
    }

    private func cell(_ s: Stat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle().fill(s.tint).frame(width: 7, height: 7)
                Text(s.title).font(AzmFont.body(12)).foregroundStyle(UF.muted).lineLimit(1)
            }
            value(s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func value(_ s: Stat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(verbatim: s.value).font(AzmFont.number(17, .semibold)).foregroundStyle(UF.ink)
            if let unit = s.unit { Text(unit).font(AzmFont.body(11)).foregroundStyle(UF.muted) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}
