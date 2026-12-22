import SwiftUI

struct HomeView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @Environment(StepCounter.self) private var steps
    @State private var shown = false
    @State private var offset = QA.value("-day").flatMap(Int.init) ?? 0
    @State private var today = Calendar.current.startOfDay(for: .now)
    @Environment(\.scenePhase) private var phase

    private var selectedDay: Date {
        Calendar.current.date(byAdding: .day, value: offset, to: today) ?? today
    }

    private var greeting: String {
        let name = store.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? T("أهلًا بك", "Welcome") : T("أهلًا، \(name)", "Hi, \(name)")
    }

    var body: some View {
        GeometryReader { screen in
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header.ufRise(shown)
                    TrainingStrip(offset: $offset, today: today).ufRise(shown, delay: 0.03)
                    BarHero(day: selectedDay, offset: offset).ufRise(shown, delay: 0.06)
                }
                .padding(.horizontal, AzmMetric.gutter)
                .padding(.top, 8)
                .padding(.bottom, 14)
                // One screen, filled by the bar. Large text or a small phone makes it scroll instead.
                .frame(minHeight: screen.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .scrollIndicators(.hidden)
        .background(AzmBackground())
        .qaInsets()
        .onFirstAppear { shown = true }
        .onChange(of: phase) { _, phase in
            if phase == .active { updateDay() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in updateDay() }
        .task { steps.refresh(useHealth: store.healthOn) }
        .refreshable { steps.refresh(useHealth: store.healthOn) }
    }

    private func updateDay() {
        let start = Calendar.current.startOfDay(for: .now)
        if start != today { today = start; offset = 0 }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Button {
                Feedback.play(.open)
                router.showSettings = true
            } label: {
                Avatar(size: 46)
            }
            .buttonStyle(UFPressStyle(scale: 0.92))
            .accessibilityLabel(T("الملف والإعدادات", "Profile and settings"))

            VStack(alignment: .leading, spacing: 2) {
                Text(greeting)
                    .font(AzmFont.display(30, .bold))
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
            SoftIconButton(symbol: "sparkles", label: T("اسأل مدرّبك", "Ask your coach")) { router.open(.coach) }
                .accessibilityIdentifier("home.coach")
            SoftIconButton(symbol: "clock.arrow.circlepath", label: T("سجلّ التمارين", "Workout history")) { router.open(.history) }
                .accessibilityIdentifier("home.history")
        }
    }

    private var subtitle: String {
        let weekday = Calendar.current.component(.weekday, from: today)
        return Fmt.weekdayName(weekday) + (isAR ? "، " : ", ") + Fmt.monthDay(today)
    }
}
