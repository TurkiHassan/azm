import SwiftUI

struct WorkoutHistory: View {
    var day: Date? = nil
    @State var recordsOnly = false
    @State private var query = ""
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss

    private var matches: [Workout] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).studioSearchKey
        let source = day.map { store.workouts(on: $0) } ?? store.workouts
        return source.filter { w in
            guard !recordsOnly || !w.records.isEmpty else { return false }
            if key.isEmpty { return true }
            let routine = store.routine(w.routineID)
            if [routine?.nameAR, routine?.nameEN].contains(where: { $0?.studioSearchKey.contains(key) == true }) { return true }
            return w.entries.contains { entry in
                guard let ex = Catalogue.exercise(entry.exerciseID) else { return false }
                return [ex.name, ex.nameAR ?? ""].contains { $0.studioSearchKey.contains(key) }
            }
        }.sorted { $0.start > $1.start }
    }

    var body: some View {
        let results = matches
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                Text(day.map(Fmt.monthDay) ?? T("سجلّ التمارين", "Workout history"))
                    .font(AzmFont.display(26, .bold)).foregroundStyle(UF.ink).accessibilityAddTraits(.isHeader)
            }
            if day == nil {
                AzmSearchField(placeholder: T("ابحث عن حصة أو حركة", "Search workouts or exercises"), text: $query)
                HStack(spacing: 8) {
                    FilterChip(title: T("كل الحصص", "All sessions"), on: !recordsOnly) { recordsOnly = false }
                    FilterChip(title: T("أرقام قياسية", "Records"), on: recordsOnly) { recordsOnly = true }
                    Spacer()
                    Text(num(results.count)).font(AzmFont.number(15)).foregroundStyle(UF.muted)
                }
            }
            if results.isEmpty {
                ContentUnavailableView {
                    Label(recordsOnly ? T("لا توجد أرقام قياسية", "No records yet") : T("لا توجد حصص", "No workouts"),
                          systemImage: recordsOnly ? "trophy" : "calendar")
                } description: {
                    Text(query.isEmpty ? T("ستجد حصصك هنا بعد حفظها.", "Saved workouts will appear here.")
                         : T("جرّب اسم حركة أخرى.", "Try a different exercise."))
                } actions: {
                    if !query.isEmpty {
                        Button(T("مسح البحث", "Clear search")) { query = "" }
                    } else if recordsOnly {
                        Button(T("كل الحصص", "All sessions")) { recordsOnly = false }
                    } else {
                        Button(T("اختر تمرينًا", "Find a workout")) { router.tab = .workouts; router.path = [] }
                    }
                }
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(results) { w in
                            Button { router.open(.recap(w.id)) } label: { row(w) }
                                .buttonStyle(UFPressStyle(scale: 0.98))
                                .accessibilityIdentifier("history.row")
                        }
                    }
                    .padding(.vertical, 4)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
            }
        }
        .padding(.top, 8).padding(.horizontal, AzmMetric.gutter)
        .background(AzmBackground())
    }

    private func row(_ w: Workout) -> some View {
        let routine = store.routine(w.routineID)
        return HStack(spacing: 12) {
            RoutineArt(name: routine?.image ?? "card-strength", mirrorsInRTL: false)
                .frame(width: 68, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: AzmMetric.tile))
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: LangFormatters.date("d MMM yyyy · HH:mm").string(from: w.start) + (w.sample ? T(" · مثال", " · Sample") : ""))
                    .font(AzmFont.body(12, .medium)).foregroundStyle(UF.muted)
                Text(routine?.title ?? T("حصة تدريب", "Workout"))
                    .font(AzmFont.display(21, .bold)).foregroundStyle(UF.ink)
                Text(T("\(Fmt.hm(w.minutes)) · \(w.setsDone) مجموعات · \(num(w.volume)) كجم",
                       "\(Fmt.hm(w.minutes)) · \(w.setsDone) sets · \(num(w.volume)) kg"))
                    .font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                if !w.records.isEmpty {
                    Label(T("أرقام قياسية · \(w.records.count)", "Records · \(w.records.count)"), systemImage: "trophy.fill")
                        .font(AzmFont.body(12, .semibold)).foregroundStyle(UF.accent)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward").font(.footnote.bold()).foregroundStyle(UF.muted)
        }
        .multilineTextAlignment(.leading)
        .softCard(padding: 14)
        .accessibilityElement(children: .combine)
    }
}

