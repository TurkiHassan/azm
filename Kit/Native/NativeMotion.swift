import Pow
import SwiftUI
import Vortex

// MARK: - Studio Physics & Fluid Curves

enum StudioPhysics {
    /// Exact iOS UIScrollView asymptotic rubber-band resistance formula.
    static func rubberBand(_ offset: CGFloat, limit: CGFloat = 68) -> CGFloat {
        guard limit > 0 else { return 0 }
        let sign: CGFloat = offset < 0 ? -1 : 1
        let absOffset = abs(offset)
        let damped = (1.0 - (1.0 / ((absOffset * 0.55 / limit) + 1.0))) * limit
        return sign * damped
    }

    /// Snappy interruptible spring for direct touch tracking.
    static let interactive = Animation.interactiveSpring(response: 0.32, dampingFraction: 0.76, blendDuration: 0.12)
    /// Crisp physical settle with gentle weight.
    static let tactile = Animation.spring(response: 0.44, dampingFraction: 0.78)
    /// Spatial depth tab/modal transition.
    static let spatial = Animation.spring(response: 0.50, dampingFraction: 0.86)

    /// RTL-aware directional slide sign for tab switches:
    /// SwiftUI `.offset(x:)` is physical coordinates (+right, -left).
    /// Moving forward in LTR enters from the right (+1); in RTL Arabic, forward enters from the left (-1).
    static func tabEdge(from: Int, to: Int) -> CGFloat {
        let dir: CGFloat = to >= from ? 1 : -1
        return isAR ? -dir : dir
    }
}

// MARK: - iOS 26 Adaptive Liquid Glass

enum StudioGlassTone {
    case regular
    case prominent
    case tinted(Color)
}

struct StudioGlassModifier<S: InsettableShape>: ViewModifier {
    var shape: S
    var tone: StudioGlassTone
    var interactive: Bool
    var fallbackFill: Color
    var fallbackBorder: Color

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(fallbackFill, in: shape)
                .overlay(shape.strokeBorder(fallbackBorder, lineWidth: 1))
        } else if #available(iOS 26.0, *) {
            content.glassEffect(resolvedGlass, in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(0.28), .white.opacity(0.06), .white.opacity(0.14)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.85
                    )
                )
        }
    }

    @available(iOS 26.0, *)
    private var resolvedGlass: Glass {
        var g: Glass = .regular
        switch tone {
        case .regular: break
        case .prominent: g = g.tint(UF.surface.opacity(0.28))
        case .tinted(let c): g = g.tint(c)
        }
        return interactive ? g.interactive() : g
    }
}

extension View {
    /// Applies real iOS 26 Liquid Glass with Reduce Transparency accessibility fallback
    /// and a directional specular frosted fallback on iOS 18–25.
    func studioGlass<S: InsettableShape>(
        in shape: S,
        tone: StudioGlassTone = .regular,
        interactive: Bool = false,
        fallbackFill: Color = UF.surface.opacity(0.92),
        fallbackBorder: Color = UF.line
    ) -> some View {
        modifier(StudioGlassModifier(
            shape: shape,
            tone: tone,
            interactive: interactive,
            fallbackFill: fallbackFill,
            fallbackBorder: fallbackBorder
        ))
    }

    /// Softens scrolled content as it glides beneath floating bars and headers (iOS 26+).
    @ViewBuilder
    func studioScrollEdge() -> some View {
        if #available(iOS 26.0, *) {
            self.scrollEdgeEffectStyle(.soft, for: .all)
        } else {
            self
        }
    }
}

// MARK: - Arabic-Safe Kinetic TextRenderer (iOS 18+)
//
// Critical Arabic Typography Insight:
// Iterating individual glyphs in `TextRenderer` breaks Arabic cursive ligatures
// (e.g., لا splits into disconnected glyphs). Therefore:
// - In Arabic (`isAR == true`), we animate per-line / per-word slice with crisp
//   ink-focus unblur and horizon rise, preserving 100% of Arabic calligraphic shaping.
// - In English (`isAR == false`), we animate per-glyph with a staggered wave-dissolve.

