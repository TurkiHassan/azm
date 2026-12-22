import SwiftUI

/// The workout itself. Weights arrive pre-filled from the progression rule, a tick starts the
/// rest timer, records are caught the moment a set beats your history, and the bar along the top
/// fills with sets and live volume.
struct SessionView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("azm.focusSession") private var preferredFocus = true
    @State private var previewFocus = !QA.flag("-list")

    private var focus: Bool {
        get { QA.flag("-nosave") ? previewFocus : preferredFocus }
        nonmutating set {
            if QA.flag("-nosave") { previewFocus = newValue } else { preferredFocus = newValue }
        }
    }
    @State private var editing: SetRef?
    @State private var guide: Exercise?
    @State private var confirmFinish = false
    @State private var confirmDiscard = false
    @State private var burst = 0
    @State private var selectedExercise: Int?
    @State private var exerciseCollapsed = false

    struct SetRef: Identifiable, Hashable { let entry: Int; let set: Int; var id: String { "\(entry)-\(set)" } }

    @Environment(PodcastPlayer.self) private var podcast
    @State private var podcastFull = false

    var body: some View {
        ZStack(alignment: .bottom) {
            AzmBackground(tone: .cool)
            if let w = store.session {
                content(w)
                    .safeAreaInset(edge: .bottom, spacing: 0) {
                        VStack(spacing: 8) {
                            if store.restUntil != nil {
                                RestDock()
                                    .padding(.horizontal, AzmMetric.gutter)
                                    .transition(.move(edge: .bottom).combined(with: .opacity))
                            }
                            // The podcast keeps its controls within reach while you train.
                            if podcast.episode != nil {
                                MiniPlayer(open: { podcastFull = true })
                                    .transition(.move(edge: .bottom).combined(with: .opacity))
                            }
                        }
                        .padding(.vertical, store.restUntil != nil || podcast.episode != nil ? 8 : 0)
                    }
                    .frame(maxWidth: QA.value("-width").flatMap(Double.init).map { CGFloat($0) } ?? .infinity)
            }
            StudioBurstOverlay(style: .emeraldGlow, trigger: burst)
                .frame(height: 380)
                .frame(maxHeight: .infinity, alignment: .top)
                .allowsHitTesting(false)
        }
        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.82), value: store.restUntil == nil)
        .sheet(isPresented: $podcastFull) {
            NowPlayingView()
                .environment(podcast)
                .presented()
                .presentationCornerRadius(28)
        }
        .sheet(item: $guide) { exercise in
            ExerciseDetailView(exercise: exercise, close: { guide = nil })
                .presented().presentationCornerRadius(30)
        }
        .sheet(item: $editing) { ref in
            SetEditorSheet(entry: ref.entry, set: ref.set)
                .environment(store)
                .presented()
                .presentationDetents([.height(550), .large])
                .presentationCornerRadius(34)
                .presentationDragIndicator(.visible)
        }
        .onChange(of: store.recordPulse) { _, _ in
            guard let first = store.lastRecords.first else { return }
            if !reduceMotion { burst += 1 }
            Feedback.play(.glass)
            UFToastCenter.shared.show(T("رقم قياسي: \(first.title)", "Record: \(first.title)"), symbol: "trophy.fill")
        }
        .onChange(of: store.session == nil) { _, ended in if ended { dismiss() } }
        .confirmationDialog(finishTitle, isPresented: $confirmFinish, titleVisibility: .visible) {
            if let w = store.session, w.setsDone > 0 {
                Button(T("احفظ وأنهِ", "Save and finish")) { finish() }
                Button(T("تجاهل التمرين", "Discard workout"), role: .destructive) { confirmDiscard = true }
            } else {
                Button(T("تجاهل التمرين", "Discard workout"), role: .destructive) { store.discardSession() }
            }
            Button(T("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(T("يُحسب التقدّم من المجموعات التي أنجزتها فقط.", "Only completed sets count toward your progress."))
        }
        .confirmationDialog(T("تجاهل هذا التمرين؟", "Discard this workout?"), isPresented: $confirmDiscard, titleVisibility: .visible) {
            Button(T("تجاهل ولا تحفظ", "Discard, don't save"), role: .destructive) {
                store.discardSession()
            }
            Button(T("إلغاء", "Cancel"), role: .cancel) {}
        }
    }

    private var finishTitle: String {
        guard let w = store.session else { return "" }
        if w.setsDone == 0 { return T("لم تُكمل أي مجموعة عمل بعد", "No work sets completed yet") }
        let open = w.entries.flatMap(\.sets).filter { !$0.done && !$0.warmup }.count
        return open == 0 ? T("أنهيت كل المجموعات", "Every set is done")
                         : T("بقيت \(open) مجموعات لم تُؤشَّر", "\(open) sets are not ticked")
    }

    private func content(_ w: Workout) -> some View {
        let routine = store.routine(w.routineID)
        let all = w.entries.flatMap(\.sets).filter { !$0.warmup }
        let done = all.filter(\.done).count
        let current = currentIndex(w)
        return VStack(spacing: 0) {
            VStack(spacing: 10) {
                topBar(routine?.title ?? T("التمرين", "Workout"), start: w.start)
                progress(done: done, total: all.count, volume: w.volume)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.vertical, 8)
            if focus {
                FocusSession(workout: w, edit: { editing = $0 }, finish: { confirmFinish = true },
                             showList: { focus = false }, muted: editing != nil)
            } else {
                exerciseList(w, current: current)
            }
        }
    }

    private func exerciseList(_ w: Workout, current: Int) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    SectionHeader(title: T("حركات التمرين", "Workout exercises"))
                    ForEach(Array(w.entries.enumerated()), id: \.element.id) { index, entry in
                        ExerciseBlock(index: index, entry: entry, isCurrent: index == current,
                                      isExpanded: !exerciseCollapsed && index == (selectedExercise ?? current),
                                      select: { selectExercise(index, current: current) },
                                      edit: { editing = $0 },
                                      showGuide: { guide = $0 })
                            .id(index)
                    }
                    Button(role: .destructive) { confirmDiscard = true } label: {
                        Text(T("تجاهل التمرين", "Discard workout"))
                            .font(AzmFont.body(14, .medium))
                            .foregroundStyle(AzmColor.coralText)
                            .frame(maxWidth: .infinity, minHeight: AzmMetric.touchTarget)
                            .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, AzmMetric.gutter)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .onAppear { if current > 0 { proxy.scrollTo(current, anchor: .top) } }
            .onChange(of: current) { _, new in
                guard selectedExercise == nil else { return }
                exerciseCollapsed = false
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.35)) {
                    proxy.scrollTo(new, anchor: .top)
                }
            }
        }
    }

    private func selectExercise(_ index: Int, current: Int) {
        if index == (selectedExercise ?? current) {
            exerciseCollapsed.toggle()
        } else {
            selectedExercise = index == current ? nil : index
            exerciseCollapsed = false
        }
        Feedback.play(.select)
    }

    private func currentIndex(_ w: Workout) -> Int {
        w.entries.firstIndex { e in e.sets.contains { !$0.done } } ?? max(0, w.entries.count - 1)
    }

    private func topBar(_ title: String, start: Date) -> some View {
        HStack(spacing: 8) {
            SoftIconButton(symbol: "chevron.down", label: T("تصغير", "Minimise")) { dismiss() }
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(AzmFont.display(20, .bold)).foregroundStyle(UF.ink).lineLimit(2).minimumScaleFactor(0.75)
                    .accessibilityAddTraits(.isHeader)
                TimelineView(.periodic(from: .now, by: 1)) { ctx in
                    Text(verbatim: Fmt.clock(Int(ctx.date.timeIntervalSince(start))))
                        .font(AzmFont.number(13, .medium)).foregroundStyle(UF.muted)
                        .monospacedDigit()
                }
            }
            Spacer()
            SoftIconButton(symbol: focus ? "list.bullet" : "scope",
                           label: focus ? T("كل المجموعات", "All sets") : T("وضع التركيز", "Focus mode")) {
                focus.toggle()
                selectedExercise = nil
                exerciseCollapsed = false
            }
            .accessibilityIdentifier("session.mode")
            Button { confirmFinish = true } label: {
                Text(T("إنهاء", "Finish"))
                    .lineLimit(1).fixedSize(horizontal: true, vertical: false)
                    .font(AzmFont.body(14, .bold)).foregroundStyle(AzmColor.onAccent)
                    .padding(.horizontal, 16).frame(height: 40)
                    .background(Capsule().fill(AzmColor.tealDeep))
                    .frame(minHeight: AzmMetric.touchTarget)
            }
            .buttonStyle(UFPressStyle(scale: 0.94))
            .accessibilityIdentifier("session.finish")
        }
    }

    private func progress(done: Int, total: Int, volume: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(verbatim: "\(done)/\(total)").font(AzmFont.number(14, .semibold)).foregroundStyle(UF.ink)
                Text(T("مجموعات", "sets")).font(AzmFont.body(12)).foregroundStyle(UF.muted)
                Spacer()
                Text(verbatim: num(volume)).font(AzmFont.number(14, .semibold)).foregroundStyle(UF.ink)
                    .contentTransition(.numericText(value: volume))
                Text(T("كجم", "kg volume")).font(AzmFont.body(12)).foregroundStyle(UF.muted)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AzmColor.track)
                    Capsule().fill(LinearGradient(colors: [AzmColor.teal.opacity(0.7), AzmColor.teal], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * CGFloat(done) / CGFloat(max(1, total)))
                        .shadow(color: AzmColor.teal.opacity(0.4), radius: 4, y: 2)
                }
            }
            .frame(height: 6)
            .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.8), value: done)
            .accessibilityHidden(true)
        }
        .padding(.bottom, 4)
        .accessibilityElement(children: .combine)
    }

    private func finish() {
        guard let w = store.finishSession() else { return }
        Feedback.play(.confirm)
        router.pendingSummary = w
        router.showSession = false
    }
}
