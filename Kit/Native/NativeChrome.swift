import SwiftUI

// MARK: - Native shell
//
// Fluid iOS 26-ready chrome with Liquid Glass, Reduce Transparency support,
// guaranteed 44pt accessibility touch targets, and auto-centering chip rails.

enum Native {
    static let radius: CGFloat = 28
    static let tileRadius: CGFloat = 22
    static let gutter: CGFloat = 16
    /// Room the floating tab bar takes at the bottom of a scroll view.
    static let barClearance: CGFloat = 104
}

// MARK: Round icon button

enum CircleStyle { case glass, solid, light, outline }

struct CircleIconButton: View {
    var symbol: String
    var label: String
    var style: CircleStyle = .glass
    var size: CGFloat = 44
    var badge = false
    var action: () -> Void

    @State private var bounceCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.tactileChrome) private var chrome
    @Environment(\.tactile) private var palette

    private var hitSize: CGFloat { max(44, size) }

    var body: some View {
        Button {
            if !reduceMotion { bounceCount += 1 }
            Feedback.play(.tap)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: max(15, size * 0.38), weight: .medium))
                .symbolEffect(.bounce, value: bounceCount)
                .foregroundStyle(chrome ? (style == .solid ? palette.onAccent : palette.ink) : (style == .solid ? UF.bg : UF.ink))
                .frame(width: size, height: size)
                .background { circleBackground }
                .overlay(alignment: .topTrailing) {
                    if badge {
                        Circle()
                            .fill(UF.accentFill)
                            .frame(width: 9, height: 9)
                            .overlay(Circle().strokeBorder(UF.bg.opacity(0.6), lineWidth: 1.5))
                            .offset(x: -5, y: 5)
                    }
                }
                .frame(minWidth: hitSize, minHeight: hitSize)
                .contentShape(Circle())
        }
        .buttonStyle(UFPressStyle(scale: 0.88))
        .accessibilityLabel(label)
    }

    @ViewBuilder
    private var circleBackground: some View {
        if chrome {
            if style == .solid {
                Circle().fill(palette.accentCap)
                    .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 0.75))
                    .tactileGlow(palette.glow, radius: 8)
            } else {
                Circle().fill(Color.clear).tactile(.raised, in: Circle())
            }
        } else {
            flatCircle
        }
    }

    @ViewBuilder
    private var flatCircle: some View {
        switch style {
        case .glass:
            if reduceTransparency {
                Circle()
                    .fill(UF.surface.opacity(0.92))
                    .overlay(Circle().strokeBorder(UF.line, lineWidth: 1))
            } else if #available(iOS 26.0, *) {
                Circle()
                    .fill(.clear)
                    .glassEffect(.regular.interactive(), in: .circle)
            } else {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Circle().strokeBorder(
                            LinearGradient(
                                colors: [.white.opacity(0.28), .white.opacity(0.06)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.8
                        )
                    )
            }
        case .solid:
            Circle()
                .fill(UF.ink)
                .shadow(color: .black.opacity(0.16), radius: 10, y: 4)
        case .light:
            if #available(iOS 26.0, *), !reduceTransparency {
                Circle()
                    .fill(UF.surface.opacity(0.86))
                    .glassEffect(.regular.tint(UF.surface.opacity(0.55)).interactive(), in: .circle)
                    .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
            } else {
                Circle()
                    .fill(UF.surface)
                    .overlay(Circle().strokeBorder(.white.opacity(0.24), lineWidth: 0.75))
                    .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
            }
        case .outline:
            Circle().strokeBorder(UF.line, lineWidth: 1)
        }
    }
}

// MARK: Large title

/// A large title with an optional italic/contrasting accent word and round actions,
/// as in "Metrics  ◯ ◯" or "Price *Range*".
struct LargeTitle<Trailing: View>: View {
    var title: String
    var accent: String? = nil
    var size: CGFloat = 36
    var accentFont: Font? = nil
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            (Text(title).font(UFFont.display(size)) +
             (accent.map { Text(" " + $0).font(accentFont ?? UFFont.display(size)) } ?? Text("")))
                .foregroundStyle(UF.ink)
                .lineLimit(2)
                .minimumScaleFactor(0.76)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            HStack(spacing: 8) { trailing() }
        }
        .accessibilityElement(children: .contain)
    }
}

