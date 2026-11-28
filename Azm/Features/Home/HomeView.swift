import SwiftUI

struct HomeView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(StepCounter.self) private var steps
    @State private var shown = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AzmMetric.sectionGap) {
                header.ufRise(shown)
                TodaySessionCard().ufLift(shown, delay: 0.06)
                TodayProgressCard().ufLift(shown, delay: 0.10)
                quickActions.ufLift(shown, delay: 0.14)
                WeekCard().ufLift(shown, delay: 0.18)
                CoachCard().ufLift(shown, delay: 0.22)
                ListenCard().ufLift(shown, delay: 0.26)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .onFirstAppear { shown = true }
        .task { steps.refresh(useHealth: store.healthOn) }
        .refreshable { steps.refresh(useHealth: store.healthOn) }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                Feedback.play(.open)
                router.showSettings = true
            } label: {
                Avatar(size: 46)
            }
            .buttonStyle(UFPressStyle(scale: 0.92))
            .accessibilityLabel(T("الملف والإعدادات", "Profile and settings"))

            VStack(alignment: .leading, spacing: 2) {
                Text(T("أهلًا، \(store.name)", "Hi, \(store.name)"))
                    .font(AzmFont.display(27, .bold))
                    .foregroundStyle(UF.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(AzmFont.body(13))
                    .foregroundStyle(UF.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            Spacer(minLength: 4)
            SoftIconButton(symbol: "sparkles", label: T("مدرّبك", "Your coach")) { router.open(.coach) }
        }
    }

    private var subtitle: String {
        if store.trainedToday { return T("أنجزت تمرين اليوم، أحسنت", "Today's workout is done. Nice work") }
        if store.todayRoutine != nil { return T("يوم تدريب", "Training day") }
        return T("يوم راحة", "Rest day")
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: T("اختصارات", "Quick actions"))
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    QuickAction(symbol: "figure.strengthtraining.traditional", tint: AzmColor.tealDeep, fill: AzmColor.tealSoft,
                                title: T("كل التمارين", "All workouts")) { router.tab = .workouts }
                    QuickAction(symbol: "fork.knife", tint: AzmColor.coralText, fill: AzmColor.coralSoft,
                                title: T("سجّل وجبة", "Log food")) { router.showLogFood = true }
                }
                GridRow {
                    QuickAction(symbol: "scalemass", tint: AzmColor.lilac, fill: AzmColor.lilacSoft,
                                title: T("وزن الجسم", "Body weight")) { router.showWeigh = true }
                    QuickAction(symbol: "trophy", tint: AzmColor.amber, fill: AzmColor.amberSoft,
                                title: T("أرقامي", "My records")) { router.tab = .progress }
                }
            }
        }
    }
}

private struct QuickAction: View {
    var symbol: String
    var tint: Color
    var fill: Color
    var title: String
    var action: () -> Void

    var body: some View {
        Button {
            Feedback.play(.tap)
            action()
        } label: {
            HStack(spacing: 10) {
                IconTile(symbol: symbol, tint: tint, fill: fill, size: 38)
                Text(title)
                    .font(AzmFont.body(14, .medium))
                    .foregroundStyle(UF.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .softCard(padding: 12, radius: 16)
        }
        .buttonStyle(UFPressStyle(scale: 0.96))
    }
}

/// A quiet invitation to the coach, with one question you can ask straight away.
private struct CoachCard: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.open(.coach) } label: {
            HStack(spacing: 12) {
                IconTile(symbol: "sparkles", tint: .white, fill: AzmColor.tealDeep, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("اسأل مدرّبك", "Ask your coach")).font(AzmFont.body(15, .bold)).foregroundStyle(UF.ink)
                    Text(T("«لماذا ثبت وزن السكوات؟» يقرأ سجلك ويجيب، على جهازك.", "“Why is my squat stuck?” It reads your log and answers, on your phone."))
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(UF.muted)
            }
            .softCard(padding: 14, radius: 16)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
    }
}

/// The way into podcasts: something to listen to between sets.
private struct ListenCard: View {
    @Environment(Router.self) private var router

    var body: some View {
        Button { router.open(.podcasts) } label: {
            HStack(spacing: 12) {
                IconTile(symbol: "headphones", tint: .white, fill: AzmColor.lilac, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text(T("استمع وأنت تتمرّن", "Listen while you train")).font(AzmFont.body(15, .bold)).foregroundStyle(UF.ink)
                    Text(T("رياضة، تاريخ، تعلّم الإنجليزية، والذكاء الاصطناعي. يكمل في الخلفية.", "Sport, history, English and AI podcasts that keep playing in the background."))
                        .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                        .lineLimit(2).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.forward").font(.system(size: 13, weight: .semibold)).foregroundStyle(UF.muted)
            }
            .softCard(padding: 14, radius: 16)
        }
        .buttonStyle(UFPressStyle(scale: 0.98))
    }
}
