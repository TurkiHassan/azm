import SwiftUI

/// A rolling week keeps the next workout visible even on Saturday.
struct TrainingStrip: View {
    @Binding var offset: Int
    let today: Date
    @Environment(AzmStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Namespace private var selection

    var body: some View {
        HStack(spacing: 0) {
            ForEach(-3...3, id: \.self) { index in
                let date = Calendar.current.date(byAdding: .day, value: index, to: today) ?? today
                day(date, index: index)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func day(_ date: Date, index: Int) -> some View {
        let cal = Calendar(identifier: .gregorian)
        let weekday = cal.component(.weekday, from: date)
        let selected = index == offset
        let done = store.workouts(on: date).contains { $0.setsDone > 0 }
        let planned = index >= 0 && store.plan.schedule[weekday] != nil
        let status = done ? T("اكتمل", "Completed") : planned ? T("تمرين", "Workout")
            : index < 0 ? T("لا توجد حصة", "No workout") : T("راحة", "Rest")
        let accent = selected ? AzmColor.onAccent : UF.accent
        return Button {
            guard offset != index else { return }
            Feedback.play(.select)
            withAnimation(reduced ? nil : .spring(response: 0.32, dampingFraction: 0.88)) { offset = index }
        } label: {
            VStack(spacing: 4) {
                Text(index == 0 ? T("اليوم", "Today") : Fmt.weekdayLetters[weekday - 1])
                    .font(AzmFont.body(12, .semibold))
                    .foregroundStyle(selected || index == 0 ? accent : UF.muted)
                    .lineLimit(1).minimumScaleFactor(0.7)
                Text(verbatim: "\(cal.component(.day, from: date))")
                    .font(AzmFont.number(17, .semibold))
                    .foregroundStyle(selected ? AzmColor.onAccent : UF.ink)
                Group {
                    if done {
                        Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy))
                    } else if planned {
                        Circle().frame(width: 5, height: 5)
                    } else {
                        Capsule().frame(width: 8, height: 2).opacity(0.4)
                    }
                }.frame(height: 10).foregroundStyle(done || planned || selected ? accent : UF.muted)
            }
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background {
                if selected {
                    Capsule().fill(AzmColor.tealDeep)
                        .matchedGeometryEffect(id: "day", in: selection)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.96))
        .accessibilityLabel("\(Fmt.weekdayName(weekday)) \(Fmt.monthDay(date))، \(status)")
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("home.day.\(index)")
    }
}
