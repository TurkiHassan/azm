import SwiftUI

/// Pick a meal slot, tap a food, it's logged as eaten. Local foods sit beside the classics.
struct LogFoodSheet: View {
    @Environment(AzmStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var slot: MealSlot = {
        let h = Calendar.current.component(.hour, from: .now)
        return h < 11 ? .breakfast : h < 16 ? .lunch : h < 21 ? .dinner : .snack
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(T("سجّل وجبة", "Log food")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                Spacer()
                SoftIconButton(symbol: "xmark", label: T("إغلاق", "Close"), size: 40) { dismiss() }
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(MealSlot.allCases, id: \.self) { s in
                        FilterChip(title: s.title, on: slot == s) { slot = s }
                    }
                }
                .padding(.horizontal, AzmMetric.gutter)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -AzmMetric.gutter)
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(FoodLibrary.all) { food in
                        Button {
                            store.logFood(food, slot: slot)
                            UFToastCenter.shared.show(T("أضيف إلى \(slot.title)", "Added to \(slot.title)"), symbol: "fork.knife")
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Group {
                                    if let img = food.image { Picture(name: img, fallback: AzmColor.coralSoft) }
                                    else { ZStack { AzmColor.coralSoft; Image(systemName: "fork.knife").foregroundStyle(AzmColor.coralText) } }
                                }
                                .frame(width: 44, height: 44).clipShape(Circle())
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(food.title).font(AzmFont.body(14, .semibold)).foregroundStyle(UF.ink).lineLimit(1)
                                    Text(verbatim: T("ك \(food.carbs) · ب \(food.protein) · د \(food.fat) جم", "C \(food.carbs) · P \(food.protein) · F \(food.fat) g"))
                                        .font(AzmFont.body(11)).foregroundStyle(UF.muted)
                                }
                                Spacer()
                                Text(verbatim: "\(food.kcal)").font(AzmFont.number(15, .semibold)).foregroundStyle(UF.ink)
                                Text(T("سعرة", "kcal")).font(AzmFont.body(10)).foregroundStyle(UF.muted)
                                Image(systemName: "plus.circle.fill").font(.system(size: 22)).foregroundStyle(AzmColor.coral)
                            }
                            .softCard(padding: 10, radius: 16)
                        }
                        .buttonStyle(UFPressStyle(scale: 0.98))
                    }
                    Text(T("القيم تقريبية لحصة واحدة.", "Values are approximate, per serving."))
                        .font(AzmFont.body(11)).foregroundStyle(UF.muted).padding(.top, 4)
                }
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, AzmMetric.gutter)
        .padding(.top, 18)
        .background(AzmBackground(tone: .warm))
    }
}
