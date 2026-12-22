import SwiftUI

/// One exercise inside the session: what to do and why (the progression's reason, visible as in
/// openGym), how close you are to a record, and its sets.
struct ExerciseBlock: View {
    var index: Int
    var entry: LoggedEntry
    var isCurrent: Bool
    var isExpanded: Bool
    var select: () -> Void
    var edit: (SessionView.SetRef) -> Void
    var showGuide: (Exercise) -> Void

    @Environment(AzmStore.self) private var store

    private var exercise: Exercise? { Catalogue.exercise(entry.exerciseID) }

    var body: some View {
        if let ex = exercise {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    GuideThumb(exercise: ex, size: isExpanded ? 56 : 44) { showGuide(ex) }
                        .accessibilityIdentifier("list.guide")
                    Button(action: select) {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                if isCurrent && !entry.sets.allSatisfy(\.done) {
                                    Text(T("الحركة الحالية", "Current exercise"))
                                        .font(AzmFont.body(11, .semibold))
                                        .foregroundStyle(UF.accent)
                                }
                                Text(ex.title)
                                    .font(AzmFont.body(isExpanded ? 18 : 16, .semibold))
                                    .foregroundStyle(UF.ink)
                                Text(caption)
                                    .font(AzmFont.body(13))
                                    .foregroundStyle(UF.muted)
                            }
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 4)
                            if !entry.sets.isEmpty && entry.sets.allSatisfy(\.done) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 19, weight: .medium))
                                    .foregroundStyle(UF.accent)
                                    .accessibilityHidden(true)
                            }
                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(UF.muted)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: AzmMetric.touchTarget)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(UFPressStyle(scale: 0.98))
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(isExpanded ? T("يخفي مجموعات الحركة", "Hides exercise sets")
                                                   : T("يعرض مجموعات الحركة", "Shows exercise sets"))
                }
                if isExpanded {
                    if let lastPerformance {
                        Label(lastPerformance, systemImage: "clock.arrow.circlepath")
                            .font(AzmFont.body(13, .medium))
                            .foregroundStyle(UF.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let reason = entry.reason {
                        reasonLine(reason, trend: entry.trend ?? 0)
                    }
                    VStack(spacing: 8) {
                        ForEach(Array(entry.sets.enumerated()), id: \.element.id) { s, set in
                            SetRowView(number: workNumber(s), set: set, exercise: ex,
                                       isRecord: store.session?.records.contains { $0.setID == set.id } == true,
                                       onTick: { store.toggleSet(entry: index, set: s) },
                                       onEdit: { edit(.init(entry: index, set: s)) })
                        }
                    }
                    let work = entry.sets.filter { !$0.warmup }
                    HStack(spacing: 10) {
                        Text(T("المجموعات", "Sets")).font(AzmFont.body(14, .medium)).foregroundStyle(UF.ink)
                        Spacer()
                        CountStepper(value: work.count,
                                     canDecrease: work.contains { !$0.done },
                                     decrease: { store.removeOpenSet(entry: index) },
                                     increase: { store.addSet(entry: index) },
                                     label: T("عدد المجموعات", "Number of sets"))
                    }
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AzmColor.track.opacity(0.35)))
                    if let hint = recordHint {
                        Label(hint, systemImage: "trophy")
                            .font(AzmFont.body(12, .medium)).foregroundStyle(AzmColor.amber)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
            }
            .softCard(padding: 14, radius: 16, lifted: isExpanded)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(AzmColor.teal.opacity(isExpanded ? 0.55 : 0), lineWidth: 1.25)
            }
        }
    }

    private var caption: String {
        let work = entry.sets.filter { !$0.warmup }
        let done = work.filter(\.done).count
        if let s = entry.target.seconds { return T("\(done)/\(work.count) · \(s) ث", "\(done)/\(work.count) · \(s) s") }
        return T("\(done)/\(work.count) مجموعات · \(entry.target.reps) تكرارات", "\(done)/\(work.count) sets · \(entry.target.reps) reps")
    }

    private var lastPerformance: String? {
        let sessions = store.workouts.lazy.reversed()
        for workout in sessions {
            guard let set = workout.entries.reversed().lazy
                .filter({ $0.exerciseID == entry.exerciseID })
                .compactMap({ $0.workSets.last }).first else { continue }

            let prefix = workout.sample ? T("آخر مجموعة توضيحية", "Last sample set")
                                        : T("آخر مجموعة مسجّلة", "Last logged set")
            let load = set.weight > 0 ? T("\(Fmt.kg(set.weight)) كجم · ", "\(Fmt.kg(set.weight)) kg · ") : ""
            let performance = set.seconds.map(Fmt.clock) ?? T("\(set.reps) تكرار", "\(set.reps) reps")
            return "\(prefix): \(load)\(performance)"
        }
        return nil
    }

    /// Warm-ups are labelled W; work sets are numbered from 1.
    private func workNumber(_ s: Int) -> String {
        if entry.sets[s].warmup { return "W" }
        return "\(entry.sets[..<s].filter { !$0.warmup }.count + 1)"
    }

    private var recordHint: String? {
        guard let next = entry.sets.first(where: { !$0.done && !$0.warmup }) else { return nil }
        var base = Records.baseline(entry.exerciseID, in: store.realWorkouts)
        entry.sets.filter(\.done).forEach { base.absorb($0) }
        return Records.hint(weight: next.weight, base: base)
    }

    private func reasonLine(_ reason: String, trend: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: trend > 0 ? "arrow.up.circle.fill" : trend < 0 ? "arrow.down.circle.fill" : "equal.circle.fill")
                .foregroundStyle(trend > 0 ? AzmColor.teal : trend < 0 ? AzmColor.coral : UF.muted)
            Text(reason).font(AzmFont.body(12, .medium)).foregroundStyle(UF.ink.opacity(0.8))
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(AzmColor.tealSoft.opacity(0.55)))
    }
}

