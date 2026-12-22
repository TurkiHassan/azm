import SwiftUI

/// Edit a workout day: its name, rest, and every move's sets and reps (or seconds). Works on a draft;
/// nothing changes until you save. Built-in days are saved as your own copy and can be restored.
struct RoutineEditorView: View {
    var original: Routine
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Routine
    @State private var name: String
    @State private var picking = false
    @State private var confirmDelete = false

    init(original: Routine) {
        self.original = original
        _draft = State(initialValue: original)
        _name = State(initialValue: original.title)
    }

    private var dirty: Bool { draft != original || name != original.title }

    private var canSave: Bool {
        dirty && !draft.slots.isEmpty && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Text(original.title.isEmpty ? T("تمرين جديد", "New workout") : T("تعديل التمرين", "Edit workout"))
                        .font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink)
                    Spacer()
                    Button { save() } label: {
                        Text(T("حفظ", "Save")).font(AzmFont.body(15, .bold)).foregroundStyle(canSave ? AzmColor.onAccent : UF.muted)
                            .padding(.horizontal, 18).frame(height: 40)
                            .background(Capsule().fill(canSave ? AzmColor.tealDeep : AzmColor.track))
                            .frame(minHeight: 44)
                    }
                    .disabled(!canSave)
                }

                VStack(alignment: .leading, spacing: 12) {
                    TextField(T("اسم التمرين", "Workout name"), text: $name)
                        .font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                        .submitLabel(.done)
                    Rectangle().fill(UF.line).frame(height: 0.75)
                    HStack {
                        Label(T("الراحة بين المجموعات", "Rest between sets"), systemImage: "timer")
                            .font(AzmFont.body(14, .medium)).foregroundStyle(UF.ink)
                        Spacer()
                        CountStepper(value: draft.rest, canDecrease: draft.rest > 15, canIncrease: draft.rest < 300,
                                     decrease: { draft.rest -= 15 }, increase: { draft.rest += 15 },
                                     label: T("الراحة بالثواني", "Rest in seconds"), format: Fmt.clock)
                    }
                    HStack(spacing: 14) {
                        Label("\(draft.minutes) " + T("د", "min"), systemImage: "clock")
                        Label("\(draft.slots.reduce(0) { $0 + $1.sets }) " + T("مجموعة", "sets"), systemImage: "square.stack.3d.up")
                    }
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                }
                .softCard(padding: 16)

                Text(T("التمارين", "Moves")).font(AzmFont.display(18, .bold)).foregroundStyle(UF.ink).padding(.top, 4)
                if draft.slots.isEmpty {
                    Text(T("لا تمارين بعد. أضف أول تمرين من المكتبة.", "No moves yet. Add the first one from the library."))
                        .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                }
                ForEach(Array(draft.slots.enumerated()), id: \.offset) { i, slot in
                    if let ex = Catalogue.exercise(slot.exerciseID) {
                        SlotEditorRow(slot: $draft.slots[i], exercise: ex, index: i, count: draft.slots.count,
                                      move: { move(i, by: $0) }, remove: { remove(i) })
                    }
                }
                Button {
                    Feedback.play(.open)
                    picking = true
                } label: {
                    Label(T("إضافة تمرين", "Add a move"), systemImage: "plus")
                }
                .buttonStyle(.azmQuiet)

                if !original.isCustom && store.isEdited(original.id) {
                    Button { restore() } label: {
                        Text(T("استعادة اليوم الأصلي", "Restore the original day"))
                            .font(AzmFont.body(14, .medium)).foregroundStyle(UF.accent).frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
                if original.isCustom && store.customRoutines.contains(where: { $0.id == original.id }) {
                    Button { confirmDelete = true } label: {
                        Text(T("حذف هذا اليوم", "Delete this day"))
                            .font(AzmFont.body(14, .medium)).foregroundStyle(AzmColor.coralText).frame(maxWidth: .infinity, minHeight: 44)
                    }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.immediately)
        .background(AzmBackground(tone: .cool))
        .qaInsets()
        .sheet(isPresented: $picking) {
            ExercisePickerSheet { id in add(id) }
                .presented()
                .presentationDetents([.large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
        .confirmationDialog(T("حذف «\(name)»؟", "Delete “\(name)”?"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(T("احذف اليوم", "Delete day"), role: .destructive) {
                store.removeRoutine(original.id)
                dismiss()
            }
        } message: {
            Text(T("يُزال من خطتك. سجل تمارينك السابقة يبقى.", "It leaves your plan. Your past workouts stay."))
        }
    }

    private func add(_ id: String) {
        guard let ex = Catalogue.exercise(id) else { return }
        let timed = ex.mode != .reps
        withAnimation(.snappy) {
            draft.slots.append(Slot(exerciseID: id, sets: 3, reps: timed ? 0 : 10, seconds: timed ? 30 : nil))
        }
        Feedback.play(.drop)
    }

    private func remove(_ i: Int) {
        Feedback.play(.fall)
        _ = withAnimation(.snappy) { draft.slots.remove(at: i) }
    }

    private func move(_ i: Int, by d: Int) {
        let j = i + d
        guard draft.slots.indices.contains(j) else { return }
        Feedback.play(.tick)
        withAnimation(.snappy) { draft.slots.swapAt(i, j) }
    }

    private func save() {
        var r = draft
        if name != original.title || r.isCustom {
            let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !clean.isEmpty { r.nameAR = clean; r.nameEN = clean }
        }
        if r.isCustom { r.refreshArt() }
        store.saveRoutine(r)
        Reminders.shared.reschedule(store)
        UFToastCenter.shared.show(T("حُفظ «\(r.title)»", "Saved “\(r.title)”"), symbol: "checkmark")
        dismiss()
    }

    private func restore() {
        store.restoreRoutine(original.id)
        Reminders.shared.reschedule(store)
        UFToastCenter.shared.show(T("عاد اليوم إلى أصله", "Day restored"), symbol: "arrow.uturn.backward")
        dismiss()
    }
}

/// One move in the editor: picture and name on top, sets and reps (or seconds) steppers under it.
struct SlotEditorRow: View {
    @Binding var slot: Slot
    var exercise: Exercise
    var index: Int
    var count: Int
    var move: (Int) -> Void
    var remove: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                ExerciseThumb(exercise: exercise, size: 44)
                Text(exercise.title)
                    .font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                    .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Menu {
                    if index > 0 { Button { move(-1) } label: { Label(T("للأعلى", "Move up"), systemImage: "arrow.up") } }
                    if index < count - 1 { Button { move(1) } label: { Label(T("للأسفل", "Move down"), systemImage: "arrow.down") } }
                    Button(role: .destructive) { remove() } label: { Label(T("حذف", "Remove"), systemImage: "trash") }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 15, weight: .bold)).foregroundStyle(UF.muted)
                        .frame(width: 44, height: 44).contentShape(Rectangle())
                }
                .accessibilityLabel(T("خيارات التمرين", "Move options"))
            }
            HStack(spacing: 8) {
                field(T("مجموعات", "Sets"), CountStepper(value: slot.sets, canDecrease: slot.sets > 1, canIncrease: slot.sets < 10,
                                                         decrease: { slot.sets -= 1 }, increase: { slot.sets += 1 },
                                                         label: T("المجموعات", "Sets")))
                if let sec = slot.seconds {
                    field(T("ثوانٍ", "Seconds"), CountStepper(value: sec, canDecrease: sec > 10, canIncrease: sec < 300,
                                                             decrease: { slot.seconds = sec - 5 }, increase: { slot.seconds = sec + 5 },
                                                             label: T("الثواني", "Seconds")))
                } else {
                    field(T("تكرارات", "Reps"), CountStepper(value: slot.reps, canDecrease: slot.reps > 1, canIncrease: slot.reps < 50,
                                                            decrease: { slot.reps -= 1 }, increase: { slot.reps += 1 },
                                                            label: T("التكرارات", "Reps")))
                }
            }
        }
        .softCard(padding: 12, radius: 16)
    }

    private func field<C: View>(_ title: String, _ control: C) -> some View {
        VStack(spacing: 2) {
            Text(title).font(AzmFont.body(11)).foregroundStyle(UF.muted)
            control
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(AzmColor.track.opacity(0.35)))
    }
}