extension LargeTitle where Trailing == EmptyView {
    init(title: String, accent: String? = nil, size: CGFloat = 36, accentFont: Font? = nil) {
        self.init(title: title, accent: accent, size: size, accentFont: accentFont) { EmptyView() }
    }
}

/// "Hey, **Marcus**" over a lighter second line, with an avatar and actions.
struct GreetingHeader<Trailing: View>: View {
    var greeting: String
    var name: String
    var subtitle: String
    var initials: String
    var avatarTint: Color = UF.accentFill
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(initials)
                    .font(UFFont.body(15, .bold))
                    .foregroundStyle(UF.accentInk)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(avatarTint)
                            .overlay(
                                Circle().strokeBorder(
                                    LinearGradient(
                                        colors: [.white.opacity(0.45), .clear],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 1
                                )
                            )
                    )
                    .shadow(color: avatarTint.opacity(0.32), radius: 10, y: 4)
                    .accessibilityHidden(true)
                Spacer()
                HStack(spacing: 8) { trailing() }
            }
            VStack(alignment: .leading, spacing: 2) {
                (Text(greeting + " ").font(UFFont.body(30, .regular)) + Text(name).font(UFFont.display(30)))
                    .foregroundStyle(UF.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.76)
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(UFFont.body(15, .medium))
                    .foregroundStyle(UF.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: Chips (Auto-centering ScrollViewReader + iOS 26 Liquid Glass)

struct ChipRow<Item: Hashable>: View {
    var items: [Item]
    @Binding var selection: Item
    var title: (Item) -> String
    var symbol: ((Item) -> String?)? = nil
    var selectedFill: Color = UF.ink
    var selectedInk: Color = UF.bg

    @Namespace private var ns
    @Environment(\.accessibilityReduceMotion) private var reduce
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.tactileChrome) private var chrome
    @Environment(\.tactile) private var palette

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(items, id: \.self) { item in
                        let on = item == selection
                        Button {
                            guard !on else { return }
                            KitHaptics.shared.play(.magneticDetent(heavy: false))
                            KitSound.shared.play(.select)
                            withAnimation(reduce ? .easeOut(duration: 0.2) : .spring(response: 0.36, dampingFraction: 0.78)) {
                                selection = item
                            }
                        } label: {
                            HStack(spacing: 6) {
                                if let s = symbol?(item) {
                                    Image(systemName: s)
                                        .font(.system(size: 13, weight: .semibold))
                                        .symbolEffect(.bounce, value: reduce ? false : on)
                                }
                                Text(title(item))
                                    .font(UFFont.body(14, on ? .semibold : .medium))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(on ? (chrome ? palette.onAccent : selectedInk) : (chrome ? palette.ink : UF.ink))
                            .padding(.horizontal, 18)
                            .frame(height: 44)
                            .background { chipBackground(on: on) }
                        }
                        .id(item)
                        .buttonStyle(UFPressStyle(scale: 0.94))
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.horizontal, Native.gutter)
                .padding(.vertical, chrome ? 12 : 0)
            }
            .scrollIndicators(.hidden)
            .scrollClipDisabled(chrome)
            .onChange(of: selection) { _, newValue in
                withAnimation(reduce ? nil : .spring(response: 0.4, dampingFraction: 0.85)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
        }
    }

    @ViewBuilder
    private func chipBackground(on: Bool) -> some View {
        if chrome {
            if on {
                Capsule()
                    .fill(palette.accentCap)
                    .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.75))
                    .matchedGeometryEffect(id: "chip", in: ns)
                    .shadow(color: palette.darkEdge, radius: 6, x: 3, y: 4)
                    .tactileGlow(palette.glow, radius: 6)
            } else {
                Capsule().fill(Color.clear).tactile(.raised, in: Capsule())
            }
        } else if on {
            Capsule()
                .fill(selectedFill)
                .matchedGeometryEffect(id: "chip", in: ns)
                .shadow(color: selectedFill.opacity(0.24), radius: 8, y: 3)
        } else if #available(iOS 26.0, *), !reduceTransparency {
            Capsule()
                .fill(UF.surface.opacity(0.45))
                .glassEffect(.regular.interactive(), in: .capsule)
        } else {
            Capsule()
                .fill(UF.surface.opacity(0.62))
                .overlay(Capsule().strokeBorder(UF.line, lineWidth: 0.75))
        }
    }
}