struct HorizonTextRenderer: TextRenderer {
    var progress: Double
    var arabicMode: Bool

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var displayPadding: EdgeInsets {
        EdgeInsets(top: 12, leading: 0, bottom: 18, trailing: 0)
    }

    func draw(layout: Text.Layout, in context: inout GraphicsContext) {
        if arabicMode {
            let lines = Array(layout)
            let total = Double(max(1, lines.count))
            for (i, line) in lines.enumerated() {
                var copy = context
                let delay = Double(i) / total * 0.38
                let p = max(0.0, min(1.0, (progress - delay) / max(0.01, 1.0 - delay)))
                let eased = 1.0 - pow(1.0 - p, 3.0)
                copy.opacity = eased
                copy.translateBy(x: 0, y: (1.0 - eased) * 16.0)
                let blur = (1.0 - eased) * 5.0
                if blur > 0.1 {
                    copy.addFilter(.blur(radius: blur))
                }
                copy.draw(line)
            }
        } else {
            let glyphs = layout.flatMap { $0 }.flatMap { $0 }
            let total = Double(max(1, glyphs.count))
            for (i, glyph) in glyphs.enumerated() {
                var copy = context
                let stagger = (Double(i) / total) * 0.45
                let p = max(0.0, min(1.0, (progress - stagger) / 0.55))
                let eased = 1.0 - pow(1.0 - p, 3.0)
                copy.opacity = eased
                let wave = sin(p * .pi) * 4.5 * (1.0 - eased)
                copy.translateBy(x: 0, y: (1.0 - eased) * 14.0 - wave)
                let blur = (1.0 - eased) * 4.5
                if blur > 0.1 {
                    copy.addFilter(.blur(radius: blur))
                }
                copy.draw(glyph)
            }
        }
    }
}

struct KineticTitleModifier: ViewModifier {
    var shown: Bool
    var delay: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
                .opacity(shown ? 1 : 0)
                .animation(.easeOut(duration: 0.25).delay(delay * 0.3), value: shown)
        } else {
            content
                .textRenderer(HorizonTextRenderer(progress: shown ? 1 : 0, arabicMode: isAR))
                .animation(.timingCurve(0.16, 1, 0.3, 1, duration: 0.85).delay(delay), value: shown)
        }
    }
}

extension View {
    /// Arabic-safe kinetic typography reveal using iOS 18 `TextRenderer`.
    func kineticReveal(_ shown: Bool, delay: Double = 0) -> some View {
        modifier(KineticTitleModifier(shown: shown, delay: delay))
    }
}

// MARK: - Scroll-Driven 3D Depth & Overscroll Parallax (iOS 18+)

struct StudioScrollCardModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            content.scrollTransition(.interactive.threshold(.visible(0.18))) { view, phase in
                view
                    .scaleEffect(phase.isIdentity ? 1.0 : 0.955)
                    .opacity(phase.isIdentity ? 1.0 : 0.72)
                    .offset(y: phase.isIdentity ? 0 : (phase.value > 0 ? 14 : -8))
                    .rotation3DEffect(
                        .degrees(phase.isIdentity ? 0 : (phase.value > 0 ? 3.5 : -2.5)),
                        axis: (x: 1, y: 0, z: 0),
                        perspective: 0.55
                    )
            }
        }
    }
}

