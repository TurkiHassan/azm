import SwiftUI

/// Ufuq's settings grammar (appearance and language with the circular reveal, sound and touch),
/// with Azm's own rows: name, plan, progression rule, goals, and the data you own.
struct SettingsView: View {
    @Environment(AzmStore.self) private var store
    @Environment(Router.self) private var router
    @ObservedObject private var locale = Locale_.shared
    @State private var confirmErase = false
    @State private var confirmSample = false
    @State private var remindersDenied = false

    private var reminderTime: Binding<Date> {
        Binding(get: {
            Calendar.current.date(bySettingHour: store.reminderMinutes / 60, minute: store.reminderMinutes % 60, second: 0, of: .now) ?? .now
        }, set: { d in
            let c = Calendar.current.dateComponents([.hour, .minute], from: d)
            store.reminderMinutes = (c.hour ?? 7) * 60 + (c.minute ?? 0)
            store.save()
            Reminders.shared.reschedule(store)
        })
    }

    private func setReminders(_ on: Bool) {
        guard on else {
            store.remindersOn = false; store.save(); Reminders.shared.reschedule(store); return
        }
        Task {
            let ok = await Reminders.shared.requestPermission()
            remindersDenied = !ok
            store.remindersOn = ok
            store.save()
            Reminders.shared.reschedule(store)
            if ok { UFToastCenter.shared.show(T("سأذكّرك في أيام تمرينك", "I'll remind you on training days"), symbol: "bell.fill") }
        }
    }

    private func setHealth(_ on: Bool) {
        guard on else { store.healthOn = false; store.save(); return }
        Task {
            let ok = await HealthService.shared.requestAccess()
            store.healthOn = ok
            store.save()
            if ok { UFToastCenter.shared.show(T("رُبط عزم بتطبيق Apple Health", "Connected to Apple Health"), symbol: "heart.fill") }
        }
    }

    private func importWeight() {
        Task {
            guard let latest = await HealthService.shared.latestBodyMass() else {
                UFToastCenter.shared.show(T("لا يوجد وزن في Apple Health", "No weight in Apple Health"), symbol: "scalemass", tone: .neutral)
                return
            }
            store.bodyWeights.append(BodyWeightEntry(date: latest.date, kg: (latest.kg * 10).rounded() / 10, fromHealth: true))
            store.bodyWeights.sort { $0.date < $1.date }
            store.save()
            UFToastCenter.shared.show(T("استوردت \(num(latest.kg, 1)) كجم", "Imported \(num(latest.kg, 1)) kg"), symbol: "scalemass.fill")
        }
    }

