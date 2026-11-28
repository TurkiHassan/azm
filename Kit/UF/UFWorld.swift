import SwiftUI
import UIKit

// MARK: - UFUQ's component system, made world-aware
//
// The components in this folder are UFUQ's own (Components, SceneNumeral, ThreeD,
// Toast, ThemeReveal, Zoom, Accretion, Motion), copied from ~/Developer/NewApp/ufuq/App and kept
// intact. Instead of UFUQ's fixed skins they read `UF.world`, which each app sets
// once at launch: its palette (UFUQ's 17 roles) and its faces.

struct SkinPalette {
    var bgLight: UInt32, bgDark: UInt32
    var surfaceLight: UInt32, surfaceDark: UInt32
    var inkLight: UInt32, inkDark: UInt32
    var mutedLight: UInt32, mutedDark: UInt32
    var lineLight: UInt32, lineDark: UInt32
    var accentFill: UInt32
    var accentTextLight: UInt32, accentTextDark: UInt32
    var accentInk: UInt32
    var blue: UInt32
    var lilac: UInt32
    var alert: UInt32
}

struct UFFaces {
    /// SceneKit + display numerals (Latin face; digits are always Western).
    var numeral: String
    var displayAR: String
    var displayEN: String
    /// Arabic body by weight: regular, medium, semibold, bold.
    var bodyAR: [String]
    var bodyEN: [String]
    var monoRegular: String
    var monoBold: String
    /// Arabic label faces (medium, semibold). UFUQ never tracks Arabic.
    var labelAR: [String]
}

struct UFWorldSpec {
    var palette: SkinPalette
    var fonts: UFFaces
    var scheme: ColorScheme? = .dark
    var gutter: CGFloat = 22
    var cardRadius: CGFloat = 18
}

extension UFWorldSpec {
    /// UFUQ itself: paper and charcoal, gold signal.
    static let ufuq = UFWorldSpec(
        palette: SkinPalette(bgLight: 0xFAF3E9, bgDark: 0x0C161D, surfaceLight: 0xFFFFFF, surfaceDark: 0x151C26,
                             inkLight: 0x12181F, inkDark: 0xF4F7FA, mutedLight: 0x6E6A63, mutedDark: 0x93A0AD,
                             lineLight: 0xE4D9C8, lineDark: 0x232C38, accentFill: 0xFFB400,
                             accentTextLight: 0x8A5A00, accentTextDark: 0xFFC02E, accentInk: 0x12181F,
                             blue: 0x00B4FF, lilac: 0xB0A8F0, alert: 0xFF1F3B),
        fonts: UFFaces(numeral: "JetBrainsMono-Bold", displayAR: "Almarai-ExtraBold", displayEN: "Almarai-ExtraBold",
                       bodyAR: ["Almarai-Regular", "Almarai-Regular", "Almarai-Bold", "Almarai-Bold"],
                       bodyEN: ["Almarai-Regular", "Almarai-Regular", "Almarai-Bold", "Almarai-Bold"],
                       monoRegular: "JetBrainsMono-Regular", monoBold: "JetBrainsMono-Bold",
                       labelAR: ["Almarai-Regular", "Almarai-Bold"]))
}

enum UF {
    nonisolated(unsafe) static var world: UFWorldSpec = .ufuq
    private static var p: SkinPalette { world.palette }

    static func hex(_ value: UInt32) -> Color { Color(hex: value) }
    static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }

    static var bg: Color { dynamic(p.bgLight, p.bgDark) }
    static var surface: Color { dynamic(p.surfaceLight, p.surfaceDark) }
    static var ink: Color { dynamic(p.inkLight, p.inkDark) }
    static var muted: Color { dynamic(p.mutedLight, p.mutedDark) }
    static var line: Color { dynamic(p.lineLight, p.lineDark) }
    static var accent: Color { dynamic(p.accentTextLight, p.accentTextDark) }
    static var accentFill: Color { hex(p.accentFill) }
    static var accentInk: Color { hex(p.accentInk) }
    static var blue: Color { hex(p.blue) }
    static var lilac: Color { hex(p.lilac) }
    static var alert: Color { hex(p.alert) }
    static var cinema: Color { Color(hex: 0x05070A) }
    static var cinemaInk: Color { Color(hex: 0xF4F7FA) }

    static var gutter: CGFloat { world.gutter }
    static let minTouch: CGFloat = 44

    enum Radius {
        static let pill: CGFloat = 999
        static var card: CGFloat { UF.world.cardRadius }
        static let field: CGFloat = 14
        static let button: CGFloat = 14
    }

    static func spring(_ reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.46, dampingFraction: 0.78)
    }
    static func settle(_ reduceMotion: Bool) -> Animation? {
        reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.9)
    }
}

