import SwiftUI

struct WorkoutsView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    private enum Scope: String, CaseIterable {
        case routines, exercises

        var title: String {
            switch self {
            case .routines: T("جلسات التدريب", "Workout sessions")
            case .exercises: T("دليل الحركات", "Exercise library")
            }
        }
    }

    @State private var scope: Scope = QA.page == "library" ? .exercises : .routines
    @State private var routineQuery = ""
    @State private var exerciseQuery = ""
    @State private var equipment: String?
    @State private var kind: RoutineKind?

    private var query: Binding<String> {
        scope == .routines ? $routineQuery : $exerciseQuery
    }

    private var routines: [Routine] {
        let planIDs = store.plan.routineIDs
        let source = store.allRoutines
        let planned = planIDs.compactMap { id in source.first { $0.id == id } }
        let order = planned + source.filter { !planIDs.contains($0.id) }
        let q = routineQuery.trimmingCharacters(in: .whitespacesAndNewlines).studioSearchKey
        return order.filter { routine in
            guard kind == nil || routine.kind == kind else { return false }
            return q.isEmpty || [routine.nameAR, routine.nameEN].contains { $0.studioSearchKey.contains(q) }
                || routine.slots.contains { slot in
                    guard let exercise = Catalogue.exercise(slot.exerciseID) else { return false }
                    return [exercise.name, exercise.nameAR ?? ""].contains { $0.studioSearchKey.contains(q) }
                }
        }
    }

    private var exercises: [Exercise] {
        let q = exerciseQuery.trimmingCharacters(in: .whitespacesAndNewlines).studioSearchKey
        return Catalogue.exercises.values.filter { exercise in
            guard equipment == nil || exercise.equipment == equipment else { return false }
            return q.isEmpty || [exercise.name, exercise.nameAR ?? "", exercise.target, exercise.targetTitle,
                                 exercise.equipment, exercise.equipmentTitle].contains { $0.studioSearchKey.contains(q) }
        }
        .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    private var equipmentOptions: [String] {
        Set(Catalogue.exercises.values.map(\.equipment)).sorted {
            Muscle.equipment($0).localizedStandardCompare(Muscle.equipment($1)) == .orderedAscending
        }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text(T("التمارين", "Training")).font(AzmFont.display(30)).foregroundStyle(UF.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    SoftIconButton(symbol: "calendar", label: T("خطط التدريب", "Training plans")) { router.open(.plans) }
                    SoftIconButton(symbol: "plus", label: T("أنشئ تمرينًا", "New workout")) {
                        router.open(.editRoutine(.blank(name: "")))
                    }
                }
                AzmSegments(choices: Scope.allCases, selection: $scope, title: \.title)
                AzmSearchField(placeholder: scope == .routines ? T("ابحث في جلسات التدريب", "Search workouts")
                               : T("ابحث باسم الحركة أو العضلة", "Search by exercise or muscle"), text: query)
                    .id(scope)
                if scope == .routines {
                    chips
                    if routineQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && kind == nil {
                        planBanner
                        ListenCard()
                    }
                    routineResults
                } else {
                    exerciseResults
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(AzmBackground(tone: .warm))
        .qaInsets()
    }

    private var routineResults: some View {
        let results = routines
        return Group {
            SectionHeader(title: T("جلسات التدريب", "Workout sessions"))
            if results.isEmpty {
                emptyResults {
                    routineQuery = ""
                    kind = nil
                }
            }
            ForEach(results) { routine in
                RoutineCard(routine: routine, inPlan: store.plan.routineIDs.contains(routine.id))
            }
        }
    }

    private var exerciseResults: some View {
        let results = exercises
        return Group {
            HStack(spacing: 8) {
                Text(T("الحركات (\(results.count))", "Exercises (\(results.count))"))
                    .font(AzmFont.display(18, .bold))
                    .foregroundStyle(UF.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Menu {
                    Picker(T("المعدات", "Equipment"), selection: $equipment) {
                        Text(T("كل المعدات", "All equipment")).tag(nil as String?)
                        ForEach(equipmentOptions, id: \.self) { value in
                            Text(Muscle.equipment(value)).tag(Optional(value))
                        }
                    }
                } label: {
                    Label(equipment.map(Muscle.equipment) ?? T("المعدات", "Equipment"),
                          systemImage: "line.3.horizontal.decrease")
                        .font(AzmFont.body(13, .semibold))
                        .foregroundStyle(UF.accent)
                        .padding(.horizontal, 10)
                        .frame(minHeight: AzmMetric.touchTarget)
                        .contentShape(Rectangle())
                }
            }
            if results.isEmpty {
                emptyResults {
                    exerciseQuery = ""
                    equipment = nil
                }
            }
            ForEach(results) { exercise in
                Button {
                    router.open(.exercise(exercise.id))
                } label: {
                    HStack(spacing: 12) {
                        ExerciseThumb(exercise: exercise, size: 50)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(exercise.title)
                                .font(AzmFont.body(16, .semibold))
                                .foregroundStyle(UF.ink)
                            Text(verbatim: "\(exercise.targetTitle) · \(exercise.equipmentTitle)")
                                .font(AzmFont.body(13))
                                .foregroundStyle(UF.muted)
                        }
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        Image(systemName: "chevron.forward")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(UF.muted)
                            .accessibilityHidden(true)
                    }
                    .softCard(padding: 10, radius: AzmMetric.tile)
                }
                .buttonStyle(UFPressStyle(scale: 0.98))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func emptyResults(reset: @escaping () -> Void) -> some View {
        ContentUnavailableView {
            Label(T("لا توجد نتائج", "No results"), systemImage: "magnifyingglass")
        } description: {
            Text(T("جرّب كلمة أخرى أو غيّر عامل التصفية.", "Try another term or change the filter."))
        } actions: {
            Button(T("مسح عوامل التصفية", "Clear filters"), action: reset)
                .font(AzmFont.body(14, .semibold))
                .frame(minHeight: AzmMetric.touchTarget)
        }
        .frame(maxWidth: .infinity)
    }

    private var chips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                FilterChip(title: T("الكل", "All"), on: kind == nil) { kind = nil }
                ForEach(RoutineKind.allCases, id: \.self) { k in
                    FilterChip(title: k.title, on: kind == k) { kind = k }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -AzmMetric.gutter)
        .animation(UFMotion.snappy, value: kind)
    }

    private var planBanner: some View {
        Button {
            router.open(.plans)
        } label: {
            HStack(spacing: 12) {
                IconTile(symbol: "calendar", tint: UF.accent, fill: AzmColor.tealSoft, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.plan.title)
                        .font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                    Text(T("\(store.plan.daysPerWeek) أيام في الأسبوع", "\(store.plan.daysPerWeek) days a week"))
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted).lineLimit(1)
                }
                Spacer(minLength: 4)
                Text(T("تغيير الخطة", "Change plan"))
                    .font(AzmFont.body(13, .semibold)).foregroundStyle(UF.accent)
            }
            .softCard(padding: 14, radius: 18)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
    }
}

/// A compact row for comparing sessions before opening their details.
struct RoutineCard: View {
    var routine: Routine
    var inPlan: Bool
    @Environment(Router.self) private var router

    var body: some View {
        Button {
            router.zoomSource = "routine-\(routine.id)"
            router.open(.routine(routine.id))
        } label: {
            HStack(spacing: 12) {
                RoutineArt(name: routine.image, mirrorsInRTL: false)
                    .frame(width: 90, height: 92)
                    .saturation(AzmTheme.isProStyle ? 0 : 1)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                VStack(alignment: .leading, spacing: 4) {
                    if inPlan {
                        Text(T("من خطتك", "In your plan"))
                            .font(AzmFont.body(11, .semibold))
                            .foregroundStyle(UF.accent)
                    }
                    Text(routine.title)
                        .font(AzmFont.display(22, .bold))
                        .foregroundStyle(UF.ink)
                    Text(T("نحو \(routine.minutes) د · \(routine.slots.count) حركات",
                           "About \(routine.minutes) min · \(routine.slots.count) exercises"))
                        .font(AzmFont.body(13))
                        .foregroundStyle(UF.muted)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(UF.muted)
                    .accessibilityHidden(true)
            }
            .softCard(padding: 10, radius: AzmMetric.tile)
            .ufZoomSource("routine-\(routine.id)", corner: AzmMetric.tile)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
        .accessibilityElement(children: .combine)
        .accessibilityHint(T("يفتح تفاصيل التمرين", "Opens the workout"))
    }
}
