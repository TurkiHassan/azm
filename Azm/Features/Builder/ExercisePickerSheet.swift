import SwiftUI

/// The exercise library: search in Arabic or English, filter by muscle group, tap to add.
struct ExercisePickerSheet: View {
    var onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var group: MuscleGroup?

    enum MuscleGroup: String, CaseIterable {
        case chest, back, legs, shoulders, arms, core, cardio
        var title: String {
            switch self {
            case .chest: T("صدر", "Chest")
            case .back: T("ظهر", "Back")
            case .legs: T("أرجل", "Legs")
            case .shoulders: T("أكتاف", "Shoulders")
            case .arms: T("ذراعان", "Arms")
            case .core: T("جذع", "Core")
            case .cardio: T("تحمّل", "Cardio")
            }
        }
        func matches(_ e: Exercise) -> Bool {
            switch self {
            case .chest: e.bodyPart == "chest"
            case .back: e.bodyPart == "back"
            case .legs: ["upper legs", "lower legs"].contains(e.bodyPart)
            case .shoulders: e.bodyPart == "shoulders"
            case .arms: e.bodyPart == "upper arms"
            case .core: e.bodyPart == "waist"
            case .cardio: e.bodyPart == "cardio" || e.target == "cardiovascular system"
            }
        }
    }

    private var list: [Exercise] {
        let all = Catalogue.exercises.values.sorted { $0.title < $1.title }
        let q = query.studioSearchKey
        return all.filter { e in
            (group?.matches(e) ?? true) &&
            (q.isEmpty || e.title.studioSearchKey.contains(q) || e.name.studioSearchKey.contains(q) || e.targetTitle.studioSearchKey.contains(q))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(T("أضف تمرينًا", "Add a move")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                Spacer()
                SoftIconButton(symbol: "xmark", label: T("إغلاق", "Close"), size: 40) { dismiss() }
            }
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(UF.muted)
                TextField(T("ابحث بالاسم أو العضلة", "Search by name or muscle"), text: $query)
                    .font(AzmFont.body(15)).foregroundStyle(UF.ink)
            }
            .padding(.horizontal, 14).frame(height: 46)
            .background(Capsule().fill(AzmColor.card.opacity(0.8)))
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    FilterChip(title: T("الكل", "All"), on: group == nil) { group = nil }
                    ForEach(MuscleGroup.allCases, id: \.self) { g in FilterChip(title: g.title, on: group == g) { group = g } }
                }
                .padding(.horizontal, AzmMetric.gutter)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -AzmMetric.gutter)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(list) { ex in
                        Button {
                            onPick(ex.id)
                            UFToastCenter.shared.show(T("أضيف «\(ex.title)»", "Added “\(ex.title)”"), symbol: "plus")
                        } label: {
                            HStack(spacing: 12) {
                                ExerciseThumb(exercise: ex, size: 44)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(ex.title).font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink).lineLimit(2)
                                    Text(verbatim: ex.targetTitle + " · " + ex.equipmentTitle).font(AzmFont.body(11)).foregroundStyle(UF.muted)
                                }
                                Spacer(minLength: 4)
                                Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundStyle(AzmColor.teal)
                            }
                            .softCard(padding: 10, radius: 16)
                        }
                        .buttonStyle(UFPressStyle(scale: 0.98))
                    }
                }
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
        }
        .padding(.horizontal, AzmMetric.gutter)
        .padding(.top, 18)
        .background(AzmBackground(tone: .cool))
    }
}