/// The movement's picture while you train: a tap plays how it is done.
struct GuideThumb: View {
    var exercise: Exercise
    var size: CGFloat
    var open: () -> Void

    var body: some View {
        Button {
            Feedback.play(.open)
            open()
        } label: {
            ExerciseThumb(exercise: exercise, size: size)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(Circle().fill(AzmColor.heroShade.opacity(0.88)))
                        .padding(2)
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(UFPressStyle(scale: 0.94))
        .accessibilityLabel(T("طريقة أداء \(exercise.title)", "How to do \(exercise.title)"))
    }
}

/// A set row: number, weight × reps (tap to edit), and the tick. A ticked set lights up teal; a
/// record set wears a small gold trophy.
struct SetRowView: View {
    var number: String
    var set: LoggedSet
    var exercise: Exercise
    var isRecord: Bool
    var onTick: () -> Void
    var onEdit: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if set.warmup {
                    Image(systemName: "flame.fill").font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(set.done ? AzmColor.onAccent : AzmColor.amber)
                } else {
                    Text(verbatim: number).font(AzmFont.number(13, .bold))
                        .foregroundStyle(set.done ? AzmColor.onAccent : UF.ink)
                }
            }
            .frame(width: 30, height: 30)
            .background(Circle().fill(set.done ? (set.warmup ? AzmColor.amber : AzmColor.teal) : (set.warmup ? AzmColor.amberSoft : AzmColor.track.opacity(0.7))))
            .accessibilityLabel(set.warmup ? T("إحماء", "Warm-up") : T("المجموعة \(number)", "Set \(number)"))

            Button(action: onEdit) {
                HStack(spacing: 6) {
                    if let sec = set.seconds {
                        valueChip(Fmt.clock(sec), nil)
                        if set.weight > 0 { valueChip("+" + Fmt.kg(set.weight), T("كجم", "kg")) }
                    } else {
                        if !exercise.isBodyweight || set.weight > 0 {
                            valueChip(Fmt.kg(set.weight), T("كجم", "kg"))
                            Text(verbatim: "×").font(AzmFont.number(13)).foregroundStyle(UF.muted)
                        }
                        valueChip("\(set.reps)", T("تكرار", "reps"))
                    }
                }
                .frame(minHeight: AzmMetric.touchTarget)
                .contentShape(Rectangle())
            }
            .buttonStyle(UFPressStyle(scale: 0.96))
            .accessibilityLabel(accessibilityText)
            .accessibilityHint(T("تعديل المجموعة", "Edit set"))

            Spacer(minLength: 0)
            if isRecord {
                Image(systemName: "trophy.fill").font(.system(size: 14)).foregroundStyle(AzmColor.gold)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
            Button(action: onTick) {
                Image(systemName: "checkmark")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(set.done ? AzmColor.onAccent : UF.muted.opacity(0.6))
                    .frame(width: AzmMetric.touchTarget, height: AzmMetric.touchTarget)
                    .background(Circle().fill(set.done ? AnyShapeStyle(LinearGradient(colors: AzmColor.accentGradientColors, startPoint: .top, endPoint: .bottom))
                                                       : AnyShapeStyle(AzmColor.card)))
                    .overlay(Circle().strokeBorder(set.done ? Color.clear : UF.line, lineWidth: 1))
                    .shadow(color: set.done ? AzmColor.tealDeep.opacity(0.35) : .clear, radius: 8, y: 4)
                    .symbolEffect(.bounce, value: set.done)
            }
            .buttonStyle(UFPressStyle(scale: 0.88))
            .accessibilityLabel(set.done ? T("إلغاء تأشير المجموعة", "Untick set") : T("أنهيت المجموعة", "Set done"))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(set.done ? AzmColor.tealSoft.opacity(0.45) : Color.clear))
        .animation(.spring(response: 0.35, dampingFraction: 0.7), value: set.done)
        .animation(.spring(response: 0.4, dampingFraction: 0.6), value: isRecord)
    }

    private func valueChip(_ value: String, _ unit: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(verbatim: value).font(AzmFont.number(18, .semibold)).foregroundStyle(UF.ink)
            if let unit { Text(unit).font(AzmFont.body(10)).foregroundStyle(UF.muted) }
        }
        .padding(.horizontal, 8).padding(.vertical, 4).frame(minHeight: 38)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(AzmColor.card.opacity(0.85)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(UF.line.opacity(0.8), lineWidth: 0.75))
    }

    private var accessibilityText: String {
        if let seconds = set.seconds {
            let time = T("\(seconds) ثانية", "\(seconds) seconds")
            return set.weight > 0 ? T("\(time)، \(Fmt.kg(set.weight)) كجم", "\(time), \(Fmt.kg(set.weight)) kg") : time
        }
        if exercise.isBodyweight && set.weight == 0 { return T("\(set.reps) تكرار", "\(set.reps) reps") }
        return T("\(Fmt.kg(set.weight)) كجم في \(set.reps) تكرارات", "\(Fmt.kg(set.weight)) kilograms for \(set.reps) reps")
    }
}
