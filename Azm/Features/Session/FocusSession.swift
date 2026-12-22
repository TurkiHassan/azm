import SwiftUI

struct NextSet: Identifiable {
    let entryIndex: Int
    let setIndex: Int
    let entry: LoggedEntry
    let set: LoggedSet
    let exercise: Exercise
    var id: UUID { self.set.id }

    init?(_ workout: Workout) {
        guard let i = workout.entries.firstIndex(where: { $0.sets.contains { !$0.done } }),
              let j = workout.entries[i].sets.firstIndex(where: { !$0.done }),
              let exercise = Catalogue.exercise(workout.entries[i].exerciseID) else { return nil }
        entryIndex = i
        setIndex = j
        entry = workout.entries[i]
        set = entry.sets[j]
        self.exercise = exercise
    }

    var label: String {
        let matching = entry.sets.filter { $0.warmup == set.warmup }
        let number = (matching.firstIndex { $0.id == id } ?? 0) + 1
        return (set.warmup ? T("إحماء", "Warm-up") : T("المجموعة", "Set")) + "  \(number)/\(matching.count)"
    }
}

struct FocusSession: View {
    let workout: Workout
    let edit: (SessionView.SetRef) -> Void
    let finish: () -> Void
    let showList: () -> Void
    /// The set editor is open with its own stage: this one follows quietly.
    var muted = false
    @Environment(AzmStore.self) private var store
    /// The exercise whose last set broke a record: its bar wears gold until you move on.
    @State private var goldEntry: UUID?
    @State private var guide: Exercise?
    @State private var undoID: UUID?