    var body: some View {
        @Bindable var store = store
        UFSettingsView(title: T("الإعدادات", "Settings"),
                       note: T("سجلّ تمارينك وأكلك ووزنك يبقى على جهازك: لا حساب ولا خادم. البودكاست ونتائج المباريات وحدها تُجلب من الإنترنت، ولا يُرسل معها شيء من سجلّك.", "Your training, food and weight log stays on your device: no account, no server. Only podcasts and match scores come from the internet, and nothing from your log goes with them."),
                       extraAppearances: [("proStyle", "ProStyle")]) {
            section(T("الملف", "PROFILE")) {
                HStack(spacing: 12) {
                    Avatar(size: 44)
                    TextField(T("اسمك", "Your name"), text: $store.name)
                        .font(AzmFont.body(16, .medium))
                        .foregroundStyle(UF.ink)
                        .submitLabel(.done)
                        .onChange(of: store.name) { _, _ in store.save() }
                }
                .frame(minHeight: 48)
            }
            section(T("الخطة", "PLAN")) {
                Menu {
                    ForEach(Catalogue.plans) { plan in
                        Button {
                            store.choosePlan(plan.id)
                            Reminders.shared.reschedule(store)
                        } label: {
                            if plan.id == store.planID { Label(plan.title, systemImage: "checkmark") } else { Text(plan.title) }
                        }
                    }
                    Divider()
                    Button {
                        router.showSettings = false
                        router.open(.builder)
                    } label: { Label(T("ابنِ خطتك الخاصة", "Build your own plan"), systemImage: "square.and.pencil") }
                } label: {
                    HStack {
                        Text(store.plan.title).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                        Spacer()
                        Text(verbatim: "\(store.plan.daysPerWeek) " + T("أيام", "days")).font(AzmFont.body(13)).foregroundStyle(UF.muted)
                        Image(systemName: "chevron.up.chevron.down").font(.system(size: 12, weight: .semibold)).foregroundStyle(UF.muted)
                    }
                    .frame(minHeight: 44)
                }
            }
            section(T("قاعدة التدرّج", "PROGRESSION")) {
                UFSegmented(options: Progression.Rule.allCases.map { ($0, $0.title) }, selection: $store.rule)
                    .onChange(of: store.rule) { _, _ in store.save() }
                Text(store.rule.explanation)
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            section(T("التذكير", "REMINDERS")) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(T("ذكّرني بتمرين اليوم", "Remind me of today's workout")).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                        Text(T("في أيام التمرين فقط، باسم التمرين وعدد تمارينه.", "Training days only, with the workout's name and moves."))
                            .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    }
                    Spacer(minLength: 8)
                    UFSwitch(isOn: Binding(get: { store.remindersOn }, set: { on in setReminders(on) }),
                             label: T("ذكّرني بتمرين اليوم", "Remind me of today's workout"))
                }
                if store.remindersOn {
                    DatePicker(T("الوقت", "Time"), selection: reminderTime, displayedComponents: .hourAndMinute)
                        .font(AzmFont.body(15, .medium))
                        .environment(\.locale, Locale(identifier: isAR ? "ar_SA@numbers=latn" : "en_US"))
                        .frame(minHeight: 44)
                }
                if remindersDenied {
                    Text(T("الإشعارات مغلقة لعزم. افتحها من إعدادات الجوال ← الإشعارات.", "Notifications are off for Azm. Turn them on in iPhone Settings → Notifications."))
                        .font(AzmFont.body(12)).foregroundStyle(AzmColor.coralText)
                }
            }
            if HealthService.shared.isAvailable {
                section(T("Apple Health", "APPLE HEALTH")) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(T("الربط مع Apple Health", "Connect Apple Health")).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                            Text(T("يحفظ تمارينك ووزنك في تطبيق Apple Health الرسمي، ويقرأ منه الخطوات والسعرات النشطة والوزن.",
                                   "Saves your workouts and weight to Health, and reads steps, active energy and weight from it."))
                                .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 8)
                        UFSwitch(isOn: Binding(get: { store.healthOn }, set: { on in setHealth(on) }),
                                 label: T("الربط مع Apple Health", "Connect Apple Health"))
                    }
                    if store.healthOn {
                        Button { importWeight() } label: {
                            row(T("استورد آخر وزن من Apple Health", "Import latest weight from Health"), "arrow.down.heart", UF.accent)
                        }
                    }
                }
            }
            section(T("الأهداف اليومية", "DAILY GOALS")) {
                goal(T("دقائق التمرين", "Training minutes"), value: $store.minutesGoal, step: 5, range: 15...180)
                Rectangle().fill(UF.line).frame(height: 0.75)
                goal(T("الخطوات", "Steps"), value: $store.stepGoal, step: 500, range: 2000...30000)
                Rectangle().fill(UF.line).frame(height: 0.75)
                goal(T("السعرات المتناولة", "Calories eaten"), value: $store.nutrition.kcal, step: 50, range: 1200...5000)
            }
            section(T("بياناتك", "YOUR DATA")) {
                if store.hasSample {
                    Button { confirmSample = true } label: {
                        row(T("احذف السجل التوضيحي", "Remove sample history"), "sparkles", UF.accent)
                    }
                }
                Button { confirmErase = true } label: {
                    row(T("امسح كل البيانات", "Erase all data"), "trash", AzmColor.coralText)
                }
            }
            section(T("عن التطبيق", "ABOUT")) {
                HStack {
                    Text(T("الإصدار", "Version")).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
                    Spacer()
                    Text(verbatim: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                        .font(AzmFont.number(14)).foregroundStyle(UF.muted)
                }
                .frame(minHeight: 44)
                Text(T("مكتبة التمارين وخطط البداية ومنطق التدرّج والأرقام القياسية مأخوذة من مشروع openGym مفتوح المصدر (رخصة AGPL-3.0)، والخطط برخصة CC-BY-4.0. شكرًا لمطوّريه.",
                       "The exercise library, starter plans, progression and record logic come from the open-source openGym project (AGPL-3.0); plans are CC-BY-4.0. Thanks to its makers."))
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(T("عزم نفسه مفتوح المصدر برخصة AGPL-3.0، وشيفرته كاملة متاحة لكل من يستخدمه.",
                       "Azm itself is open source under AGPL-3.0, and its complete source is available to everyone who uses it."))
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Text(T("أفلام التمارين من إنتاج عزم، ومعدّاتها من مكتبة gym3d (رخصة MIT، حقوق devteamdrew 2026)، والجسم من MakeHuman (CC0).",
                       "The exercise films are Azm's own. Their equipment is from gym3d (MIT, © 2026 devteamdrew) and the body from MakeHuman (CC0)."))
                    .font(AzmFont.body(12)).foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let url = URL(string: "https://github.com/DuarteSantos8/openGym") {
                    Link(destination: url) { row(T("openGym على GitHub", "openGym on GitHub"), "arrow.up.right.square", UF.accent) }
                }
            }
        }
        .confirmationDialog(T("حذف السجل التوضيحي؟", "Remove the sample history?"), isPresented: $confirmSample, titleVisibility: .visible) {
            Button(T("احذفه", "Remove it"), role: .destructive) {
                store.clearSample()
                UFToastCenter.shared.show(T("حُذف السجل التوضيحي", "Sample history removed"), symbol: "sparkles")
            }
        } message: {
            Text(T("تبقى تمارينك التي سجلتها بنفسك.", "Workouts you logged yourself stay."))
        }
        .confirmationDialog(T("مسح كل شيء؟", "Erase everything?"), isPresented: $confirmErase, titleVisibility: .visible) {
            Button(T("امسح نهائيًا", "Erase for good"), role: .destructive) {
                store.reset(keepOnboarding: false)
                router.showSettings = false
            }
        } message: {
            Text(T("يُحذف سجل التمارين والوجبات والوزن من هذا الجهاز ولا يمكن التراجع.", "Your workouts, meals and weight are deleted from this device. This can't be undone."))
        }
    }

    private func section<C: View>(_ label: String, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            UFLabel(text: label, size: 13)
            c()
        }
        .softCard(padding: 18, radius: 20)
        .padding(.vertical, 6)
    }

    private func row(_ title: String, _ symbol: String, _ tint: Color) -> some View {
        HStack {
            Image(systemName: symbol).foregroundStyle(tint).frame(width: 24)
            Text(title).font(AzmFont.body(15, .medium)).foregroundStyle(tint)
            Spacer()
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    private func goal(_ title: String, value: Binding<Int>, step: Int, range: ClosedRange<Int>) -> some View {
        HStack {
            Text(title).font(AzmFont.body(15, .medium)).foregroundStyle(UF.ink)
            Spacer()
            HStack(spacing: 6) {
                mini("minus") { value.wrappedValue = max(range.lowerBound, value.wrappedValue - step) }
                Text(verbatim: num(value.wrappedValue)).font(AzmFont.number(15, .semibold)).foregroundStyle(UF.ink)
                    .frame(minWidth: 58).monospacedDigit()
                    .contentTransition(.numericText(value: Double(value.wrappedValue)))
                mini("plus") { value.wrappedValue = min(range.upperBound, value.wrappedValue + step) }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .frame(minHeight: 44)
        .onChange(of: value.wrappedValue) { _, _ in store.save() }
    }

    private func mini(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Feedback.play(.tick)
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: symbol).font(.system(size: 12, weight: .bold)).foregroundStyle(UF.ink)
                .frame(width: 36, height: 36)
                .background(Circle().fill(AzmColor.track.opacity(0.7)))
                .frame(width: 44, height: 44)
                .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(symbol == "plus" ? T("زِد", "Increase") : T("أنقص", "Decrease"))
    }
}
