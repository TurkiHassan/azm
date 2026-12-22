import SwiftUI

/// UFUQ's settings grammar, shared by every app: appearance and language as
/// UFSegmented with the circular world reveal, sound and haptics as switches,
/// app-specific rows in between, an honest note at the end.
struct UFSettingsView<Extra: View>: View {
    var title: String
    var note: String
    var extraAppearances: [(String, String)] = []
    @ViewBuilder var extra: () -> Extra

    @ObservedObject private var locale = Locale_.shared
    @AppStorage(KitSound.enabledKey) private var sound = true
    @AppStorage(KitSound.hapticsKey) private var haptics = true
    @State private var appearanceCenter: CGPoint?
    @State private var languageCenter: CGPoint?
    @State private var shown = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(title).font(UFFont.display(30)).foregroundStyle(UF.ink)
                    Spacer()
                    UFCloseButton { dismiss() }
                        .id(locale.effectiveAppearance)
                }
                .ufRise(shown)
                .padding(.bottom, 18)

                section(T("المظهر", "APPEARANCE"), 0) {
                    UFSegmented(options: [("app", T("تلقائي", "Auto")), ("dark", T("داكن", "Dark")), ("light", T("فاتح", "Light"))] + extraAppearances,
                                selection: Binding(get: { locale.effectiveAppearance }, set: { v in
                                    UFThemeReveal.perform(from: appearanceCenter) { locale.appearance = v }
                                }))
                    .id(locale.effectiveAppearance)
                    .ufGlobalCenter($appearanceCenter)
                }
                section(T("اللغة", "LANGUAGE"), 1) {
                    UFSegmented(options: [(Lang.ar, "العربية"), (Lang.en, "English")],
                                selection: Binding(get: { locale.lang }, set: { v in
                                    UFThemeReveal.perform(from: languageCenter) { locale.lang = v }
                                }))
                    .id(locale.effectiveAppearance)
                    .ufGlobalCenter($languageCenter)
                }
                extra()
                    .id(locale.effectiveAppearance)
                section(T("الصوت واللمس", "SOUND & TOUCH"), 3) {
                    row(T("أصوات الواجهة", "Interface sounds"), $sound)
                    Rectangle().fill(UF.line).frame(height: 0.75)
                    row(T("الاهتزاز", "Haptics"), $haptics)
                }
                .id(locale.effectiveAppearance)
                Text(note)
                    .font(UFFont.body(12)).foregroundStyle(UF.muted)
                    .padding(.top, 22)
                    .ufRise(shown, delay: 0.3)
            }
            .padding(UF.gutter)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(UF.bg.ignoresSafeArea())
        .onFirstAppear { shown = true }
    }

    private func row(_ title: String, _ on: Binding<Bool>) -> some View {
        HStack {
            Text(title).font(UFFont.body(15, .medium)).foregroundStyle(UF.ink)
            Spacer()
            UFSwitch(isOn: on, label: title)
        }
        .frame(minHeight: 44)
    }

    private func section<C: View>(_ label: String, _ i: Int, @ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            UFLabel(text: label, size: 13)
            c()
        }
        .padding(.vertical, 12)
        .ufRise(shown, delay: 0.06 * Double(i + 1))
    }
}