    var body: some View {
        let next = NextSet(workout)
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let next {
                        movement(next).id("movement")
                        target(next)
                        if !next.set.warmup, let reason = next.entry.reason {
                            Label(reason, systemImage: "info.circle")
                                .font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } else {
                        completion
                    }
                    if let next, let following = workout.entries.dropFirst(next.entryIndex + 1)
                        .first(where: { $0.sets.contains { !$0.done } }),
                       let exercise = Catalogue.exercise(following.exerciseID) {
                        HStack(spacing: 12) {
                            GuideThumb(exercise: exercise, size: 44) { guide = exercise }
                            Button(action: showList) {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(T("الحركة التالية", "Up next")).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                                        Text(exercise.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                                    }.multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "list.bullet").foregroundStyle(UF.muted)
                                }.contentShape(Rectangle())
                            }
                            .buttonStyle(UFPressStyle(scale: 0.98))
                            .accessibilityHint(T("يعرض كل المجموعات", "View all sets"))
                        }
                    }
                }
                .padding(.horizontal, AzmMetric.gutter).padding(.vertical, 8)
            }
            .scrollIndicators(.hidden)
            .onChange(of: next?.entry.id) { _, id in
                if id != nil { proxy.scrollTo("movement", anchor: .top) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 12) {
                if let undoID {
                    SoftIconButton(symbol: "arrow.uturn.backward", label: T("تراجع عن آخر مجموعة", "Undo last set")) {
                        undo(undoID)
                    }
                    .accessibilityIdentifier("focus.undo")
                }
                if store.restUntil != nil {
                    Button(action: showList) {
                        Label(T("عرض المجموعات", "View sets"), systemImage: "list.bullet")
                            .font(AzmFont.body(15, .semibold)).foregroundStyle(UF.accent)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                } else if let next {
                    Button {
                        guard store.session?.entries[safe: next.entryIndex]?.sets[safe: next.setIndex]?.id == next.id,
                              store.session?.entries[safe: next.entryIndex]?.sets[safe: next.setIndex]?.done == false else { return }
                        undoID = next.id
                        let pulse = store.recordPulse
                        store.toggleSet(entry: next.entryIndex, set: next.setIndex)
                        if store.recordPulse != pulse { goldEntry = next.entry.id }
                    } label: {
                        Label(next.set.warmup ? T("أنهيت مجموعة الإحماء", "Warm-up set done") : T("أنهيت المجموعة", "Complete set"),
                              systemImage: "checkmark")
                    }
                    .buttonStyle(.azm)
                    .accessibilityIdentifier("focus.complete")
                } else {
                    Button(action: finish) { Text(T("إنهاء التمرين", "Finish workout")) }
                        .buttonStyle(.azm)
                }
            }
            .padding(.horizontal, AzmMetric.gutter).padding(.vertical, 8)
            .background(UF.bg.ignoresSafeArea())
        }
        .sheet(item: $guide) { exercise in
            ExerciseDetailView(exercise: exercise, close: { guide = nil })
                .presented().presentationCornerRadius(30)
        }
    }

    @ViewBuilder
    private func movement(_ next: NextSet) -> some View {
        let load = ToolLoad(exercise: next.exercise, set: next.set)
        VStack(alignment: .leading, spacing: 12) {
            if load.isHeld {
                // The bar is the stage, and the movement rides in the corner it leaves free. Neither is mirrored.
                ToolStage(load: load, gold: goldEntry == next.entry.id, framing: store.restUntil == nil ? .aside : .face,
                          restUntil: store.restUntil, restTotal: store.restTotal, muted: muted,
                          onTap: { edit(.init(entry: next.entryIndex, set: next.setIndex)) })
                    .frame(height: AzmMetric.sessionStage)
                    .padding(.horizontal, -AzmMetric.gutter)
                    .overlay(alignment: .topTrailing) {
                        if store.restUntil == nil { guideInset(next).transition(.opacity) }
                    }
                    .environment(\.layoutDirection, .leftToRight)
            } else {
                guideStage(next)
            }
            HStack {
                Text(next.exercise.title)
                    .font(AzmFont.display(24, .bold)).foregroundStyle(UF.ink)
                    .multilineTextAlignment(.leading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Text(verbatim: "\(next.entryIndex + 1)/\(workout.entries.count)")
                    .font(AzmFont.number(14)).foregroundStyle(UF.muted)
            }
        }
    }

    private var howTo: some View {
        Label(T("طريقة الأداء", "How to"), systemImage: "info.circle")
            .font(AzmFont.body(13, .semibold)).foregroundStyle(.white)
    }

    private func openGuide(_ next: NextSet) {
        Feedback.play(.open)
        guide = next.exercise
    }

    /// No weight to show: the movement itself takes the stage.
    private func guideStage(_ next: NextSet) -> some View {
        Button { openGuide(next) } label: {
            ZStack(alignment: .bottomTrailing) {
                ExerciseDemonstration(exercise: next.exercise, allowsPlayback: guide == nil)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .allowsHitTesting(false)
                    .id(next.exercise.id)
                howTo
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(AzmColor.heroShade.opacity(0.88), in: Capsule())
                    .padding(12)
            }
            .clipShape(RoundedRectangle(cornerRadius: AzmMetric.card))
        }
        .buttonStyle(UFPressStyle(scale: 0.99))
        .accessibilityLabel(T("طريقة أداء \(next.exercise.title)", "How to do \(next.exercise.title)"))
        .accessibilityIdentifier("focus.guide")
    }

    private func guideInset(_ next: NextSet) -> some View {
        Button { openGuide(next) } label: {
            VStack(spacing: 0) {
                Color.clear
                    .frame(width: AzmMetric.guideInset, height: AzmMetric.guideInset * 0.72)
                    .overlay {
                        ExerciseDemonstration(exercise: next.exercise, allowsPlayback: guide == nil)
                            .frame(width: AzmMetric.guideInset * 1.3)
                            .id(next.exercise.id)
                    }
                    .clipped()
                howTo
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 6)
                    .frame(width: AzmMetric.guideInset, height: 32)
                    .background(AzmColor.heroShade)
                    .environment(\.layoutDirection, isAR ? .rightToLeft : .leftToRight)
            }
            .clipShape(RoundedRectangle(cornerRadius: AzmMetric.tile, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: AzmMetric.tile, style: .continuous).strokeBorder(UF.line, lineWidth: 0.75))
            .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.96))
        .accessibilityLabel(T("طريقة أداء \(next.exercise.title)", "How to do \(next.exercise.title)"))
        .accessibilityIdentifier("focus.guide")
    }

    private func target(_ next: NextSet) -> some View {
        Button {
            edit(.init(entry: next.entryIndex, set: next.setIndex))
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(next.label, systemImage: next.set.warmup ? "flame.fill" : "dumbbell.fill")
                        .font(AzmFont.body(15, .bold)).foregroundStyle(UF.accent)
                    Spacer()
                    Label(T("تعديل", "Edit"), systemImage: "pencil")
                        .font(AzmFont.body(14, .medium)).foregroundStyle(UF.muted)
                }
                HStack(spacing: 4) {
                    ForEach(next.entry.sets) { set in
                        Capsule()
                            .fill(set.done ? AzmColor.teal : set.id == next.id ? UF.ink : AzmColor.track)
                            .frame(height: 5)
                    }
                }.accessibilityHidden(true)
                HStack(spacing: 14) {
                    if next.set.weight > 0 || next.exercise.increment > 0 {
                        number(Fmt.kg(next.set.weight), T("كجم", "kg"))
                        Image(systemName: "multiply").font(.headline).foregroundStyle(UF.muted)
                    }
                    if let seconds = next.set.seconds {
                        number(Fmt.clock(seconds), T("دقيقة:ثانية", "min:sec"))
                    } else {
                        number("\(next.set.reps)", T("تكرار", "reps"))
                    }
                }.frame(maxWidth: .infinity).environment(\.layoutDirection, .leftToRight)
            }
            .softCard(padding: 18)
        }.buttonStyle(UFPressStyle(scale: 0.98))
            .accessibilityIdentifier("focus.edit")
    }

    private func number(_ value: String, _ unit: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(verbatim: value).font(AzmFont.number(35, .bold)).foregroundStyle(UF.ink)
                .contentTransition(.numericText())
            Text(unit).font(AzmFont.body(14, .medium)).foregroundStyle(UF.muted)
        }.lineLimit(1).minimumScaleFactor(0.65)
    }

    private var completion: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill").font(.system(size: 52)).foregroundStyle(UF.accent)
            Text(T("اكتملت المجموعات", "All sets complete")).font(AzmFont.display(26)).foregroundStyle(UF.ink)
            Button(T("مراجعة المجموعات", "Review sets"), action: showList).buttonStyle(.azmQuiet)
        }.frame(maxWidth: .infinity).padding(.vertical, 24)
    }

    private func undo(_ id: UUID) {
        guard let i = workout.entries.firstIndex(where: { $0.sets.contains { $0.id == id } }),
              let j = workout.entries[i].sets.firstIndex(where: { $0.id == id && $0.done }) else { return }
        store.toggleSet(entry: i, set: j)
        undoID = nil
        goldEntry = nil
    }
}