struct WorkoutRecap: View {
    let id: UUID
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                Text(T("ملخّص الحصة", "Workout summary")).accessibilityIdentifier("recap.title").font(AzmFont.display(25)).foregroundStyle(UF.ink)
                Spacer()
            }
            .padding(.horizontal, AzmMetric.gutter)
            if let w = store.workouts.first(where: { $0.id == id }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        SessionSummary(workout: w)
                        SectionHeader(title: T("تفاصيل المجموعات", "Set breakdown"))
                        ForEach(w.entries) { entry in
                            breakdown(entry, records: w.records)
                        }
                    }.padding(.horizontal, AzmMetric.gutter).padding(.bottom, 24)
                }.scrollIndicators(.hidden)
            } else {
                ContentUnavailableView(T("الحصة غير متاحة", "Workout unavailable"), systemImage: "calendar")
            }
        }
        .padding(.top, 8).background(AzmBackground())
    }

    private func breakdown(_ entry: LoggedEntry, records: [RecordMark]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                if let ex = Catalogue.exercise(entry.exerciseID) {
                    ExerciseThumb(exercise: ex, size: 42)
                    Text(ex.title).font(AzmFont.body(16, .bold)).foregroundStyle(UF.ink)
                }
                Spacer()
                Text(verbatim: "\(entry.workSets.count)/\(entry.sets.filter { !$0.warmup }.count)")
                    .font(AzmFont.number(15)).foregroundStyle(UF.accent)
            }
            ForEach(Array(entry.sets.enumerated()), id: \.element.id) { index, set in
                Divider()
                let marks = records.filter { $0.setID == set.id }
                let count = entry.sets[...index].filter { !$0.warmup }.count
                HStack {
                    Text(set.warmup ? T("إحماء", "Warm-up") : T("مجموعة \(count)", "Set \(count)"))
                        .foregroundStyle(UF.muted)
                    Spacer()
                    if set.done {
                        if set.weight > 0 { Text(Fmt.kg(set.weight) + T(" كجم", " kg")) }
                        Text(set.seconds.map(Fmt.clock) ?? T("\(set.reps) تكرار", "\(set.reps) reps"))
                    } else {
                        Text(T("لم تُنفّذ", "Skipped")).foregroundStyle(UF.muted)
                    }
                }
                .font(AzmFont.body(14, .medium)).foregroundStyle(UF.ink)
                .accessibilityElement(children: .combine)
                ForEach(marks) { mark in
                    Label(mark.title, systemImage: "trophy.fill")
                        .font(AzmFont.body(13, .semibold)).foregroundStyle(UF.accent)
                }
            }
        }.softCard(padding: 18)
    }
}

/// A consistent, private recap for both the finish sheet and the journal.
struct SessionSummary: View {
    let workout: Workout
    @Environment(AzmStore.self) private var store

    var body: some View {
        let routine = store.routine(workout.routineID)
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: LangFormatters.date(T("EEEE، d MMM yyyy", "EEEE, d MMM yyyy")).string(from: workout.start))
                .font(AzmFont.body(14, .medium)).foregroundStyle(AzmColor.heroCaption)
            Text(routine?.title ?? T("حصة تدريب", "Workout"))
                .font(AzmFont.display(34, .heavy)).foregroundStyle(.white)
            if workout.sample {
                Label(T("حصة توضيحية", "Sample workout"), systemImage: "info.circle")
                    .font(AzmFont.body(13, .semibold)).foregroundStyle(.white)
            }
            Spacer(minLength: 20)
            HStack(spacing: 8) {
                metric(T("المدة", "Time"), Fmt.clock(max(0, Int(workout.duration))))
                metric(T("المجموعات", "Sets"), "\(workout.setsDone)")
                metric(T("الحجم (كجم)", "Volume (kg)"), num(workout.volume))
            }
        }
        .padding(20).frame(maxWidth: .infinity, minHeight: 210, alignment: .leading)
        .background {
            RoutineArt(name: routine?.image ?? "card-strength")
                .saturation(AzmTheme.isProStyle ? 0 : 1)
                .overlay(LinearGradient(colors: [AzmColor.heroShade.opacity(0.55), AzmColor.heroShade.opacity(0.98)],
                                        startPoint: .top, endPoint: .bottom))
        }
        .clipShape(RoundedRectangle(cornerRadius: AzmMetric.hero))
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(AzmFont.body(13, .medium)).foregroundStyle(.white.opacity(0.85))
            Text(verbatim: value).font(AzmFont.number(23, .bold)).foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
        }.frame(maxWidth: .infinity, alignment: .leading).accessibilityElement(children: .combine)
    }
}

struct SampleBadge: View {
    var body: some View {
        Text(T("بيانات توضيحية", "Sample data"))
            .font(AzmFont.body(11, .semibold)).foregroundStyle(UF.muted)
            .padding(.horizontal, 9).padding(.vertical, 4)
            .background(AzmColor.track, in: Capsule())
    }
}
