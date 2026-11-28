import SwiftUI

/// Build your own week: switch on the days you train, give each one a workout (a ready day or one you
/// make), and edit any of them down to sets and reps. Starts from your current plan as a template.
struct PlanBuilderView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var schedule: [Int: String] = [:]
    @State private var loaded = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Text(T("ابنِ خطتك", "Build your plan")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                    Spacer()
                }
                Text(T("فعّل أيام تمرينك، واختر لكل يوم تمرينًا جاهزًا أو ابنِ يومك بتمارينه ومجموعاته.",
                       "Switch on your training days, then give each a ready workout or build your own, move by move."))
                    .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 6) {
                    Text(verbatim: "\(schedule.count)").font(AzmFont.number(15, .semibold)).foregroundStyle(UF.ink)
                    Text(T("أيام تمرين في الأسبوع", "training days a week")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                    Spacer()
                    WeekStrip(schedule: schedule)
                }

                ForEach(1...7, id: \.self) { wd in
                    DayRow(weekday: wd, routineID: binding(wd), onEdit: { r in router.open(.editRoutine(r)) },
                           onNew: { newDay(wd) })
                }

                Button { apply() } label: { Text(T("اعتمد خطتي", "Use my plan")) }
                    .buttonStyle(.azm)
                    .disabled(schedule.isEmpty)
                    .padding(.top, 6)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .onAppear {
            guard !loaded else { return }
            loaded = true
            schedule = store.customSchedule.isEmpty ? store.plan.schedule : store.customSchedule
        }
    }

    private func binding(_ wd: Int) -> Binding<String?> {
        Binding(get: { schedule[wd] }, set: { schedule[wd] = $0 })
    }

    private func newDay(_ wd: Int) {
        let r = Routine.blank(name: T("يوم \(Fmt.weekdayName(wd))", "\(Fmt.weekdayName(wd)) workout"))
        store.saveRoutine(r)
        schedule[wd] = r.id
        router.open(.editRoutine(r))
    }

    private func apply() {
        store.customSchedule = schedule.filter { store.routine($0.value) != nil }
        store.choosePlan(Plan.customID)
        Reminders.shared.reschedule(store)
        UFToastCenter.shared.show(T("صارت خطتك الخاصة فعّالة", "Your own plan is on"), symbol: "calendar")
        dismiss()
    }
}

/// One weekday: a switch, and when it's on, the workout for it with change and edit.
private struct DayRow: View {
    var weekday: Int
    @Binding var routineID: String?
    var onEdit: (Routine) -> Void
    var onNew: () -> Void
    @Environment(AzmStore.self) private var store

    var body: some View {
        let on = routineID != nil
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(Fmt.weekdayName(weekday)).font(AzmFont.body(16, .semibold)).foregroundStyle(UF.ink)
                Spacer()
                UFSwitch(isOn: Binding(get: { on }, set: { new in
                    routineID = new ? (store.allRoutines.first?.id) : nil
                }), label: Fmt.weekdayName(weekday))
            }
            if let id = routineID, let r = store.routine(id) {
                HStack(spacing: 10) {
                    RoutineArt(name: r.image)
                        .frame(width: 52, height: 52)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(r.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink).lineLimit(1)
                        Text(verbatim: "\(r.slots.count) " + T("تمارين", "moves") + " · \(r.minutes) " + T("د", "min"))
                            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    }
                    Spacer(minLength: 4)
                    Menu {
                        ForEach(store.allRoutines) { option in
                            Button { routineID = option.id } label: {
                                if option.id == id { Label(option.title, systemImage: "checkmark") } else { Text(option.title) }
                            }
                        }
                        Divider()
                        Button { onNew() } label: { Label(T("يوم جديد من الصفر", "New day from scratch"), systemImage: "plus") }
                    } label: {
                        Text(T("تغيير", "Change")).font(AzmFont.body(13, .semibold)).foregroundStyle(UF.accent)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    Button { onEdit(r) } label: {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 15, weight: .semibold)).foregroundStyle(UF.ink)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(AzmColor.track.opacity(0.5)))
                    }
                    .accessibilityLabel(T("تعديل التمارين", "Edit moves"))
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            } else {
                Text(T("راحة", "Rest")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
            }
        }
        .softCard(padding: 14, radius: 16, lifted: on)
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: on)
    }
}