enum UFFont {
    private static var f: UFFaces { UF.world.fonts }
    static func numeral(_ size: CGFloat) -> Font { .custom(f.numeral, size: size, relativeTo: .largeTitle) }
    static func display(_ size: CGFloat) -> Font {
        isAR ? .custom(f.displayAR, size: size, relativeTo: .title) : .custom(f.displayEN, size: size, relativeTo: .title)
    }
    static func displayLatin(_ size: CGFloat) -> Font { .custom(f.displayEN, size: size, relativeTo: .title) }
    enum LabelWeight { case medium, semibold }
    static func label(_ size: CGFloat, _ weight: LabelWeight = .medium) -> Font {
        if isAR { return .custom(weight == .medium ? f.labelAR[0] : f.labelAR[1], size: size, relativeTo: .caption) }
        return .custom(weight == .medium ? f.monoRegular : f.monoBold, size: size, relativeTo: .caption)
    }
    static func mono(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? f.monoBold : f.monoRegular, size: size, relativeTo: .caption)
    }
    enum BodyWeight: Int { case regular, medium, semibold, bold }
    static func body(_ size: CGFloat, _ weight: BodyWeight = .regular) -> Font {
        isAR ? .custom(f.bodyAR[weight.rawValue], size: size, relativeTo: .body)
              : .custom(f.bodyEN[weight.rawValue], size: size, relativeTo: .body)
    }
    static func tracking(_ size: CGFloat) -> CGFloat { isAR ? 0 : max(0.6, size * 0.09) }
}

// MARK: - Bridges from UFUQ's app layer to the Kit

enum AppLanguage {
    case ar, en
    static var current: AppLanguage { Lang.current == .ar ? .ar : .en }
    var layoutDirection: LayoutDirection { self == .ar ? .rightToLeft : .leftToRight }
}

enum L { static func t(_ ar: String, _ en: String) -> String { T(ar, en) } }

typealias UFTilt = Tilt

enum UFImages {
    static func asset(_ name: String) -> UIImage? { Pictures.ui(name) }
}

/// UFUQ's feedback verbs, played through the app's sound palette.
enum UFFeedback {
    static func tap() { Feedback.play(.tap) }
    static func select() { Feedback.play(.select) }
    static func tick() { Feedback.play(.tick) }
    static func success() { Feedback.play(.confirm) }
    static func whoosh() { Feedback.play(.open) }
    static func thud() { Feedback.play(.drop) }
}

enum UFFormat {
    static func duration(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
    static func clock(_ minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60 % 24, minutes % 60) }
}

/// The island toast's state, shared by every screen (UFUQ's grammar).
@MainActor
final class UFToastCenter: ObservableObject {
    static let shared = UFToastCenter()
    @Published var toast: UFToastItem?
    private var task: Task<Void, Never>?

    /// Shows the capsule. Copy must be honest about what happened.
    func show(_ message: String, symbol: String = "checkmark", tone: UFToastItem.Tone = .success) {
        UFToastPresenter.shared.install()
        tone == .alert ? Feedback.play(.error) : Feedback.play(.confirm)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.78)) { toast = UFToastItem(message: message, symbol: symbol, tone: tone) }
        UIAccessibility.post(notification: .announcement, argument: message)
        task?.cancel()
        task = Task { try? await Task.sleep(for: .seconds(2.6)); withAnimation(.easeIn(duration: 0.25)) { toast = nil } }
    }
}
