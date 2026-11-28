import SwiftUI

/// NeverMind's Arabic type system, applied to every app (owner's rule):
/// Thmanyah Serif Display for titles and large text (300/400/700/900),
/// El Messiri for everything read (400/500/600/700). No tracking on Arabic.
/// In Arabic, any app face is mapped to one of these by its role and weight;
/// Latin-only faces (numerals, mono, English display) are left alone.
enum ArabicType {
    static let display = ["Amiri", "ArefRuqaa", "Lalezar", "ReemKufi", "Rakkas", "Kufam"]
    static let text = ["ReadexPro", "NotoNaskhArabic", "Tajawal", "Cairo", "Harmattan", "Mada", "Alexandria",
                       "Almarai", "NotoKufiArabic", "BalooBhaijaan2", "ElMessiri"]

    static func resolve(_ name: String) -> String {
        guard Lang.current == .ar else { return name }
        let family = name.components(separatedBy: "-").first ?? name
        let weight = name.components(separatedBy: "-").dropFirst().joined(separator: "-")
        if family == "thmanyahserifdisplay" { return name }
        let heavy = weight.contains("ExtraBold") || weight.contains("Black")
        if display.contains(family) || (text.contains(family) && heavy) {
            return heavy ? "thmanyahserifdisplay-Black" : (weight.contains("Regular") && !display.contains(family)
                ? "thmanyahserifdisplay-Regular" : "thmanyahserifdisplay-Bold")
        }
        guard text.contains(family) else { return name }
        if weight.contains("SemiBold") { return "ElMessiri-SemiBold" }
        if weight.contains("Bold") { return "ElMessiri-Bold" }
        if weight.contains("Medium") { return "ElMessiri-Medium" }
        return "ElMessiri-Regular"
    }

    /// Titles in Arabic: Thmanyah at the weight asked for.
    static func title(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        let n: String
        switch weight {
        case .ultraLight, .thin, .light: n = "thmanyahserifdisplay-Light"
        case .black, .heavy: n = "thmanyahserifdisplay-Black"
        case .regular: n = "thmanyahserifdisplay-Regular"
        default: n = "thmanyahserifdisplay-Bold"
        }
        return .custom(n, size: size, relativeTo: .title)
    }
}
