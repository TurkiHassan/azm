import SwiftUI

// MARK: - Tactile materials
//
// One depth grammar for every surface an app is carved from. A surface is either
// raised out of the slab, sunk into it as a well, or pressed while a finger is on it.
// Light comes from the upper-left (Studio rule), so highlights sit top-leading and
// shade falls bottom-trailing in absolute screen space, independent of RTL.
//
// Three materials ship with the kit:
//   .obsidian  dark soft-touch slab with a violet glow (Sakan)
//   .glass     frosted glass over photography, white specular rim (Nabta)
//   .machined  graphite with milled aluminium bezels and an orange lamp (Sirb)

struct TactilePalette {
    enum Kind { case slab, glass }

    var kind: Kind = .slab
    /// The slab colour the screen is carved from.
    var base: Color
    /// Gradient faces of a raised surface, upper-left to lower-right.
    var raisedTop: Color
    var raisedBottom: Color
    /// Fill of a recessed well.
    var well: Color
    /// Highlight thrown up-left and shade thrown down-right.
    var lightEdge: Color
    var darkEdge: Color
    /// Hairline specular rim on the lit edge.
    var rim: Color
    var ink: Color
    var muted: Color
    var accent: Color
    var accentDeep: Color
    var glow: Color
    var onAccent: Color
    /// Metal ramp used by bezels and screws.
    var metal: [Color] = [Color(hex: 0xD9DDE2), Color(hex: 0x8E949B), Color(hex: 0xF2F4F6), Color(hex: 0x6C7178)]

    var accentGradient: LinearGradient {
        LinearGradient(colors: [accentDeep, accent], startPoint: .leading, endPoint: .trailing)
    }

    /// A lit cap for primary buttons: light enough to carry `onAccent` text.
    var accentCap: LinearGradient {
        LinearGradient(colors: [accent.mix(with: .white, by: 0.22), accent], startPoint: .top, endPoint: .bottom)
    }

    static let obsidian = TactilePalette(
        base: Color(hex: 0x1A1B25),
        raisedTop: Color(hex: 0x252633),
        raisedBottom: Color(hex: 0x17181F),
        well: Color(hex: 0x13131A),
        lightEdge: .white.opacity(0.07),
        darkEdge: .black.opacity(0.62),
        rim: .white.opacity(0.09),
        ink: Color(hex: 0xEEEBF7),
        muted: Color(hex: 0x9592AC),
        accent: Color(hex: 0xB09BFF),
        accentDeep: Color(hex: 0x7357E8),
        glow: Color(hex: 0x8F72FF),
        onAccent: Color(hex: 0x14111F)
    )

    static let glass = TactilePalette(
        kind: .glass,
        base: Color(hex: 0xDCE6D9),
        raisedTop: .white.opacity(0.62),
        raisedBottom: .white.opacity(0.30),
        well: Color(hex: 0x173A22).opacity(0.10),
        lightEdge: .white.opacity(0.75),
        darkEdge: Color(hex: 0x16301D).opacity(0.20),
        rim: .white.opacity(0.85),
        ink: Color(hex: 0x14291A),
        muted: Color(hex: 0x3E5845),
        accent: Color(hex: 0x3F8048),
        accentDeep: Color(hex: 0x2F6B3A),
        glow: Color(hex: 0x8FD39A),
        onAccent: .white
    )

    static let machined = TactilePalette(
        base: Color(hex: 0x23252A),
        raisedTop: Color(hex: 0x33363D),
        raisedBottom: Color(hex: 0x1C1E22),
        well: Color(hex: 0x151619),
        lightEdge: .white.opacity(0.08),
        darkEdge: .black.opacity(0.66),
        rim: .white.opacity(0.13),
        ink: Color(hex: 0xF3F0E9),
        muted: Color(hex: 0xA3A7AE),
        accent: Color(hex: 0xFF7A2E),
        accentDeep: Color(hex: 0xE04E12),
        glow: Color(hex: 0xFF6A1A),
        onAccent: Color(hex: 0x1C0F06)
    )
}

extension TactilePalette {
    /// Sage clay: soft light neumorphic slab, deep teal accent, a gold lamp for "now" (Hilal).
    static let clay = TactilePalette(
        base: Color(hex: 0xD3DFD8),
        raisedTop: Color(hex: 0xDEE8E2),
        raisedBottom: Color(hex: 0xCAD7CF),
        well: Color(hex: 0xC8D5CD),
        lightEdge: .white.opacity(0.78),
        darkEdge: Color(hex: 0x6F8A7D).opacity(0.42),
        rim: .white.opacity(0.65),
        ink: Color(hex: 0x14231C),
        muted: Color(hex: 0x46594F),
        accent: Color(hex: 0x2E6A5A),
        accentDeep: Color(hex: 0x1F4F42),
        glow: Color(hex: 0x6FBFA2),
        onAccent: .white
    )

