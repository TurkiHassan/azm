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
                Text(T("التغذية", "Nutrition"))
                    .font(AzmFont.display(28, .bold)).foregroundStyle(UF.ink)
                    .accessibilityAddTraits(.isHeader)
                    .ufRise(shown)
                calorieCard(eaten.kcal, goal.kcal).ufLift(shown, delay: 0.06)
                HStack(spacing: 10) {
                    MacroTile(title: T("الكربوهيدرات", "Carbs"), grams: eaten.carbs, goal: goal.carbs, tint: AzmColor.amber)
                    MacroTile(title: T("البروتين", "Protein"), grams: eaten.protein, goal: goal.protein, tint: AzmColor.coral)
                    MacroTile(title: T("الدهون", "Fats"), grams: eaten.fat, goal: goal.fat, tint: AzmColor.lilac)
                }
                .ufLift(shown, delay: 0.1)
                VStack(alignment: .leading, spacing: 10) {
                    SectionHeader(title: T("وجبات اليوم", "Today's meals"))
                    if store.todayMeals.isEmpty {
                        Text(T("لم تسجّل وجبة اليوم بعد.", "No meals logged today yet."))
                            .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .softCard(padding: 18)
                    }
                    ForEach(Array(store.todayMeals.enumerated()), id: \.element.id) { i, meal in
                        MealRow(meal: meal)
                            .ufLift(shown, delay: 0.14 + UFMotion.stagger(i))
                    }
                }
                Button {
                    Feedback.play(.open)
                    router.showLogFood = true
                } label: { Text(T("سجّل وجبة", "Log food")) }
                .buttonStyle(.azmCoral)
                .padding(.top, 4)
                .ufRise(shown, delay: 0.3)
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
        let p = min(1, Double(eaten) / Double(max(1, goal)))
        return VStack(alignment: .leading, spacing: 12) {
            Text(T("هدف السعرات", "Calorie goal")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(verbatim: num(goal)).font(AzmFont.number(30, .semibold)).foregroundStyle(UF.ink)
                    Text(T("سعرة", "kcal")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                }
                Spacer()
                HStack(spacing: 2) {
                    Text(verbatim: num(eaten)).font(AzmFont.number(14, .semibold)).foregroundStyle(UF.ink)
                        .contentTransition(.numericText(value: Double(eaten)))
                    Text(verbatim: "/ " + num(goal)).font(AzmFont.number(12)).foregroundStyle(UF.muted)
                }
                .environment(\.layoutDirection, .leftToRight)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(AzmColor.track)
                    Capsule().fill(LinearGradient(colors: [AzmColor.coral.opacity(0.75), AzmColor.coral], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, geo.size.width * p))
                        .shadow(color: AzmColor.coral.opacity(0.4), radius: 4, y: 2)
                }
            }
            .frame(height: 10)
            .animation(.spring(response: 0.6, dampingFraction: 0.8), value: p)
            Text(eaten >= goal ? T("بلغت هدفك اليوم", "You've reached today's goal")
                               : T("يتبقى \(num(goal - eaten)) سعرة", "\(num(goal - eaten)) kcal left"))
                .font(AzmFont.body(12, .medium)).foregroundStyle(UF.muted)
        }
        .softCard(padding: 18, lifted: true)
        .accessibilityElement(children: .combine)
    }
}

private struct MacroTile: View {
    var title: String
    var grams: Int
    var goal: Int
    var tint: Color

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(AzmFont.body(11)).foregroundStyle(UF.muted).lineLimit(1).minimumScaleFactor(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text(verbatim: "\(grams)").font(AzmFont.number(18, .semibold)).foregroundStyle(UF.ink)
                Text(T("جم", "g")).font(AzmFont.body(11)).foregroundStyle(UF.muted)
            }
            .environment(\.layoutDirection, .leftToRight)
            MiniRing(progress: min(1, Double(grams) / Double(max(1, goal))), tint: tint)
        }
        .frame(maxWidth: .infinity)
        .softCard(padding: 12, radius: 16)
        .accessibilityElement(children: .combine)
    }
}

private struct MealRow: View {
    var meal: MealLog
    @Environment(AzmStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let img = meal.food.image {
                    Picture(name: img, fallback: AzmColor.coralSoft)
                } else {
                    ZStack {
                        AzmColor.coralSoft
                        Image(systemName: "fork.knife").foregroundStyle(AzmColor.coralText)
                    }
                }
            }
            .frame(width: 52, height: 52)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(meal.slot.title).font(AzmFont.body(11)).foregroundStyle(UF.muted)
                Text(meal.food.title).font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink).lineLimit(1)
                Text(verbatim: "\(meal.food.kcal) " + T("سعرة", "kcal")).font(AzmFont.body(11)).foregroundStyle(UF.muted)
            }
            Spacer(minLength: 4)
            Button {
                Feedback.play(meal.eaten ? .toggle : .pluck)
                withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { store.toggleMeal(meal.id) }
            } label: {
                Image(systemName: meal.eaten ? "checkmark" : "plus")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(meal.eaten ? .white : UF.ink)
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
        .contextMenu {
            Button(role: .destructive) { store.removeMeal(meal.id) } label: { Label(T("حذف", "Delete"), systemImage: "trash") }
        }
    }
}