// MARK: Cards

struct CardStyle: ViewModifier {
    var fill: Color
    var radius: CGFloat
    var elevated: Bool

    @Environment(\.tactileChrome) private var chrome

    @ViewBuilder
    func body(content: Content) -> some View {
        if chrome {
            content.tactile(fill: fill, radius: radius, floating: elevated && radius >= Native.radius)
        } else {
            flat(content)
        }
    }

    private func flat(_ content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.white.opacity(elevated ? 0.14 : 0.08), .clear],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.65
                            )
                            .allowsHitTesting(false)
                    )
            )
            .shadow(color: .black.opacity(elevated ? 0.14 : 0), radius: 22, x: 0, y: 11)
    }
}

struct GlassCardModifier: ViewModifier {
    var radius: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.tactileChrome) private var chrome

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if chrome {
            // Fields and search capsules sink into the slab.
            content.tactile(.inset, in: shape)
        } else if reduceTransparency {
            content
                .background(UF.surface.opacity(0.94), in: shape)
                .overlay(shape.strokeBorder(UF.line, lineWidth: 1))
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.26), .white.opacity(0.05), .white.opacity(0.12)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
                    .allowsHitTesting(false)
                )
        }
    }
}

extension View {
    /// A deep, continuous-corner card with subtle upper-left specular rim.
    func card(_ fill: Color = UF.surface, radius: CGFloat = Native.radius, elevated: Bool = true) -> some View {
        modifier(CardStyle(fill: fill, radius: radius, elevated: elevated))
    }

    /// Frosted glass card for content sitting on an ambient field or photo, with Reduce Transparency fallback.
    func glassCard(radius: CGFloat = Native.radius) -> some View {
        modifier(GlassCardModifier(radius: radius))
    }
}

/// Small pill with an arrow for change: +33%, −22%.
struct DeltaPill: View {
    var text: String
    var positive: Bool
    var tint: Color? = nil

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: positive ? "arrow.up" : "arrow.down")
                .font(.system(size: 9, weight: .bold))
            Text(verbatim: text)
                .font(UFFont.mono(11, bold: true))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .foregroundStyle(Color.black.opacity(0.84))
        .padding(.horizontal, 8)
        .frame(height: 22)
        .background(tint ?? (positive ? Color(hex: 0xB8F15A) : Color(hex: 0xFF9C8A)), in: Capsule())
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Bento tile: label, big value with unit, optional delta and symbol.
struct StatTile: View {
    var label: String
    var value: String
    var unit: String? = nil
    var symbol: String? = nil
    var delta: (String, Bool)? = nil
    var fill: Color = UF.surface
    var ink: Color = UF.ink
    var height: CGFloat = 116

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(ink.opacity(0.82))
                }
                Spacer()
                if let delta { DeltaPill(text: delta.0, positive: delta.1) }
            }
            Spacer(minLength: 6)
            Text(label)
                .font(UFFont.body(12, .medium))
                .foregroundStyle(ink.opacity(0.66))
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: value)
                    .font(UFFont.numeral(28))
                    .monospacedDigit()
                    .foregroundStyle(ink)
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                if let unit {
                    Text(unit)
                        .font(UFFont.body(12, .semibold))
                        .foregroundStyle(ink.opacity(0.66))
                }
            }
            .environment(\.layoutDirection, .leftToRight)
            .frame(maxWidth: .infinity, alignment: isAR ? .trailing : .leading)
        }
        .padding(16)
        .frame(height: height)
        .card(fill, radius: Native.tileRadius, elevated: false)
        .accessibilityElement(children: .combine)
    }
}