    /// White porcelain with a tangerine lamp (Mawsim).
    static let porcelain = TactilePalette(
        base: Color(hex: 0xF3F3F6),
        raisedTop: Color(hex: 0xFFFFFF),
        raisedBottom: Color(hex: 0xEBECF0),
        well: Color(hex: 0xE7E8EC),
        lightEdge: .white.opacity(1),
        darkEdge: Color(hex: 0x8C93A6).opacity(0.34),
        rim: .white.opacity(0.95),
        ink: Color(hex: 0x1C1E26),
        muted: Color(hex: 0x5B5F6E),
        accent: Color(hex: 0xE8591C),
        accentDeep: Color(hex: 0xC8450F),
        glow: Color(hex: 0xFF8A50),
        onAccent: .white
    )

    /// Frost: icy blue-white panes and a steel-blue accent (Dar).
    static let frost = TactilePalette(
        base: Color(hex: 0xE7EDF3),
        raisedTop: Color(hex: 0xF8FAFC),
        raisedBottom: Color(hex: 0xDFE6EE),
        well: Color(hex: 0xDAE2EB),
        lightEdge: .white.opacity(0.95),
        darkEdge: Color(hex: 0x7A8DA6).opacity(0.38),
        rim: .white.opacity(0.9),
        ink: Color(hex: 0x15202C),
        muted: Color(hex: 0x4D5C6D),
        accent: Color(hex: 0x3F6589),
        accentDeep: Color(hex: 0x2C4C6C),
        glow: Color(hex: 0x8FB3D6),
        onAccent: .white
    )

    /// Midnight: deep navy slab with an electric-blue glow (Khuta).
    static let midnight = TactilePalette(
        base: Color(hex: 0x0E1630),
        raisedTop: Color(hex: 0x192543),
        raisedBottom: Color(hex: 0x0B1226),
        well: Color(hex: 0x091022),
        lightEdge: .white.opacity(0.06),
        darkEdge: .black.opacity(0.62),
        rim: Color(hex: 0x9DB8FF).opacity(0.16),
        ink: Color(hex: 0xEEF2FF),
        muted: Color(hex: 0x95A2C6),
        accent: Color(hex: 0x5B97FF),
        accentDeep: Color(hex: 0x2F5BEA),
        glow: Color(hex: 0x3D7BFF),
        onAccent: Color(hex: 0x071026)
    )

    /// Glazed ceramic: warm white enamel with a cobalt accent (Maida).
    static let ceramic = TactilePalette(
        base: Color(hex: 0xF1EEE8),
        raisedTop: Color(hex: 0xFBFAF7),
        raisedBottom: Color(hex: 0xE8E4DC),
        well: Color(hex: 0xE5E0D7),
        lightEdge: .white.opacity(1),
        darkEdge: Color(hex: 0x9E9584).opacity(0.38),
        rim: .white.opacity(0.95),
        ink: Color(hex: 0x161A22),
        muted: Color(hex: 0x5C5850),
        accent: Color(hex: 0x1E3FAE),
        accentDeep: Color(hex: 0x142E86),
        glow: Color(hex: 0x5D7CF0),
        onAccent: .white
    )

    /// Onyx: green-black stone with a minted-gold lamp (Madar).
    static let onyx = TactilePalette(
        base: Color(hex: 0x121A17),
        raisedTop: Color(hex: 0x1D2823),
        raisedBottom: Color(hex: 0x0E1512),
        well: Color(hex: 0x0B110F),
        lightEdge: .white.opacity(0.06),
        darkEdge: .black.opacity(0.66),
        rim: Color(hex: 0xE9D9A6).opacity(0.13),
        ink: Color(hex: 0xF2EBD3),
        muted: Color(hex: 0xA6AB97),
        accent: Color(hex: 0xD9B66A),
        accentDeep: Color(hex: 0xB08B43),
        glow: Color(hex: 0xE8C77A),
        onAccent: Color(hex: 0x1A140A)
    )
}

private struct TactileChromeKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// When true, the shared Kit chrome (cards, round buttons, chips, segments,
    /// stat tiles) is carved from the current tactile palette instead of drawn flat.
    var tactileChrome: Bool {
        get { self[TactileChromeKey.self] }
        set { self[TactileChromeKey.self] = newValue }
    }
}

private struct TactilePaletteKey: EnvironmentKey {
    static let defaultValue = TactilePalette.obsidian
}

extension EnvironmentValues {
    var tactile: TactilePalette {
        get { self[TactilePaletteKey.self] }
        set { self[TactilePaletteKey.self] = newValue }
    }
}

