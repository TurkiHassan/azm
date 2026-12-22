import SwiftUI

struct LogFoodSheet: View {
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var choice: Food?
    @State private var slot: MealSlot = {
        let hour = Calendar.current.component(.hour, from: .now)
        return hour < 11 ? .breakfast : hour < 16 ? .lunch : hour < 21 ? .dinner : .snack
    }()

    private var results: [Food] {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines).studioSearchKey
        return FoodLibrary.all.filter { food in
            key.isEmpty || [food.nameAR, food.nameEN].contains { $0.studioSearchKey.contains(key) }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(T("سجّل وجبة", "Log a meal")).font(AzmFont.display(26)).foregroundStyle(UF.ink)
                Spacer()
                SoftIconButton(symbol: "xmark", label: T("إغلاق", "Close")) { dismiss() }
            }
            AzmSearchField(placeholder: T("ابحث عن طعام", "Search foods"), text: $query)
            MealSlotPicker(slot: $slot)
            Text(T("اضغط على الصنف لتعديل الكمية أو + لإضافة حصة واحدة.",
                   "Tap a food to adjust portions or + to add one serving."))
                .font(AzmFont.body(13)).foregroundStyle(UF.muted)
            if results.isEmpty {
                ContentUnavailableView {
                    Label(T("لا توجد نتائج", "No results"), systemImage: "magnifyingglass")
                } actions: {
                    Button(T("مسح البحث", "Clear search")) { query = "" }
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(results) { food in row(food) }
                        Text(T("القيم تقريبية لحصة واحدة.", "Estimated values per serving."))
                            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    }.padding(.bottom, 24)
                }
                .scrollIndicators(.hidden).scrollDismissesKeyboard(.interactively)
            }
        }
        .padding(.horizontal, AzmMetric.gutter).padding(.top, 18)
        .background(AzmBackground(tone: .warm))
        .sheet(item: $choice) { food in
            PortionSheet(food: food, slot: slot) { dismiss() }
                .presented().presentationCornerRadius(30)
        }
    }

    private func row(_ food: Food) -> some View {
        HStack(spacing: 6) {
            Button { choice = food } label: {
                HStack(spacing: 12) {
                    MealArtwork(food: food, size: 50)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(food.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                        Text(T("\(food.kcal) سعرة · \(food.protein) جم بروتين", "\(food.kcal) kcal · \(food.protein) g protein"))
                            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    }
                    Spacer(minLength: 0)
                }
                .multilineTextAlignment(.leading).contentShape(Rectangle())
            }.buttonStyle(UFPressStyle(scale: 0.98))
                .accessibilityIdentifier("food.\(food.id)")
            Button {
                store.logFood(food, slot: slot)
                Feedback.play(.confirm)
                UFToastCenter.shared.show(T("أضيف إلى \(slot.title)", "Added to \(slot.title)"), symbol: "fork.knife")
                dismiss()
            } label: {
                Image(systemName: "plus").font(.system(size: 16, weight: .bold))
                    .foregroundStyle(UF.accent).frame(width: 44, height: 44)
                    .background(AzmColor.tealSoft, in: Circle())
            }.buttonStyle(UFPressStyle(scale: 0.92))
                .accessibilityLabel(T("أضف حصة من \(food.title)", "Add one serving of \(food.title)"))
        }.softCard(padding: 12, radius: 18)
    }
}

private struct MealSlotPicker: View {
    @Binding var slot: MealSlot

    var body: some View {
        AzmSegments(choices: MealSlot.allCases, selection: $slot) {
            $0 == .snack ? T("خفيفة", "Snack") : $0.title
        }
    }
}

struct MealArtwork: View {
    let food: Food
    let size: CGFloat
    var body: some View {
        Group {
            if let name = food.picture {
                Picture(name: name, fallback: AzmColor.coralSoft)
            } else {
                AzmColor.coralSoft.overlay {
                    Image(systemName: "fork.knife").font(.system(size: size * 0.38)).foregroundStyle(AzmColor.coralText)
                }
            }
        }.frame(width: size, height: size).clipShape(Circle()).accessibilityHidden(true)
    }
}