/// Tactile 3D card lean driven by live gyroscope tilt (`TiltReader`), keeping physical upper-left light.
struct TactileTiltModifier: ViewModifier {
    var maxAngle: Double = 4.5
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        if reduceMotion {
            content
        } else {
            TiltReader { x, y in
                content
                    .rotation3DEffect(.degrees(x * maxAngle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                    .rotation3DEffect(.degrees(-y * maxAngle * 0.7), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            }
        }
    }
}

extension View {
    /// Scroll-coupled 3D depth reveal as cards enter and leave the viewport.
    func studioScrollCard() -> some View {
        modifier(StudioScrollCardModifier())
    }

    /// Subtle gyroscope-driven 3D perspective tilt.
    func tactileTilt(_ maxAngle: Double = 4.5) -> some View {
        modifier(TactileTiltModifier(maxAngle: maxAngle))
    }
}

// MARK: - Custom Spatial Depth Transition (iOS 18 Transition Protocol)

struct StudioDepthTransition: Transition {
    var edge: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
        switch phase {
        case .willAppear:
            content
                .offset(x: 28 * edge)
                .scaleEffect(0.97)
                .blur(radius: 5)
                .opacity(0)
        case .identity:
            content
                .offset(x: 0)
                .scaleEffect(1)
                .blur(radius: 0)
                .opacity(1)
        case .didDisappear:
            content
                .scaleEffect(0.94)
                .blur(radius: 6)
                .opacity(0)
        }
    }
}

extension AnyTransition {
    /// Spatial depth tab switch: incoming glides smoothly into focus while outgoing recedes in Z-depth.
    static func studioDepthTab(edge: CGFloat) -> AnyTransition {
        AnyTransition(StudioDepthTransition(edge: edge))
    }
}

// MARK: - INVENTED: Interactive Swipe-to-Triage Card (Copilot / Things 3 Craft, RTL-Native)

struct SwipeTriageModifier: ViewModifier {
    var symbol: String
    var label: String
    var tint: Color
    var action: () -> Void

    @State private var offset: CGFloat = 0
    @State private var armed = false
    @Environment(\.layoutDirection) private var direction
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let threshold: CGFloat = 72

    func body(content: Content) -> some View {
        let sign: CGFloat = direction == .rightToLeft ? 1 : -1
        let progress = min(1, max(0, (offset * sign) / threshold))

        ZStack(alignment: direction == .rightToLeft ? .leading : .trailing) {
            if abs(offset) > 2 {
                HStack(spacing: 6) {
                    Image(systemName: symbol)
                        .font(.system(size: 16, weight: .bold))
                        .scaleEffect(armed ? 1.2 : 0.75 + 0.35 * progress)
                    if progress > 0.45 {
                        Text(label)
                            .font(UFFont.body(12, .bold))
                            .lineLimit(1)
                            .transition(.opacity.combined(with: .scale(scale: 0.85)))
                    }
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(maxHeight: .infinity)
                .background(tint.opacity(0.25 + 0.75 * progress), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .opacity(progress)
            }

            content
                .offset(x: offset)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 18)
                        .onChanged { value in
                            guard abs(value.translation.width) > abs(value.translation.height) * 1.25 else { return }
                            let raw = value.translation.width * sign
                            if raw > 0 {
                                let clamped = raw <= threshold ? raw : threshold + StudioPhysics.rubberBand(raw - threshold, limit: 34)
                                offset = clamped * sign
                                let nowArmed = raw >= threshold
                                if nowArmed != armed {
                                    armed = nowArmed
                                    KitHaptics.shared.play(.magneticDetent(heavy: nowArmed))
                                    if nowArmed { KitSound.shared.play(.tick, volume: 0.6) }
                                }
                            } else {
                                offset = StudioPhysics.rubberBand(value.translation.width, limit: 18)
                            }
                        }
                        .onEnded { _ in
                            let shouldFire = armed
                            armed = false
                            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : StudioPhysics.tactile) {
                                offset = 0
                            }
                            if shouldFire {
                                action()
                            }
                        }
                )
        }
    }
}

extension View {
    /// Adds an RTL-native swipe-to-triage gesture with magnetic haptic threshold and spring settle.
    func swipeTriage(symbol: String, label: String, tint: Color, action: @escaping () -> Void) -> some View {
        modifier(SwipeTriageModifier(symbol: symbol, label: label, tint: tint, action: action))
    }
}

// MARK: - One-Shot Vortex Particle Celebration Overlay