// MARK: - Depth

enum TactileDepth: Equatable {
    /// Lifted out of the slab: cards, wells, knobs.
    case raised
    /// Higher lift for the one hero surface on a screen.
    case floating
    /// Sunk into the slab: tracks, grooves, fields.
    case inset
    /// A raised control while a finger holds it down.
    case pressed
}

struct TactileSurface<S: InsettableShape>: ViewModifier {
    var depth: TactileDepth
    var shape: S
    var tint: Color? = nil
    /// Paints a raised surface in this colour instead of the material's own faces.
    var fill: Color? = nil

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content.background { surface }
    }

    @ViewBuilder private var surface: some View {
        switch depth {
        case .raised, .floating:
            let lift: CGFloat = depth == .floating ? 1.6 : 1
            ZStack {
                if p.kind == .glass {
                    if reduceTransparency {
                        shape.fill(p.base)
                    } else {
                        shape.fill(.ultraThinMaterial)
                    }
                    shape.fill(LinearGradient(colors: [p.raisedTop, p.raisedBottom],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                } else if let fill {
                    shape.fill(fill)
                    shape.fill(LinearGradient(colors: [.white.opacity(0.10), .clear, .black.opacity(0.06)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                } else {
                    shape.fill(LinearGradient(colors: [p.raisedTop, p.raisedBottom],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                if let tint {
                    shape.fill(tint.opacity(p.kind == .glass ? 0.18 : 0.10))
                }
                shape.strokeBorder(
                    LinearGradient(colors: [p.rim, p.rim.opacity(0), p.darkEdge.opacity(0.35)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: p.kind == .glass ? 1.2 : 1
                )
            }
            .compositingGroup()
            .shadow(color: p.darkEdge, radius: 14 * lift, x: 6 * lift, y: 9 * lift)
            .shadow(color: p.lightEdge, radius: 9 * lift, x: -4 * lift, y: -5 * lift)
        case .inset, .pressed:
            let deep: CGFloat = depth == .inset ? 1 : 0.6
            shape
                .fill(
                    p.well
                        .shadow(.inner(color: p.darkEdge, radius: 6 * deep, x: 3 * deep, y: 4 * deep))
                        .shadow(.inner(color: p.lightEdge, radius: 4 * deep, x: -2 * deep, y: -3 * deep))
                )
                .overlay {
                    if let tint { shape.fill(tint.opacity(0.12)) }
                }
        }
    }
}

extension View {
    /// Carves this view's background out of the current tactile material.
    func tactile(_ depth: TactileDepth = .raised, radius: CGFloat = 24, tint: Color? = nil) -> some View {
        modifier(TactileSurface(depth: depth, shape: RoundedRectangle(cornerRadius: radius, style: .continuous), tint: tint))
    }

    func tactile<S: InsettableShape>(_ depth: TactileDepth = .raised, in shape: S, tint: Color? = nil) -> some View {
        modifier(TactileSurface(depth: depth, shape: shape, tint: tint))
    }

    /// A raised surface painted in a given colour (a tinted tile), still lit and shaded by the material.
    func tactile(fill: Color, radius: CGFloat, floating: Bool = false) -> some View {
        modifier(TactileSurface(depth: floating ? .floating : .raised,
                                shape: RoundedRectangle(cornerRadius: radius, style: .continuous), fill: fill))
    }

    /// Soft coloured bloom behind a lit element (an LED, an active knob).
    func tactileGlow(_ color: Color, radius: CGFloat = 12, active: Bool = true) -> some View {
        shadow(color: active ? color.opacity(0.75) : .clear, radius: radius * 0.45, x: 0, y: 1)
            .shadow(color: active ? color.opacity(0.45) : .clear, radius: radius, x: 0, y: 3)
    }
}

// MARK: - Press style

/// Raised at rest, sinks into the slab while held.
struct TactilePressStyle<S: InsettableShape>: ButtonStyle {
    var shape: S
    var tint: Color? = nil

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .tactile(configuration.isPressed ? .pressed : .raised, in: shape, tint: tint)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.975 : 1)
            .animation(.spring(response: configuration.isPressed ? 0.14 : 0.34, dampingFraction: 0.7),
                       value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == TactilePressStyle<Capsule> {
    static var tactileCapsule: TactilePressStyle<Capsule> { TactilePressStyle(shape: Capsule()) }
}

extension ButtonStyle where Self == TactilePressStyle<Circle> {
    static var tactileCircle: TactilePressStyle<Circle> { TactilePressStyle(shape: Circle()) }
}

extension ButtonStyle where Self == TactilePressStyle<RoundedRectangle> {
    static func tactileRect(_ radius: CGFloat = 20) -> TactilePressStyle<RoundedRectangle> {
        TactilePressStyle(shape: RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

// MARK: - Icon well

/// A round raised button holding one glyph. Lit, the glyph glows in the accent.
struct TactileWell: View {
    var symbol: String
    var label: String
    var lit = false
    var size: CGFloat = 48
    var action: () -> Void

    @Environment(\.tactile) private var p
    @State private var bounce = 0

    var body: some View {
        Button {
            bounce += 1
            Feedback.play(.tap)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size * 0.36, weight: .semibold))
                .symbolEffect(.bounce, value: bounce)
                .foregroundStyle(lit ? p.accent : p.ink.opacity(0.86))
                .tactileGlow(p.glow, radius: 8, active: lit)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(TactilePressStyle(shape: Circle()))
        .frame(minWidth: 44, minHeight: 44)
        .accessibilityLabel(label)
        .accessibilityAddTraits(lit ? .isSelected : [])
    }
}

/// A non-interactive glyph seated in a recess, lit when its device is on.
struct TactileGlyph: View {
    var symbol: String
    var lit: Bool
    var size: CGFloat = 52
    var tint: Color? = nil

    @Environment(\.tactile) private var p

    var body: some View {
        let color = tint ?? p.accent
        Image(systemName: symbol)
            .font(.system(size: size * 0.4, weight: .medium))
            .foregroundStyle(lit ? color : p.muted)
            .tactileGlow(color, radius: 10, active: lit)
            .frame(width: size, height: size)
            .tactile(.raised, in: Circle())
            .accessibilityHidden(true)
    }
}

// MARK: - Toggle

/// A sunk capsule track with a raised knob. On, the track floods with the accent
/// and the knob lights from within.
struct TactileToggle: View {
    @Binding var isOn: Bool
    var label: String
    var width: CGFloat = 54
    var height: CGFloat = 32

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        Button {
            Feedback.play(.toggle)
            withAnimation(reduceMotion ? .easeOut(duration: 0.12) : .spring(response: 0.32, dampingFraction: 0.72)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule()
                    .fill(Color.clear)
                    .tactile(.inset, in: Capsule())
                    .overlay {
                        Capsule()
                            .fill(p.accentGradient)
                            .opacity(isOn ? 0.92 : 0)
                            .padding(3)
                            .shadow(color: p.glow.opacity(isOn ? 0.55 : 0), radius: 8)
                    }
                knob
                    .padding(4)
            }
            .frame(width: width, height: height)
            .frame(minHeight: 44)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityValue(isOn ? T("يعمل", "On") : T("متوقف", "Off"))
        .accessibilityAddTraits(.isToggle)
    }

    private var knob: some View {
        let d = height - 8
        return Circle()
            .fill(
                RadialGradient(
                    colors: isOn ? [.white, p.accent.mix(with: .white, by: 0.55)] : [p.raisedTop, p.raisedBottom],
                    center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: d * 0.75
                )
            )
            .overlay(Circle().strokeBorder(.white.opacity(isOn ? 0.6 : 0.12), lineWidth: 0.75))
            .frame(width: d, height: d)
            .shadow(color: p.darkEdge, radius: 4, x: 2, y: 3)
            .tactileGlow(p.glow, radius: 9, active: isOn)
    }
}

// MARK: - Slider

/// A milled groove with a glowing fill and a raised thumb. Fills from the leading
/// edge in both directions. Crossing a step plays a detent tick.
struct TactileSlider: View {
    @Binding var value: Double
    var range: ClosedRange<Double> = 0...1
    var step: Double = 0.05
    var label: String
    var valueText: (Double) -> String = { num($0 * 100) + "%" }
    var thumb: CGFloat = 26

    @Environment(\.tactile) private var p
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging = false

    private var fraction: Double {
        let span = range.upperBound - range.lowerBound
        return span == 0 ? 0 : (value - range.lowerBound) / span
    }

    var body: some View {
        let rtl = direction == .rightToLeft
        GeometryReader { geo in
            let w = geo.size.width
            let travel = max(1, w - thumb)
            let x = thumb / 2 + travel * fraction
            let drawX = rtl ? w - x : x
            ZStack(alignment: .topLeading) {
                Capsule()
                    .fill(Color.clear)
                    .tactile(.inset, in: Capsule())
                    .frame(height: 10)
                    .offset(y: (geo.size.height - 10) / 2)

                Capsule()
                    .fill(LinearGradient(colors: [p.accentDeep, p.accent],
                                         startPoint: rtl ? .trailing : .leading,
                                         endPoint: rtl ? .leading : .trailing))
                    .frame(width: max(10, x), height: 6)
                    .shadow(color: p.glow.opacity(0.6), radius: 6)
                    .offset(x: rtl ? w - max(10, x) : 0, y: (geo.size.height - 6) / 2)

                Circle()
                    .fill(RadialGradient(colors: [.white, p.accent.mix(with: .white, by: 0.6)],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: thumb * 0.7))
                    .overlay(Circle().strokeBorder(p.accent, lineWidth: 2.5))
                    .frame(width: thumb, height: thumb)
                    .scaleEffect(dragging && !reduceMotion ? 1.12 : 1)
                    .shadow(color: p.darkEdge, radius: 5, x: 2, y: 4)
                    .tactileGlow(p.glow, radius: 8)
                    .offset(x: drawX - thumb / 2, y: (geo.size.height - thumb) / 2)
            }
            .environment(\.layoutDirection, .leftToRight)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        if !dragging {
                            dragging = true
                            Feedback.play(.select)
                        }
                        let raw = (rtl ? w - g.location.x : g.location.x) - thumb / 2
                        set(fraction: raw / travel)
                    }
                    .onEnded { _ in
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { dragging = false }
                    }
            )
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: dragging)
        }
        .frame(height: 44)
        .accessibilityElement()
        .accessibilityLabel(label)
        .accessibilityValue(valueText(value))
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: set(fraction: fraction + max(0.1, step / (range.upperBound - range.lowerBound)))
            case .decrement: set(fraction: fraction - max(0.1, step / (range.upperBound - range.lowerBound)))
            @unknown default: break
            }
        }
    }

    private func set(fraction f: Double) {
        let clamped = min(1, max(0, f))
        let raw = range.lowerBound + clamped * (range.upperBound - range.lowerBound)
        let snapped = step > 0 ? (raw / step).rounded() * step : raw
        let next = min(range.upperBound, max(range.lowerBound, snapped))
        guard next != value else { return }
        value = next
        Feedback.play(.tick, volume: 0.55)
    }
}

// MARK: - Segmented

/// Options sunk into one track; the chosen one rises out of it.
struct TactileSegmented<Item: Hashable>: View {
    var items: [Item]
    @Binding var selection: Item
    var title: (Item) -> String
    var symbol: ((Item) -> String)? = nil
    var height: CGFloat = 40

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var space

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.self) { item in
                let on = item == selection
                Button {
                    guard !on else { return }
                    Feedback.play(.select)
                    withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.36, dampingFraction: 0.78)) {
                        selection = item
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let symbol {
                            Image(systemName: symbol(item)).font(.system(size: 11, weight: .semibold))
                        }
                        Text(title(item))
                            .font(UFFont.body(12, on ? .semibold : .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .foregroundStyle(on ? p.onAccent : p.muted)
                    .frame(maxWidth: .infinity)
                    .frame(height: height - 8)
                    .background {
                        if on {
                            Capsule()
                                .fill(LinearGradient(colors: [p.accent.mix(with: .white, by: 0.22), p.accent],
                                                     startPoint: .top, endPoint: .bottom))
                                .overlay(Capsule().strokeBorder(.white.opacity(0.28), lineWidth: 0.75))
                                .shadow(color: p.darkEdge, radius: 4, x: 2, y: 3)
                                .tactileGlow(p.glow, radius: 7)
                                .matchedGeometryEffect(id: "seg", in: space)
                        }
                    }
                    .contentShape(Capsule())
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 4)
        .frame(height: height)
        .tactile(.inset, in: Capsule())
    }
}

// MARK: - Dial

/// A thermostat-style rotary: a sunk ring of ticks, a glowing arc for the value,
/// a raised hub for content, and a lit handle you drag around a 270° sweep.
/// Each step crossed is a detent (sound and haptic via `onDetent`).
struct TactileDial<Center: View>: View {
    @Binding var value: Double
    var range: ClosedRange<Double>
    var step: Double = 0.5
    var label: String
    var valueText: (Double) -> String
    var onDetent: () -> Void = { Feedback.play(.tick) }
    @ViewBuilder var center: () -> Center

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var dragging = false

    private let start: Double = 135
    private let sweep: Double = 270

    private var fraction: Double {
        (value - range.lowerBound) / (range.upperBound - range.lowerBound)
    }

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let ring = side * 0.085
            let r = side / 2
            ZStack {
                // Sunk ring bed.
                Circle()
                    .fill(Color.clear)
                    .tactile(.inset, in: Circle())

                ticks(radius: r - ring * 0.9, length: ring * 0.42)

                // Value arc.
                Circle()
                    .trim(from: 0, to: fraction * sweep / 360)
                    .stroke(
                        AngularGradient(colors: [p.accentDeep, p.accent, p.accent.mix(with: .white, by: 0.35)],
                                        center: .center,
                                        startAngle: .degrees(0), endAngle: .degrees(sweep * fraction + 0.01)),
                        style: StrokeStyle(lineWidth: ring * 0.32, lineCap: .round)
                    )
                    .rotationEffect(.degrees(start))
                    .padding(ring * 0.4)
                    .shadow(color: p.glow.opacity(0.7), radius: 6)
                    .shadow(color: p.glow.opacity(0.35), radius: 16)

                // Raised hub.
                Circle()
                    .fill(Color.clear)
                    .tactile(.floating, in: Circle())
                    .padding(ring * 1.55)
                Circle()
                    .strokeBorder(p.accent.opacity(0.35), lineWidth: 1)
                    .padding(ring * 1.85)

                center()
                    .frame(width: side * 0.56)

                handle(size: ring * 0.95)
                    .offset(handleOffset(radius: r - ring * 0.4 - ring * 0.16))
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
            .contentShape(Circle())
            .gesture(drag(in: CGSize(width: geo.size.width, height: geo.size.height)))
        }
        .aspectRatio(1, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(valueText(value))
        .accessibilityAdjustableAction { dir in
            switch dir {
            case .increment: setValue(value + step)
            case .decrement: setValue(value - step)
            @unknown default: break
            }
        }
    }

    private func ticks(radius: CGFloat, length: CGFloat) -> some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let count = 54
            for i in 0...count {
                let f = Double(i) / Double(count)
                let a = (start + sweep * f) * .pi / 180
                let major = i % 9 == 0
                let l = major ? length * 1.5 : length
                let p0 = CGPoint(x: c.x + cos(a) * radius, y: c.y + sin(a) * radius)
                let p1 = CGPoint(x: c.x + cos(a) * (radius - l), y: c.y + sin(a) * (radius - l))
                var path = Path()
                path.move(to: p0)
                path.addLine(to: p1)
                let lit = f <= fraction + 0.0001
                ctx.stroke(path, with: .color(lit ? p.accent.opacity(0.95) : p.muted.opacity(major ? 0.55 : 0.28)),
                           style: StrokeStyle(lineWidth: major ? 1.6 : 1, lineCap: .round))
            }
        }
        .allowsHitTesting(false)
    }

    private func handle(size: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [.white, p.accent.mix(with: .white, by: 0.5)],
                                 center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.7))
            .overlay(Circle().strokeBorder(p.accent, lineWidth: max(2, size * 0.14)))
            .frame(width: size, height: size)
            .scaleEffect(dragging && !reduceMotion ? 1.18 : 1)
            .tactileGlow(p.glow, radius: 12)
            .animation(.spring(response: 0.3, dampingFraction: 0.65), value: dragging)
    }

    private func handleOffset(radius: CGFloat) -> CGSize {
        let a = (start + sweep * fraction) * .pi / 180
        return CGSize(width: cos(a) * radius, height: sin(a) * radius)
    }

    private func drag(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { g in
                if !dragging {
                    dragging = true
                    Feedback.play(.select)
                }
                let dx = g.location.x - size.width / 2
                let dy = g.location.y - size.height / 2
                guard hypot(dx, dy) > min(size.width, size.height) * 0.12 else { return }
                var deg = atan2(dy, dx) * 180 / .pi
                if deg < 0 { deg += 360 }
                var rel = deg - start
                if rel < 0 { rel += 360 }
                if rel > sweep {
                    // In the dead gap at the bottom: hold whichever end is nearer.
                    rel = rel > sweep + (360 - sweep) / 2 ? 0 : sweep
                }
                // Refuse wrap-around jumps from one end straight to the other.
                let f = rel / sweep
                if abs(f - fraction) > 0.6 { return }
                setValue(range.lowerBound + f * (range.upperBound - range.lowerBound))
            }
            .onEnded { _ in dragging = false }
    }

    private func setValue(_ raw: Double) {
        let snapped = (raw / step).rounded() * step
        let next = min(range.upperBound, max(range.lowerBound, snapped))
        guard next != value else { return }
        value = next
        onDetent()
    }
}

// MARK: - Tab dock

/// A raised slab dock. The active tab sits in a lit raised well with a glow dot.
struct TactileTabBar<Tab: Hashable>: View {
    @Binding var selection: Tab
    var tabs: [Tab]
    var icon: (Tab) -> String
    var title: (Tab) -> String
    /// Optional knurled accent knob in the middle of the dock (an "add" action).
    var knob: (symbol: String, label: String, action: () -> Void)? = nil
    /// Optional custom art for the knob (a 3D coin, say); it sits on a raised accent ring.
    var knobArt: AnyView? = nil

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var space

    var body: some View {
        HStack(spacing: 0) {
            if let knob {
                let half = tabs.count / 2
                ForEach(Array(tabs.prefix(half)), id: \.self) { tabButton($0) }
                Group {
                    if let knobArt {
                        Button {
                            Feedback.play(.open)
                            knob.action()
                        } label: {
                            knobArt
                                .frame(width: 58, height: 58)
                                .background(Circle().fill(Color.clear).tactile(.raised, in: Circle()))
                                .overlay(Circle().strokeBorder(p.accent.opacity(0.6), lineWidth: 1.5))
                                .tactileGlow(p.glow, radius: 10)
                                .contentShape(Circle())
                        }
                        .buttonStyle(UFPressStyle(scale: 0.92))
                        .accessibilityLabel(knob.label)
                    } else {
                        TactileKnobButton(symbol: knob.symbol, label: knob.label, action: knob.action)
                    }
                }
                .frame(maxWidth: .infinity)
                ForEach(Array(tabs.suffix(tabs.count - half)), id: \.self) { tabButton($0) }
            } else {
                ForEach(tabs, id: \.self) { tabButton($0) }
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .tactile(.floating, radius: 30)
        .frame(maxWidth: 460)
        .padding(.horizontal, Native.gutter)
        .padding(.bottom, 8 + QA.bottom)
        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.8), value: selection)
    }

    private func tabButton(_ tab: Tab) -> some View {
        let on = tab == selection
        return Group {
                Button {
                    Feedback.play(on ? .tap : .select)
                    selection = tab
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if on {
                                Circle()
                                    .fill(Color.clear)
                                    .tactile(.raised, in: Circle())
                                    .matchedGeometryEffect(id: "well", in: space)
                            }
                            Image(systemName: icon(tab))
                                .font(.system(size: 17, weight: on ? .semibold : .regular))
                                .foregroundStyle(on ? p.accent : p.muted)
                                .tactileGlow(p.glow, radius: 8, active: on)
                        }
                        .frame(width: 42, height: 42)
                        Text(title(tab))
                            .font(UFFont.body(10, on ? .semibold : .medium))
                            .foregroundStyle(on ? p.accent : p.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(minHeight: 60)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title(tab))
                .accessibilityAddTraits(on ? .isSelected : [])
        }
    }
}

/// A chunky accent knob with a knurled machined rim, for the one primary action.
struct TactileKnobButton: View {
    var symbol: String
    var label: String
    var size: CGFloat = 58
    var action: () -> Void

    @Environment(\.tactile) private var p
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var spin = 0.0

    var body: some View {
        Button {
            Feedback.play(.open)
            if !reduceMotion {
                withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { spin += 30 }
            }
            action()
        } label: {
            ZStack {
                // Knurled rim: alternating accent and graphite teeth.
                Circle()
                    .fill(AngularGradient(colors: p.metal + [p.metal[0]], center: .center))
                Canvas { ctx, sz in
                    let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
                    let r = sz.width / 2
                    for i in 0..<12 {
                        let a0 = Double(i) / 12 * 2 * .pi
                        let a1 = a0 + .pi / 16
                        var path = Path()
                        path.addArc(center: c, radius: r, startAngle: .radians(a0), endAngle: .radians(a1), clockwise: false)
                        path.addArc(center: c, radius: r * 0.8, startAngle: .radians(a1), endAngle: .radians(a0), clockwise: true)
                        path.closeSubpath()
                        ctx.fill(path, with: .color(p.accent))
                    }
                }
                .rotationEffect(.degrees(spin))
                Circle()
                    .fill(RadialGradient(colors: [p.accent.mix(with: .white, by: 0.3), p.accent, p.accentDeep],
                                         center: UnitPoint(x: 0.35, y: 0.3), startRadius: 0, endRadius: size * 0.42))
                    .padding(size * 0.16)
                    .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 0.8).padding(size * 0.16))
                Image(systemName: symbol)
                    .font(.system(size: size * 0.3, weight: .bold))
                    .foregroundStyle(p.onAccent)
            }
            .frame(width: size, height: size)
            .shadow(color: p.darkEdge, radius: 8, x: 3, y: 6)
            .tactileGlow(p.glow, radius: 12)
            .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.92))
        .accessibilityLabel(label)
    }
}

