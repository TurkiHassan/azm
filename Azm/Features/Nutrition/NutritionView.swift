import SwiftUI

struct NutritionView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @State private var shown = false

    var body: some View {
        let eaten = store.eatenToday
        let goal = store.nutrition
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(T("التغذية", "Nutrition"))
                        .font(AzmFont.display(30)).foregroundStyle(UF.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Button {
                        Feedback.play(.open)
                        router.showLogFood = true
                    } label: {
                        Label(T("سجّل وجبة", "Log meal"), systemImage: "plus")
                            .font(AzmFont.body(14, .bold)).foregroundStyle(AzmColor.onAccent)
                            .padding(.horizontal, 16).frame(minHeight: 44)
                            .background(AzmColor.tealDeep, in: Capsule())
                    }.buttonStyle(UFPressStyle(scale: 0.96))
                    .accessibilityIdentifier("nutrition.add")
                }
                .ufRise(shown)
                VStack(alignment: .leading, spacing: 18) {
                    calorieCard(eaten.kcal, goal.kcal)
                    Divider()
                    HStack(alignment: .top, spacing: 12) {
                        MacroTile(title: T("البروتين", "Protein"), grams: eaten.protein, goal: goal.protein, tint: AzmColor.teal)
                        MacroTile(title: T("الكربوهيدرات", "Carbs"), grams: eaten.carbs, goal: goal.carbs, tint: AzmColor.amber)
                        MacroTile(title: T("الدهون", "Fat"), grams: eaten.fat, goal: goal.fat, tint: AzmColor.lilac)
                    }
                }
                .softCard(padding: 22, lifted: true)
                .ufLift(shown, delay: 0.05)
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        SectionHeader(title: T("وجبات اليوم", "Today’s meals"))
                        if store.todayMeals.contains(where: { $0.sample == true }) { SampleBadge() }
                    }
                    if store.todayMeals.isEmpty {
                        Button { router.showLogFood = true } label: {
                            Label(T("سجّل أول وجبة اليوم", "Log your first meal today"), systemImage: "fork.knife")
                                .font(AzmFont.body(16, .semibold)).foregroundStyle(UF.accent)
                                .frame(maxWidth: .infinity, minHeight: 80)
                                .softCard(padding: 18)
                        }.buttonStyle(UFPressStyle(scale: 0.98))
                    }
                    ForEach(Array(store.todayMeals.enumerated()), id: \.element.id) { i, meal in
                        MealRow(meal: meal)
                            .ufLift(shown, delay: 0.14 + UFMotion.stagger(i))
                    }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground(tone: .warm))
        .qaInsets()
        .onFirstAppear { shown = true }
    }

    private func calorieCard(_ eaten: Int, _ goal: Int) -> some View {
        let progress = Double(eaten) / Double(max(1, goal))
        let difference = abs(eaten - goal)
        let label = eaten > goal ? T("فوق الهدف", "Over goal") : eaten == goal ? T("اكتمل الهدف", "Goal met") : T("السعرات المتبقية", "Calories left")
        return HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.muted)
                Text(verbatim: num(difference)).font(AzmFont.number(38, .bold)).foregroundStyle(UF.ink)
                    .contentTransition(.numericText(value: Double(difference))).lineLimit(1).minimumScaleFactor(0.6)
                Text(T("تناولت \(num(eaten)) من \(num(goal)) سعرة", "\(num(eaten)) of \(num(goal)) kcal eaten"))
                    .font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            ZStack {
                ProgressRing(progress: progress, lineWidth: 10, tint: AzmColor.coral, track: AzmColor.coralSoft)
                VStack(spacing: 2) {
                    Image(systemName: "flame.fill").font(.system(size: 18)).foregroundStyle(AzmColor.coral)
                    Text(verbatim: "\(Int((progress * 100).rounded()))%").font(AzmFont.number(17, .bold))
                        .foregroundStyle(UF.ink).lineLimit(1).minimumScaleFactor(0.65)
                }.padding(.horizontal, 14)
            }.frame(width: 98, height: 98)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct MacroTile: View {
    var title: String
    var grams: Int
    var goal: Int
    var tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(AzmFont.body(13, .semibold)).foregroundStyle(UF.ink).lineLimit(1).minimumScaleFactor(0.7)
            GeometryReader { geo in
                let amount = Double(grams) / Double(max(1, goal))
                Capsule().fill(tint.opacity(0.15))
                    .overlay(alignment: .leading) {
                        Capsule().fill(tint).frame(width: geo.size.width * min(1, max(0, amount)))
                    }
            }.frame(height: 6)
            Text(verbatim: "\(grams)/\(goal) " + T("جم", "g"))
                .font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct MealRow: View {
    var meal: MealLog
    @State private var editing = false
    @Environment(AzmStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Button { editing = true } label: {
                HStack(spacing: 12) {
                    MealArtwork(food: meal.food, size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(meal.slot.title).font(AzmFont.body(11)).foregroundStyle(UF.muted)
                        Text(meal.food.title).font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink).lineLimit(2).fixedSize(horizontal: false, vertical: true)
                        Text(verbatim: "\(meal.portion.kcal) " + T("سعرة", "kcal") + "  ·  ×" + Fmt.kg(meal.servings ?? 1)).font(AzmFont.body(11)).foregroundStyle(UF.muted)
                    }
                    Spacer(minLength: 4)
                }.contentShape(Rectangle())
            }
            .multilineTextAlignment(.leading)
            .buttonStyle(UFPressStyle(scale: 0.98))
            .accessibilityHint(T("تعديل الوجبة", "Edit meal"))
            .accessibilityIdentifier("meal.edit")
            Button {
                Feedback.play(meal.eaten ? .toggle : .pluck)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { store.toggleMeal(meal.id) }
            } label: {
                Image(systemName: meal.eaten ? "checkmark" : "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(meal.eaten ? AzmColor.onAccent : UF.ink)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(meal.eaten ? AnyShapeStyle(AzmColor.teal) : AnyShapeStyle(AzmColor.card)))
                    .overlay(Circle().strokeBorder(meal.eaten ? Color.clear : UF.line, lineWidth: 1))
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(UFPressStyle(scale: 0.88))
            .accessibilityLabel(meal.eaten ? T("علّمها غير مأكولة", "Mark as not eaten") : T("علّمها مأكولة", "Mark as eaten"))
        }
        .softCard(padding: 12, radius: 16)
        .sheet(isPresented: $editing) {
            PortionSheet(food: meal.food, slot: meal.slot, editing: meal) { editing = false }
                .presented().presentationDetents([.large]).presentationCornerRadius(30)
        }

    }
}
