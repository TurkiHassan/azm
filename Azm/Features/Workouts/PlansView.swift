import SwiftUI

/// openGym's starter plans (CC-BY-4.0). Choosing one changes which day is "today's workout";
/// the log and records stay as they are.
struct PlansView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var shown = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { dismiss() }
                    Text(T("الخطط", "Plans")).font(AzmFont.display(22, .bold)).foregroundStyle(UF.ink)
                    Spacer()
                }
                Text(T("خطط جاهزة على أسبوع يبدأ بالأحد، أو ابنِ خطتك بأيامك وتمارينك.",
                       "Ready plans on a Sunday-first week, or build your own days and moves."))
                    .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Button { router.open(.builder) } label: {
                    HStack(spacing: 12) {
                        IconTile(symbol: "square.and.pencil", tint: .white, fill: AzmColor.tealDeep, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(store.planID == Plan.customID ? T("عدّل خطتك الخاصة", "Edit your own plan") : T("ابنِ خطتك الخاصة", "Build your own plan"))
                                .font(AzmFont.body(16, .bold)).foregroundStyle(UF.ink)
                            Text(T("أيامك، وتمارينك، ومجموعاتك وتكراراتك", "Your days, moves, sets and reps"))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.forward").foregroundStyle(UF.muted)
                    }
                    .softCard(padding: 14, radius: 16, lifted: true)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(AzmColor.teal, lineWidth: store.planID == Plan.customID ? 1.5 : 0))
                }
                .buttonStyle(UFPressStyle(scale: 0.98))
                ForEach(Array(Catalogue.plans.enumerated()), id: \.element.id) { i, plan in
                    PlanCard(plan: plan, selected: plan.id == store.planID) {
                        guard plan.id != store.planID else { return }
                        store.choosePlan(plan.id)
                        Reminders.shared.reschedule(store)
                        UFToastCenter.shared.show(T("صارت خطتك: \(plan.title)", "Your plan is now \(plan.title)"), symbol: "calendar")
                    }
                    .ufLift(shown, delay: UFMotion.stagger(i))
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .onFirstAppear { shown = true }
    }
}

struct PlanCard: View {
    var plan: Plan
    var selected: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Feedback.play(selected ? .tap : .confirm)
            action()
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(plan.title).font(AzmFont.display(19, .bold)).foregroundStyle(UF.ink)
                        Text(verbatim: "\(plan.daysPerWeek) " + T("أيام", "days") + " · " + plan.level.title)
                            .font(AzmFont.body(12, .medium)).foregroundStyle(UF.muted)
                    }
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(selected ? AzmColor.teal : UF.muted.opacity(0.5))
                        .contentTransition(.symbolEffect(.replace))
                }
                Text(plan.blurb)
                    .font(AzmFont.body(13)).foregroundStyle(UF.ink.opacity(0.8))
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                WeekStrip(schedule: plan.schedule)
            }
            .softCard(padding: 16, radius: 16, lifted: selected)
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(AzmColor.teal, lineWidth: selected ? 1.5 : 0))
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Seven small dots, Sunday first: filled teal on training days.
struct WeekStrip: View {
    var schedule: [Int: String]
    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...7, id: \.self) { wd in
                let on = schedule[wd] != nil
                Text(Fmt.weekdayLetters[wd - 1])
                    .font(AzmFont.body(10, on ? .bold : .regular))
                    .foregroundStyle(on ? .white : UF.muted)
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(on ? AzmColor.teal : AzmColor.track.opacity(0.6)))
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}
