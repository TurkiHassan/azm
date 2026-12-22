import SwiftUI

/// One workout day: the photo, three facts, and the list of moves with today's targets as the
/// progression rule worked them out (the reason is one tap away on each move).
struct RoutineDetailView: View {
    var initial: Routine
    @Environment(AzmStore.self) private var store
    /// Always the latest version, so edits made in the editor show when you come back.
    private var routine: Routine { store.routine(initial.id) ?? initial }
    @Environment(Router.self) private var router
    @State private var shown = false
    @State private var confirmReplace = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AzmMetric.sectionGap) {
                hero.ufLift(shown, delay: 0.02)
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
            .accessibilityIdentifier("routine.start")
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.bottom, 8)
            .background(alignment: .bottom) {
                LinearGradient(colors: [Color.clear, UF.bg], startPoint: .top, endPoint: .center)
                    .frame(height: 110).ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
        .qaInsets()
        .onFirstAppear { shown = true }
        .confirmationDialog(T("لديك تمرين آخر لم ينتهِ", "Another workout is still running"), isPresented: $confirmReplace, titleVisibility: .visible) {
            Button(T("احذف السابق وابدأ هذا", "Discard it and start this one"), role: .destructive) {
                store.discardSession()
                begin()
            }
            Button(T("عودة إلى السابق", "Back to the running one")) { router.showSession = true }
            Button(T("إلغاء", "Cancel"), role: .cancel) {}
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) {
                    router.back(from: .routine(initial.id))
                }
                Spacer()
                SoftIconButton(symbol: "slider.horizontal.3", label: T("تعديل التمارين والمجموعات", "Edit moves and sets")) {
                    router.open(.editRoutine(routine))
                }
            }
            .padding(10)
            Spacer(minLength: 64)
            VStack(alignment: .leading, spacing: 6) {
                Text(routine.kind.title + " · " + routine.level.title)
                    .font(AzmFont.body(14, .semibold)).foregroundStyle(AzmColor.heroCaption)
                Text(routine.title)
                    .font(AzmFont.display(34, .bold)).foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 16) { facts }
                    VStack(alignment: .leading, spacing: 8) { facts }
                }
                .font(AzmFont.body(14, .semibold)).foregroundStyle(.white.opacity(0.9))
                .padding(.top, 6)
            }
            .padding(.horizontal, 20).padding(.bottom, 20)
        }
        .frame(maxWidth: .infinity, minHeight: 264, alignment: .bottomLeading)
        .background {
            RoutineArt(name: routine.header)
                .saturation(AzmTheme.isProStyle ? 0 : 0.9)
                .overlay(LinearGradient(stops: [
                    .init(color: .clear, location: 0.16),
                    .init(color: AzmColor.heroShade.opacity(0.72), location: 0.57),
                    .init(color: AzmColor.heroShade, location: 1)
                ], startPoint: .top, endPoint: .bottom))
        }
        .clipShape(RoundedRectangle(cornerRadius: AzmMetric.hero))
        .overlay(RoundedRectangle(cornerRadius: AzmMetric.hero).strokeBorder(.white.opacity(0.12)))
    }

    @ViewBuilder private var facts: some View {
        Label(T("نحو \(routine.minutes) د", "~\(routine.minutes) min"), systemImage: "timer")
        Label(T("نحو \(routine.kcal) سعرة", "~\(routine.kcal) kcal"), systemImage: "flame")
        Label(T("\(routine.slots.reduce(0) { $0 + $1.sets }) مجموعة", "\(routine.slots.reduce(0) { $0 + $1.sets }) sets"), systemImage: "square.stack")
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
                        .multilineTextAlignment(.leading)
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
            .contentShape(Rectangle())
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