struct PortionSheet: View {
    let food: Food
    let editing: MealLog?
    let onSaved: () -> Void
    @State private var servings: Double
    @State private var slot: MealSlot
    @State private var confirming = false
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    init(food: Food, slot: MealSlot, editing: MealLog? = nil, onSaved: @escaping () -> Void) {
        self.food = food
        self.editing = editing
        self.onSaved = onSaved
        _slot = State(initialValue: slot)
        _servings = State(initialValue: editing?.servings ?? 1)
    }

    var body: some View {
        let portion = food.portion(servings)
        ScrollView {
            VStack(spacing: 18) {
                HStack {
                    Text(T("كمية الوجبة", "Portion size")).font(AzmFont.display(24)).foregroundStyle(UF.ink)
                    Spacer()
                    SoftIconButton(symbol: "xmark", label: T("إغلاق", "Close")) { dismiss() }
                }
                MealArtwork(food: food, size: 116)
                Text(food.title).font(AzmFont.display(26)).foregroundStyle(UF.ink)
                MealSlotPicker(slot: $slot)
                VStack(spacing: 14) {
                    Stepper(value: $servings, in: 0.5...6, step: 0.5) {
                        Text(T("عدد الحصص", "Servings")).font(AzmFont.body(16, .semibold))
                        + Text("  " + Fmt.kg(servings)).font(AzmFont.number(21))
                    }
                    .foregroundStyle(UF.ink)
                    Divider()
                    Text(T("\(portion.kcal) سعرة", "\(portion.kcal) kcal"))
                        .font(AzmFont.number(28, .bold)).foregroundStyle(UF.accent)
                        .contentTransition(.numericText(value: Double(portion.kcal)))
                    HStack(alignment: .top, spacing: 12) {
                        nutrient(T("البروتين", "Protein"), portion.protein)
                        nutrient(T("الكربوهيدرات", "Carbs"), portion.carbs)
                        nutrient(T("الدهون", "Fat"), portion.fat)
                    }
                }.softCard(padding: 22)
                Text(T("القيم تقديرية حسب الكمية المختارة.", "Estimates for the selected portion."))
                    .font(AzmFont.body(13)).foregroundStyle(UF.muted)
                if editing != nil {
                    Button(role: .destructive) { confirming = true } label: {
                        Label(T("حذف الوجبة", "Delete meal"), systemImage: "trash")
                            .font(AzmFont.body(15, .semibold)).frame(minHeight: 44)
                    }
                }
            }.padding(AzmMetric.gutter)
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                store.logFood(food, slot: slot, servings: servings, editing: editing?.id)
                Feedback.play(.confirm)
                dismiss()
                onSaved()
            } label: { Text(editing == nil ? T("أضف الوجبة", "Add meal") : T("حفظ التعديلات", "Save changes")) }
            .buttonStyle(.azm).padding(AzmMetric.gutter)
            .accessibilityIdentifier("portion.save")
        }
        .background(AzmBackground(tone: .warm))
        .confirmationDialog(T("حذف الوجبة؟", "Delete meal?"), isPresented: $confirming) {
            Button(T("حذف", "Delete"), role: .destructive) {
                if let editing { store.removeMeal(editing.id) }
                dismiss()
            }
        }
    }

    private func nutrient(_ title: String, _ grams: Int) -> some View {
        VStack(spacing: 6) {
            Text(title).font(AzmFont.body(13)).foregroundStyle(UF.muted)
            Text(T("\(grams) جم", "\(grams) g")).font(AzmFont.body(16, .semibold)).foregroundStyle(UF.ink)
        }.frame(maxWidth: .infinity)
    }
}
