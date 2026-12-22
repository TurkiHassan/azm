import SwiftUI

/// Arabic first, English complete. `T("…", "…")` picks the current language;
/// switching rebuilds the tree from the root (`.id(locale.lang)`).
enum Lang: String { case ar, en
    var direction: LayoutDirection { self == .ar ? .rightToLeft : .leftToRight }
}

@MainActor
final class Locale_: ObservableObject {
    static let shared = Locale_()
    @Published var lang: Lang {
        didSet { UserDefaults.standard.set(lang.rawValue, forKey: "kit.lang"); Lang.current = lang }
    }
    /// Optional hook called synchronously when appearance changes (before UFThemeReveal reads UF.world).
    var onAppearanceChange: ((String) -> Void)?
    /// "app" follows the system scheme; "dark", "light", or app-defined skins (e.g. "proStyle").
    @Published var appearance: String {
        didSet {
            UserDefaults.standard.set(appearance, forKey: "kit.appearance")
            onAppearanceChange?(appearance)
        }
    }
    var effectiveAppearance: String { appearance }
    var schemeOverride: ColorScheme? {
        switch appearance {
        case "dark", "proStyle": .dark
        case "light": .light
        default: nil
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "kit.lang").flatMap(Lang.init) ?? .ar
        let arg = QA.value("-lang").flatMap(Lang.init)
        let resolvedLang = arg ?? saved
        lang = resolvedLang
        appearance = QA.appearance ?? UserDefaults.standard.string(forKey: "kit.appearance") ?? "app"
        Lang.current = resolvedLang
    }
}

extension Lang { nonisolated(unsafe) static var current: Lang = .ar }

/// Pick the string for the current language.
func T(_ ar: String, _ en: String) -> String { Lang.current == .ar ? ar : en }
var isAR: Bool { Lang.current == .ar }

extension String {
    /// Search ignores Arabic vowel marks, elongation and digit variants.
    var studioSearchKey: String {
        let folded = folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
        return folded.map { character -> String in
            switch character {
            case "أ", "إ", "آ", "ٱ": return "ا"
            case "ى": return "ي"
            case "ـ": return ""
            default:
                if let digit = character.wholeNumberValue, digit < 10 { return String(digit) }
                return String(character)
            }
        }
        .joined()
        .split(whereSeparator: \.isWhitespace)
        .joined(separator: " ")
    }
}

/// Western digits everywhere, grouped, with no locale surprises.
func num(_ v: Double, _ digits: Int = 0) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "en_US")
    f.numberStyle = .decimal
    f.minimumFractionDigits = digits; f.maximumFractionDigits = digits
    return f.string(from: NSNumber(value: v)) ?? "\(v)"
}
func num(_ v: Int) -> String { num(Double(v)) }

/// The root every app wraps itself in: language, direction, rebuild on switch.
struct KitRoot<Content: View>: View {
    @ObservedObject private var locale = Locale_.shared
    var scheme: ColorScheme?
    @ViewBuilder var content: () -> Content
    var body: some View {
        content()
            .id(locale.lang)
            .environment(\.layoutDirection, locale.lang.direction)
            .environment(\.locale, Locale(identifier: locale.lang == .ar ? "ar_SA@numbers=latn" : "en_US"))
            .buttonStyle(.plain)
            .preferredColorScheme(locale.schemeOverride ?? scheme)
            .qaPin()
            .onAppear { KitSound.shared.prewarm() }
    }
}
