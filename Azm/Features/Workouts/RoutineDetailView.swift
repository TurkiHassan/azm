import SwiftUI

/// One workout day: the photo, three facts, and the list of moves with today's targets as the
/// progression rule worked them out (the reason is one tap away on each move).
struct RoutineDetailView: View {
    var initial: Routine
    @Environment(AzmStore.self) private var store
    /// Always the latest version, so edits made in the editor show when you come back.
    private var routine: Routine { store.routine(initial.id) ?? initial }
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false
    @State private var confirmReplace = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AzmMetric.sectionGap) {
                HStack(spacing: 12) {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Spacer()
                    SoftIconButton(symbol: "slider.horizontal.3", label: T("تعديل التمارين والمجموعات", "Edit moves and sets")) {
                        router.open(.editRoutine(routine))
                    }
                }
                hero.ufLift(shown, delay: 0.02)
                facts.ufRise(shown, delay: 0.08)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(T("الحركات (\(routine.slots.count))", "Exercises (\(routine.slots.count))"))
                            .font(AzmFont.display(18, .bold)).foregroundStyle(UF.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text(store.rule.title).font(AzmFont.body(12, .medium)).foregroundStyle(UF.muted)
                    }
                    ForEach(Array(routine.slots.enumerated()), id: \.offset) { i, slot in
                        if let ex = Catalogue.exercise(slot.exerciseID) {
                            SlotRow(slot: slot, exercise: ex, prescription: store.prescription(for: slot))
                                .ufLift(shown, delay: 0.12 + UFMotion.stagger(i))
                        }
                    }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground(tone: .cool))
        .safeAreaInset(edge: .bottom) {
            Button { start() } label: {
                Label(store.session?.routineID == routine.id ? T("استأنف التمرين", "Resume workout")
                      : T("ابدأ التمرين", "Start workout"), systemImage: "play.fill")
            }
            .buttonStyle(.azm)
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.bottom, 8)
            .background(alignment: .bottom) {
                LinearGradient(colors: [Color.clear, UF.bg.opacity(0.9)], startPoint: .top, endPoint: .center)
                    .frame(height: 110).ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
        .qaInsets()
        .onFirstAppear { shown = true }
        .confirmationDialog(T("لديك تمرين آخر لم ينتهِ", "Another workout is still running"), isPresented: $confirmReplace, titleVisibility: .visible) {
            Button(T("أنهِ السابق وابدأ هذا", "Discard it and start this one"), role: .destructive) {
                store.discardSession()
                begin()
            }
            Button(T("عودة إلى السابق", "Back to the running one")) { router.showSession = true }
            Button(T("إلغاء", "Cancel"), role: .cancel) {}
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 0) {
            RoutineArt(name: routine.header)
                .frame(height: 152)
                .clipped()
            VStack(alignment: .leading, spacing: 3) {
                Text(routine.kind.title)
                    .font(AzmFont.body(13, .semibold)).foregroundStyle(UF.accent)
                Text(routine.title)
                    .font(AzmFont.display(27, .bold)).foregroundStyle(UF.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .softCard(padding: 0, radius: 16, lifted: true)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var facts: some View {
        HStack(spacing: 0) {
            fact(T("مدة تقديرية", "Est. duration"), "\(routine.minutes)", T("د", "min"))
            divider
            fact(T("سعرات تقديرية", "Est. calories"), "\(routine.kcal)", T("سعرة", "kcal"))
            divider
            fact(T("المستوى", "Level"), routine.level.title, nil)
        }
        .softCard(padding: 10, radius: AzmMetric.tile)
    }

    private var divider: some View { Rectangle().fill(UF.line).frame(width: 1, height: 34) }

    private func fact(_ title: String, _ value: String, _ unit: String?) -> some View {
        VStack(spacing: 4) {
            Text(title).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                .multilineTextAlignment(.center)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: value).font(unit == nil ? AzmFont.body(16, .semibold) : AzmFont.number(18, .semibold)).foregroundStyle(UF.ink)
                if let unit { Text(unit).font(AzmFont.body(11)).foregroundStyle(UF.muted) }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func start() {
        if store.session?.routineID == routine.id { router.showSession = true; return }
        if store.session != nil { confirmReplace = true; return }
        begin()
    }

    private func begin() {
        Feedback.play(.rise)
        store.startSession(routine)
        router.showSession = true
    }
}

/// A move in the list: its picture, sets × reps, and today's weight with an arrow when it went up.
struct SlotRow: View {
    var slot: Slot
    var exercise: Exercise
    var prescription: Prescription?
    @Environment(Router.self) private var router

    var body: some View {
        Button {
            router.open(.exercise(exercise.id))
        } label: {
            HStack(spacing: 12) {
                ExerciseThumb(exercise: exercise, size: 54)
                VStack(alignment: .leading, spacing: 3) {
                    Text(exercise.title)
                        .font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                        .lineLimit(2).minimumScaleFactor(0.9)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: setsLine)
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                }
                Spacer(minLength: 6)
                if let p = prescription, p.weight > 0 {
                    HStack(spacing: 3) {
                        if p.move == .increase {
                            Image(systemName: "arrow.up").font(.system(size: 10, weight: .bold)).foregroundStyle(AzmColor.teal)
                        } else if p.move == .deload {
                            Image(systemName: "arrow.down").font(.system(size: 10, weight: .bold)).foregroundStyle(AzmColor.coral)
                        }
                        Text(verbatim: Fmt.kg(p.weight)).font(AzmFont.number(14, .semibold)).foregroundStyle(UF.ink)
                        Text(T("كجم", "kg")).font(AzmFont.body(11)).foregroundStyle(UF.muted)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                }
                Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold)).foregroundStyle(UF.muted)
            }
            .softCard(padding: 10, radius: 16)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
    }

    private var setsLine: String {
        let reps = prescription?.reps ?? slot.reps
        if let s = prescription?.seconds ?? slot.seconds {
            return T("\(slot.sets) مجموعات × \(s) ث", "\(slot.sets) sets × \(s) sec")
        }
        return T("\(slot.sets) مجموعات × \(reps) تكرارات", "\(slot.sets) sets × \(reps) reps")
    }
}

/// The movement photo for an exercise, on its soft tile.
struct ExerciseThumb: View {
    var exercise: Exercise
    var size: CGFloat = 54

    var body: some View {
        Picture(name: exercise.thumb, fallback: AzmColor.tealSoft)
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
            .accessibilityHidden(true)
    }
}