// MARK: - Status lamp

/// A small LED with its own bloom, for "cooling active", "all secure", "on time".
struct StatusLamp: View {
    var color: Color
    var text: String
    var pulsing = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = false

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
                .tactileGlow(color, radius: phase ? 9 : 6)
            Text(text)
                .font(UFFont.body(12, .semibold))
                .foregroundStyle(color)
        }
        .onAppear {
            guard pulsing, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) { phase = true }
        }
    }
}

// MARK: - Glass

extension View {
    /// Frosted glass slab over imagery: material blur, a white body wash that
    /// thins toward the lower-right, a bright specular rim, a soft shade below.
    func glassPanel(radius: CGFloat = 24, wash: Double = 1) -> some View {
        modifier(GlassPanel(radius: radius, wash: wash))
    }
}

private struct GlassPanel: ViewModifier {
    var radius: CGFloat
    var wash: Double
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        content.background {
            ZStack {
                if reduceTransparency {
                    shape.fill(Color(hex: 0xE9F0E6))
                } else {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(LinearGradient(colors: [.white.opacity(0.48 * wash), .white.opacity(0.16 * wash)],
                                              startPoint: .topLeading, endPoint: .bottomTrailing))
                }
                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(0.95), .white.opacity(0.25), .white.opacity(0.6)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.1
                )
                // Thin inner highlight just inside the top edge, like a glass lip.
                shape
                    .inset(by: 1.5)
                    .trim(from: 0.55, to: 0.95)
                    .stroke(.white.opacity(0.5), lineWidth: 0.8)
                    .blur(radius: 0.4)
                    .allowsHitTesting(false)
            }
            .shadow(color: Color(hex: 0x10261A).opacity(0.16), radius: 18, x: 4, y: 10)
        }
    }
}

