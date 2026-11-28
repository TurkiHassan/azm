import SwiftUI

/// Azm's world: a soft studio morning. Mint light from the upper left fading through warm
/// cream into peach, frosted cream cards resting on it, one teal for action and progress,
/// coral for food and energy. Arabic titles in Thmanyah Serif Display, every other Arabic weight in
/// El Messiri (the owner's NeverMind type system); Latin and every numeral in Readex Pro.
enum AzmTheme {
    static func configureWorld() {
        UF.world = UFWorldSpec(
            palette: SkinPalette(
                bgLight: 0xF5F0E8, bgDark: 0x0D1613,
                surfaceLight: 0xFFFCF7, surfaceDark: 0x18221F,
                inkLight: 0x16302A, inkDark: 0xEDF5F1,
                mutedLight: 0x5F6F69, mutedDark: 0x94A59F,
                lineLight: 0xE5DED3, lineDark: 0x27332F,
                accentFill: 0x14836A,
                accentTextLight: 0x10765F, accentTextDark: 0x5FD7B5,
                accentInk: 0xFFFFFF,
                blue: 0x58AEE3, lilac: 0x9A8AF0, alert: 0xE0474C),
            fonts: UFFaces(
                numeral: "ReadexPro-SemiBold",
                displayAR: "thmanyahserifdisplay-Bold", displayEN: "ReadexPro-SemiBold",
                bodyAR: ["ElMessiri-Regular", "ElMessiri-Medium", "ElMessiri-SemiBold", "ElMessiri-Bold"],
                bodyEN: ["ReadexPro-Regular", "ReadexPro-Medium", "ReadexPro-SemiBold", "ReadexPro-Bold"],
                monoRegular: "ReadexPro-Regular", monoBold: "ReadexPro-Medium",
                labelAR: ["ElMessiri-Medium", "ElMessiri-SemiBold"]),
            scheme: nil,
            gutter: 16,
            cardRadius: 16)
    }

    /// Fitness sounds: soft clicks for touch, a plucked tick for a finished set, a glass bell for a record.
    static let soundPalette = SoundPalette(
        files: [
            .tap: ["k_click_002", "k_click_003"], .select: ["k_select_002", "k_select_004"],
            .toggle: ["k_toggle_002"], .open: ["k_open_002"], .close: ["k_close_002"],
            .confirm: ["k_confirmation_002"], .error: ["k_error_004"], .tick: ["k_tick_002"],
            .drop: ["k_drop_002"], .glass: ["k_glass_003"], .pluck: ["k_pluck_001", "k_pluck_002"],
            .scroll: ["k_scroll_002"], .bong: ["k_bong_001"], .scratch: ["k_scratch_002"],
            .rise: ["k_maximize_003"], .fall: ["k_minimize_003"],
        ],
        gain: [.tap: 0.55, .select: 0.6, .scroll: 0.35, .tick: 0.7])
}

// MARK: - Colour

enum AzmColor {
    /// Teal for rings, bars and charts (not for text on light: use UF.accent).
    static let teal = UF.dynamic(0x2BAE8E, 0x3CCBA6)
    static let tealDeep = Color(hex: 0x14836A)
    static let tealSoft = UF.dynamic(0xD5EFE6, 0x183A31)
    static let coral = UF.dynamic(0xF08566, 0xF4957A)
    static let coralText = UF.dynamic(0xB94F35, 0xF6A58C)
    static let coralSoft = UF.dynamic(0xFBE3D9, 0x3A2620)
    static let amber = UF.dynamic(0xF1A23C, 0xF5B45A)
    static let amberSoft = UF.dynamic(0xFCEBD2, 0x3A2E1C)
    static let lilac = UF.dynamic(0x9A8AF0, 0xAA9CF5)
    static let lilacSoft = UF.dynamic(0xEAE6FC, 0x2A2640)
    static let sky = UF.dynamic(0x58AEE3, 0x6DBCEB)
    static let skySoft = UF.dynamic(0xDDEFFA, 0x1C3040)
    static let gold = UF.dynamic(0xE0A526, 0xF2C14E)

    /// Card fill: frosted cream that lets the morning gradient breathe through.
    static let card = UF.dynamic(0xFFFCF7, 0x18221F)
    /// Warm, offset shadow tone.
    static let shadow = UF.dynamic(0x7A5A3C, 0x000000)
    /// Track under rings and bars.
    static let track = UF.dynamic(0xEAE4DA, 0x26312D)
}

// MARK: - Type

enum AzmFont {
    enum Weight { case light, regular, medium, semibold, bold, heavy }

    /// Headlines. Arabic: Thmanyah Serif Display; Latin: Readex Pro.
    static func display(_ size: CGFloat, _ weight: Weight = .bold) -> Font {
        .custom(isAR ? thmanyah(weight) : latin(weight), size: compact(size), relativeTo: .title)
    }

    /// Reading text and controls. Arabic: El Messiri; Latin: Readex Pro.
    static func body(_ size: CGFloat, _ weight: Weight = .regular) -> Font {
        .custom(isAR ? messiri(weight) : latin(weight), size: size, relativeTo: size < 13 ? .caption : .body)
    }

    /// Every number in the app, in either language: Readex Pro, Western digits.
    static func number(_ size: CGFloat, _ weight: Weight = .semibold) -> Font {
        .custom(latin(weight), size: size, relativeTo: size > 28 ? .largeTitle : .body)
    }

    /// Headlines were drawn for a 390 pt screen; on the owner's Display Zoom phone they crowded the page.
    /// Large titles step down about an eighth; small headings stay as they are.
    private static func compact(_ size: CGFloat) -> CGFloat { size >= 20 ? (size * 0.87).rounded() : size }

    private static func thmanyah(_ w: Weight) -> String {
        switch w {
        case .light: "thmanyahserifdisplay-Light"
        case .regular, .medium: "thmanyahserifdisplay-Regular"
        case .semibold, .bold: "thmanyahserifdisplay-Bold"
        case .heavy: "thmanyahserifdisplay-Black"
        }
    }

    private static func messiri(_ w: Weight) -> String {
        switch w {
        case .light, .regular: "ElMessiri-Regular"
        case .medium: "ElMessiri-Medium"
        case .semibold: "ElMessiri-SemiBold"
        case .bold, .heavy: "ElMessiri-Bold"
        }
    }

    private static func latin(_ w: Weight) -> String {
        switch w {
        case .light: "ReadexPro-Light"
        case .regular: "ReadexPro-Regular"
        case .medium: "ReadexPro-Medium"
        case .semibold: "ReadexPro-SemiBold"
        case .bold, .heavy: "ReadexPro-Bold"
        }
    }
}

// MARK: - Metrics

enum AzmMetric {
    static let gutter: CGFloat = 16
    static let sectionGap: CGFloat = 16
    static let touchTarget: CGFloat = 44
    static let card: CGFloat = 16
    static let tile: CGFloat = 14
    static let tabBarHeight: CGFloat = 56

}
