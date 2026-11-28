import SwiftUI

/// First run: the welcome from the reference, then two honest choices (your plan, your name)
/// and whether to explore with a sample history first.
struct OnboardingView: View {
    var onDone: () -> Void
    @Environment(AzmStore.self) private var store
    @State private var step = 0
    @State private var shown = false
    @State private var withSample = true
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
            ZStack(alignment: .topLeading) {
                // Mint disc and athlete, on the reading-end side
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [Color(hex: 0xBFE6D8), Color(hex: 0xBFE6D8).opacity(0)], center: .center, startRadius: 10, endRadius: geo.size.width * 0.55))
                        .frame(width: geo.size.width * 1.0, height: geo.size.width * 1.0)
                        .offset(x: geo.size.width * 0.22, y: -geo.size.height * 0.05)
                    Picture(name: "hero-lunge", fallback: .clear)
                        .frame(width: geo.size.width * 0.78, height: geo.size.height * 0.62)
                        // Feather all four edges so the studio backdrop melts into the morning wash.
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0.0), .init(color: .black, location: 0.16),
                                                     .init(color: .black, location: 0.8), .init(color: .clear, location: 1)],
                                             startPoint: .top, endPoint: .bottom))
                        .mask(LinearGradient(stops: [.init(color: .clear, location: 0.0), .init(color: .black, location: 0.1),
                                                     .init(color: .black, location: 0.78), .init(color: .clear, location: 1)],
                                             startPoint: .leading, endPoint: .trailing))
                        .offset(x: geo.size.width * 0.24, y: geo.size.height * 0.04)
                        .ufLift(shown, delay: 0.1)
                }
                .frame(width: geo.size.width, height: geo.size.height * 0.7, alignment: .top)
                .environment(\.layoutDirection, .leftToRight)
                .scaleEffect(x: isAR ? -1 : 1, y: 1)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Spacer()
                        Button {
                            Feedback.play(.tap)
                            step = 1
                        } label: {
                            Text(T("تخطَّ", "Skip")).font(AzmFont.body(14, .medium)).foregroundStyle(UF.ink.opacity(0.7))
                                .frame(minWidth: 44, minHeight: 44)
                        }
                    }
                    Spacer(minLength: geo.size.height * 0.12)
                    VStack(alignment: .leading, spacing: -2) {
                        Text(T("رحلتك", "Your")).foregroundStyle(UF.ink)
                        Text(T("الرياضية", "Fitness")).foregroundStyle(AzmColor.tealDeep)
                        Text(T("تبدأ", "Journey")).foregroundStyle(UF.ink)
                        Text(T("من هنا", "Starts Here")).foregroundStyle(UF.ink)
                    }
                    .font(AzmFont.display(geo.size.width < 350 ? 36 : 42, .bold))
                    .lineSpacing(0)
                    .ufRise(shown, delay: 0.15)
                    Text(T("خطة تعرف ماذا ترفع اليوم، ومؤقّت يعرف متى تبدأ، وسجلّ يُريك أنك صرت أقوى.",
                           "A plan that knows what to lift today, a timer that knows when to go, and a log that shows you got stronger."))
                        .font(AzmFont.body(15)).foregroundStyle(UF.muted)
                        .lineSpacing(4)
                        .frame(maxWidth: geo.size.width * 0.56, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 16)
                        .ufRise(shown, delay: 0.22)
                    Button {
                        Feedback.play(.rise)
                        step = 1
                    } label: { ArrowPillLabel(title: T("ابدأ", "Get started")) }
                    .buttonStyle(AzmButtonStyle(tone: .teal, height: 54, expands: false))
                    .padding(.top, 28)
                    .ufRise(shown, delay: 0.3)
                    Spacer()
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(T("خصوصيتك أولًا", "Private by design"))
                                .font(AzmFont.body(15, .semibold)).foregroundStyle(UF.ink)
                            Text(T("بلا حساب · سجلّك يبقى على جهازك", "No account · your log stays on your phone"))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                                .lineLimit(2).minimumScaleFactor(0.85)
                        }
                        Spacer(minLength: 4)
                        HStack(spacing: -10) {
                            ForEach(["ex-press", "ex-squat", "ex-row"], id: \.self) { n in
                                Picture(name: n, fallback: AzmColor.tealSoft)
                                    .frame(width: 34, height: 34).clipShape(Circle())
                                    .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                            }
                        }
                        .accessibilityHidden(true)
                    }
                    .softCard(padding: 16)
                    .ufLift(shown, delay: 0.38)
                }
                .padding(.horizontal, AzmMetric.gutter)
                .padding(.vertical, 8)
            }
        }
        .qaInsets()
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
                Text(T("خطط جاهزة، أو ابنِ خطتك لاحقًا. تقدر تغيّرها في أي وقت.", "Ready plans, or build your own later. Change it any time."))
                    .font(AzmFont.body(14)).foregroundStyle(UF.muted)
                ForEach(Catalogue.plans) { plan in
                    PlanCard(plan: plan, selected: plan.id == store.planID) { store.choosePlan(plan.id) }
                }
                VStack(alignment: .leading, spacing: 12) {
                    TextField(T("اسمك", "Your name"), text: $store.name)
                        .font(AzmFont.body(16, .medium)).foregroundStyle(UF.ink)
                        .frame(minHeight: 44)
                    Rectangle().fill(UF.line).frame(height: 0.75)
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(T("ابدأ بسجل توضيحي", "Start with a sample history"))
                                .font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                            Text(T("ستة أسابيع مصطنعة لتجرّب الرسوم والأرقام القياسية. تحذفها بنقرة من الإعدادات.",
                                   "Six made-up weeks to try the charts and records. Remove them in one tap from Settings."))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 8)
                        UFSwitch(isOn: $withSample, label: T("سجل توضيحي", "Sample history"))
                    }
                }
                .softCard(padding: 16)
                Button {
                    if withSample { SampleSeed.fill(store) }
                    Feedback.play(.confirm)
                    store.onboarded = true
                    store.save()
                    onDone()
                } label: { Text(T("لنبدأ", "Let's go")) }
                .buttonStyle(.azm)
                .padding(.top, 4)
            }
            .padding(.horizontal, AzmMetric.gutter)
            .padding(.top, 8)
            .padding(.bottom, 30)
        }
        .scrollIndicators(.hidden)
        .qaInsets()
    }
}
