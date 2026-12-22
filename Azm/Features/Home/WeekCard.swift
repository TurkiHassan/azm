import SwiftUI

/// This week, Sunday to Saturday: minutes trained per day, today in teal, and the plan's
/// count for the week with the streak beside it.
struct WeekCard: View {
    @Environment(AzmStore.self) private var store

    var body: some View {
        let days = store.thisWeek
        let minutes = days.map { Double(store.minutes(on: $0)) }
        let top = max(minutes.max() ?? 1, Double(store.minutesGoal))
        let today = days.firstIndex { Calendar.current.isDateInToday($0) } ?? 0
        let trained = Set(days.indices.filter { minutes[$0] > 0 })

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text(T("نشاط الأسبوع", "Weekly activity"))
                    .font(AzmFont.display(16, .bold)).foregroundStyle(UF.ink)
                Spacer()
                if store.hasSample { SampleBadge() }
                HStack(spacing: 4) {
                    Text(verbatim: "\(store.sessionsThisWeek)/\(store.plan.daysPerWeek)")
                        .font(AzmFont.number(13, .semibold)).foregroundStyle(UF.ink)
                    Text(T("أيام", "days")).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                }
            }
            WeekBars(values: minutes.map { max(0.06, $0 / top) }, labels: Fmt.weekdayLetters, highlight: today, active: trained)
            if store.weekStreak > 0 {
                HStack(spacing: 8) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(AzmColor.coral)
                    Text(T("\(store.weekStreak) أسابيع متتالية التزمت فيها بخطتك",
                           "\(store.weekStreak) weeks in a row on plan"))
                        .font(AzmFont.body(12, .medium)).foregroundStyle(UF.muted)
                }
            }
        }
        .softCard(padding: 18)
    }
}
