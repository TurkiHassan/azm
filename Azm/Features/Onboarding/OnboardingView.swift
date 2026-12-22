import SwiftUI

/// First run: the welcome from the reference, then two honest choices (your plan, your name)
/// and whether to explore with a sample history first.
struct OnboardingView: View {
    var onDone: () -> Void
    @Environment(AzmStore.self) private var store
    @State private var step = QA.page == "setup" ? 1 : 0
    @State private var shown = false
    @State private var withSample = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AzmBackground(tone: .cool)
            if step == 0 {
                welcome.transition(.asymmetric(insertion: .opacity, removal: .move(edge: .leading).combined(with: .opacity)))
            } else {
                setup.transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.55, dampingFraction: 0.86), value: step)
        .onFirstAppear { shown = true }
    }

    // MARK: Welcome


    private var welcome: some View {
        GeometryReader { geo in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ZStack(alignment: .top) {
                        Picture(name: "hero-lunge", fallback: UF.bg)
                            .frame(width: geo.size.width, height: max(280, geo.size.height * 0.58))
                            .clipped()
                            .saturation(AzmTheme.isProStyle ? 0 : 1)
                            .contrast(AzmTheme.isProStyle ? 1.15 : 1)
                            .scaleEffect(x: isAR ? -1 : 1, y: 1)
                            .overlay(alignment: .bottom) {
                                LinearGradient(colors: [.clear, UF.bg], startPoint: .top, endPoint: .bottom)
                                    .frame(height: geo.size.height * 0.17)
                            }
                            .accessibilityHidden(true)
                        HStack {
                            Text(T("عزم", "AZM"))
                                .font(AzmFont.display(37, .heavy))
                                .foregroundStyle(AzmColor.heroShade)
                            Spacer()
                            Button {
                                Feedback.play(.select)
                                Locale_.shared.lang = isAR ? .en : .ar
                            } label: {
                                Label(T("English", "العربية"), systemImage: "globe")
                                    .font(AzmFont.body(14, .semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 16).frame(minHeight: 44)
                                    .background(AzmColor.heroShade.opacity(0.86), in: Capsule())
                            }
                            .buttonStyle(UFPressStyle(scale: 0.96))
                        }
                        .padding(.horizontal, 22).padding(.top, 12)
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        Text(T("كلّ مجموعة", "Every set"))
                            .foregroundColor(UF.ink)
                        + Text(T(" تُحسب.", " counts."))
                            .foregroundColor(UF.accent)
                        Text(T("اختر خطتك، وسجّل أوزانك وتكراراتك. في الحصة التالية، ستجد آخر أرقامك أمامك.",
                               "Choose a plan and log your weights and reps. Pick up right where you left off next time."))
                            .font(AzmFont.body(16, .medium)).lineSpacing(3).foregroundStyle(UF.muted)
                    }
                    .font(AzmFont.display(38, .heavy))
                    .padding(.top, 12)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 24).ufRise(shown)
                    Spacer(minLength: 22)
                    VStack(spacing: 14) {
                        Button {
                            Feedback.play(.rise)
                            step = 1
                        } label: { ArrowPillLabel(title: T("اختر خطتك", "Choose your plan")) }
                        .buttonStyle(.azm)
                        .accessibilityIdentifier("welcome.continue")
                        Label(T("بلا حساب · سجلّك على جهازك", "No account · Your log stays on your phone"), systemImage: "lock.fill")
                            .font(AzmFont.body(13, .medium)).foregroundStyle(UF.muted)
                            .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 22).padding(.bottom, 14)
                    .ufRise(shown, delay: 0.1)
                }
                .frame(minHeight: geo.size.height)
            }
            .scrollIndicators(.hidden)
            .background(UF.bg.ignoresSafeArea())
        }
    }

    // MARK: Setup

    @ViewBuilder private var setup: some View {
        @Bindable var store = store
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    SoftIconButton(symbol: "chevron.backward", label: T("رجوع", "Back")) { step = 0 }
                    Spacer()
                }
                Text(T("اختر خطتك", "Pick your plan"))
                    .font(AzmFont.display(28, .bold)).foregroundStyle(UF.ink)
                Text(T("خطط جاهزة، أو ابنِ خطتك لاحقًا. يمكنك تغييرها في أي وقت.", "Ready plans, or build your own later. Change it any time."))
                    .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                VStack(alignment: .leading, spacing: 12) {
                    TextField(T("اسمك", "Your name"), text: $store.name)
                        .font(AzmFont.body(16, .medium)).foregroundStyle(UF.ink)
                        .frame(minHeight: 44)
                    Rectangle().fill(UF.line).frame(height: 0.75)
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(T("ابدأ بسجل توضيحي", "Start with a sample history"))
                                .font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                            Text(T("جرّب الرسوم والأرقام ببيانات توضيحية يمكنك حذفها من الإعدادات.",
                                   "Explore sample charts and records. Remove them in Settings."))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 8)
                        UFSwitch(isOn: $withSample, label: T("سجل توضيحي", "Sample history"))
                    }
                }
                .softCard(padding: 16)
                ForEach(Catalogue.plans) { plan in
                    PlanCard(plan: plan, selected: plan.id == store.planID) { store.choosePlan(plan.id) }
                }
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button {
                if withSample { SampleSeed.fill(store) }
                Feedback.play(.confirm)
                store.onboarded = true
                store.saveNow()
                onDone()
            } label: { Text(T("اعتمد الخطة", "Use this plan")) }
            .buttonStyle(.azm)
            .padding(.horizontal, AzmMetric.gutter).padding(.vertical, 8)
            .background(UF.bg.ignoresSafeArea())
            .accessibilityIdentifier("setup.complete")
        }
        .qaInsets()
    }
}
