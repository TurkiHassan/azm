import SwiftUI

/// Edit one set with big targets: weight in the exercise's own step, reps one at a time, and for
/// a barbell the plates for each side drawn to scale (openGym's plate math).
struct SetEditorSheet: View {
    var entry: Int
    var set: Int
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private var hasFollowingWork: Bool {
        guard let sets = store.session?.entries[safe: entry]?.sets else { return false }
        return sets.dropFirst(set + 1).contains { !$0.warmup && !$0.done }
    }

    private var logged: LoggedSet? {
        guard let w = store.session, w.entries.indices.contains(entry), w.entries[entry].sets.indices.contains(set) else { return nil }
        return w.entries[entry].sets[set]
    }
    private var exercise: Exercise? { store.session?.entries[safe: entry].flatMap { Catalogue.exercise($0.exerciseID) } }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let s = logged, let ex = exercise {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ex.title).font(AzmFont.display(20)).foregroundStyle(UF.ink).lineLimit(2)
                            Text(s.warmup ? T("مجموعة إحماء", "Warm-up set") : T("مجموعة عمل", "Work set"))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        }
                        Spacer()
                        Button { dismiss() } label: {
                            Text(T("تم", "Done")).font(AzmFont.body(15, .bold)).foregroundStyle(UF.accent).frame(minWidth: 44, minHeight: 44)
                        }
                        .accessibilityIdentifier("set.done")
                    }
                    if s.seconds == nil {
                        if ex.increment > 0 || s.weight > 0 {
                            stepper(T("الوزن", "Weight"), value: Fmt.kg(s.weight), unit: T("كجم", "kg"),
                                    minus: { store.updateSet(entry: entry, set: set, weight: s.weight - max(1, ex.increment)) },
                                    plus: { store.updateSet(entry: entry, set: set, weight: s.weight + max(1, ex.increment)) })
                        }
                        stepper(T("التكرارات", "Reps"), value: "\(s.reps)", unit: nil,
                                minus: { store.updateSet(entry: entry, set: set, reps: s.reps - 1) },
                                plus: { store.updateSet(entry: entry, set: set, reps: s.reps + 1) })
                        if ex.isBarbell && s.weight >= Plates.bar { PlateView(total: s.weight) }
                    } else if let seconds = s.seconds {
                        stepper(T("المدة", "Time"), value: Fmt.clock(seconds), unit: nil,
                                minus: { store.updateSet(entry: entry, set: set, seconds: seconds - 1) },
                                plus: { store.updateSet(entry: entry, set: set, seconds: seconds + 1) })
                    }
                    Spacer(minLength: 0)
                    if !s.warmup {
                        if hasFollowingWork {
                            Button {
                                store.copyToRemainingSets(entry: entry, from: set)
                                Feedback.play(.confirm)
                                dismiss()
                            } label: {
                                Label(T("طبّق على المجموعات التالية", "Apply to remaining sets"), systemImage: "square.on.square")
                            }
                            .buttonStyle(AzmButtonStyle(tone: .quiet, height: 50))
                            .accessibilityIdentifier("set.apply")
                        }
                        Button(role: .destructive) {
                            store.removeSet(entry: entry, set: set)
                            Feedback.play(.fall)
                            dismiss()
                        } label: {
                            Text(T("حذف المجموعة", "Delete set")).font(AzmFont.body(14, .medium)).foregroundStyle(AzmColor.coralText)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }
            }
            .padding(AzmMetric.gutter)
            .padding(.top, 14)
        }
        .background(AzmBackground(tone: .cool))
    }

    private func stepper(_ title: String, value: String, unit: String?, minus: @escaping () -> Void, plus: @escaping () -> Void) -> some View {
        HStack {
            Text(title).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
            Spacer()
            HStack(spacing: 4) {
                round("minus", T("أنقص", "Decrease"), minus)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(verbatim: value).font(AzmFont.number(24, .semibold)).foregroundStyle(UF.ink)
                        .contentTransition(.numericText())
                        .monospacedDigit()
                    if let unit { Text(unit).font(AzmFont.body(12)).foregroundStyle(UF.muted) }
                }
                .frame(minWidth: 80)
                round("plus", T("زِد", "Increase"), plus)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .softCard(padding: 12, radius: 16)
    }

    private func round(_ symbol: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Feedback.play(.tick)
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: symbol).font(.system(size: 16, weight: .bold)).foregroundStyle(UF.ink)
                .frame(width: 48, height: 48)
                .background(Circle().fill(AzmColor.track.opacity(0.7)))
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(label)
    }
}

/// The bar itself, plates sliding on as the weight changes, with what goes on each side in words.
struct PlateView: View {
    var total: Double

    var body: some View {
        let (plates, left) = Plates.perSide(total)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(T("على كل جانب", "Each side")).font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                Spacer()
                Text(verbatim: plates.isEmpty ? T("البار فقط (20)", "Bar only (20)") : plates.map(Fmt.kg).joined(separator: " + "))
                    .font(AzmFont.number(13, .semibold)).foregroundStyle(UF.ink)
                    .environment(\.layoutDirection, .leftToRight)
            }
            ToolStage(load: .bar(total))
                .frame(height: AzmMetric.editorStage)
                .environment(\.layoutDirection, .leftToRight)
                .accessibilityHidden(true)
            if left > 0.01 {
                Text(T("يتبقى \(Fmt.kg(left)) كجم لا تكفيها الأقراص المتاحة", "\(Fmt.kg(left)) kg can't be made with standard plates"))
                    .font(AzmFont.body(11)).foregroundStyle(AzmColor.coralText)
            }
        }
        .softCard(padding: 14, radius: 16)
        .accessibilityElement(children: .combine)
    }
}
