import SwiftUI

/// Today's three rings (energy, training minutes, steps) and the step count with its week of bars.
struct RingsCard: View {
    @Environment(AzmStore.self) private var store
    @Environment(StepCounter.self) private var steps

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(T("حلقات اليوم", "Today's rings")).font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
            // Large text needs the full width for the numbers, so the rings move above them.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { rings; numbers }
                VStack(spacing: 14) { rings; numbers }
            }
            Rectangle().fill(UF.line).frame(height: 0.75)
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("الخطوات", "Steps")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                    Text(verbatim: num(steps.today)).font(AzmFont.number(24, .semibold)).foregroundStyle(UF.ink)
                    Text(steps.source == .sample ? T("أرقام توضيحية: لا يوجد مستشعر خطوات هنا", "Sample numbers: no step sensor here")
                         : steps.source == .unavailable ? T("لا إذن لقراءة الخطوات: فعّله من إعدادات الجوال › عزم › الحركة واللياقة", "No permission to read steps: turn on Motion & Fitness for Azm in Settings")
                         : steps.source == .health ? T("من Apple Health", "From Apple Health")
                         : T("من مستشعر الحركة في جوالك", "From your phone's motion sensor"))
                        .font(AzmFont.body(11)).foregroundStyle(UF.muted)
                }
                Spacer()
                MiniBars(values: steps.days.map(Double.init))
            }
        }
        .softCard(padding: 18)
    }

    private var kcal: Int { steps.activeKcal ?? (store.workoutKcal(on: .now) + Int(Double(steps.today) * 0.04)) }
    private var minutes: Int { store.minutes(on: .now) }

    private var rings: some View {
        ActivityRings(rings: [
            .init(id: 0, progress: Double(kcal) / 600, tint: AzmColor.coral),
            .init(id: 1, progress: Double(minutes) / Double(max(1, store.minutesGoal)), tint: AzmColor.teal),
            .init(id: 2, progress: Double(steps.today) / Double(max(1, store.stepGoal)), tint: AzmColor.sky),
        ], lineWidth: 9, gap: 3)
        .frame(width: 96, height: 96)
    }

    private var numbers: some View {
        VStack(alignment: .leading, spacing: 12) {
            row(AzmColor.coral, T("الطاقة", "Move"), "\(num(kcal))/600", T("سعرة", "kcal"))
            row(AzmColor.teal, T("التمرين", "Exercise"), "\(minutes)/\(store.minutesGoal)", T("د", "min"))
            row(AzmColor.sky, T("الخطوات", "Steps"), "\(num(Double(steps.today) / 1000, 1))/\(store.stepGoal / 1000)", T("ألف", "k"))
        }
    }

    private func row(_ tint: Color, _ title: String, _ value: String, _ unit: String) -> some View {
        HStack(spacing: 8) {
            Circle().fill(tint).frame(width: 7, height: 7)
            Text(title).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                .lineLimit(1).fixedSize()
            Spacer(minLength: 4)
            Text(verbatim: value).font(AzmFont.number(13, .semibold)).foregroundStyle(UF.ink).lineLimit(1).fixedSize()
            Text(unit).font(AzmFont.body(10)).foregroundStyle(UF.muted).lineLimit(1).fixedSize()
        }
        .accessibilityElement(children: .combine)
    }
}