enum StudioBurstStyle {
    case goldSparks
    case festivalConfetti
    case botanicalLeaves
    case starlight
    case emeraldGlow

    private static func vc(_ hex: UInt32, _ alpha: Double = 1) -> VortexSystem.Color {
        VortexSystem.Color(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }

    func makeSystem() -> VortexSystem {
        let sys: VortexSystem
        switch self {
        case .goldSparks:
            sys = .spark
            sys.colors = .random(
                Self.vc(0xF5D98E),
                Self.vc(0xC9B37E),
                Self.vc(0xFFFFFF),
                Self.vc(0x7FE0C2)
            )
            sys.burstCount = 36
        case .festivalConfetti:
            sys = .confetti
            sys.colors = .random(
                Self.vc(0xF5E211),
                Self.vc(0xFF705D),
                Self.vc(0x2BA0FF),
                Self.vc(0x8ED462),
                Self.vc(0xEBC1FF)
            )
            sys.burstCount = 48
        case .botanicalLeaves:
            sys = .magic
            sys.colors = .random(
                Self.vc(0x56D68B),
                Self.vc(0xB8F15A),
                Self.vc(0x8FE3F9),
                Self.vc(0xFFFFFF)
            )
            sys.burstCount = 30
        case .starlight:
            sys = .magic
            sys.colors = .random(
                Self.vc(0xF2E77F),
                Self.vc(0xF4B183),
                Self.vc(0xFFFFFF)
            )
            sys.burstCount = 34
        case .emeraldGlow:
            sys = .spark
            sys.colors = .random(
                Self.vc(0x1FD07A),
                Self.vc(0xB8F5D2),
                Self.vc(0xFFFFFF)
            )
            sys.burstCount = 32
        }
        sys.birthRate = 0 // Zero idle particles; only emits on burst()
        return sys
    }
}

struct StudioBurstOverlay: View {
    var style: StudioBurstStyle
    var trigger: Int
    @State private var system: VortexSystem
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(style: StudioBurstStyle, trigger: Int) {
        self.style = style
        self.trigger = trigger
        _system = State(initialValue: style.makeSystem())
    }

    var body: some View {
        if !reduceMotion {
            VortexViewReader { proxy in
                VortexView(system) {
                    Circle().fill(.white).frame(width: 8, height: 8).tag("circle")
                    Rectangle().fill(.white).frame(width: 12, height: 8).tag("square")
                    Image(systemName: "sparkle").foregroundStyle(.white).font(.system(size: 12)).tag("sparkle")
                }
                .allowsHitTesting(false)
                .onChange(of: trigger) { _, newValue in
                    guard newValue > 0 else { return }
                    proxy.burst()
                }
            }
            .accessibilityHidden(true)
        }
    }
}

// MARK: - Pow Micro-Delight Safe Wrappers (Reduce Motion Aware)

extension View {
    /// Pow metallic shine sweep when `value` changes (Reduce Motion safe).
    @ViewBuilder
    func studioShine<V: Equatable>(on value: V, isEnabled: Bool = true) -> some View {
        self.changeEffect(.shine(duration: 0.75), value: value, isEnabled: isEnabled && !UIAccessibility.isReduceMotionEnabled)
    }

    /// Pow error shake when `value` changes (Reduce Motion safe).
    @ViewBuilder
    func studioShake<V: Equatable>(on value: V) -> some View {
        self.changeEffect(.shake(rate: .fast), value: value, isEnabled: !UIAccessibility.isReduceMotionEnabled)
    }

    /// Pow particle spray burst (e.g. hearts, stars, coins) on change.
    @ViewBuilder
    func studioSpray<V: Equatable, P: View>(on value: V, isEnabled: Bool = true, @ViewBuilder particle: () -> P) -> some View {
        self.changeEffect(.spray(origin: .center, particle), value: value, isEnabled: isEnabled && !UIAccessibility.isReduceMotionEnabled)
    }
}
