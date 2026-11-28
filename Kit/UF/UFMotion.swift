import SwiftUI

// MARK: - Motion tokens
//
// One thesis runs through the whole app: things rise over the horizon.
// Entrances are masked rises from a baseline, objects carry weight and land,
// and routine feedback stays short. Every curve below is named for its job.

enum UFMotion {
    /// Immediate feedback: presses, toggles, chips. 100–200 ms.
    static let snappy = Animation.spring(response: 0.28, dampingFraction: 0.82)
    /// Routine state change: selection, filters, layout shifts.
    static let smooth = Animation.spring(response: 0.48, dampingFraction: 0.88)
    /// Physical objects that land: the orb, knobs, the selection ring.
    static let bouncy = Animation.spring(response: 0.46, dampingFraction: 0.64)
    /// The authored entrance. Exponential ease-out, no overshoot.
    static let horizon = Animation.timingCurve(0.16, 1, 0.3, 1, duration: 0.82)
    /// Exits are faster than entrances.
    static let exit = Animation.timingCurve(0.4, 0, 1, 1, duration: 0.2)

    /// Sibling stagger with a hard cap, so a long list never makes anyone wait.
    static func stagger(_ index: Int, step: Double = 0.045, cap: Double = 0.36) -> Double {
        min(cap, Double(index) * step)
    }

    /// Reduce Motion keeps state legible with a short crossfade instead of
    /// travel. It never removes the change itself.
    static func resolve(_ animation: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeOut(duration: 0.2) : animation
    }
}

// MARK: - Horizon rise

/// The house entrance. The content rises from below its own baseline, as if
/// coming up over the horizon, sharpening from a short blur as it arrives.
/// The mask is generous on every side but the bottom, so Arabic ascenders and
/// shadows are never trimmed once the view has settled.
struct UFRiseModifier: ViewModifier {
    var shown: Bool
    var delay: Double
    var masked: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let travel = !shown && !reduceMotion
        content
            .visualEffect { view, proxy in
                view.offset(y: travel ? (masked ? proxy.size.height + 14 : 18) : 0)
            }
            .blur(radius: travel ? 5 : 0)
            .opacity(shown ? 1 : 0)
            .mask {
                if masked {
                    Rectangle()
                        .padding(.horizontal, -80)
                        .padding(.top, -60)
                        .padding(.bottom, -4)
                } else {
                    Rectangle().padding(-400)
                }
            }
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.25).delay(delay * 0.3)
                    : UFMotion.horizon.delay(delay),
                value: shown
            )
    }
}

/// A lighter entrance for cards and tiles: lift, scale and focus.
struct UFLiftModifier: ViewModifier {
    var shown: Bool
    var delay: Double

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let travel = !shown && !reduceMotion
        content
            .scaleEffect(travel ? 0.965 : 1, anchor: .bottom)
            .offset(y: travel ? 22 : 0)
            .blur(radius: travel ? 8 : 0)
            .opacity(shown ? 1 : 0)
            .animation(
                reduceMotion
                    ? .easeOut(duration: 0.25)
                    : .spring(response: 0.62, dampingFraction: 0.86).delay(delay),
                value: shown
            )
    }
}

extension View {
    /// Masked rise over the horizon. Use for lines of text and headings.
    func ufRise(_ shown: Bool, delay: Double = 0, masked: Bool = true) -> some View {
        modifier(UFRiseModifier(shown: shown, delay: delay, masked: masked))
    }

    /// Lift into place. Use for cards, tiles and objects.
    func ufLift(_ shown: Bool, delay: Double = 0) -> some View {
        modifier(UFLiftModifier(shown: shown, delay: delay))
    }
}

// MARK: - Transitions

/// Focus-pull transition: blur plus opacity, optionally with a small scale.
struct UFFocusTransition: ViewModifier {
    var active: Bool
    var scale: CGFloat = 0.94

    func body(content: Content) -> some View {
        content
            .scaleEffect(active ? scale : 1)
            .blur(radius: active ? 10 : 0)
            .opacity(active ? 0 : 1)
    }
}

extension AnyTransition {
    static var ufFocus: AnyTransition {
        .modifier(active: UFFocusTransition(active: true), identity: UFFocusTransition(active: false))
    }

    static func ufFocus(scale: CGFloat) -> AnyTransition {
        .modifier(active: UFFocusTransition(active: true, scale: scale),
                  identity: UFFocusTransition(active: false, scale: scale))
    }

    /// Tab change: the incoming page slides a short way in from the side it
    /// lives on and sharpens; the outgoing page lets go in place.
    static func ufTab(edge: CGFloat) -> AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: UFSlideFocus(x: 34 * edge, active: true),
                identity: UFSlideFocus(x: 0, active: false)
            ),
            removal: .modifier(
                active: UFFocusTransition(active: true, scale: 0.985),
                identity: UFFocusTransition(active: false, scale: 0.985)
            )
        )
    }
}

struct UFSlideFocus: ViewModifier {
    var x: CGFloat
    var active: Bool

    func body(content: Content) -> some View {
        content
            .offset(x: x)
            .blur(radius: active ? 6 : 0)
            .opacity(active ? 0 : 1)
    }
}

// MARK: - Press

/// Shared press style. Scales and dims; the brightness lift reads as light
/// catching a raised surface, not as a fade.
struct UFPressStyle: ButtonStyle {
    var scale: CGFloat = 0.96

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? scale : 1)
            .brightness(configuration.isPressed ? -0.04 : 0)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(
                configuration.isPressed
                    ? .spring(response: 0.18, dampingFraction: 0.8)
                    : .spring(response: 0.36, dampingFraction: 0.55),
                value: configuration.isPressed
            )
    }
}

/// Row press: a quiet wash under the row instead of a scale, as in Settings.
struct UFRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Rectangle()
                    .fill(UF.ink.opacity(configuration.isPressed ? 0.06 : 0))
                    .padding(.horizontal, -16)
            }
            .animation(configuration.isPressed ? nil : .easeOut(duration: 0.28), value: configuration.isPressed)
    }
}