// MARK: - Machined metal

/// A countersunk slotted screw head; the slot angle is fixed per screw so a
/// panel's four screws never line up.
struct Screw: View {
    var size: CGFloat = 9
    var slot: Double = 35

    @Environment(\.tactile) private var p

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(colors: p.metal + [p.metal[0]], center: .center))
            Circle()
                .strokeBorder(.black.opacity(0.35), lineWidth: 0.6)
            Capsule()
                .fill(.black.opacity(0.55))
                .frame(width: size * 0.72, height: max(1, size * 0.14))
                .rotationEffect(.degrees(slot))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.5), radius: 1, x: 0.5, y: 1)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Frames the view in a milled aluminium bezel with four corner screws.
    func machinedBezel(radius: CGFloat = 22, width: CGFloat = 5, screws: Bool = true) -> some View {
        modifier(MachinedBezel(radius: radius, width: width, screws: screws))
    }
}

private struct MachinedBezel: ViewModifier {
    var radius: CGFloat
    var width: CGFloat
    var screws: Bool
    @Environment(\.tactile) private var p

    func body(content: Content) -> some View {
        let outer = RoundedRectangle(cornerRadius: radius + width, style: .continuous)
        content
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .padding(width)
            .background {
                ZStack {
                    outer.fill(LinearGradient(colors: p.metal, startPoint: .topLeading, endPoint: .bottomTrailing))
                    // Brushed grain: fine concentric strokes, crisp geometry.
                    outer
                        .strokeBorder(.white.opacity(0.55), lineWidth: 0.6)
                    RoundedRectangle(cornerRadius: radius + 0.5, style: .continuous)
                        .inset(by: width - 0.5)
                        .stroke(.black.opacity(0.45), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.55), radius: 12, x: 5, y: 8)
                .shadow(color: .white.opacity(0.06), radius: 6, x: -3, y: -3)
            }
            .overlay {
                if screws {
                    GeometryReader { g in
                        // Sit each screw on the bezel band's midline at the 45° point of the corner.
                        let ro = radius + width
                        let inset = ro - (ro - width / 2) / 2.squareRoot()
                        let s = width * 1.35
                        ZStack {
                            Screw(size: s, slot: 25).position(x: inset, y: inset)
                            Screw(size: s, slot: 70).position(x: g.size.width - inset, y: inset)
                            Screw(size: s, slot: 140).position(x: inset, y: g.size.height - inset)
                            Screw(size: s, slot: 5).position(x: g.size.width - inset, y: g.size.height - inset)
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
    }
}

// MARK: - Backdrop

/// The slab a screen is carved from: the material's base, lit from the
/// upper-left, with a soft bloom of the accent where the hero sits.
struct TactileBackdrop: View {
    var bloom: Double = 1
    var bloomCenter: UnitPoint = UnitPoint(x: 0.5, y: 0.3)

    @Environment(\.tactile) private var p

    var body: some View {
        let light = p.lightEdge
        ZStack {
            p.base
            RadialGradient(colors: [light.opacity(0.9), .clear],
                           center: UnitPoint(x: 0.05, y: 0), startRadius: 0, endRadius: 520)
                .opacity(0.6)
            RadialGradient(colors: [p.glow.opacity(0.14 * bloom), .clear],
                           center: bloomCenter, startRadius: 10, endRadius: 330)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
